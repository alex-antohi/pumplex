// Round 4 of the OPPO test (BUGS-phone.md) and the owner's calls after it:
// portrait only (D438, R4-1), NEXT past the NOT IN THE PLAN cards (D439),
// and the words of R4-2 to R4-6 in Romanian at text size 1.6.

import 'dart:io';
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/plan.dart';
import 'package:gym_app/i18n.dart' show t;
import 'package:gym_app/main.dart' show lockPortrait;

import 'flows/support.dart';

/// Removes the card in front, a plan day's card with a set.
Future<void> removeCard(WidgetTester t) async {
  await tapKey(t, 'today-edit');
  await tapKey(t, 'edit-remove');
  await tapKey(t, 'today-remove-confirm');
}

/// The real fonts: the test font is much wider than Space Mono.
Future<void> loadFonts() async {
  Future<ByteData> font(String file) async => ByteData.sublistView(File('assets/fonts/$file').readAsBytesSync());
  await (FontLoader('Anton')..addFont(font('Anton-Regular.ttf'))).load();
  await (FontLoader('Space Mono')
        ..addFont(font('SpaceMono-Regular.ttf'))
        ..addFont(font('SpaceMono-Bold.ttf')))
      .load();
}

/// Every text under [of]: all of it shows, and no word is broken.
void expectWholeWords(WidgetTester tester, Finder of) {
  final texts = tester.renderObjectList<RenderParagraph>(find.descendant(of: of, matching: find.byType(RichText), matchRoot: true)).toList();
  expect(texts, isNotEmpty);
  for (final p in texts) {
    final s = p.text.toPlainText();
    expect(p.didExceedMaxLines, isFalse, reason: '"$s" is cut');
    for (final word in RegExp(r'\S+').allMatches(s)) {
      final lines = {for (final b in p.getBoxesForSelection(TextSelection(baseOffset: word.start, extentOffset: word.end))) b.top.round()};
      expect(lines.length, lessThanOrEqualTo(1), reason: '"${word[0]}" of "$s" is broken');
    }
  }
}

void main() {
  flowSetUp();
  setUpAll(loadFonts);

  group('RO at text size 1.6, 360 x 780', () {
    testWidgets('R4-2: the gear tile and the rack hint keep their words', (tester) async {
      bigRomanian(tester);
      final p = await phone(tester, plan: Plan(const [PlanDay(id: 'd1', kind: 'full', exercises: [squat])]));
      await p.open();
      await tapKey(tester, 'dialogue-next');
      await tapKey(tester, 'today-open-chalk');
      expectWholeWords(tester, k('chalk-gear-card'));
      await tapKey(tester, 'chalk-gear-card');
      expectWholeWords(tester, find.text(t('chalk.tapTool')));
      expect(tester.takeException(), isNull);
    });

    testWidgets('R4-3: the area line says the next level', (tester) async {
      bigRomanian(tester);
      final p = await phone(tester);
      await p.open();
      await tapKey(tester, 'top-level');
      await tapKey(tester, 'editor-tab-2');
      final line = find.textContaining('URM\u0102TOAREA');
      expect(line, findsOneWidget);
      expectWholeWords(tester, line);
      // It shrinks a little, and stays larger than at text size 1.0.
      expect(tester.getRect(line).height, greaterThanOrEqualTo(18));
      expect(tester.takeException(), isNull);
    });

    testWidgets('R4-5: SALVEAZĂ is as easy to read as BACK', (tester) async {
      bigRomanian(tester);
      final p = await phone(tester, plan: Plan(const [PlanDay(id: 'd1', kind: 'full', exercises: [])]));
      final move = p.store.forge({'move.curl', 'tool.dumbbell'}, 'biceps', null, toToday: false);
      p.store.setPlan(Plan([PlanDay(id: 'd1', kind: 'full', exercises: [move.id])]));
      await p.open();
      await tapKey(tester, 'today-edit');
      await tapKey(tester, 'edit-name-forge');
      final save = tester.getRect(find.text(t('forge.save'))), back = tester.getRect(find.text(t('nav.back')));
      expect(save.height, greaterThanOrEqualTo(back.height * 0.85), reason: 'SAVE $save, BACK $back');
      expectWholeWords(tester, k('forge-melt'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('R4-4: the 3 sets of last time show before the first set (D437)', (tester) async {
      bigRomanian(tester);
      final p = await phone(tester, plan: Plan(const [
        PlanDay(id: 'd1', kind: 'full', exercises: [squat]),
        PlanDay(id: 'd2', kind: 'full', exercises: [bench]),
      ]));
      pastWorkout(p, {squat: 3}, day: 'd1');
      await p.open();
      await tapKey(tester, 'day-row-d1');
      final view = tester.getRect(find.descendant(of: k('set-rows'), matching: find.byType(SingleChildScrollView)).first);
      for (final key in ['set-row-1', 'set-row-2', 'set-more']) {
        expect(tester.getRect(k(key)).bottom, lessThanOrEqualTo(view.bottom + 0.5), reason: key);
      }
    });
  });

  testWidgets('R4-6: STEP 1 OF 2 keeps a margin at the right, beside a camera hole', (tester) async {
    final p = await phone(tester, profile: null);
    // The OPPO: 360 x 791 dp, a centre hole in a 40 dp top inset.
    tester.view.physicalSize = const Size(1080, 2372);
    tester.view.padding = const FakeViewPadding(top: 120);
    tester.view.displayFeatures = [
      const DisplayFeature(bounds: Rect.fromLTRB(504, 0, 576, 120), type: DisplayFeatureType.cutout, state: DisplayFeatureState.unknown),
    ];
    await p.show();
    expect(tester.getRect(find.text(t('bar.create'))).right, lessThanOrEqualTo(360 - 10));
  });

  group('D438: the app is portrait only', () {
    testWidgets('the app asks for portrait at start', (t) async {
      final calls = <MethodCall>[];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
        calls.add(c);
        return null;
      });
      addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await lockPortrait();
      final call = calls.singleWhere((c) => c.method == 'SystemChrome.setPreferredOrientations');
      expect(call.arguments, ['DeviceOrientation.portraitUp']);
    });

    test('main() calls it, and the Android activity is portrait', () {
      expect(File('lib/main.dart').readAsStringSync(), contains('await lockPortrait();'));
      expect(File('android/app/src/main/AndroidManifest.xml').readAsStringSync(), contains('android:screenOrientation="portrait"'));
    });
  });

  testWidgets('D439: NEXT on a NOT IN THE PLAN card skips the others and opens ADD EXERCISE', (t) async {
    final p = await phone(t, plan: Plan(const [PlanDay(id: 'd1', kind: 'full', exercises: [squat, bench, row])]));
    await p.open();
    await tapKey(t, 'dialogue-next');
    await logSet(t);
    await removeCard(t); // bench: at the end
    while (cardName(t) != nameOf(row)) {
      await tapKey(t, 'dialogue-next');
    }
    await logSet(t);
    await removeCard(t); // row: after bench
    p.store.setPickedCard(bench); // back to the first one out of the plan
    await p.open();
    expect(cardName(t), nameOf(bench));
    expect(k('card-off-plan'), findsOneWidget);
    await tapKey(t, 'dialogue-next');
    expect(k('today-open-chalk'), findsOneWidget);
  });
}
