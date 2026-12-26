// Round 2 of the OPPO test (BUGS-phone.md): the open exercise after a CHALK
// pick (R2-1), whole words on the question buttons (R2-2) and GEAR as the only
// word for gear (R2-3, D415).

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/i18n.dart';

import 'flows/support.dart';
import 'open_chalk_helper.dart';

/// The first ADD button of the CHALK results: taps it, returns the id.
Future<String> addFromChalk(WidgetTester t) async {
  // The first result can be the exercise itself: scroll to an ADD button.
  for (var i = 0; i < 20 && kPrefix('chalk-result-add-').evaluate().isEmpty; i++) {
    await t.drag(k('chalk-results-scroll'), const Offset(0, -200));
    await frames(t);
  }
  final add = kPrefix('chalk-result-add-').first;
  final id = (t.widget(add).key! as ValueKey<String>).value.substring('chalk-result-add-'.length);
  await tapOn(t, add);
  return id;
}

void main() {
  flowSetUp();

  group('R2-1: the card shows the exercise picked in CHALK', () {
    for (final started in [false, true]) {
      final when = started ? 'in a workout' : 'before the first set';

      testWidgets('ADD EXERCISE, $when', (t) async {
        final p = await phone(t, plan: threeDays());
        await p.open();
        if (started) await logSet(t);
        await tapKey(t, 'today-open-chalk');
        final id = await addFromChalk(t);
        await tapKey(t, 'chalk-back-today');
        if (!started) {
          expect(cardName(t), nameOf(squat), reason: 'before the first set the open set stays on the first card (D500)');
          await tapOn(t, inSection(id, 'set-row-0'));
        }
        expect(cardName(t), nameOf(id));
        await logSet(t);
        expect(p.store.setsToday(id), 1);
      });
    }

    testWidgets('DONE with no pick leaves the card in front', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await tapOn(t, inSection(bench, 'set-row-0')); // the bench press is open
      expect(cardName(t), nameOf(bench));
      await tapKey(t, 'today-open-chalk');
      await tapKey(t, 'chalk-back-today');
      expect(cardName(t), nameOf(bench));
    });
  });

  testWidgets('R2-2: RO at text size 1.6, PĂSTREAZĂ is one line in the question', (t) async {
    bigRomanian(t);
    final p = await phone(t, plan: threeDays());
    await p.open();
    final squatOrBench = p.store.openSet!.id; // its only planned row is logged: the open row moves on (D505)
    await logSet(t); // with a set, the removal asks (D479)
    expect(await titleAction(t, squatOrBench, I18n.instance.t('today.removeYes')), isTrue);
    final keep = find.descendant(of: k('today-remove-cancel'), matching: find.byType(RichText));
    final text = t.renderObject<RenderParagraph>(keep);
    final word = text.text.toPlainText();
    expect(word, 'PĂSTREAZĂ');
    final tops = {for (final b in text.getBoxesForSelection(TextSelection(baseOffset: 0, extentOffset: word.length))) b.top};
    expect(tops, hasLength(1), reason: 'the word is not broken');
    expect(t.getRect(keep).right, lessThanOrEqualTo(t.getRect(k('today-remove-cancel')).right));
    expect(t.takeException(), isNull);
  });

  group('R2-3: GEAR is the word for gear (D415)', () {
    testWidgets('CHALK has a row of gear chips and no EQUIPMENT word; the rack of BUILD A PLAN says GEAR RACK', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await tapKey(t, 'today-open-chalk');
      expect(find.byKey(const ValueKey('chalk-chips-gear')), findsOneWidget);
      expect(find.text('EQUIPMENT'), findsNothing);
      await pumpGearRack(t, p.store);
      expect(find.text('GEAR RACK'), findsOneWidget);
      expect(find.text('EQUIPMENT'), findsNothing);
    });

    test('no text says equipment, tool or loadout', () {
      final old = {'en': RegExp(r'equipment|\btools?\b|loadout', caseSensitive: false), 'ro': RegExp(r'unealt|unelt|loadout', caseSensitive: false)};
      for (final MapEntry(key: lang, value: word) in old.entries) {
        final texts = jsonDecode(File(I18n.asset(lang)).readAsStringSync()) as Map<String, dynamic>;
        expect([for (final e in texts.entries) if (e.value is String && word.hasMatch(e.value as String)) '${e.key}: ${e.value}'], isEmpty, reason: lang);
      }
    });
  });
}
