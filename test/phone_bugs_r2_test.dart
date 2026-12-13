// Round 2 of the OPPO test (BUGS-phone.md): the card after a CHALK pick
// (R2-1), whole words on the question buttons (R2-2) GEAR as the only word
// for gear (R2-3, D415) and NEXT on a NOT IN THE PLAN card (R2-4, D436).

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/i18n.dart';
import 'package:gym_app/game/plan.dart';

import 'flows/support.dart';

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

/// The ADD EXERCISE card, then CHALK.
Future<void> openChalkFromAddCard(WidgetTester t, Phone p) async {
  while (k('today-open-chalk').evaluate().isEmpty) {
    await tapKey(t, 'dialogue-next');
  }
  await tapKey(t, 'today-open-chalk');
}

void main() {
  flowSetUp();

  group('R2-1: the card shows the exercise picked in CHALK', () {
    for (final started in [false, true]) {
      final when = started ? 'in a workout' : 'before the first set';

      testWidgets('SWAP, $when', (t) async {
        final p = await phone(t, plan: threeDays());
        await p.open();
        if (started) await logSet(t);
        await tapKey(t, 'dialogue-next'); // the bench press
        await tapKey(t, 'today-edit');
        await tapKey(t, 'edit-swap');
        // x on two words: more exercises than the bench press.
        await tapKey(t, 'chalk-word-move.bench');
        await tapKey(t, 'chalk-word-tool.barbell');
        final id = await addFromChalk(t);
        await tapKey(t, 'chalk-back-today');
        expect(cardName(t), nameOf(id));
        await logSet(t);
        expect(p.store.setsToday(id), 1);
      });

      testWidgets('ADD EXERCISE, $when', (t) async {
        final p = await phone(t, plan: threeDays());
        await p.open();
        if (started) await logSet(t);
        await openChalkFromAddCard(t, p);
        final id = await addFromChalk(t);
        await tapKey(t, 'chalk-back-today');
        expect(cardName(t), nameOf(id));
        await logSet(t);
        expect(p.store.setsToday(id), 1);
      });
    }

    testWidgets('DONE with no pick leaves the card in front', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await tapKey(t, 'dialogue-next');
      await tapKey(t, 'today-edit');
      await tapKey(t, 'edit-swap');
      await tapKey(t, 'chalk-back-today');
      expect(cardName(t), nameOf(bench));
    });
  });

  testWidgets('R2-2: RO at text size 1.6, PĂSTREAZĂ is one line in the question', (t) async {
    bigRomanian(t);
    final p = await phone(t, plan: threeDays());
    await p.open();
    await tapKey(t, 'today-edit');
    await tapKey(t, 'edit-remove');
    final keep = find.descendant(of: k('today-remove-cancel'), matching: find.byType(RichText));
    final text = t.renderObject<RenderParagraph>(keep);
    final word = text.text.toPlainText();
    expect(word, 'PĂSTREAZĂ');
    final tops = {for (final b in text.getBoxesForSelection(TextSelection(baseOffset: 0, extentOffset: word.length))) b.top};
    expect(tops, hasLength(1), reason: 'the word is not broken');
    expect(t.getRect(keep).right, lessThanOrEqualTo(t.getRect(k('today-remove-cancel')).right));
    expect(t.takeException(), isNull);
  });

  group('R2-4: NEXT on a NOT IN THE PLAN card goes to the next plan exercise (D436)', () {
    Plan threeMoves() => Plan(const [
          PlanDay(id: 'd1', kind: 'full', exercises: [squat, bench, row]),
        ]);

    /// Logs one set on card [at], then removes it: it is NOT IN THE PLAN.
    Future<Phone> removed(WidgetTester t, int at) async {
      final p = await phone(t, plan: threeMoves());
      await p.open();
      for (var i = 0; i < at; i++) {
        await tapKey(t, 'dialogue-next');
      }
      await logSet(t);
      await tapKey(t, 'today-edit');
      await tapKey(t, 'edit-remove');
      await tapKey(t, 'today-remove-confirm');
      expect(k('card-off-plan'), findsOneWidget);
      return p;
    }

    testWidgets('the exercise that came after it', (t) async {
      await removed(t, 1);
      await tapKey(t, 'dialogue-next');
      expect(cardName(t), nameOf(row));
    });

    testWidgets('the first card of the day too', (t) async {
      await removed(t, 0);
      await tapKey(t, 'dialogue-next');
      expect(cardName(t), nameOf(bench));
    });

    testWidgets('after the app starts again', (t) async {
      final p = await removed(t, 1);
      await p.open();
      while (k('card-off-plan').evaluate().isEmpty) {
        await tapKey(t, 'dialogue-next');
      }
      await tapKey(t, 'dialogue-next');
      expect(cardName(t), nameOf(row));
    });

    testWidgets('SWAP: the exercise that took its place', (t) async {
      final p = await phone(t, plan: threeMoves());
      await p.open();
      await tapKey(t, 'dialogue-next');
      await logSet(t);
      await tapKey(t, 'today-edit');
      await tapKey(t, 'edit-swap');
      await tapKey(t, 'chalk-word-move.bench');
      await tapKey(t, 'chalk-word-tool.barbell');
      final id = await addFromChalk(t);
      await tapKey(t, 'chalk-back-today');
      while (k('card-off-plan').evaluate().isEmpty) {
        await tapKey(t, 'dialogue-next');
      }
      await tapKey(t, 'dialogue-next');
      expect(cardName(t), nameOf(id));
    });

    testWidgets('none after it: NEXT as on the last card, to ADD EXERCISE', (t) async {
      await removed(t, 2);
      await tapKey(t, 'dialogue-next');
      expect(k('today-open-chalk'), findsOneWidget);
    });
  });

  group('R2-3: GEAR is the word for gear (D415)', () {
    testWidgets('EDIT labels the gear chips GEAR', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await tapKey(t, 'today-edit');
      expect(find.text('GEAR'), findsOneWidget);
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
