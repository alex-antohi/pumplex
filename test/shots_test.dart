// Screenshots for a UI/UX review (not a check): the real app on the owner's
// phone (360 x 790 dp) in screens the phone cannot show at once: the first
// setup, the light theme, Romanian and large system fonts.
//
// Run:  SHOTS_DIR=<dir> flutter test test/shots_test.dart
// With no SHOTS_DIR every test is skipped. Each config writes
// <config>__<nn>_<screen>.png; errors.txt lists the Flutter errors
// (overflows etc.) per config and screen. Errors do not fail the test.

import 'open_chalk_helper.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/content.dart';
import 'fixtures/started.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/plan.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/store.dart';

final _dir = Platform.environment['SHOTS_DIR'];

const _squat = 'Barbell_Squat';
const _bench = 'Barbell_Bench_Press_-_Medium_Grip';
const _pastDay = '2026-11-18';

const _profile = Profile(
  character: Character(sex: 'female', height: 80, muscle: 100, fat: 0),
  classId: 'paladin',
  difficultyId: 'sweat',
  areaId: 'gainsgard',
);

typedef _Config = ({String name, String lang, Brightness theme, double scale});

_Config _cfg(String name) {
  final p = name.split('-');
  final x = p.where((s) => s.startsWith('x'));
  return (
    name: name,
    lang: p.contains('ro') ? 'ro' : 'en',
    theme: p.contains('light') ? Brightness.light : Brightness.dark,
    scale: x.isEmpty ? 1.0 : double.parse(x.first.substring(1)),
  );
}

const _setupConfigs = ['setup-en-dark', 'setup-ro-dark', 'setup-en-light', 'setup-en-dark-x1.3'];
const _appConfigs = ['dark-en', 'light-en', 'dark-ro', 'light-ro', 'dark-en-x1.3', 'dark-en-x1.6'];

final _key = GlobalKey();
final _errorLog = <String>[];

/// One config's run: the shot counter and the errors since the last shot.
class _Run {
  _Run(this.config);
  final String config;
  int n = 0;
  final pending = <String>[]; // summed up when thrown, while the widgets are alive
}

late _Run _run;

Future<void> _loadFonts() async {
  Future<ByteData> font(String file) async => ByteData.sublistView(File('assets/fonts/$file').readAsBytesSync());
  await (FontLoader('Anton')..addFont(font('Anton-Regular.ttf'))).load();
  await (FontLoader('Space Mono')
        ..addFont(font('SpaceMono-Regular.ttf'))
        ..addFont(font('SpaceMono-Bold.ttf')))
      .load();
  // The test engine has no system font fallback: a glyph the design fonts
  // lack (for example ▾ on the FORGE body chip) draws as a box here, while a
  // phone draws it from a system font.
}

