// Round 5 of the OPPO test (BUGS-phone.md): the gear-rack names never break
// inside a word (R5-1), and the day rows under the edge are reached by the
// list's scroll, with no scroll of their own (R5-2, D441).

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

  group('R5-2: day rows under the edge scroll with the list', () {
    testWidgets('3 days and 3 sets: every row scrolls into view whole, clear of the right edge', (tester) async {
      final p = await phone(tester, plan: threeDays());
      // The OPPO: a camera hole in the top inset, and a bottom inset (R6-1).
      tester.view.padding = const FakeViewPadding(top: 108, bottom: 72);
      tester.view.viewPadding = const FakeViewPadding(top: 108, bottom: 72);
      pastWorkout(p, {squat: 3}, day: 'd1');
      await p.open();
      await tapKey(tester, 'day-row-d1');
      final list = find.descendant(of: k('exercise-list'), matching: find.byType(Scrollable)).first;
      expect(tester.state<ScrollableState>(list).position.maxScrollExtent, greaterThan(0), reason: 'a row is under the edge');
      expect(tester.state<ScrollableState>(_scroll).position.maxScrollExtent, 0, reason: 'no second scroll in the rows');
      for (final key in ['day-row-d2', 'day-row-d3', 'day-row-last', 'day-row-new']) {
        await tester.ensureVisible(k(key));
        await frames(tester, 2);
        final view = tester.getRect(k('exercise-list')), r = tester.getRect(k(key));
        expect(r.top, greaterThanOrEqualTo(view.top - 0.5), reason: key);
        expect(r.bottom, lessThanOrEqualTo(view.bottom + 0.5), reason: key);
        expect(r.right, lessThanOrEqualTo(360 - 8), reason: key);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('all rows fit: no track', (tester) async {
      final p = await phone(tester, plan: Plan(const [PlanDay(id: 'd1', kind: 'full', exercises: [squat])]));
      await p.open();
      expect(tester.widget<Scrollbar>(_bar).trackVisibility, isFalse);
    });
  });
}
