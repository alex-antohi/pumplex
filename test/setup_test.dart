// Setup in 2 steps (D400-D405, D409): CHARACTER, then CLASS with the DIFFICULTY
// slider and LET'S GO!!!. LET'S GO!!! builds the first plan and the home
// opens on plan day 1, so a new lifter logs the first set with 3 taps (D405, D471).

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/plan.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/sound.dart';
import 'package:gym_app/store.dart';
import 'swipe_log.dart';

final _langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};

Future<void> _frames(WidgetTester t, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// A 360 x 780 dp phone at text scale [text].
void _phone(WidgetTester t, {double text = 1}) {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 3;
  t.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(() {
    t.view.reset();
    t.platformDispatcher.clearTextScaleFactorTestValue();
  });
}

/// A fresh install: nothing saved, the app opens on the setup.
Future<(LogStore, SharedPreferences)> _open(WidgetTester t, {String lang = 'en', double text = 1, Map<String, Object> data = const {}}) async {
  _phone(t, text: text);
  SharedPreferences.setMockInitialValues(data);
  final prefs = await SharedPreferences.getInstance();
  I18n.instance.useJson(_langFiles, lang: lang, prefs: prefs);
  final store = LogStore(prefs, clock: () => DateTime(2026, 12, 13, 10));
  await t.pumpWidget(GymApp(store: store));
  await _frames(t);
  return (store, prefs);
}

Finder _key(String k) => find.byKey(ValueKey(k));

Future<void> _tapText(WidgetTester t, String text) async {
  await t.tap(find.text(text));
  await _frames(t);
}

/// NEED A PLAN? answered YES: LET'S GO!!! is on.
Future<void> _answer(WidgetTester t) async {
  await t.tap(find.byKey(const ValueKey('need-plan-yes')));
  await _frames(t);
}

String t_(String key) => I18n.instance.t(key);

/// LET'S GO!!! and past the welcome burst.
Future<void> _go(WidgetTester t) async {
  await _tapText(t, t_('nav.go'));
  await t.pump(const Duration(milliseconds: 400));
  await _frames(t, 60);
}

/// Every text on screen lies inside the screen.
void _onScreen(WidgetTester t, String why) {
  final screen = Offset.zero & t.view.physicalSize / t.view.devicePixelRatio;
  for (final e in find.byType(RichText).evaluate()) {
    // The top bar's info line is empty in setup (one screen, no steps): nothing to place.
    if ((e.widget as RichText).text.toPlainText().isEmpty) continue;
    final box = e.renderObject! as RenderBox;
    // The rect as painted: a FittedBox may scale the text down (the top
    // bar's info line, right of the logo since D676).
    final r = MatrixUtils.transformRect(box.getTransformTo(null), Offset.zero & box.size);
    expect(r.left >= -0.5 && r.right <= screen.right + 0.5 && r.bottom <= screen.bottom + 0.5, isTrue,
        reason: '$why: "${(e.widget as RichText).text.toPlainText()}" at $r');
  }
}

void main() {
  setUpAll(() async {
    Future<ByteData> font(String f) async => ByteData.sublistView(File('assets/fonts/$f').readAsBytesSync());
    await (FontLoader('Anton')..addFont(font('Anton-Regular.ttf'))).load();
    await (FontLoader('Space Mono')
          ..addFont(font('SpaceMono-Regular.ttf'))
          ..addFont(font('SpaceMono-Bold.ttf')))
        .load();
    exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync());
  });
  tearDown(() => Sfx.on.value = true);

  testWidgets('a new lifter logs the first set after 3 taps: YES, LET\'S GO!!!, LOG SET (D400, D402, D405, D471)', (t) async {
    final (store, _) = await _open(t);
    await t.tap(find.byKey(const ValueKey('need-plan-yes'))); await t.pump(const Duration(milliseconds: 400));
    await _tapText(t, "LET'S GO!!!");
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text("LET'S\nGO!!!"), findsOneWidget); // the welcome burst stays (D403)
    await _frames(t, 60);
    expect(store.started, isFalse); // nothing is saved before the first set
    await swipeLog(t, settle: false);
    await _frames(t);
    expect(store.started, isTrue);
    expect(store.openSession!.totalSets, 1);
    expect(store.openSession!.from?.planDayId, store.plan!.days.first.id);
    expect(t.takeException(), isNull);
  });

  testWidgets('LET\'S GO!!! builds the plan of the class (at Sweat) and opens on plan day 1 (D402)', (t) async {
    final (store, _) = await _open(t);
    await _answer(t);
    await t.tap(_key('class-dot-paladin'));
    await _frames(t);
    expect(_key('slider-DIFFICULTY'), findsNothing);
    await _go(t);

    final days = store.plan!.days;
    expect([for (final d in days) d.kind], cycleKinds('paladin', 2));
    final want = buildPlan(classId: 'paladin', difficulty: 2, fits: store.fitsMyGear);
    expect([for (final d in days) d.exercises], [for (final d in want) d.exercises]);
    for (final id in days.first.exercises!) {
      expect(store.fitsMyGear(exerciseCatalog.byId[id]!), isTrue, reason: id);
    }
    expect(store.profile!.areaId, 'riptide'); // the class picks no area (D568)
    expect(store.cardKey, days.first.id);
    expect(store.todayIds, days.first.exercises);
    expect(t.takeException(), isNull);
  });

  testWidgets('Scrapper starts in Riptide Shore with full body A / B (D568)', (t) async {
    final (store, _) = await _open(t);
    await _answer(t);
    await t.tap(_key('class-dot-scrapper'));
    await _frames(t);
    await _go(t);
    expect(store.profile!.areaId, 'riptide');
    expect([for (final d in store.plan!.days) d.kind], ['fullA', 'fullB']);
  });

  testWidgets('the setup screen shows sex, head, class, HEIGHT, WEIGHT and MUSCLE; no language or sound', (t) async {
    await _open(t);
    expect(find.text('CHARACTER · STEP 1 OF 2'), findsNothing, reason: 'one screen, no steps');
    for (final k in ['sex-male', 'sex-female', 'creator-head', 'slider-HEIGHT', 'slider-WEIGHT', 'slider-MUSCLE']) {
      expect(_key(k), findsOneWidget, reason: k);
    }
    for (final k in ['lang-en', 'lang-ro', 'sound']) {
      expect(_key(k), findsNothing, reason: k);
    }
  });

  testWidgets('WEIGHT is on the profile BODY tab (D401); language and sound are in the Menu (D539)', (t) async {
    final (_, _) = await _open(t);
    await _answer(t);
    await _go(t);
    await t.tap(_key('top-level'));
    await _frames(t);
    await t.tap(_key('level-menu-profile'));
    await _frames(t);
    expect(_key('slider-WEIGHT'), findsOneWidget);
    for (final k in ['lang-en', 'lang-ro', 'sound']) {
      expect(_key(k), findsNothing, reason: k);
    }
  });

  testWidgets('the one screen has LET\'S GO!!! and no BACK, no difficulty, no area or READY? step', (t) async {
    final (store, _) = await _open(t);
    expect(_key('difficulty-card'), findsNothing);
    expect(find.text('DIFFICULTY'), findsNothing);
    expect(find.text("LET'S GO!!!"), findsOneWidget);
    expect(find.text('BACK'), findsNothing);
    expect(find.textContaining('STEP'), findsNothing);
    expect(store.profile, isNull);
  });

  testWidgets('sound starts on; a fresh install takes the phone\'s language', (t) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    Sfx.load(prefs);
    expect(Sfx.on.value, isTrue);
    await t.runAsync(() => I18n.instance.load(prefs)); // the asset bundle needs real time
    expect(I18n.instance.language, I18n.phoneLanguage());
    expect(prefs.getString(I18n.prefsKey), isNull);
  });

  testWidgets('an old save on the phone goes straight to the setup: no upgrade scene (D417)', (t) async {
    await _open(t, data: {
      'sessions_v2': jsonEncode([
        {'day': 1, 'date': '2026-11-02', 'rested': false, 'startMs': 0, 'endMs': 3000000},
      ]),
    });
    expect(find.text("LET'S GO!!!"), findsOneWidget);
    expect(find.text('CHARACTER · STEP 1 OF 2'), findsNothing);
  });

  for (final lang in ['en', 'ro']) {
    for (final text in [1.0, 1.6]) {
      testWidgets('$lang, text $text at 360 x 780: the setup screen fits, nothing overlaps', (t) async {
        await _open(t, lang: lang, text: text);
        _onScreen(t, 'setup');
        expect(t.takeException(), isNull);
        await _answer(t);
        final swipe = t.getRect(_key('class-swipe'));
        final go = t.getRect(find.ancestor(of: find.text(t_('nav.go')), matching: find.byType(FittedBox)).first);
        expect(_key('difficulty-card'), findsNothing);
        expect(swipe.top, lessThan(go.top));
        expect(swipe.bottom, lessThan(go.top));
        expect(_key('class-dot-paladin'), findsOneWidget);
        _onScreen(t, 'setup, answered');
        expect(t.takeException(), isNull);
      });
    }
  }

  testWidgets('a new character saves the weight picked on the WEIGHT slider', (t) async {
    final (store, _) = await _open(t);
    await t.drag(_key('slider-WEIGHT'), const Offset(400, 0));
    await _frames(t);
    await _answer(t);
    await _go(t);
    expect(store.profile!.character.bodyKg, 200);
    expect(store.profile!.character.weight, 200);
  });

  for (final (lang, text, label) in [('en', 1.0, 'EDIT FACE'), ('ro', 1.0, 'EDITEAZĂ FAȚA'), ('en', 1.6, 'EDIT FACE'), ('ro', 1.6, 'EDITEAZĂ FAȚA')]) {
    testWidgets('the face square has an EDIT FACE sign ($lang, text $text); the sign opens the head editor', (t) async {
      final handle = t.ensureSemantics();
      await _open(t, lang: lang, text: text);
      expect(t_('body.editFace'), label);
      expect(find.text(label), findsOneWidget);
      expect(find.byKey(const ValueKey('head-edit')), findsOneWidget);
      expect(find.bySemanticsLabel(t_('a11y.headOpen')), findsOneWidget); // "Edit face", button
      expect(_key('slider-WEIGHT'), findsOneWidget);
      expect(t.takeException(), isNull);
      _onScreen(t, '$lang $text');
      await t.tap(_key('head-edit'));
      await _frames(t, 30);
      expect(_key('head-back'), findsOneWidget);
      expect(_key('body-card'), findsNothing, reason: 'the head editor is full screen, no card');
      expect(t.takeException(), isNull);
      handle.dispose();
    });
  }
}