Future<void> _frames(WidgetTester t, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// Decodes every image on screen for real (fake time never ends a decode).
Future<void> _decodeImages(WidgetTester t) async {
  for (var round = 0; round < 3; round++) {
    final images = <ImageProvider, Element>{};
    for (final e in find.byType(Image, skipOffstage: false).evaluate().where((e) => e.debugIsActive)) {
      images[(e.widget as Image).image] = e;
    }
    // All loads start at once (each element is still active), then wait.
    await t.runAsync(() => Future.wait([for (final MapEntry(key: img, value: e) in images.entries) precacheImage(img, e)])
        .timeout(const Duration(seconds: 10), onTimeout: () => []));
    await t.pump();
  }
}

/// The error's first line and, when known, the lib/ line of the widget.
String _firstLine(FlutterErrorDetails d) {
  final first = d.exceptionAsString().split('\n').firstWhere((l) => l.trim().isNotEmpty, orElse: () => '?');
  final at = RegExp(r'lib/[\w/]+\.dart:\d+').firstMatch(d.toString())?.group(0);
  return at == null ? first : '$first ($at)';
}

/// Writes the screen as `<config>__<nn>_<name>.png`.
Future<void> shot(WidgetTester t, String name) async {
  await _decodeImages(t);
  final n = (++_run.n).toString().padLeft(2, '0');
  final file = '${_run.config}__${n}_$name';
  final boundary = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2.0);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    File('$_dir/$file.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
  for (final d in _run.pending) {
    _errorLog.add('${_run.config}\t${n}_$name\t$d');
  }
  _run.pending.clear();
}

/// Taps [f] if it is there; false if not.
Future<bool> _tap(WidgetTester t, Finder f, [int frames = 20]) async {
  if (f.evaluate().isEmpty) {
    _errorLog.add('${_run.config}\t(nav)\tnot found: $f');
    return false;
  }
  await t.ensureVisible(f.first);
  await t.pump();
  await t.tap(f.first, warnIfMissed: false);
  await _frames(t, frames);
  return true;
}

Finder _k(String key) => find.byKey(ValueKey(key));
Finder _text(String key) => find.text(I18n.instance.t(key));

Future<LogStore> _store(Map<String, Object> prefs) async {
  SharedPreferences.setMockInitialValues(prefs);
  return LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
}

Future<void> _pumpApp(WidgetTester t, LogStore store) async {
  await t.pumpWidget(const SizedBox());
  await t.pumpWidget(RepaintBoundary(key: _key, child: GymApp(store: store)));
  await _frames(t);
}

/// Sets up the phone, the theme, the font scale, the language and the error
/// catcher; runs [body]; then writes errors.txt.
Future<void> _withConfig(WidgetTester t, String name, Map<String, String> langFiles, Future<void> Function() body) async {
  final c = _cfg(name);
  _run = _Run(name);
  I18n.instance.useJson(langFiles, lang: c.lang);
  t.view.physicalSize = const Size(1080, 2372); // the owner's phone
  t.view.devicePixelRatio = 3;
  t.view.padding = const FakeViewPadding(top: 100); // the phone bars are hidden (D81)
  t.platformDispatcher.platformBrightnessTestValue = c.theme;
  t.platformDispatcher.textScaleFactorTestValue = c.scale;
  addTearDown(() {
    t.view.reset();
    t.platformDispatcher.clearPlatformBrightnessTestValue();
    t.platformDispatcher.clearTextScaleFactorTestValue();
  });
  final old = FlutterError.onError;
  FlutterError.onError = (d) {
    _run.pending.add(_firstLine(d));
    File('$_dir/errors_full.txt').writeAsStringSync('==== $name\n$d\n${d.stack}\n', mode: FileMode.append);
  };
  try {
    await body();
  } catch (e, s) {
    _errorLog.add('$name\t(test)\tSTOPPED: ${e.toString().split('\n').first}');
    debugPrint('$name stopped: $e\n$s');
  } finally {
    for (final d in _run.pending) {
      _errorLog.add('$name\t(after last shot)\t$d');
    }
    FlutterError.onError = old;
    await t.pumpWidget(const SizedBox());
    File('$_dir/errors.txt').writeAsStringSync(_errorLog.isEmpty ? 'no errors\n' : '${_errorLog.join('\n')}\n');
  }
}

/// Group 1: the first setup, from the old-save screen to the first workout.
Future<void> _setup(WidgetTester t) async {
  // Old data on the phone: the upgrade screen comes first; NOT NOW goes on.
  final store = await _store({
    'sessions_v2': jsonEncode([
      {'day': 1, 'date': '2026-11-02', 'rested': false, 'startMs': 0, 'endMs': 3000000},
    ]),
  });
  await _pumpApp(t, store);
  await shot(t, 'migrate');
  await _tap(t, _text('migrate.later'), 30);
  await shot(t, 'create');
  await t.drag(_k('slider-MUSCLE'), const Offset(400, 0));
  await t.drag(_k('slider-WEIGHT'), const Offset(-400, 0));
  await _tap(t, _k('sex-female'), 10);
  await shot(t, 'create-edited');
  await _tap(t, _k('creator-head'), 30);
  await shot(t, 'head');
  // The head editor (D174): the hair, two colours on (blonde), one style back (pigtails).
  await _tap(t, _k('head-chip-hair'), 10);
  for (final by in const [Offset(0, -200), Offset(0, -200), Offset(0, -200), Offset(150, 0), Offset(150, 0)]) {
    await t.dragFrom(t.getCenter(_k('head-stage')), by);
    await _frames(t, 10);
  }
  await shot(t, 'head-edited');
  await _tap(t, _text('nav.done'), 30);
  await _tap(t, _text('nav.nextClass'), 30);
  for (final c in gameClasses) {
    await _tap(t, _k('class-dot-${c.id}'), 12);
    await shot(t, 'class-${c.id}');
  }
  await _tap(t, _k('class-dot-paladin'), 12);
  for (var i = 0; i < difficulties.length; i++) {
    t.widget<Slider>(_k('slider-DIFFICULTY')).onChanged!(i.toDouble());
    await _frames(t, 6);
    await shot(t, 'difficulty-${difficulties[i].id}');
  }
  t.widget<Slider>(_k('slider-DIFFICULTY')).onChanged!(2);
  await _frames(t, 6);
  await _tap(t, _text('nav.nextArea'), 30);
  for (final a in areas) {
    await _tap(t, _k('area-dot-${a.id}'), 12);
    await shot(t, 'area-${a.id}');
  }
  await _tap(t, _k('area-dot-gainsgard'), 12);
  await _tap(t, _text('nav.nextReady'), 30);
  await shot(t, 'summary');
  await _tap(t, _k('plan-build'), 12);
  await _tap(t, _k('plan-done'), 12);
  await _tap(t, _text('nav.go'), 10);
  await shot(t, 'go-burst');
  await _frames(t, 60);
  await shot(t, 'first-workout');
}

/// Groups 2 to 7: a set-up lifter with a past day.
Future<void> _app(WidgetTester t) async {
  // Level-up: a new lifter's first set on the world.
  final fresh = await _store({'profile_v1': jsonEncode(_profile.toJson())});
  addCard(fresh, _squat);
  fresh.selectExercise(_squat);
  await _pumpApp(t, fresh);
  await t.tap(_k('world-object'));
  await t.pump(const Duration(milliseconds: 600));
  await shot(t, 'levelup');
  await _frames(t, 80);

  Map<String, Object> ex(String id, List<List<num>> sets) => {
        'exerciseId': id,
        'sets': sets.length,
        'log': [for (final s in sets) {'kg': s[0].toDouble(), 'reps': s[1]}],
      };
  final store = await _store({
    'profile_v1': jsonEncode(_profile.toJson()),
    'sessions_v3': jsonEncode({
      _pastDay: {
        'classId': 'paladin',
        'difficultyId': 'sweat',
        'areaId': 'gainsgard',
        'legacy': false,
        'exercises': [
          ex(_squat, [[60, 8], [62.5, 6], [62.5, 6]]),
          ex(_bench, [[40, 10], [42.5, 8]]),
          {'exerciseId': 'Pushups', 'sets': 3},
        ],
      },
    }),
  });
  for (final id in [...store.todayIds]) {
    store.removeFromToday(id);
  }
  await _pumpApp(t, store);
  // The recap of the last day shows on the first start (D97).
  if (_k('intro-card').evaluate().isNotEmpty) {
    await shot(t, 'recap');
    await _tap(t, _k('intro-card'), 30);
  }
  await _frames(t, 40);
  await shot(t, 'workout-empty');

  addCard(store, _squat);
  store.selectExercise(_squat);
  await _frames(t);
  await shot(t, 'workout-squat-0sets');
  store.setNextSetLog(_squat, kg: 60, reps: 8);
  for (var i = 0; i < 3; i++) {
    logSet(store, _squat);
  }
  await _frames(t, 40);
  await shot(t, 'workout-squat-3sets');

  if (await _tap(t, _k('log-kg-value'), 12)) {
    await shot(t, 'keypad-weight');
    await _tap(t, _k('pad-ok'), 12);
  }

  addCard(store, _bench);
  store.selectExercise(_bench);
  await _frames(t, 30);
  await shot(t, 'workout-bench');
  // The edit sheet of the card (D112): the modifier chips live there.
  if (await _tap(t, _k('today-edit'), 20)) {
    await shot(t, 'edit-sheet-bench');
    await t.tapAt(const Offset(180, 60)); // the barrier above the sheet closes it
    await _frames(t, 20);
  }

  // The lifter profile.
  await _tap(t, _k('workout-character'), 30);
  for (var i = 0; i < 3; i++) {
    await _tap(t, _k('editor-tab-$i'), 20);
    await shot(t, 'lifter-tab$i');
  }
  await _tap(t, _k('tile-session'), 30);
  await shot(t, 'days');
  await _tap(t, _k('session-row-$_pastDay'), 30);
  await shot(t, 'day-$_pastDay');
  await _tap(t, _k('session-detail-back'), 20);
  await _tap(t, _k('sessions-back'), 20);
  await _tap(t, _k('mini-workout'), 30);

  // CHALK: the start, then results (a word tap opens them; FILTERS goes back
  // to the picker; no word shows the picker again).
  Future<void> words(List<String> keys) async {
    store.setChalk(const {});
    await _frames(t, 6);
    for (final (i, k) in keys.indexed) {
      if (i > 0) await _tap(t, _k('chalk-filters'), 10);
      await _tap(t, _k('chalk-$k'), 20);
    }
  }

  store.setChalk(const {});
  await _frames(t, 4);
  if (await openChalkSheet(t).then((_) => true)) {
    await shot(t, 'chalk');
    await words(['body.legs']);
    await shot(t, 'chalk-legs');
    await words(['tool.barbell']);
    await shot(t, 'chalk-barbell');
    await words(['body.arms', 'tool.barbell']);
    await shot(t, 'chalk-arms-barbell');
    store.removeFromToday(_bench); // so the Bench Press card offers ADD TO TODAY
    await words(['move.bench']);
    await shot(t, 'chalk-bench');
    // ADD TO TODAY on the first result card: it shows IN TODAY ✓ · REMOVE.
    final add = find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('chalk-result-add-'));
    if (await _tap(t, add, 20)) await shot(t, 'chalk-added');
    await _tap(t, _k('chalk-back-today'), 20);
  }
  // No such move: NO SUCH MOVE. FORGE IT?, then the FORGE card.
  store.setChalk(const {'tool.kettlebell', 'move.pulldown'});
  await _frames(t, 4);
  if (await openChalkSheet(t).then((_) => true)) {
    await shot(t, 'chalk-nomatch');
    if (await _tap(t, _k('chalk-forge'), 30)) await shot(t, 'forge');
  }
}


