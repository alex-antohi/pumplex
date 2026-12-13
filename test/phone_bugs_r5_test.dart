// Round 5 of the OPPO test (BUGS-phone.md): the gear-rack names never break
// inside a word (R5-1), and hidden day rows show that they scroll (R5-2).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/chalk.dart' show chalkRackTools;
import 'package:gym_app/game/plan.dart';
import 'package:gym_app/views/chalk.dart' show chalkLabel;
import 'package:gym_app/views/day_ladder.dart' show DayRows;

import 'fixtures/fonts.dart';
import 'flows/support.dart';

/// The day rows' own scroll view.
Finder get _scroll => find.descendant(of: find.byType(DayRows), matching: find.byType(Scrollable));
Finder get _bar => find.descendant(of: find.byType(DayRows), matching: find.byType(Scrollbar));

void main() {
  flowSetUp();
  setUpAll(loadFonts);

  group('R5-1: every gear name breaks between words only, at text size 1.6', () {
    for (final lang in ['en', 'ro']) {
      testWidgets(lang, (tester) async {
        if (lang == 'ro') {
          bigRomanian(tester);
        } else {
          tester.platformDispatcher.textScaleFactorTestValue = 1.6;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        }
        final p = await phone(tester, plan: Plan(const [PlanDay(id: 'd1', kind: 'full', exercises: [squat])]));
        await p.open();
        await tapKey(tester, 'dialogue-next');
        await tapKey(tester, 'today-open-chalk');
        await tapKey(tester, 'chalk-gear-card');
        for (final w in chalkRackTools) {
          final label = k('chalk-rack-label-${w.id}');
          final shown = tester.widget<Text>(find.descendant(of: label, matching: find.byType(Text))).data!;
          // No break that the tool's own name does not have.
          expect(shown.split(RegExp(r'\s+')), chalkLabel(w).toUpperCase().split(RegExp(r'\s+')));
          expectWholeWords(tester, label);
          expect(tester.getRect(label).width, lessThanOrEqualTo(tester.getSize(k('chalk-${w.key}')).width + 0.5));
        }
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('R5-2: hidden day rows show that they scroll, and take no room', () {
    testWidgets('3 days and 3 sets: a scroll bar at the right, clear of the rows', (tester) async {
      final p = await phone(tester, plan: threeDays());
      // The OPPO: a camera hole in the top inset, and a bottom inset (R6-1).
      tester.view.padding = const FakeViewPadding(top: 108, bottom: 72);
      tester.view.viewPadding = const FakeViewPadding(top: 108, bottom: 72);
      pastWorkout(p, {squat: 3}, day: 'd1');
      await p.open();
      await tapKey(tester, 'day-row-d1');
      final position = tester.state<ScrollableState>(_scroll).position;
      expect(position.maxScrollExtent, greaterThan(0), reason: 'a row is hidden');
      final bar = tester.widget<Scrollbar>(_bar);
      expect((bar.thumbVisibility, bar.trackVisibility), (true, true));
      // The thumb is shorter than its track, so it says there is more below.
      final theme = ScrollbarTheme.of(tester.element(_bar));
      expect(theme.minThumbLength, lessThan(position.viewportDimension / 2));
      // The thumb is painted, at the right edge of the rows.
      final paint = find.descendant(of: _bar, matching: find.byWidgetPredicate((w) => w is CustomPaint && w.foregroundPainter is ScrollbarPainter));
      final right = tester.getSize(paint).width;
      expect(paint, paints
        ..something((method, args) {
          if (method != #drawRect && method != #drawRRect) return false;
          final r = args[0] is RRect ? (args[0] as RRect).outerRect : args[0] as Rect;
          return r.width == 6 && r.right >= right - 2 && r.height > 8;
        }));
      for (final key in ['day-row-d2', 'day-row-new']) {
        expect(tester.getRect(k(key)).right, lessThanOrEqualTo(360 - 8), reason: key);
      }
    });

    testWidgets('all rows fit: no track', (tester) async {
      final p = await phone(tester, plan: Plan(const [PlanDay(id: 'd1', kind: 'full', exercises: [squat])]));
      await p.open();
      expect(tester.widget<Scrollbar>(_bar).trackVisibility, isFalse);
    });
  });
}
