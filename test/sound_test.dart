// Sound for the set family (D187, D188, docs/tickets/sound): the sound map,
// the files, the switch and the sounds a set and a delete play.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/area_art.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/sound.dart';
import 'package:gym_app/store.dart';
import 'fixtures/started.dart';
import 'flows/support.dart' show inSection, setReps;

/// Keeps the ids it is asked to play.
class _Recorder implements SoundOut {
  final ids = <String>[];
  @override
  void play(String id) => ids.add(id);
}

const _profile = Profile(
  character: Character(sex: 'female', height: 80, muscle: 100, fat: 0),
  classId: 'paladin',
  difficultyId: 'sweat',
  areaId: 'gainsgard',
);

Future<(LogStore, String)> _open(WidgetTester t, {Map<String, Object> prefs = const {}}) async {
  t.view.physicalSize = const Size(392 * 2.75, 2340);
  t.view.devicePixelRatio = 2.75;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson()), ...prefs});
  final p = await SharedPreferences.getInstance();
  final store = LogStore(p, clock: () => DateTime(2026, 11, 21, 10));
  final ids = store.chalkCards(const {}).take(3).map((g) => store.variantFor(g).id).toList();
  startWorkout(store, ids);
  for (var i = 0; i < 3; i++) {
    logSet(store, ids.first);
  }
  store.selectExercise(ids.first);
  await t.pumpWidget(GymApp(store: store));
  await t.pump(const Duration(seconds: 1));
  return (store, ids.first);
}

Future<void> _wait(WidgetTester t) async {
  await t.pump(const Duration(milliseconds: 400));
  await t.pump(const Duration(milliseconds: 400));
}

/// Deletes set 4 of [id]: a tap on its row, then its trash (D446). The
/// sounds up to the trash are dropped from [rec].
Future<void> _trash(WidgetTester t, String id, _Recorder rec) async {
  final row = inSection(id, 'set-row-3');
  await t.ensureVisible(row);
  await t.pump();
  await t.tap(row);
  await _wait(t);
  rec.ids.clear();
  await t.ensureVisible(find.byKey(const ValueKey('set-trash')));
  await t.pump();
  await t.tap(find.byKey(const ValueKey('set-trash')));
  await _wait(t);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  late _Recorder rec;
  late SoundOut before;
  setUp(() {
    rec = _Recorder();
    before = Sfx.out;
    Sfx.out = rec;
  });
  tearDown(() => Sfx.out = before);

  group('setSounds (the sound map)', () {
    test('a set plays the sound of its area; an unknown area Gainsgard', () {
      for (final a in areaArt.keys) {
        expect(setSounds(area: a), ['set_$a']);
      }
      expect(setSounds(area: 'nowhere'), ['set_gainsgard']);
    });
    test('the 5th set adds the stamp after the set sound', () {
      expect(setSounds(area: 'arcade', fifth: true), ['set_arcade', 'stamp5']);
    });
    test('a critical set wins over the first set; both replace the area sound', () {
      expect(setSounds(area: 'arcade', critical: true, first: true), ['critical']);
      expect(setSounds(area: 'arcade', first: true), ['first_set']);
      expect(setSounds(area: 'arcade', critical: true, fifth: true), ['critical', 'stamp5']);
    });
    test('a set past the cap is only the dull thud, no stamp', () {
      expect(setSounds(area: 'arcade', capped: true, fifth: true, critical: true), ['set_capped']);
    });
  });

  test('every sound the app plays has a file, and pubspec lists the folder', () {
    final ids = {
      for (final a in areaArt.keys) 'set_$a',
      'set_gainsgard', 'stamp5', 'critical', 'first_set', 'set_capped', 'set_back', 'levelup', 'ui_toggle',
    };
    for (final id in ids) {
      expect(File('assets/sounds/$id.wav').existsSync(), isTrue, reason: id);
    }
    expect(File('pubspec.yaml').readAsStringSync(), contains('- assets/sounds/'));
  });

  testWidgets('Sfx plays nothing when off; the switch is saved on the phone', (t) async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    Sfx.load(p);
    expect(Sfx.on.value, isTrue); // on by default (D188)
    Sfx.setOn(false);
    expect(p.getBool(Sfx.prefsKey), isFalse);
    Sfx.play('critical');
    expect(rec.ids, isEmpty);
    Sfx.setOn(true);
    expect(p.getBool(Sfx.prefsKey), isTrue);
    expect(rec.ids, ['ui_toggle']); // turning it on says so
  });

  testWidgets('a set plays the area sound (or critical); a delete plays set_back', (t) async {
    final (store, id) = await _open(t);
    store.addPlannedSet(id);
    await _wait(t);
    await setReps(t);
    await t.tap(find.byKey(const ValueKey('dialogue-done')));
    await _wait(t);
    expect(rec.ids.first, anyOf('set_gainsgard', 'critical'));
    expect(store.setsToday(id), 4);
    await _trash(t, id, rec);
    expect(rec.ids, ['set_back']);
    expect(store.setsToday(id), 3);
  });

  testWidgets('with the switch off a set and a delete are silent', (t) async {
    final (store, id) = await _open(t, prefs: {Sfx.prefsKey: false});
    store.addPlannedSet(id);
    await _wait(t);
    await setReps(t);
    await t.tap(find.byKey(const ValueKey('dialogue-done')));
    await _wait(t);
    expect(store.setsToday(id), 4);
    await _trash(t, id, rec);
    expect(store.setsToday(id), 3);
    expect(rec.ids, isEmpty);
  });

  testWidgets('DELETE CHARACTER keeps the sound switch, like the language', (t) async {
    SharedPreferences.setMockInitialValues({Sfx.prefsKey: false, 'profile_v1': jsonEncode(_profile.toJson())});
    final p = await SharedPreferences.getInstance();
    final store = LogStore(p);
    await store.deleteEverything();
    expect(p.getBool(Sfx.prefsKey), isFalse);
  });

  testWidgets('the SOUND button on the profile BODY card turns the sound off and on (D401)', (t) async {
    t.view.physicalSize = const Size(392 * 2.75, 2340);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson())});
    final p = await SharedPreferences.getInstance();
    await t.pumpWidget(GymApp(store: LogStore(p)));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.byKey(const ValueKey('top-level')));
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    final button = find.byKey(const ValueKey('sound'));
    expect(button, findsOneWidget);
    expect(find.bySemanticsLabel('SOUND ON'), findsOneWidget);
    await t.tap(button);
    await t.pump(const Duration(milliseconds: 300));
    expect(Sfx.on.value, isFalse);
    expect(p.getBool(Sfx.prefsKey), isFalse);
    expect(find.bySemanticsLabel('SOUND OFF'), findsOneWidget);
    await t.tap(button);
    await t.pump(const Duration(milliseconds: 300));
    expect(Sfx.on.value, isTrue);
    expect(rec.ids, ['ui_toggle']);
  });
}
