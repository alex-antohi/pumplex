// OPPO round 3 (docs/tickets/home-list/BUGS-phone.md): the first pick
// stays after a swipe (D470), and "60 kg × 8" stays on one line.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/i18n.dart';

import 'support.dart';

/// The real fonts: a line break is checked.
Future<void> _loadFonts() async {
  Future<ByteData> font(String file) async => ByteData.sublistView(File('assets/fonts/$file').readAsBytesSync());
  await (FontLoader('Anton')..addFont(font('Anton-Regular.ttf'))).load();
  await (FontLoader('Space Mono')
        ..addFont(font('SpaceMono-Regular.ttf'))
        ..addFont(font('SpaceMono-Bold.ttf')))
      .load();
}

Future<void> _swipe(WidgetTester t, {bool back = false}) async {
  await t.dragFrom(dayPoint(t), Offset(back ? 220 : -220, 0));
  await frames(t);
}

/// + ADD EXERCISE: picks the first one CHALK offers, then closes CHALK.
Future<String> _pick(WidgetTester t) async {
  await tapKey(t, 'today-open-chalk');
  final add = kPrefix('chalk-result-add-').first;
  final id = (t.widget(add).key! as ValueKey<String>).value.substring('chalk-result-add-'.length);
  await tapOn(t, add);
  await phoneBack(t);
  return id;
}

void main() {
  flowSetUp();
  setUpAll(_loadFonts);

  testWidgets('with no plan, the first pick makes DAY 1 and stays after a swipe', (t) async {
    final p = await phone(t);
    pastWorkout(p, {bench: 1});
    await p.open();
    expect(dayTitle(t), 'DAY 1');
    final id = await _pick(t);
    final day = p.store.plan!.days.single;
    expect(day.exercises, [id]);
    expect(dayTitle(t), 'DAY 1', reason: 'the name does not change');
    expect(openExercise(t), id);
    await _swipe(t);
    expect(dayTitle(t), 'REORDER DAYS');
    await _swipe(t, back: true);
    expect(p.store.todayIds, [id]);
    expect(p.savedWorkoutOpen, isFalse);
  });

  testWidgets('CHALK closed with no pick makes no plan', (t) async {
    final p = await phone(t);
    pastWorkout(p, {bench: 1});
    await p.open();
    await tapKey(t, 'today-open-chalk');
    await phoneBack(t);
    expect(p.store.plan, isNull);
    expect(dayTitle(t), 'DAY 1');
  });

  testWidgets('Romanian: "60 kg × 8" stays on one line', (t) async {
    final p = await phone(t, plan: threeDays());
    pastWorkout(p, {squat: 2}, day: 'd3', kg: 60); // so today is day 1; squat stays open
    I18n.instance.useJson({for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()}, lang: 'ro');
    addTearDown(() => I18n.instance.useJson({for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()}, lang: 'en'));
    await p.open();
    await logSet(t);
    var said = '';
    final all = <String>[];
    for (var i = 0; i < 8 && !said.startsWith('Data trecută'); i++) {
      await tapKey(t, 'workout-character');
      all.add(said = bubble(t));
    }
    printOnFailure(all.join(' | '));
    expect(said, startsWith('Data trecută'));
    final text = find.descendant(of: k('coach-line'), matching: find.byType(RichText), matchRoot: true).first;
    final box = t.renderObject<RenderParagraph>(text);
    final shown = box.text.toPlainText();
    final from = shown.indexOf('60'), to = shown.indexOf('8', from) + 1;
    final lines = {for (final b in box.getBoxesForSelection(TextSelection(baseOffset: from, extentOffset: to))) b.top.round()};
    expect(lines, hasLength(1), reason: shown);
  });

  testWidgets('REMOVE of the only exercise of the only day: the empty DAY 1 again (D483)', (t) async {
    final p = await phone(t);
    await p.open();
    final id = await _pick(t);
    expect(await titleAction(t, id, 'REMOVE'), isTrue);
    await tapKey(t, 'today-remove-confirm');
    expect(p.store.plan, isNull);
    expect(dayTitle(t), 'DAY 1');
    expect(k('today-empty-card'), findsOneWidget);
    expect(p.savedWorkoutOpen, isFalse);
  });
}