const _questConfigs = ['quest-dark-en', 'quest-light-en', 'quest-dark-ro-x1.6', 'quest-light-ro-x1.6'];

Future<LogStore> _questStore({bool plan = false, bool seedPast = true}) async {
  final store = await _store({
    'profile_v1': jsonEncode(_profile.toJson()),
    if (seedPast)
      'sessions_v3': jsonEncode({
        _pastDay: {
          'classId': 'paladin', 'difficultyId': 'sweat', 'areaId': 'gainsgard', 'legacy': false,
          'exercises': [
            {'exerciseId': _squat, 'sets': 1, 'log': [{'kg': 60.0, 'reps': 8}]},
            {'exerciseId': _bench, 'sets': 1, 'log': [{'kg': 40.0, 'reps': 8}]},
          ],
        },
      }),
  });
  if (plan) store.setPlan(Plan([PlanDay(id: 'd1', kind: 'push', exercises: buildDay('push', difficulty: store.difficulty, fits: store.fitsMyGear)), PlanDay(id: 'd2', kind: 'pull', exercises: buildDay('pull', difficulty: store.difficulty, fits: store.fitsMyGear)), PlanDay(id: 'd3', kind: 'legs', exercises: buildDay('legs', difficulty: store.difficulty, fits: store.fitsMyGear))]));
  for (final id in [...store.todayIds]) {
    store.removeFromToday(id);
  }
  return store;
}

