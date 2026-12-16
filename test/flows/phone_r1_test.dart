// The bugs of the first phone check of the Home list
// (docs/tickets/home-list/BUGS-phone.md): HISTORY lines keep the normal text
// size and do not wrap (D452), the Buddy line follows a language change, and
// FINISH keeps its shadow. Real fonts: the test font is much wider.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/model.dart';
import 'package:gym_app/views/sprite.dart';
import 'package:gym_app/i18n.dart' as i18n show t;
import 'package:gym_app/i18n.dart' show switchLanguage;

import 'support.dart';

Future<void> _loadFonts() async {
  Future<ByteData> font(String file) async => ByteData.sublistView(File('assets/fonts/$file').readAsBytesSync());
  await (FontLoader('Anton')..addFont(font('Anton-Regular.ttf'))).load();
  await (FontLoader('Space Mono')
        ..addFont(font('SpaceMono-Regular.ttf'))
        ..addFont(font('SpaceMono-Bold.ttf')))
      .load();
}

/// A 360 x 791 dp phone with its insets, one finished squat workout for each
/// of [days] (the sets as kg and reps), then day 1 open with one set logged.
Future<Phone> squats(WidgetTester t, List<List<(double, int)>> days, {bool big = false}) async {
  const tall = Profile(character: Character(sex: 'male', height: 100, muscle: 100, fat: 0), classId: 'paladin', difficultyId: 'sweat', areaId: 'gainsgard');
  final p = await phone(t, plan: threeDays(), profile: tall);
  t.view.physicalSize = const Size(1080, 2373);
  t.view.padding = const FakeViewPadding(top: 108, bottom: 144);
  if (big) bigRomanian(t);
  for (var i = 0; i < days.length; i++) {
    p.now = DateTime(2026, 12, 10 + i, 10);
    p.store.openCard('d1');
    for (final (kg, reps) in days[i]) {
      p.store.setNextSetLog(squat, kg: kg, reps: reps);
      p.store.addSet(squat);
    }
    p.store.finishWorkout();
  }
  p.now = DateTime(2026, 12, 20, 10);
  await p.open();
  await tapKey(t, 'day-sq-d1');
  // Another day opens no row until a tap (D501); a swipe needs the open row.
  await tapOn(t, inSection(squat, 'set-row-0'));
  await logSet(t);
  await frames(t, 40);
  return p;
}

/// Taps the Buddy until the bubble holds HISTORY (its lines have dates).
Future<void> toHistory(WidgetTester t) async {
  final date = RegExp(r'^\d+ \S+: ');
  for (var i = 0; i < 12; i++) {
    await tapKey(t, 'workout-character');
    if (date.hasMatch(bubble(t))) return;
  }
  fail('no HISTORY: ${bubble(t)}');
}

/// Checks that each HISTORY line is shown at the full size (D495): nothing
/// scales it, the text height follows the font scale, a wide line wraps onto
/// more lines inside the bubble. Returns the line count of each entry.
List<int> wrapLines(WidgetTester t, {required double fontScale}) {
  final lines = find.descendant(of: k('coach-line'), matching: find.byType(Text));
  final count = bubble(t).split('\n').length;
  expect(lines, findsNWidgets(count));
  expect(find.descendant(of: k('coach-bubble'), matching: find.byType(FittedBox)), findsNothing);
  final room = t.getRect(k('coach-bubble')).width - 26; // border and padding
  // One line of Space Mono 12.5 with height 1.25 is 15.6 dp at 1.0.
  final one = 12.5 * 1.25 * fontScale;
  return [
    for (var i = 0; i < count; i++)
      () {
        final box = t.renderObject<RenderBox>(lines.at(i));
        final shown = t.getRect(lines.at(i));
        expect(shown.width, closeTo(box.size.width, 0.1), reason: 'line $i is scaled down: "${bubble(t)}"');
        expect(shown.width, lessThanOrEqualTo(room + 0.5), reason: 'line $i is wider than the bubble');
        final rows = (box.size.height / one).round();
        expect(box.size.height, closeTo(rows * one, rows * 0.5 + 1), reason: 'line $i: text is not at full size');
        return rows;
      }(),
  ];
}

/// The bubble is on the screen, over the list, and its words are not behind
/// the Buddy's head, also with the tallest character.
void expectBubbleClear(WidgetTester t) {
  final box = t.getRect(k('coach-bubble')), words = t.getRect(k('coach-line')), stage = t.getRect(find.byType(CharacterSprite));
  final height = t.widget<CharacterSprite>(find.byType(CharacterSprite)).character.height;
  final head = headRect(spriteGeometry(stage.size, height, pedestal: false).sprite).shift(stage.topLeft);
  expect(box.left, greaterThanOrEqualTo(0));
  expect(box.right, lessThanOrEqualTo(360));
  expect(box.top, greaterThanOrEqualTo(36));
  expect(box.bottom, lessThanOrEqualTo(t.getRect(k('exercise-list')).top));
  expect(words.bottom <= head.top + 0.5 || words.left >= head.right, isTrue, reason: 'words $words, head $head');
  expect(box.left, greaterThanOrEqualTo(stage.right - 14.5), reason: 'beside the buddy: $box, $stage');
}

