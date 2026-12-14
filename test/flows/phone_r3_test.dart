// OPPO round 3 (docs/tickets/home-list/BUGS-phone.md): a pick on LAST TIME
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
  await t.drag(k('day-swipe'), Offset(back ? 220 : -220, 0));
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

  testWidgets('with no plan, a pick on LAST TIME makes DAY 1 and stays after a swipe', (t) async {
    final p = await phone(t);
    pastWorkout(p, {bench: 1});
    await p.open();
    expect(dayTitle(t), 'LAST TIME');
    final id = await _pick(t);
    final day = p.store.plan!.days.single;
    expect(day.exercises, [bench, id]);
    expect(dayTitle(t), dayName(p, day.id));
    expect(openExercise(t), id, reason: 'the pick has its row open (D460)');
    await _swipe(t);
    expect(dayTitle(t), 'NEW WORKOUT');
    await _swipe(t, back: true);
    expect(p.store.todayIds, [bench, id]);
    expect(section(id), findsOneWidget);
    expect(p.savedWorkoutOpen, isFalse);
  });

  testWidgets('CHALK closed with no pick on LAST TIME makes no plan', (t) async {
    final p = await phone(t);
    pastWorkout(p, {bench: 1});
    await p.open();
    await tapKey(t, 'today-open-chalk');
    await phoneBack(t);
    expect(p.store.plan, isNull);
    expect(dayTitle(t), 'LAST TIME');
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

  // D470: every change of the LAST TIME cards makes DAY 1, not only a pick.
  Future<void> openEdit(WidgetTester t) => tapOn(t, inOpen('today-edit'));
  Future<void> remove(WidgetTester t) async {
    await openEdit(t);
    await tapKey(t, 'edit-remove');
    await tapKey(t, 'today-remove-confirm');
  }

  Future<String> swap(WidgetTester t) async {
    await openEdit(t);
    await tapKey(t, 'edit-swap');
    final add = kPrefix('chalk-result-add-').first;
    final id = (t.widget(add).key! as ValueKey<String>).value.substring('chalk-result-add-'.length);
    await tapOn(t, add);
    await phoneBack(t);
    return id;
  }

  final edits = <String, Future<List<String>> Function(WidgetTester)>{
    'MOVE LATER': (t) async {
      await openEdit(t);
      await tapKey(t, 'edit-later');
      await phoneBack(t);
      return [curl, squat];
    },
    'REMOVE': (t) async {
      await remove(t);
      return [curl];
    },
    'SWAP': (t) async => [await swap(t), curl],
    'REMOVE of every exercise': (t) async {
      await remove(t);
      await remove(t);
      return [];
    },
  };
  for (final e in edits.entries) {
    testWidgets('with no plan, ${e.key} on LAST TIME makes DAY 1 and stays after a swipe', (t) async {
      final p = await phone(t);
      pastWorkout(p, {squat: 1, curl: 1});
      await p.open();
      final after = await e.value(t);
      expect(p.store.plan!.days.single.exercises, after);
      expect(dayTitle(t), dayName(p, p.store.plan!.days.single.id));
      await _swipe(t);
      expect(dayTitle(t), 'NEW WORKOUT');
      await _swipe(t, back: true);
      expect(p.store.todayIds, after);
      expect(p.savedWorkoutOpen, isFalse);
    });
  }

  testWidgets('the EDIT sheet closed with no change on LAST TIME makes no plan', (t) async {
    final p = await phone(t);
    pastWorkout(p, {squat: 1, curl: 1});
    await p.open();
    await openEdit(t);
    await phoneBack(t);
    expect(p.store.plan, isNull);
    expect(dayTitle(t), 'LAST TIME');
  });
}
