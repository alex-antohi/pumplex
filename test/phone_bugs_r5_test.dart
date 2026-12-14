// Round 5 of the OPPO test (BUGS-phone.md): the gear-rack names never break
// inside a word (R5-1). The day rows of R5-2 are gone (D448).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/chalk.dart' show chalkRackTools;
import 'package:gym_app/game/plan.dart';
import 'package:gym_app/views/chalk.dart' show chalkLabel;

import 'fixtures/fonts.dart';
import 'flows/support.dart';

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
}
