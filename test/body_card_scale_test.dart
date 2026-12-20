// The first setup screen (one screen, no card; ticket 06) and the lifter
// editor's BODY card (D63): where the lifter stands, what is on screen, at the
// real phones' sizes with the status and navigation bars, in English at text
// 1.0 and in Romanian at 1.6. The BODY card is the same in the profile as
// before: the stage, scale, HEIGHT and sex buttons (owner, 5 Dec 2026).

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/content.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/pumplex.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/setup.dart';
import 'package:gym_app/views/sprite.dart';
import 'fixtures/started.dart';
import 'level_door.dart';

Profile _profile(Character c) => Profile(character: c, classId: 'paladin', difficultyId: 'sweat', areaId: 'gainsgard');

/// The real fonts: the test font is much wider than Space Mono.
Future<void> _loadFonts() async {
  Future<ByteData> font(String file) async => ByteData.sublistView(File('assets/fonts/$file').readAsBytesSync());
  await (FontLoader('Anton')..addFont(font('Anton-Regular.ttf'))).load();
  await (FontLoader('Space Mono')
        ..addFont(font('SpaceMono-Regular.ttf'))
        ..addFont(font('SpaceMono-Bold.ttf')))
      .load();
}

Future<void> _frames(WidgetTester t, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// A [w] x [h] dp phone (density 3) at text scale [text], with the status bar
/// (33 dp) and the navigation bar ([nav] dp).
void _phone(WidgetTester t, double w, double h, {double text = 1, double nav = 0}) {
  t.view.physicalSize = Size(w * 3, h * 3);
  t.view.devicePixelRatio = 3;
  t.view.padding = FakeViewPadding(top: 100, bottom: nav * 3);
  t.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(() {
    t.view.reset();
    t.platformDispatcher.clearTextScaleFactorTestValue();
  });
}

Future<LogStore> _store(Character? c) async {
  SharedPreferences.setMockInitialValues({if (c != null) 'profile_v1': jsonEncode(_profile(c).toJson())});
  final prefs = await SharedPreferences.getInstance();
  return LogStore(prefs, clock: () => DateTime(2026, 11, 21, 10));
}

/// The first setup: no profile yet, the default character.
Future<void> _openSetup(WidgetTester t) async {
  await t.pumpWidget(GymApp(store: await _store(null)));
  await _frames(t);
  expect(find.byType(SetupView), findsOneWidget);
  expect(find.byKey(const ValueKey('body-card')), findsNothing, reason: 'no card in the setup');
  expect(find.byKey(const ValueKey('delete-character')), findsNothing);
}

/// The lifter editor on its BODY tab (the level bar opens it).
Future<void> _openEdit(WidgetTester t, Character c) async {
  final store = await _store(c);
  startWorkout(store, [for (final g in store.chalkCards(const {}).take(3)) store.variantFor(g).id]);
  await t.pumpWidget(GymApp(store: store));
  await _frames(t);
  await openProfileDoor(t);
  await _frames(t);
  expect(find.byKey(const ValueKey('body-card')), findsOneWidget);
  expect(find.byKey(const ValueKey('delete-character')), findsNothing); // on WORKOUTS (D396)
}

Rect _r(WidgetTester t, String key) => t.getRect(find.byKey(ValueKey(key)));

void main() {
  setUpAll(_loadFonts);

  // The real phones: Samsung 360 x 780 and OPPO 360 x 791 dp, each with the
  // navigation bar (48 dp), at text 1.0 in English and 1.6 in Romanian.
  for (final h in const [780.0, 791.0]) {
    for (final ro in const [false, true]) {
      final text = ro ? 1.6 : 1.0;
      final name = '360 x $h dp, ${ro ? 'RO' : 'EN'} text $text, nav bar 48';

      testWidgets('$name: the setup screen fits, with LET\'S GO!!! fully on screen and no card', (t) async {
        _phone(t, 360, h, text: text, nav: 48);
        if (ro) {
          final files = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
          I18n.instance.useJson(files, lang: 'ro');
          addTearDown(() => I18n.instance.useJson(files, lang: 'en'));
        }
        await _openSetup(t);
        expect(t.takeException(), isNull);
        final view = Rect.fromLTWH(0, 0, 360, h - 48);
        final go = t.getRect(find.byType(BrutalButton).last);
        expect(view.contains(go.topLeft) && view.contains(go.bottomRight), isTrue, reason: 'LET\'S GO!!! $go in $view');
        // The lifter stands in the stage, and the stage is above the class name.
        final setup = t.widget<SetupView>(find.byType(SetupView));
        final area = t.getRect(find.byType(SetupView));
        final dots = _r(t, 'class-dot-${gameClasses.first.id}');
        expect(dots.top, greaterThanOrEqualTo(area.top + setup.stage.bottom), reason: 'dots under the lifter');
        expect(dots.bottom, lessThanOrEqualTo(go.top), reason: 'dots above LET\'S GO!!!');
        for (final k in ['creator-head', 'head-edit', 'sex-male', 'sex-female']) {
          final r = _r(t, k);
          expect(view.contains(r.topLeft) && view.contains(r.bottomRight), isTrue, reason: '$k $r in $view');
        }
        // The sliders and NEED A PLAN? are on screen without a scroll at text 1.0.
        if (!ro) {
          for (final k in ['slider-HEIGHT', 'slider-WEIGHT', 'slider-MUSCLE', 'need-plan-yes', 'need-plan-no']) {
            final r = _r(t, k);
            expect(r.bottom, lessThanOrEqualTo(go.top), reason: '$k $r above $go');
            expect(r.top, greaterThanOrEqualTo(dots.bottom), reason: k);
          }
        } else {
          // Scrolled or not, a slider is in reach.
          await t.ensureVisible(find.byKey(const ValueKey('need-plan-no')));
          await _frames(t, 4);
          expect(_r(t, 'need-plan-no').bottom, lessThanOrEqualTo(go.top + 0.5));
        }
        // ignore: avoid_print
        print('$name: stage ${setup.stage}, scale ${spriteGeometry(setup.stage.size, setup.character.height).scale}, LET\'S GO!!! $go');
        expect(t.takeException(), isNull);
      });
    }
  }

  test('setupStage: the phone\'s real sizes', () {
    double scale(Rect r) => spriteGeometry(r.size, 0).scale;
    expect(setupStage(const Size(360, 679), bottomInset: 48).top, 2);
    expect(scale(setupStage(const Size(360, 679.33), bottomInset: 48)), 3, reason: 'the 780 dp phone');
    expect(scale(setupStage(const Size(360, 690.33), bottomInset: 48)), 3, reason: 'the 791 dp phone');
    // A roomy phone keeps the 3x lifter; a small one or a big text takes the room back, never below 2x.
    expect(scale(setupStage(const Size(360, 700))), 3);
    expect(scale(setupStage(const Size(360, 560), bottomInset: 48, textScale: 1.6)), 2);
    expect(scale(setupStage(const Size(360, 300), bottomInset: 48, textScale: 1.6)), 2);
    expect(scale(setupStage(const Size(411, 900))), 4);
  });

  testWidgets('the tallest hair stays inside the stage in the setup and in the edit', (t) async {
    _phone(t, 360, 900);
    for (final edit in [false, true]) {
      await t.pumpWidget(const SizedBox());
      if (edit) {
        await _openEdit(t, const Character(hairStyle: 'mohawk', height: 100));
      } else {
        await _openSetup(t);
        await t.drag(find.byKey(const ValueKey('slider-HEIGHT')), const Offset(600, 0));
        await _frames(t, 8);
      }
      final stage = edit ? t.widget<CreateView>(find.byType(CreateView)).stage : t.widget<SetupView>(find.byType(SetupView)).stage;
      final character = edit ? t.widget<CreateView>(find.byType(CreateView)).character : t.widget<SetupView>(find.byType(SetupView)).character;
      final why = edit ? 'edit' : 'setup';
      expect(character.height, 100, reason: why);
      final geo = spriteGeometry(stage.size, 100);
      expect(geo.sprite.top - 4 * geo.scale, greaterThanOrEqualTo(0), reason: '$why: mohawk');
      expect(geo.sprite.top - bodyHairRows * geo.scale, greaterThanOrEqualTo(0), reason: '$why: hair rows');
      final outline = t.getRect(find.byKey(const ValueKey('head-outline')));
      final box = t.getRect(find.byType(edit ? CreateView : SetupView));
      expect(box.contains(outline.topLeft) && box.contains(outline.bottomRight), isTrue, reason: '$why: outline $outline in $box');
      expect(t.takeException(), isNull, reason: why);
    }
  });

  test('bodyStage (the lifter editor): the phone\'s real sizes', () {
    double scale(Rect r) => spriteGeometry(r.size, 0).scale;
    final edit = bodyStage(const Size(360, 522.67));
    expect(edit.height, 233);
    expect(scale(edit), 3);
    expect(edit.top, 4);
    expect(scale(bodyStage(const Size(411, 616))), 4);
    // The phone's navigation bar takes the room of one scale step.
    expect(scale(bodyStage(const Size(360, 522.67), bottomInset: 48)), 3);
    final low = bodyStage(const Size(360, 490), bottomInset: 48);
    expect(scale(low), 2);
    expect(low.height + 214 + 12 + 48, lessThanOrEqualTo(490));
    // Text 1.3 (the card grows by 48 dp per text step).
    final big = bodyStage(const Size(360, 522.67), textScale: 1.3);
    expect(scale(big), 3);
    expect(big.height + 214 + 48 * 0.3 + 12, lessThanOrEqualTo(522.67));
  });

  // The panel constants of [setupStage]: the sliders and NEED A PLAN?, from the dots to LET'S GO!!!.
  for (final text in [1.0, 1.15, 1.3, 1.6]) {
    testWidgets('the setup panel at text $text is what setupStage counts', (t) async {
      _phone(t, 360, 1600, text: text);
      await _openSetup(t);
      final dots = _r(t, 'class-dot-${gameClasses.first.id}');
      // From the dots to the bottom of the NEED A PLAN? buttons and their 4 dp of padding.
      final panel = _r(t, 'need-plan-yes').bottom + 4 - dots.bottom;
      final counted = setupPanelHeight(text);
      // ignore: avoid_print
      print('text $text: panel $panel, counted $counted');
      expect(counted, greaterThanOrEqualTo(panel - 1e-9));
      expect(counted, lessThanOrEqualTo(panel + 6), reason: 'no more than a little spare');
      expect(t.takeException(), isNull);
    });
  }

  // The panel constants of [bodyStage]: the card minus the stage.
  for (final text in [1.0, 1.15, 1.3]) {
    testWidgets('the body card panel at text $text is what bodyStage counts', (t) async {
      final k = text - 1;
      _phone(t, 360, 1400, text: text);
      await _openEdit(t, const Character());
      final create = t.widget<CreateView>(find.byType(CreateView));
      final panel = t.getRect(find.byKey(const ValueKey('body-card'))).height - create.stage.height;
      final counted = 214 + 48 * k;
      // ignore: avoid_print
      print('text $text edit: panel $panel, counted $counted');
      expect(counted, greaterThanOrEqualTo(panel - 1e-9));
      expect(t.takeException(), isNull);
    });
  }
}
