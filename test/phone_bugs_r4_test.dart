// Round 4 of the OPPO test (BUGS-phone.md) and the owner's calls after it:
// portrait only (D438, R4-1), and the words of R4-2 to R4-6 in Romanian at text size 1.6.

import 'dart:io';
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/material.dart' show Text, ValueKey;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/plan.dart';
import 'package:gym_app/i18n.dart' show t;
import 'package:gym_app/main.dart' show lockPortrait;
import 'package:gym_app/views/forge.dart' show forgeShown;

import 'fixtures/fonts.dart';
import 'flows/support.dart';
import 'open_chalk_helper.dart';

void main() {
  // FORGE is hidden in the app (launch cut); these tests bring its entries back.
  setUp(() => forgeShown = true);
  tearDown(() => forgeShown = false);
  flowSetUp();
  setUpAll(loadFonts);

  group('RO at text size 1.6, 360 x 780', () {
    testWidgets('R4-2: the rack hint keeps its words', (tester) async {
      bigRomanian(tester);
      final p = await phone(tester, plan: Plan(const [PlanDay(id: 'd1', kind: 'full', exercises: [squat])]));
      await p.open();
      await pumpGearRack(tester, p.store);
      expectWholeWords(tester, find.text(t('chalk.tapTool')));
      expect(tester.takeException(), isNull);
    });

    testWidgets('R4-3: the area line says the next level', (tester) async {
      bigRomanian(tester);
      final p = await phone(tester);
      await p.open();
      await tapKey(tester, 'top-level');
      await tapKey(tester, 'level-menu-profile');
      await tapKey(tester, 'editor-tab-1');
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
      await tapKey(tester, 'today-open-chalk');
      await tapKey(tester, 'chalk-forge-edit-${move.id}');
      final save = tester.getRect(find.text(t('forge.save'))), back = tester.getRect(find.descendant(of: k('forge-back'), matching: find.text(t('nav.back'))));
      expect(save.height, greaterThanOrEqualTo(back.height * 0.85), reason: 'SAVE $save, BACK $back');
      expectWholeWords(tester, k('forge-melt'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('R4-4: the 3 sets of last time each show whole before the first set', (tester) async {
      bigRomanian(tester);
      final p = await phone(tester, plan: Plan(const [
        PlanDay(id: 'd1', kind: 'full', exercises: [squat]),
        PlanDay(id: 'd2', kind: 'full', exercises: [bench]),
      ]));
      pastWorkout(p, {squat: 3}, day: 'd1');
      await p.open();
      await tapKey(tester, 'day-sq-d1');
      expect(inSection(squat, 'set-row-3'), findsNothing);
      Future<void> whole(String key) async {
        await tester.ensureVisible(inSection(squat, key));
        await frames(tester, 2);
        final view = tester.getRect(k('exercise-list')), r = tester.getRect(inSection(squat, key));
        expect(r.top, greaterThanOrEqualTo(view.top - 0.5), reason: key);
        expect(r.bottom, lessThanOrEqualTo(view.bottom + 0.5), reason: key);
      }

      for (final key in ['set-row-0', 'set-row-1', 'set-row-2']) {
        await whole(key);
      }
      await tapOn(tester, inSection(squat, 'set-row-0')); // not today: a tap opens the row (D501)
      // ONE MORE SET comes with the logged sets (D447).
      for (var i = 0; i < 3; i++) {
        await logSet(tester);
      }
      await whole('set-more');
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('R4-6: setup has no info line (no steps), so nothing sits beside a camera hole', (tester) async {
    final p = await phone(tester, profile: null);
    // The OPPO: 360 x 791 dp, a centre hole in a 40 dp top inset.
    tester.view.physicalSize = const Size(1080, 2372);
    tester.view.padding = const FakeViewPadding(top: 120);
    tester.view.displayFeatures = [
      const DisplayFeature(bounds: Rect.fromLTRB(504, 0, 576, 120), type: DisplayFeatureType.cutout, state: DisplayFeatureState.unknown),
    ];
    await p.show();
    expect(find.byKey(const ValueKey('top-info')), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const ValueKey('top-info'))).data, isEmpty);
    expect(find.textContaining('STEP'), findsNothing);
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
}