void main() {
  flowSetUp();
  setUpAll(_loadFonts);

  for (final big in [false, true]) {
    final name = big ? 'ro 1.6' : 'en 1.0';
    final scale = big ? 1.6 : 1.0;
    testWidgets('HISTORY with one past workout wraps at full size (D452, D495), $name', (t) async {
      await squats(t, [
        [(60, 8), (70, 6), (80, 4)],
      ], big: big);
      await toHistory(t);
      expect(bubble(t).split('\n'), hasLength(1));
      // This line is wider than the room beside the buddy: it wraps.
      expect(wrapLines(t, fontScale: scale).single, greaterThan(1));
      expectBubbleClear(t);
      expect(t.takeException(), isNull);
    });

    testWidgets('HISTORY lines wrap at full size, a line of 9 sets too (D495), $name', (t) async {
      await squats(t, [
        [(60, 8), (70, 6), (80, 4), (90, 3), (100, 2), (100, 2), (90, 3), (80, 4), (70, 6)],
        [(60, 8), (60, 8)], // two sets: the squat stays open after one
      ], big: big);
      await toHistory(t);
      final rows = wrapLines(t, fontScale: scale);
      expect(rows.first, lessThan(rows.last), reason: 'the 9 sets need more lines than the 2 sets');
      expect(rows.last, greaterThan(2), reason: 'the 9 sets wrap onto 3 lines or more');
      // At 1.6 the whole list is taller than the scene: the longest entry is
      // cut to fewer lines, ending in an ellipsis; at 1.0 nothing is cut (D495).
      final cut = find.descendant(of: k('coach-line'), matching: find.byType(Text)).evaluate().where((e) => (e.renderObject as RenderParagraph).didExceedMaxLines);
      expect(cut.isNotEmpty, big, reason: 'cut lines: ${cut.length}');
      expectBubbleClear(t);
      expect(t.takeException(), isNull);
    });

    testWidgets('the tail of a tall HISTORY bubble points at the Buddy head (D495), $name', (t) async {
      await squats(t, [
        [(60, 8), (70, 6), (80, 4), (90, 3), (100, 2), (100, 2), (90, 3), (80, 4), (70, 6)],
        [(60, 8), (60, 8)],
      ], big: big);
      await toHistory(t);
      final box = t.getRect(k('coach-bubble'));
      final stage = t.getRect(find.byType(CharacterSprite));
      final height = t.widget<CharacterSprite>(find.byType(CharacterSprite)).character.height;
      final head = headRect(spriteGeometry(stage.size, height, pedestal: false).sprite).shift(stage.topLeft);
      // The tail points at the head: its tip is level with the head. A tail
      // under the bubble has its tip at its bottom; a tall bubble has it on
      // the left edge, its tip at its middle.
      final under = find.byKey(const ValueKey('coach-tail'));
      final side = find.byKey(const ValueKey('coach-tail-side'));
      final tipY = under.evaluate().isNotEmpty ? t.getRect(under).bottom : t.getRect(side).center.dy;
      expect(tipY, allOf(greaterThanOrEqualTo(head.top - 4), lessThanOrEqualTo(head.bottom + 4)), reason: 'tip $tipY, head $head');
  expect(box.bottom, lessThanOrEqualTo(t.getRect(k('exercise-list')).top));
    });
  }

  testWidgets('the Buddy line follows a language change', (t) async {
    final p = await phone(t, plan: threeDays());
    await p.open();
    await logSet(t);
    await logSet(t);
    await tapOn(t, inSection(squat, 'set-more'));
    final english = bubble(t);
    switchLanguage('ro');
    addTearDown(() => switchLanguage('en'));
    await frames(t);
    expect(bubble(t), isNot(english));
    expect(bubble(t), i18n.t('buddy.oneMore'));
  });

  testWidgets('a deleted set line follows a language change too', (t) async {
    final p = await phone(t, plan: threeDays());
    await p.open();
    await logSet(t); // squat's one planned set
    await logSet(t); // then the open row is bench's (D505)
    await deleteSet(t, 0, id: squat);
    expect(bubble(t), 'Set 1 taken back.');
    switchLanguage('ro');
    addTearDown(() => switchLanguage('en'));
    await frames(t);
    expect(bubble(t), contains('1'));
    expect(bubble(t), isNot('Set 1 taken back.'));
    expect(p.store.setsToday(squat), 0);
    expect(p.store.setsToday(bench), 1);
  });

  testWidgets('with every set logged FINISH shows whole, with its shadow', (t) async {
    final p = await phone(t, plan: threeDays());
    t.view.padding = const FakeViewPadding(top: 108, bottom: 144);
    await p.open();
    expect(await logEveryOpenSet(t), 2, reason: 'squat and bench: one planned set each');
    expect(p.store.openSession!.totalSets, 2);
    await frames(t, 40);
    final view = t.getRect(k('exercise-list')), finish = t.getRect(k('complete-quest'));
    expect(finish.bottom, lessThanOrEqualTo(view.bottom - 4), reason: 'the 4 dp shadow');
  });
}