Future<void> _intro(WidgetTester t) async {
  if (_k('intro-card').evaluate().isNotEmpty) await _tap(t, _k('intro-card'), 30);
  await _frames(t, 30);
}

Future<void> _quest(WidgetTester t) async {
  // Setup summary: GOT A PLAN?, the plan sheet, PASTE MY LIST.
  final s0 = await _store({});
  await _pumpApp(t, s0);
  await _tap(t, _text('nav.nextClass'), 30);
  await _tap(t, _text('nav.nextArea'), 30);
  await _tap(t, _text('nav.nextReady'), 30);
  await shot(t, 'summary-gotplan');
  if (await _tap(t, _k('plan-own'), 30)) {
    await shot(t, 'plan-sheet');
    await _tap(t, _k('plan-kind-0'), 20);
    await shot(t, 'plan-kinds-open');
    await _tap(t, _k('plan-preset-ppl'), 20);
    await _tap(t, _k('plan-add'), 20);
    await shot(t, 'plan-4days');
    if (await _tap(t, _k('plan-paste'), 30)) {
      await t.enterText(_k('paste-field'), 'PUSH\nBench press 3x8\nOHP 3x10\nTriceps pushdown\nflibbertigibbet machine\nPULL\nBarbell row\nPull-ups\nDB curl\nLEGS\nSquat\nRDL\nZzzz nonsense');
      await _frames(t, 6);
      await _tap(t, _k('paste-read'), 20);
      await shot(t, 'paste-preview');
    }
  }

  // Empty Today with a plan: NEXT UP, other days, SIDE QUEST.
  final withPlan = await _questStore(plan: true);
  await _pumpApp(t, withPlan);
  await _intro(t);
  await shot(t, 'quest-nextup');
  for (var i = 0; i < 4; i++) {
    await t.drag(_k('quest-card'), const Offset(-300, 0));
    await _frames(t, 25);
    await shot(t, 'quest-card${i + 2}');
  }
  await t.pumpWidget(const SizedBox());

  // No plan: LAST TIME ... AGAIN? with MAKE A PLAN.
  final noPlan = await _questStore();
  await _pumpApp(t, noPlan);
  await _intro(t);
  await shot(t, 'quest-lasttime');
  await t.pumpWidget(const SizedBox());

  // Accept a quest, complete.
  final q = await _questStore(plan: true);
  await _pumpApp(t, q);
  await _intro(t);
  await _tap(t, _k('quest-accept'), 40);
  await _frames(t, 60);
  await shot(t, 'today-accepted-0sets');
  logSet(q, q.todayIds.first);
  await _frames(t, 30);
  await shot(t, 'complete-quiet');
  for (final id in [...q.todayIds]) {
    logSet(q, id);
  }
  await _frames(t, 40);
  await shot(t, 'complete-loud');
  await _tap(t, _k('complete-quest'), 8);
  await shot(t, 'quest-complete-card-early');
  await _frames(t, 14);
  await shot(t, 'quest-complete-card');
  await _frames(t, 80);
  await shot(t, 'after-card');
  addCard(q, _squat);
  logSet(q, _squat);
  await _frames(t, 30);
  await shot(t, 'quest-done-tag');
  await t.pumpWidget(const SizedBox());

  // No plan: SAVE AS A PLAN DAY.
  final n = await _questStore();
  addCard(n, _squat);
  n.selectExercise(_squat);
  logSet(n, _squat);
  await _pumpApp(t, n);
  await _intro(t);
  await shot(t, 'noplan-complete');
  await _tap(t, _k('complete-quest'), 80);
  await _frames(t, 100);
  await shot(t, 'save-sheet');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  final skip = _dir == null ? 'set SHOTS_DIR to write the review screenshots' : null;
  setUpAll(() async {
    exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync());
    await _loadFonts();
    if (_dir != null) {
      Directory(_dir!).createSync(recursive: true);
      final full = File('$_dir/errors_full.txt');
      if (full.existsSync()) full.deleteSync();
    }
  });

  for (final c in _setupConfigs) {
    testWidgets('shots $c', (t) => _withConfig(t, c, langFiles, () => _setup(t)), skip: skip != null);
  }
  for (final c in _appConfigs) {
    testWidgets('shots $c', (t) => _withConfig(t, c, langFiles, () => _app(t)), skip: skip != null);
  }
  for (final c in _questConfigs) {
    testWidgets('shots $c', (t) => _withConfig(t, c, langFiles, () => _quest(t)), skip: skip != null);
  }
}
