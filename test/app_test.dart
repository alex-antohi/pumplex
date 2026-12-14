import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/dates.dart';
import 'package:gym_app/game/content.dart';
import 'package:gym_app/game/chalk.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/rules.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/pumplex.dart';
import 'package:gym_app/store.dart';
import 'fixtures/started.dart';
import 'fixtures/v4.dart';
import 'flows/support.dart' show inOpen, inSection, openExercise, openSection, section, trashSet, setReps;
import 'package:gym_app/views/area_scene.dart';
import 'package:gym_app/views/play.dart' show groupSets, setRunLabel;
import 'package:gym_app/views/scene.dart';
import 'package:gym_app/views/palette_atlas.dart';
import 'package:gym_app/views/sprite.dart';

/// The cards of the class and mode, in the Suggested order: the cards the
/// carousel keeps (D82). The old filter list (store.cards) is gone.
List<ExerciseGroup> _cards(LogStore s) => s.chalkCards(const {}); // every card, my gear first (D89)

// Seven days logged by the OLD app: 4 workouts, 3 rest days, and one
// date with two workouts.
const _workoutDays = {1, 2, 4, 6};
final _oldSessions = [
  for (var d = 1; d <= 7; d++)
    {
      'day': d,
      'date': '2026-11-0${d + 1}',
      'rested': !_workoutDays.contains(d),
      if (_workoutDays.contains(d)) ...{'startMs': 0, 'endMs': (50 + d) * 60000},
    },
  {'day': 1, 'date': '2026-11-07', 'rested': false}, // same date as day 6
];

// Data written by the old tracking system.
const _oldLogs = '{"S00001":{"lu1":{"name":"Bench","sets":[{"kg":100.0,"reps":5}]}}}';
const _oldSwaps = '{"hu1":{"S00004":"Floor Press"}}';

const _profile = Profile(
  character: Character(sex: 'female', height: 75, muscle: 100, fat: 0),
  classId: 'paladin',
  difficultyId: 'sweat', // ×1.4, up to intermediate exercises
  areaId: 'gainsgard',
);
const _d = 2; // difficulty index of 'sweat'

// Two Plate Paladin exercises from the list.
const _squat = 'Barbell_Squat';
const _bench = 'Barbell_Bench_Press_-_Medium_Grip';

/// A test clock the store reads. 21 Nov 2026 is a Saturday.
var _now = DateTime(2026, 11, 21, 10);

Future<(LogStore, SharedPreferences)> _store({bool old = false, bool setUp = false}) async {
  SharedPreferences.setMockInitialValues({
    if (old) ...{
      'sessions_v2': jsonEncode(_oldSessions),
      'logs_v2': _oldLogs,
      'swaps_v2': _oldSwaps,
      'session_started_ms': 123,
      'snooze2_lu1': true,
    },
    if (setUp) 'profile_v1': jsonEncode(_profile.toJson()),
  });
  final prefs = await SharedPreferences.getInstance();
  return (LogStore(prefs, clock: () => _now), prefs);
}

void _phone(WidgetTester t) {
  t.view.physicalSize = const Size(1080, 2340); // ~392 × 851 dp
  t.view.devicePixelRatio = 2.75;
  addTearDown(t.view.reset);
}

Future<void> _frames(WidgetTester t, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// A set-up app on a phone, on the hub.
/// The app on the workout, with the first [today] cards of the catalog in
/// Today (the carousel shows only Today, D82), on the first one.
Future<(LogStore, SharedPreferences)> _openApp(WidgetTester t, {int today = 3}) async {
  _phone(t);
  final (store, prefs) = await _store(setUp: true);
  final first = _cards(store).take(today).map((g) => store.variantFor(g).id).toList();
  if (first.isNotEmpty) startWorkout(store, first);
  if (first.isNotEmpty) store.selectExercise(first.first);
  await t.pumpWidget(GymApp(store: store));
  await _frames(t);
  return (store, prefs);
}

/// Taps [key] of exercise [id]'s section, scrolled into view first.
Future<void> _tapIn(WidgetTester t, String id, String key) async {
  await t.ensureVisible(inSection(id, key));
  await t.pump();
  await t.tap(inSection(id, key));
  await t.pump(const Duration(milliseconds: 80));
}

/// Adds sets (in the store, not on screen) until one more set of [id] does
/// not level up, but two more do.
void _oneSetBeforeLevelUp(LogStore store, String id) {
  logSet(store, id); // the first set of the day holds the day bonus
  final others = _cards(store).skip(1).map((g) => store.variantFor(g).id).toList();
  for (var i = 0; i < 200; i++) {
    final xp = store.totalXp;
    logSet(store, id);
    final one = store.totalXp;
    logSet(store, id);
    final two = store.totalXp;
    store.removeSet(id);
    store.removeSet(id);
    final l = levelFor(xp).level;
    if (levelFor(one).level == l && levelFor(two).level > l) return;
    logSet(store, others[i % others.length]);
  }
  fail('no state one set before a level-up');
}

String _spriteAsset(WidgetTester t) => t.widget<AtlasSprite>(find.byKey(const ValueKey('character-sprite'))).frame;

/// Answers the Android "Save as" channel: [saved] = the user saved the file.
List<String> _fakeSaveDialog(bool saved) {
  final files = <String>[];
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('pumplex/files'),
    (call) async {
      if (call.method == 'saveText') {
        if (saved) files.add((call.arguments as Map)['content'] as String);
        return saved;
      }
      return null;
    },
  );
  return files;
}

class _PushCounter extends NavigatorObserver {
  int pushes = 0;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => pushes++;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));
  // The tests read the English texts (D68).
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  // One text of a language file, as it is (no params).
  String t2(String lang, String key) => I18n.parse(langFiles[lang]!)[key]!;
  test('equal consecutive sets group into one line; unequal ones do not', () {
    expect(groupSets(['32 KG × 5 REPS', '32 KG × 5 REPS', '32 KG × 5 REPS']), [(0, 2, '32 KG × 5 REPS')]);
    expect(groupSets(['a', 'b', 'b', 'a']), [(0, 0, 'a'), (1, 2, 'b'), (3, 3, 'a')]);
    expect(groupSets(['—', '—']), [(0, 1, '—')]);
    expect(setRunLabel(0, 4), 'SET 1–5');
    expect(setRunLabel(1, 1), 'SET 2');
  });

  setUp(() {
    _now = DateTime(2026, 11, 21, 10);
    I18n.instance.useJson(langFiles);
  });

  test('languages (D68): the same keys in every file, plurals, placeholders, fallbacks', () {
    final en = I18n.parse(langFiles['en']!);
    for (final l in I18n.languages) {
      // `name.form.<base>`: only a language with agreement has them (D80).
      final keys = I18n.parse(langFiles[l]!).keys.where((k) => !k.startsWith('name.form.')).toSet();
      expect(keys, en.keys.toSet(), reason: l);
      // Romanian uses ș and ț with a comma below, not ş and ţ with a cedilla.
      expect(RegExp('[şţŞŢ]').hasMatch(langFiles[l]!), isFalse, reason: l);
    }
    // Every content name has a text.
    for (final c in gameClasses) {
      expect(en.containsKey('class.${c.id}.name'), isTrue, reason: c.id);
    }
    for (final k in [for (final d in difficulties) 'difficulty.${d.id}.name', for (final a in areas) 'area.${a.id}.name']) {
      expect(en.containsKey(k), isTrue, reason: k);
    }
    for (final a in modifierAxes) {
      expect(en['axis.${a.id}'], a.label);
      expect(en['axis.${a.id}.none'], a.none);
    }
    // Every modifier value of the list has a chip text (D55, D69).
    for (final v in {for (final e in exerciseCatalog.all) ...e.mods.values}) {
      expect(en.containsKey('mod.$v'), isTrue, reason: v);
    }
    for (final b in bodyParts) {
      expect(en['part.${b.id}'], b.name);
      for (final m in b.muscles) {
        expect(en['muscle.$m'], m);
      }
    }
    expect(t('level.up', {'n': 3}), 'LEVEL 3');
    expect([tn('sets', 1), tn('sets', 12)], ['1 SET', '12 SETS']);
    expect(shortDate(DateTime(2026, 11, 23)), 'Mon 23 Nov');
    // Exercise and move names (D68); unknown ones fall back to the English name.
    expect(exerciseLabel('Pushups', 'Pushups'), 'Push-Up');
    expect(groupLabel('move:bench press', 'Bench Press'), 'Bench Press');
    expect(exerciseLabel('No_Such_Exercise', 'No Such'), 'No Such');
    // A dropped exercise (the variation audit) keeps its name for saved sets.
    expect(exerciseCatalog.byId['Bodyweight_Flyes'], isNull);
    expect(exerciseLabel('Bodyweight_Flyes', exerciseName('Bodyweight_Flyes')), 'Bodyweight Fly');
    I18n.instance.useJson(langFiles, lang: 'ro');
    expect(groupLabel('move:bench press', 'Bench Press'), 'Împins la piept');
    expect(exerciseLabel('Incline_Dumbbell_Press', ''), 'Împins înclinat cu gantere');
    expect([tn('sets', 1), tn('sets', 12), tn('sets', 20), tn('sets', 101), tn('sets', 0)],
        ['1 SERIE', '12 SERII', '20 DE SERII', '101 SERII', '0 SERII']);
    expect(classById('paladin').name, 'Paladin de Discuri');
    expect(shortDate(DateTime(2026, 11, 23)), 'Lun 23 Noi');
    expect(decimal(1.75, 2), '1,75');
    I18n.instance.useJson({'en': '{"a": "A {x}"}', 'ro': '{}'}, lang: 'ro');
    expect(t('a', {'x': 1}), 'A 1'); // a key Romanian lacks: English
    expect(t('missing'), 'missing');
  });

  test('exercise names (D68): every exercise and move has a name key, search words are lists', () {
    final en = I18n.parse(langFiles['en']!);
    for (final e in exerciseCatalog.all) {
      expect(exerciseLabel(e.id, ''), e.name, reason: e.id); // special or composed (D80)
      expect(en.containsKey('move.${e.base.toLowerCase()}'), isTrue, reason: e.base);
    }
    for (final g in exerciseCatalog.groups.where((g) => g.key.startsWith('move:'))) {
      expect(en.containsKey('move.${g.key.substring(5)}'), isTrue, reason: g.key);
    }
    // CHALK search words (D72): move keys only, a list of words each.
    for (final l in I18n.languages) {
      final words = jsonDecode(File('assets/i18n/search_$l.json').readAsStringSync()) as Map<String, dynamic>;
      for (final w in words.entries) {
        expect(en.containsKey(w.key), isTrue, reason: '$l ${w.key}');
        expect(w.value, isA<List<dynamic>>());
      }
      expect(RegExp('[şţŞŢ]').hasMatch(File('assets/i18n/search_$l.json').readAsStringSync()), isFalse);
    }
  });

  test('old saves are not read: old class, area and exercise ids, sessions by day, XP events', () async {
    // The class and area renames (D31, D36), the streak freeze (D34) and the
    // exercise list freeze (D54) are gone: nothing reads, changes or deletes.
    const oldProfile = '{"classId":"warrior","difficultyId":"sweat","areaId":"beach","character":{}}';
    final old = <String, Object>{
      'sessions_v3': '{"2026-11-20":{"classId":"warrior","difficultyId":"sweat","areaId":"summit",'
          '"exercises":[{"exerciseId":"warrior.squat","targetSets":3,"sets":2}]}}',
      'xp_events_v1': jsonEncode([
        {'at': '2026-11-09T10:00:00', 'source': 'achievement', 'amount': 25, 'ref': 'first_set'},
        {'at': '2026-11-16T10:00:00', 'source': 'streak', 'amount': 7, 'ref': '2026-11-16'},
      ]),
    };
    SharedPreferences.setMockInitialValues({'profile_v1': oldProfile, ...old});
    final prefs = await SharedPreferences.getInstance();
    final store = LogStore(prefs, clock: () => _now);
    expect(store.history, isEmpty);
    expect(store.totalXp, 0);
    expect(prefs.getString('profile_v1'), oldProfile);
    for (final MapEntry(:key, :value) in old.entries) {
      expect(prefs.getString(key), value, reason: key);
    }
    expect(prefs.getKeys().where((k) => k.endsWith('_v0_backup')), isEmpty);
    logSet(store, _squat);
    final s = store.openSession!;
    final g = exerciseCatalog.groupKeyOf(_squat);
    expect(store.totalXp, (isCritical(s.id, g, 1) ? 30 : 10) + xpFirstSetOfSession);
    expect(areas.map((a) => a.id), ['riptide', 'gainsgard', 'rustbelt', 'arcade', 'frostbite']);
  });

  // ------------------------------------------------------------ fixed data

  test('rules table: set XP (no targets, D52), cap, critical, level curve', () {
    int set(int n, {bool crit = false}) => xpForSet(setNumber: n, critical: crit);
    expect(set(1), 10);
    expect(set(xpSetsPerExercise), 10);
    expect(set(xpSetsPerExercise + 1), 0); // no farming
    expect(set(1, crit: true), 30);
    // Repeatable criticals, about 8% of sets.
    expect(isCritical('2026-11-21', 'paladin.squat', 1), isCritical('2026-11-21', 'paladin.squat', 1));
    final crits = [for (var i = 1; i <= 10000; i++) isCritical('2026-11-21', 'x', i)].where((c) => c).length;
    expect(crits, inInclusiveRange(700, 900));
    // Habitica level curve.
    expect([for (final l in [1, 4, 5, 10, 20, 30, 40, 50]) xpToNext(l)], [25, 100, 150, 260, 440, 660, 940, 1260]); // rules.md says 670 at L30; its formula gives 660
    expect(levelFor(0), (level: 1, into: 0, need: 25));
    expect(levelFor(25 + 7), (level: 2, into: 7, need: 50));
  });

  test('D91: the score sets HARD; every set pays 10 XP (D406)', () async {
    // HARD: score > mode index + 1 (1 Sofa .. 6 Nightmare).
    final pull = exerciseCatalog.byId['Pullups']!; // score 4
    expect([for (var d = 0; d < 6; d++) isHardFor(pull, d)], [true, true, true, false, false, false]);
    const forged = CatalogExercise(id: 'custom_1', name: 'x', category: 'strength', equipment: 'body only', force: null, mechanic: null, muscle: 'chest');
    expect(isHardFor(forged, 0), isFalse);
    // A set saved before D91 (no score) pays 10 XP like a new one.
    SharedPreferences.setMockInitialValues({
      'profile_v1': jsonEncode(_profile.copyWith(difficultyId: 'nightmare').toJson()),
      'sessions_v4': v4(jsonEncode({
        '2026-11-20': {'exercises': [
          {'exerciseId': 'Face_Pull', 'sets': 1},
        ]},
      })),
    });
    final store = LogStore(await SharedPreferences.getInstance(), clock: () => _now);
    expect(store.isHard(pull), isFalse);
    final g = exerciseCatalog.groupKeyOf('Face_Pull');
    expect(store.xpOfSession(store.sessions['2026-11-20']!),
        (isCritical('2026-11-20', g, 1) ? 30 : 10) + xpFirstSetOfSession);
    logSet(store, 'Face_Pull');
    expect(store.xpToday('Face_Pull'), isCritical(store.openSession!.id, g, 1) ? 30 : 10);
  });

  test('fixed data: difficulty numbers, classes, the exercise list', () {
    expect(gameClasses.map((c) => c.equipment).toSet().length, gameClasses.length);
    final all = exerciseCatalog.all;
    // The common exercises only (D67, D69), with the added bench presses
    // (D57) and bodyweight exercises (D69), and the variation grids (D80).
    // D90 step 1 merged 14 exercises and 9 cards (aliases keep their ids).
    // D90 step 2 added the bases, tools and lifts of the plan and folded the
    // jump cards (11 cards into 4) and the band and chain rows. D90 step 3
    // (part A) wrote the full grids of 5 cards (Bench Press, Squat, Push-Up,
    // Pull-Up, Bent-Over Row); part B the grids of the other 147 cards and
    // the owner's old delete ticks (2 rows became aliases). The variation
    // fixes (B6): 147 - 5 merged cards + Jump and Glute-Ham Raise = 144.
    expect(all.length, 533);
    expect(exerciseCatalog.groups.length, 144);
    // The owner's cut of 28 Nov 2026: 5 one-lift cards are aliases, and
    // their old card keys (favorites before D72) go to the new cards.
    for (final (id, to) in [
      ('Finger_Curls', 'Seated_Palm-Up_Barbell_Wrist_Curl'),
      ('Drag_Curl', 'Barbell_Curl'),
      ('Exercise_Ball_Pull-In', 'Leg_Pull-In'),
      ('Leverage_High_Row', 'seated cable row|machine|medium grip'),
      ('Monster_Walk', 'hip abduction|bands'),
    ]) {
      expect(exerciseCatalog.byId.containsKey(id), isFalse, reason: id);
      expect(exerciseCatalog.resolveId(id), to, reason: id);
      expect(exerciseCatalog.groupKeyOf(id), exerciseCatalog.groupOf(to)!.key, reason: id);
    }
    for (final k in ['move:finger curl', 'move:drag curl', 'move:ball pull-in', 'move:high row', 'move:monster walk']) {
      expect(exerciseCatalog.byKey.containsKey(k), isFalse, reason: k);
      expect(exerciseCatalog.byKey.containsKey(exerciseCatalog.groupKeyOf(k)), isTrue, reason: k);
    }
    // The clean-up (D69): every card is a move, with a clean move name.
    expect(exerciseCatalog.groups.where((g) => !g.key.startsWith('move:')), isEmpty);
    expect(exerciseCatalog.groupKeyOf('Plank'), 'move:plank');
    expect(exerciseCatalog.groupKeyOf('Butt_Lift_Bridge'), 'move:glute bridge');
    expect(exerciseCatalog.byId['Butt_Lift_Bridge']!.name, 'Glute Bridge');
    expect(exerciseCatalog.groupKeyOf('Machine_Bench_Press'), 'move:chest press');
    expect(exerciseCatalog.groupKeyOf('Underhand_Cable_Pulldowns'), 'move:lat pulldown');
    expect(exerciseCatalog.groupKeyOf('Dumbbell_Farmers_Walk'), "move:farmer's walk");
    // Old move keys of renamed or split moves follow (saved favorites).
    expect(exerciseCatalog.groupKeyOf('move:row'), 'move:one-arm row');
    expect(exerciseCatalog.groupKeyOf('move:bent over row'), 'move:bent-over row');
    expect(exerciseCatalog.groupKeyOf('move:rear lateral raise'), 'move:reverse fly');
    expect(exerciseCatalog.groupKeyOf('move:bench press'), 'move:bench press');
    // Merged moves of the variation audit follow too.
    expect(exerciseCatalog.groupKeyOf('move:chin-up'), 'move:pull-up');
    expect(exerciseCatalog.groupKeyOf('move:butterfly'), 'move:fly');
    expect(exerciseCatalog.groupKeyOf('move:towel row'), 'move:inverted row');
    expect(exerciseCatalog.groupKeyOf('move:glute-ham raise'), 'move:glute-ham raise'); // its own card again (Q6, B2)
    expect(exerciseCatalog.groupKeyOf('move:walking lunge'), 'move:lunge');
    for (final k in ExerciseCatalog.movedMoves.keys) {
      expect(exerciseCatalog.byKey[k], isNull, reason: k);
      expect(exerciseCatalog.groupKeyOf(k), startsWith('move:'), reason: k);
      expect(exerciseCatalog.byKey[exerciseCatalog.groupKeyOf(k)], isNotNull, reason: k);
    }
    // Card-key aliases of the merged cards (B1 of the variation fixes).
    for (final MapEntry(:key, :value) in ExerciseCatalog.movedCards.entries) {
      expect(exerciseCatalog.byKey[key], isNull, reason: key);
      expect(exerciseCatalog.byKey[value], isNotNull, reason: key);
      expect(exerciseCatalog.groupKeyOf(key), value, reason: key);
      expect(exerciseCatalog.resolveKey(key), value, reason: key);
    }
    // One cardio machine card; gear `other` that is body only (D50).
    expect(exerciseCatalog.byKey['move:cardio machine']!.variants.length, 5);
    for (final id in ['Weighted_Pull_Ups', 'Ab_Roller', 'Muscle_Up', 'Front_Box_Jump']) {
      expect(exerciseCatalog.byId[id]?.equipment, 'body only', reason: id);
    }
    // Rings/TRX is a tool (D90 step 2): the ring dip is no longer a setup.
    expect(exerciseCatalog.byId['Ring_Dips']!.equipment, 'rings');
    expect(exerciseCatalog.byId['Ring_Dips']!.mods, {'equip': 'Rings'});
    // One Ball for the two database balls.
    expect(exerciseCatalog.all.where((e) => e.equipment.contains('ball')).map((e) => e.equipment).toSet(), {'ball'});
    expect(exerciseCatalog.all.where((e) => e.equipment == 'ball').every((e) => e.mods['equip'] == 'Ball'), isTrue);
    expect(exerciseCatalog.byId['Trap_Bar_Deadlift']!.mods['type'], 'Trap Bar'); // a type, not a setup (S4)
    for (final id in ['Pike_Push-Up', 'Bodyweight_Calf_Raise', 'Dead_Hang', 'Pistol_Squat', 'Burpee',
      'Feet-Elevated_Inverted_Row', 'Chin-Up_Hold', 'Doorframe_Curl', 'Reverse_Snow_Angel']) {
      expect(exerciseCatalog.byId[id]?.equipment, 'body only', reason: id);
    }
    // The towel rows are aliases (R3, B3): the saved sets follow.
    expect(exerciseCatalog.resolveId('Towel_Bicep_Curl'), 'Dumbbell_Bicep_Curl');
    expect(exerciseCatalog.resolveId('Towel_Row'), 'Inverted_Row');
    expect(exerciseCatalog.groupKeyOf('Towel_Bicep_Curl'), 'move:bicep curl');
    // Scores (D91), not the database levels: pull-ups are harder than face pulls.
    expect((exerciseCatalog.byId['Pullups']!.score, exerciseCatalog.byId['Face_Pull']!.score), (4, 2));
    expect(exerciseCatalog.all.every((e) => e.score != null && e.score! >= 1 && e.score! <= 6), isTrue);
    for (final id in [
      'Incline_Close-Grip_Barbell_Bench_Press',
      'Incline_Wide-Grip_Barbell_Bench_Press',
      'Decline_Close-Grip_Barbell_Bench_Press'
    ]) {
      expect(exerciseCatalog.byId[id], isNotNull, reason: id);
    }
    // No stretching, olympic weightlifting, strongman or neck exercises (D56).
    expect(all.where((e) => {'stretching', 'olympic weightlifting', 'strongman'}.contains(e.category) || e.muscle == 'neck'),
        isEmpty);
    // Moves (D55): one card per move, with its exercises as modifiers.
    final push = exerciseCatalog.byKey['move:push-up']!;
    expect(push.name, 'Push-Up');
    expect(push.variants.first.id, 'Pushups'); // the simplest first
    expect(exerciseCatalog.groupKeyOf('Decline_Push-Up'), 'move:push-up');
    expect(push.axes.map((a) => a.$1.id), containsAll(['angle', 'width']));
    expect(push.axes.firstWhere((a) => a.$1.id == 'angle').$2, [null, 'Decline', 'Incline']);
    final bench = exerciseCatalog.byKey['move:bench press']!;
    expect(bench.axes.firstWhere((a) => a.$1.id == 'equip').$2, containsAll(['Barbell', 'Dumbbell', 'Smith Machine']));
    // A chip keeps every other modifier (R3): the real variant when it exists, else a made-up one.
    final barbell = exerciseCatalog.byId['Barbell_Bench_Press_-_Medium_Grip']!;
    expect(chipVariant(bench, barbell, 'angle', 'Incline').id, 'Barbell_Incline_Bench_Press_-_Medium_Grip');
    expect(chipVariant(bench, barbell, 'equip', 'Dumbbell').mods['equip'], 'Dumbbell');
    expect(exerciseCatalog.groupOf('Pushups')!.variants.length, greaterThan(5));
    expect(exerciseCatalog.byKey['Leg_Press'], isNull); // Leg Press is a move with variations
    // Bands and chains are values of Load (R3, the owner's choice).
    final dead = exerciseCatalog.byKey['move:deadlift']!;
    expect(dead.axes.firstWhere((a) => a.$1.id == 'load').$2, [null, 'Bands', 'Chains']); // no reverse bands (D67)
    expect(dead.axes.map((a) => a.$1.id), isNot(anyOf(contains('bands'), contains('chains'))));
    // A move with one exercise left keeps its move key (D67), so favorites stay.
    expect(exerciseCatalog.groupKeyOf('Pullups'), 'move:pull-up');
    expect(exerciseCatalog.byKey['move:pull-up']!.name, 'Pull-Up');
    // Bench press (D57): from any barbell press, Flat, bands and chains are
    // reachable; dumbbells have no grip width row; a barbell has no one-arm row.
    final incline = exerciseCatalog.byId['Barbell_Incline_Bench_Press_-_Medium_Grip']!;
    final flatBar = chipVariant(bench, incline, 'angle', null);
    expect(flatBar.id, 'Barbell_Bench_Press_-_Medium_Grip');
    final bands = chipVariant(bench, flatBar, 'load', 'Bands');
    expect((bands.mods['load'], bands.mods['equip'], bands.mods['width']), ('Bands', 'Barbell', 'Medium Grip'));
    expect(bands.id, 'Bench_Press_-_With_Bands'); // the frozen id stays
    final chains = chipVariant(bench, flatBar, 'load', 'Chains');
    expect((chains.mods['load'], chains.mods['equip'], chains.mods['width']), ('Chains', 'Barbell', 'Medium Grip'));
    expect(chipVariant(bench, incline, 'width', 'Wide Grip').mods, {...incline.mods, 'width': 'Wide Grip'});
    final rowsBar = bench.axesFor(flatBar).map((a) => a.$1.id).toList();
    expect(rowsBar, containsAll(['equip', 'angle', 'width', 'load']));
    expect(rowsBar, isNot(contains('side')));
    final db = exerciseCatalog.byId['Dumbbell_Bench_Press']!;
    final rowsDb = bench.axesFor(db).map((a) => a.$1.id).toList();
    expect(rowsDb, containsAll(['equip', 'angle', 'side']));
    expect(rowsDb, isNot(contains('width')));
    expect(exerciseCatalog.all.where((e) => e.mods['equip'] == 'Dumbbell' && e.mods.containsKey('width')), isEmpty);
    // A new tool keeps the lift (B1): a grip width the dumbbell lacks goes,
    // so a flat barbell press becomes the flat dumbbell press.
    expect(chipVariant(bench, flatBar, 'equip', 'Dumbbell').id, 'Dumbbell_Bench_Press');
    expect(chipVariant(bench, incline, 'equip', 'Dumbbell').mods, {'equip': 'Dumbbell', 'angle': 'Incline'});
    // A one-arm value that only dumbbells have stays in the barbell's equipment (made up).
    final one = chipVariant(bench, flatBar, 'side', 'One Arm');
    expect(one.mods, {...flatBar.mods, 'side': 'One Arm'});
    // All dips are one move, with a Type and a Load row (D90; the bench dip is a type, S4).
    final dip = exerciseCatalog.byKey['move:dip']!;
    expect(dip.variants.length, 9); // D80 adds weighted and band-assisted; D90 step 3 the weighted chest dip
    expect(dip.axes.firstWhere((a) => a.$1.id == 'type').$2, [null, 'Bench', 'Chest']);
    expect(dip.axes.firstWhere((a) => a.$1.id == 'equip').$2, ['Bodyweight', 'Machine', 'Rings']);
    expect(dip.axes.firstWhere((a) => a.$1.id == 'load').$2, [null, 'Band Assisted', 'Weighted']);
    expect(all.map((e) => e.id).toSet().length, all.length);
    expect(all.every((e) => !e.id.contains('.')), isTrue); // old ids have a dot (D54)
    expect(exerciseCatalog.byId['Pushups']!.equipment, 'body only');
    expect(exerciseName('Leg_Extensions'), 'Leg Extension');
    expect(exerciseName('Wrist_Roller'), 'Wrist Roller'); // not in the list (D67), still readable
    // The class lights its gear (D89): every class has lit lifts for every
    // body part and every core pattern (D69); no lift is hidden.
    expect(exerciseCatalog.groups.where((g) => g.pattern == null), isEmpty);
    for (final c in gameClasses) {
      final lit = MyGear.none.lit(c.id);
      final mine = [for (final g in exerciseCatalog.groups) if (g.variants.any((e) => fitsGear(e, lit))) g];
      for (final b in bodyParts) {
        expect(mine.any((g) => g.variants.any((e) => b.muscles.contains(e.muscle))), isTrue, reason: '${c.id} ${b.id}');
      }
      for (final p in corePatterns) {
        expect(mine.any((g) => g.pattern == p), isTrue, reason: '${c.id} $p');
      }
    }
    // No `unlock` left (D89): the rank orders the cards with no gear.
    expect(File(ExerciseCatalog.asset).readAsStringSync().contains('"unlock"'), isFalse);
    final ranked = ChalkIndex.of(exerciseCatalog).search(const {});
    expect(ranked.length, exerciseCatalog.groups.length); // every card
    expect(ranked.first.key, 'move:bench press'); // the most common card first
    expect([for (final g in ranked) g.rank], [for (final g in ranked) g.rank]..sort());
    // Every muscle of the list is in exactly one body part (D52).
    for (final m in all.map((e) => e.muscle).toSet()) {
      expect(bodyParts.where((b) => b.muscles.contains(m)).length, 1, reason: m);
    }
    for (final c in gameClasses) {
      expect(classEquipment[c.id], contains('body only'), reason: c.id);
    }
  });

  test('design data: 6 difficulty modes, 5 areas, one default area per class', () {
    expect(difficulties.map((d) => d.id), ['sofa', 'warmup', 'sweat', 'pain', 'brutal', 'nightmare']);
    expect(difficulties.every((d) => d.name.endsWith('Mode')), isTrue);
    expect(areas.length, 5);
    for (final c in gameClasses) {
      expect(areas.where((a) => a.defaultFor == c.id).length, 1, reason: c.id);
      expect(defaultAreaFor(c.id).defaultFor, c.id);
    }
    expect(defaultAreaFor('paladin').id, 'gainsgard');
    expect(areaById('nope').id, areas.first.id);
  });

  testWidgets('the workout: +1 SET, the area stamp on every 5th set, no CRUSHED (D52)', (t) async {
    _phone(t);
    final (store, _) = await _store(setUp: true); // Gainsgard Keep: SLASHED!
    final card = _cards(store).first;
    final first = store.variantFor(card).id;
    for (var i = 0; i < 3; i++) {
      logSet(store, first); // level-ups happen here, not on screen
    }
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    expect(find.text('SCRATCH THE WALL'), findsNothing); // the coach bubble took the hint's place (D231)
    await _tapIn(t, first, 'set-more'); // the 3 planned rows are logged (D454)
    await setReps(t);
    await t.tap(find.byKey(const ValueKey('dialogue-done'))); // 4th set
    await t.pump(const Duration(milliseconds: 100));
    expect(find.textContaining(RegExp(r'[+][0-9]+ XP')), findsWidgets); // the burst shows the XP (D95)
    expect(find.text('CRUSHED!'), findsNothing);
    await _frames(t, 40);
    await _tapIn(t, first, 'set-more');
    await setReps(t);
    await t.tap(find.byKey(const ValueKey('dialogue-done'))); // 5th set
    await t.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('SLASHED!'), findsOneWidget);
    expect(store.setsToday(first), 5);
    expect(section(first), findsOneWidget); // it stays in the list
    await _frames(t, 80);
  });

  testWidgets('the coach bubble, not the area hint; full tap targets on the card (D100, D231)', (t) async {
    final (store, _) = await _openApp(t); // 3 Today cards, no sets
    expect(openExercise(t), store.todayIds.first);
    final bubble = find.byKey(const ValueKey('coach-bubble'));
    expect(bubble, findsOneWidget);
    expect(find.byKey(const ValueKey('sky-hint')), findsNothing);
    expect(find.text('SCRATCH THE WALL'), findsNothing);
    // No dots in a workout: the title says "n / m" (D277). The pencil and the
    // stage front's plates are full tap targets. There is no trash (D165).
    expect(find.byKey(const ValueKey('today-dot-1')), findsNothing);
    expect(t.widget<Text>(find.descendant(of: inOpen('card-counter'), matching: find.byType(Text))).data, '1 / ${store.todayIds.length}');
    expect(t.getSize(inOpen('today-edit')).shortestSide, greaterThanOrEqualTo(44));
    expect(find.byKey(const ValueKey('today-remove')), findsNothing);
    // The trash of an open logged set is a full target too (D446).
    final first = store.todayIds.first;
    logSet(store, first);
    await _frames(t, 100); // the level-up card goes by itself
    await _tapIn(t, first, 'set-row-0');
    await _frames(t, 10);
    expect(t.getSize(find.byKey(const ValueKey('set-trash'))).shortestSide, greaterThanOrEqualTo(44));
    // The minimised arena tile has no bubble: its square crop would cut it.
    await t.tap(find.byKey(const ValueKey('top-level')));
    await _frames(t, 30);
    expect(bubble, findsNothing);
  });

  test('sprites: nearest drawn frame for slider values', () {
    expect([nearestStop(0), nearestStop(12), nearestStop(13), nearestStop(62), nearestStop(90)],
        [0, 0, 25, 50, 100]);
    const c = Character(sex: 'female', fat: 90, muscle: 10);
    expect(spriteFrame(c), 'female/fat100_muscle0');
    expect(spriteCell(c), (4, 5)); // atlas column 4, row 5 (first female row)
    expect(spriteCell(const Character(fat: 50, muscle: 75)), (2, 3));
    final images = spriteImages(const Character(), 'paladin');
    expect(images.first, const PaletteAtlas.body('light', cell: (2, 2)));
    // Only the class's own outfit is loaded (D211), as three layers of the lifter's cell (D221).
    expect(images.whereType<PaletteAtlas>().where((a) => a.asset.contains('/outfit_')).map((a) => a.asset),
        [for (final p in outfitPieces) 'assets/body/lifter/outfit_paladin_$p.png']);
    expect(images.any((i) => i is AssetImage), isFalse);
  });

  test('head looks: saved, old data gets the defaults, layers pick the atlases (D209)', () {
    const c = Character(skin: 'ebony', hair: 'lime', hairStyle: 'long', facialHair: 'goatee', beardColour: 'ginger');
    expect(Character.fromJson(c.toJson()), c);
    final old = Character.fromJson({'sex': 'male', 'height': 10, 'muscle': 20, 'fat': 30});
    expect((old.skin, old.hair, old.hairStyle, old.facialHair), ('light', 'brown', 'crop', 'none'));
    // Before D209: the drawn hair stays (female: swept, now long) and 'beard' is the full beard.
    final oldF = Character.fromJson({'sex': 'female', 'skin': 'deep', 'hair': 'blonde', 'facialHair': 'beard'});
    expect((oldF.skin, oldF.hair, oldF.hairStyle, oldF.facialHair), ('deep', 'blonde', 'long', 'full'));
    expect(Character.fromJson({'skin': 'green', 'hair': 7}).skin, 'light'); // unknown ids fall back
    // Five skins (D222): the removed ones take the nearest kept skin.
    expect([for (final s in ['porcelain', 'olive', 'brown']) Character.fromJson({'skin': s}).skin], ['fair', 'light', 'deep']);
    // The beard colour (D215): saved on its own; before D215 it is the hair colour.
    const b = Character(hair: 'black', facialHair: 'full', beardColour: 'ginger');
    expect(Character.fromJson(b.toJson()).beardColour, 'ginger');
    expect(oldF.beardColour, 'blonde');
    expect(const Character().beardColour, const Character().hair);
    // The coloured layers are the lifter's own cell only (D211); the outfit is three pieces of it (D221).
    const at = (2, 2);
    expect(spriteLayers(const Character(), 'paladin'), [
      (image: const PaletteAtlas.body('light', cell: at), top: 0, single: true),
      (image: const PaletteAtlas.outfit('paladin', 'top', cell: at), top: 0, single: true),
      (image: const PaletteAtlas.outfit('paladin', 'bottom', cell: at), top: 0, single: true),
      (image: const PaletteAtlas.outfit('paladin', 'shoes', cell: at), top: 0, single: true),
      (image: const PaletteAtlas.hair('assets/body/lifter/hair_crop.png', 'brown', cell: at), top: headroomRows, single: true),
    ]);
    // Bottom to top: hair behind the body, body, outfit, facial hair, hair.
    expect(spriteLayers(c, 'paladin'), [
      (image: const PaletteAtlas.hair('assets/body/lifter/hair_long_back.png', 'lime', cell: at), top: headroomRows, single: true),
      (image: const PaletteAtlas.body('ebony', cell: at), top: 0, single: true),
      (image: const PaletteAtlas.outfit('paladin', 'top', cell: at), top: 0, single: true),
      (image: const PaletteAtlas.outfit('paladin', 'bottom', cell: at), top: 0, single: true),
      (image: const PaletteAtlas.outfit('paladin', 'shoes', cell: at), top: 0, single: true),
      (image: const PaletteAtlas.hair('assets/body/lifter/face_goatee.png', 'ginger', cell: at), top: headroomRows, single: true),
      (image: const PaletteAtlas.hair('assets/body/lifter/hair_long.png', 'lime', cell: at), top: headroomRows, single: true),
    ]);
    expect(const PaletteAtlas.body('ebony', cell: at), isNot(const PaletteAtlas.body('ebony', cell: (3, 2))));
    // The outfit's look is its class only: skin and hair do not make a new image (D221).
    expect(const PaletteAtlas.outfit('paladin', 'top', cell: at), isNot(const PaletteAtlas.outfit('bruiser', 'top', cell: at)));
    expect(const PaletteAtlas.outfit('paladin', 'top'), const PaletteAtlas('assets/body/lifter/outfit_paladin_top.png', outfit: 'paladin'));
    // A layer leaves out the colour it does not use: every look is one image-cache key.
    expect(const PaletteAtlas.body('deep'), const PaletteAtlas('assets/body/lifter/body.png', skin: 'deep'));
    expect(const PaletteAtlas.hair('assets/body/lifter/hair_bun.png', 'pink'),
        isNot(const PaletteAtlas('assets/body/lifter/hair_bun.png', skin: 'deep', hair: 'pink')));
    expect(spriteImages(c, 'scrapper'),
        containsAll([const PaletteAtlas.body('ebony', cell: at), const PaletteAtlas.outfit('scrapper', 'top', cell: at)]));
    // Every id has a name in both languages and a swatch row in the editor.
    expect([skinLooks.length, hairLooks.length, hairStyleLooks.length, facialHairLooks.length],
        [skinIds.length, hairIds.length, hairStyleIds.length, facialHairIds.length]);
    expect([for (final l in [...skinLooks, ...hairLooks, ...hairStyleLooks, ...facialHairLooks]) l.id],
        [...skinIds, ...hairIds, ...hairStyleIds, ...facialHairIds]);
    expect((heightMetres(0), heightMetres(100), weightKg(0), weightKg(100)), (1.5, 2.0, 50, 200));
  });

  // --------------------------------------------------------- session rule

  test('a session is one workout (D150), with its start and its sets', () async {
    final (store, prefs) = await _store(setUp: true);
    expect(store.openSession, isNull);
    _now = DateTime(2026, 11, 21, 7);
    logSet(store, _squat);
    _now = DateTime(2026, 11, 21, 18); // 11 h later: the same open session
    logSet(store, _squat);
    logSet(store, _bench);
    final s = store.openSession!;
    expect(s.id, '2026-11-21T07:00:00'); // its start time
    expect(s.day, '2026-11-21');
    expect((s.startedAt, s.lastMarkAt), ('2026-11-21T07:00:00', '2026-11-21T18:00:00'));
    // Only exercises with sets, in the order of the first set.
    expect(s.exercises.map((e) => e.exerciseId), [_squat, _bench]);
    expect([s.exercises[0].sets, s.exercises[1].sets], [2, 1]);
    // The open session is its own key, and loads again.
    expect(LogStore(prefs, clock: () => _now).openSession!.totalSets, 3);
    // FINISH: a record of sessions_v4 (a list), with its start and end.
    store.finishWorkout();
    final raw = jsonDecode(prefs.getString(LogStore.sessionsKey)!) as List;
    expect(raw.single['id'], '2026-11-21T07:00:00');
    expect(raw.single['endedAt'], '2026-11-21T18:00:00');
    expect(raw.single.containsKey('moves'), isFalse);
    expect((raw.single as Map).keys, ['id', 'day', 'startedAt', 'endedAt', 'from', 'exercises']); // D418
    expect(raw.single['exercises'][0], {
      'exerciseId': _squat,
      'sets': 2,
      'log': [{'reps': 8}, {'reps': 8}], // no history: 8 reps (D471)
    });
    expect(store.history.single.duration, const Duration(hours: 11));
    expect(prefs.containsKey('sessions_v3'), isFalse);
  });

  test('a later day does not end a session (Q37); a session with no sets is not saved', () async {
    final (store, _) = await _store(setUp: true);
    _now = DateTime(2026, 11, 21, 23, 50);
    logSet(store, _squat);
    _now = DateTime(2026, 11, 22, 0, 10); // 20 min later, a new day: the same session
    expect(store.openSession, isNotNull);
    logSet(store, _squat);
    expect(store.openSession!.totalSets, 2);
    store.finishWorkout();
    expect(store.history.single.date, '2026-11-21');
    _now = DateTime(2026, 11, 23, 9);
    logSet(store, _squat); // a set taken back: a session with no sets
    store.removeSet(_squat);
    expect(store.openSession, isNull); // UNDO of the only set: a draft again (D422)
    expect(store.finishWorkout(), isFalse);
    expect(store.sessions.length, 1);
    expect(store.history.map((s) => s.date), ['2026-11-21']);
  });

  // -------------------------------------------------------------- workouts

  test('the class lights your gear (D89): lit rule, my gear, order, no filter', () async {
    final (store, prefs) = await _store(setUp: true);
    expect((store.gameClass.id, store.difficulty), ('paladin', _d));
    // The lit rule: the class gear (D50) and Bodyweight; no lift is hidden.
    expect(store.litTools, ['barbell', 'ezbar', 'dumbbell', 'kettlebell', 'bodyweight']);
    expect(MyGear.none.lit('scrapper'), ['bodyweight', 'rings']);
    final cards = _cards(store);
    expect(cards.length, exerciseCatalog.groups.length);
    expect(cards.map((g) => g.key).toSet().length, cards.length); // one card per move
    // Cards of my gear first, by gear (barbell cards, then EZ bar, ...), then the rest by rank.
    int gear(ExerciseGroup g) {
      final i = [for (final e in g.variants) store.litTools.indexOf(chalkToolOf(e) ?? '')].where((i) => i >= 0);
      return i.isEmpty ? 99 : i.reduce((a, b) => a < b ? a : b);
    }
    expect([for (final g in cards) gear(g)], [for (final g in cards) gear(g)]..sort());
    expect(cards.first.key, 'move:bench press');
    final rest = cards.where((g) => gear(g) == 99).toList();
    expect(rest, isNotEmpty); // machines and cables still show
    expect([for (final g in rest) g.rank], [for (final g in rest) g.rank]..sort());
    // In a card, my-gear variations first; the class mark is per variation.
    final bench = cards.first;
    final fits = [for (final e in bench.variants) store.fitsMyGear(e)];
    expect(fits.first, isTrue);
    expect(fits.contains(false), isTrue); // the Smith and machine presses show too
    expect(fits.skipWhile((f) => f).contains(true), isFalse);
    // Today cards keep every chip of the move: none is greyed by class.
    addCard(store, bench.variants.first.id);
    expect(store.carousel.single.card.variants.length, exerciseCatalog.byKey['move:bench press']!.variants.length);
    // A long-press adds a tool (it comes after the class tools) or puts one out.
    store.toggleGear('cable');
    store.toggleGear('barbell');
    expect(store.litTools, ['ezbar', 'dumbbell', 'kettlebell', 'bodyweight', 'cable']);
    // D201: the rack order is fixed: the class tools first, also a class tool put out (barbell).
    expect(rackOrder(store.gameClass.id).take(5).map((w) => w.id), ['barbell', 'ezbar', 'dumbbell', 'kettlebell', 'bodyweight']);
    expect(rackOrder(store.gameClass.id).length, chalkRackTools.length);
    expect(store.fitsMyGear(exerciseCatalog.byId['Barbell_Bench_Press_-_Medium_Grip']!), isFalse);
    expect(gear(_cards(store).first), 0); // now an EZ bar card first
    // Saved, and in the backup; toggling back undoes it.
    expect(jsonDecode(prefs.getString(LogStore.myGearKey)!), {'added': ['cable'], 'removed': ['barbell']});
    final backup = store.backupJson();
    store.toggleGear('cable');
    store.toggleGear('barbell');
    expect([...store.myGear.added, ...store.myGear.removed], isEmpty);
    await store.importBackup(backup);
    expect(store.litTools, contains('cable'));
    expect(store.litTools, isNot(contains('barbell')));
    // An old backup (version 6) is refused and changes nothing; a file with
    // no my gear: the class gear only.
    final file = jsonDecode(backup) as Map<String, dynamic>..remove(LogStore.myGearKey);
    await expectLater(store.importBackup(jsonEncode({...file, 'version': 6})), throwsFormatException);
    expect(store.myGear.added, ['cable']);
    await store.importBackup(jsonEncode(file));
    expect(store.myGear.added, isEmpty);
    expect(store.litTools, MyGear.none.lit('paladin'));
    // The first 5 move words follow the class; BENCH is a move word.
    expect(store.topMoves, ['bench', 'squat', 'deadlift', 'row', 'press']);
    expect(ChalkIndex.of(exerciseCatalog).search({'move.bench'}).map((g) => g.key), ['move:bench press']);
    for (final c in gameClasses) {
      expect(classMoves[c.id]!.length, 5, reason: c.id);
      for (final m in classMoves[c.id]!) {
        expect(chalkWordByKey('move.$m'), isNotNull, reason: m);
      }
    }
  });

  test('class, difficulty and area can change at any time; a session keeps none of them (D418)', () async {
    final (store, prefs) = await _store(setUp: true);
    logSet(store, _squat);
    final xp = store.totalXp;
    const gym = Profile(character: Character(), classId: 'cablemancer', difficultyId: 'nightmare', areaId: 'riptide');
    store.setProfile(gym);
    expect((store.profile!.classId, store.profile!.areaId), ('cablemancer', 'riptide'));
    expect(store.openSession!.totalSets, 1); // the open workout stays
    expect(store.totalXp, xp);
    expect(store.litTools.first, 'machine'); // the class gear follows (D89)
    store.finishWorkout();
    final raw = (jsonDecode(prefs.getString(LogStore.sessionsKey)!) as List).single as Map;
    for (final k in ['classId', 'difficultyId', 'areaId']) {
      expect(raw.containsKey(k), isFalse, reason: k);
    }
    expect(store.totalXp, xp);
  });

  test('body sliders keep a history of changes', () async {
    final (store, prefs) = await _store();
    store.setProfile(_profile);
    store.setProfile(_profile); // no change, no new entry
    _now = _now.add(const Duration(days: 30));
    store.setProfile(_profile.copyWith(character: _profile.character.copyWith(fat: 40)));
    expect(store.bodyHistory.length, 2);
    expect(store.bodyHistory.last.character.fat, 40);
    expect(store.bodyHistory.last.at, '2026-12-21T10:00:00');
    expect(store.profile!.createdAt, '2026-11-21T10:00:00');
    expect(LogStore(prefs, clock: () => _now).bodyHistory.length, 2);
  });

  // ------------------------------------------------------------------- XP

  test('XP: sets (cap, criticals) and the first set of each session (D160); no streak', () async {
    final (store, _) = await _store(setUp: true);
    for (var i = 0; i < 12; i++) {
      logSet(store, _squat); // sets 11 and 12 give 0
    }
    int expected(Session s) => [
          for (final e in s.exercises)
            for (var n = 1; n <= e.sets; n++)
              xpForSet(setNumber: n, critical: isCritical(s.id, exerciseCatalog.groupKeyOf(e.exerciseId), n)), // one entry per move here
        ].fold(0, (a, b) => a + b);
    final sat = store.openSession!;
    expect(store.xpOfSession(sat), expected(sat) + xpFirstSetOfSession);
    expect(store.totalXp, expected(sat) + xpFirstSetOfSession);
    expect(store.groupXpToday('move:squat'), expected(sat));
    store.finishWorkout();

    // Training days in later weeks give no extra XP (D34).
    for (final d in [22, 23, 27, 30]) {
      _now = DateTime(2026, 11, d, 9);
      logSet(store, _bench);
      store.finishWorkout();
    }
    final s = store.sessions.values;
    expect(s.length, 5);
    expect(store.totalXp, s.fold(0, (a, x) => a + expected(x)) + s.length * xpFirstSetOfSession);
    for (final x in s) {
      expect(store.xpOfSession(x), expected(x) + xpFirstSetOfSession);
    }
  });

  test('keys of removed features and of the old app are not read (D35, D38-D41, D417)', () async {
    final (_, seeded) = await _store(old: true);
    final old = <String, Object>{for (final k in seeded.getKeys()) k: seeded.get(k)!};
    old.addAll({
      'gear_v1': '{"owned":["head.crown"],"equipped":{"head":"head.crown"}}',
      'achievements_v1': '{}',
      'chaos': true,
      'cel': true,
      'sound': true,
    });
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson()), ...old});
    final prefs = await SharedPreferences.getInstance();
    final store = LogStore(prefs, clock: () => _now);
    expect(store.profile, isNotNull);
    expect(store.history, isEmpty);
    expect(store.totalXp, 0);
    for (final MapEntry(:key, :value) in old.entries) {
      expect(prefs.get(key), value, reason: key);
    }
    for (final k in old.keys) {
      expect(store.backupJson(), isNot(contains('"$k"')), reason: k);
    }
  });

  test('backups: everything round-trips; old and broken files are refused (D421)', () async {
    final (store, _) = await _store(setUp: true);
    store.setProfile(_profile);
    logSet(store, _squat);
    store.finishWorkout();
    _now = _now.add(const Duration(days: 1));
    logSet(store, _bench); // an open session goes in the file too
    store.toggleFavorite(_bench);
    final backup = store.backupJson();
    final data = jsonDecode(backup) as Map;
    expect(data['version'], 9);
    expect(data.keys, containsAll(['profile_v1', 'body_history_v1', 'sessions_v4', 'open_session_v1', 'favorites_v1', 'my_gear_v1']));
    expect(data.containsKey('xp_events_v1'), isFalse);

    final (other, otherPrefs) = await _store(old: true); // old-app data on this phone
    await other.importBackup(backup);
    expect(other.profile!.classId, 'paladin');
    expect(other.sessions.length, 1);
    expect(other.started, isTrue);
    expect(other.bodyHistory.length, 1);
    expect(other.setsToday(_bench), 1);
    expect(other.favorites, {_bench});
    expect(other.totalXp, store.totalXp);
    expect(other.backupJson(), backup);
    expect(otherPrefs.getString('logs_v2'), _oldLogs); // the old keys are left alone
    for (final bad in [
      'not json',
      '{"some": "json"}',
      '{"app": "pumplex", "version": 3, "sessions_v3": {"x": 1}}',
      // A backup made by the old app (version 2).
      jsonEncode({
        'app': 'pumplex',
        'version': 2,
        'sessions': _oldSessions,
        'logs': jsonDecode(_oldLogs),
        'swaps': jsonDecode(_oldSwaps),
      }),
    ]) {
      await expectLater(other.importBackup(bad), throwsFormatException, reason: bad);
      expect(other.backupJson(), backup, reason: bad); // bad imports left data alone
    }
  });

  // -------------------------------------------------------------- widgets

  testWidgets('language switch (D68, D401): EN / RO on the profile body card, saved, every text changes', (t) async {
    _phone(t);
    final (store, prefs) = await _store(setUp: true);
    I18n.instance.useJson(langFiles, prefs: prefs);
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    await t.tap(find.byKey(const ValueKey('top-level')));
    await _frames(t);
    await t.tap(find.byKey(const ValueKey('lang-ro')));
    await _frames(t);
    expect(find.text('CREEAZĂ-ȚI PERSONAJUL'), findsOneWidget);
    expect(t.widget<Text>(find.byKey(const ValueKey('value-HEIGHT'))).data, contains(',')); // the Romanian decimal mark
    expect(prefs.getString(I18n.prefsKey), 'ro');
    await t.tap(find.byKey(const ValueKey('lang-en')));
    await _frames(t);
    expect(find.text('BUILD YOUR CHARACTER'), findsOneWidget);
    expect(prefs.getString(I18n.prefsKey), 'en');
    expect(t.takeException(), isNull);
  });

  testWidgets('old data: no upgrade scene, the setup opens and the old keys stay (D417)', (t) async {
    _phone(t);
    final (store, prefs) = await _store(old: true);
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    expect(find.text('CHARACTER · STEP 1 OF 2'), findsOneWidget);
    expect(prefs.getString('logs_v2'), _oldLogs);
  });

  testWidgets('first launch: WoW-style character screen, live sprite, 2 steps to plan day 1', (t) async {
    _phone(t);
    final pushes = _PushCounter();
    final (store, prefs) = await _store();
    await t.pumpWidget(MaterialApp(
      theme: pumplexTheme(Brightness.light),
      navigatorObservers: [pushes],
      home: GameShell(store: store),
    ));
    await _frames(t);
    expect(find.text('CHARACTER · STEP 1 OF 2'), findsOneWidget);
    expect(_spriteAsset(t), 'male/fat50_muscle50');
    expect(find.byKey(const ValueKey('menu-open')), findsNothing); // no menu on the first setup
    expect(find.byIcon(Icons.casino), findsNothing);
    expect(find.text('1.50 M · 2.00 M'), findsNothing); // only the current value
    expect(find.text('50 KG · 200 KG'), findsNothing);
    expect(find.textContaining('TAP THE HEAD'), findsNothing);
    expect(find.byKey(const ValueKey('head-outline')), findsOneWidget);
    expect(find.text('1.75 M'), findsOneWidget);
    expect(find.byKey(const ValueKey('slider-WEIGHT')), findsNothing); // in the profile (D401)

    await t.drag(find.byKey(const ValueKey('slider-MUSCLE')), const Offset(400, 0));
    await _frames(t, 4);
    expect(_spriteAsset(t), 'male/fat50_muscle100');
    await t.tap(find.byKey(const ValueKey('sex-female')));
    await _frames(t, 4);
    expect(_spriteAsset(t), 'female/fat50_muscle100');
    final short = t.getSize(find.byKey(const ValueKey('character-sprite')));
    await t.drag(find.byKey(const ValueKey('slider-HEIGHT')), const Offset(400, 0));
    await _frames(t, 8);
    final tall = t.getSize(find.byKey(const ValueKey('character-sprite')));
    expect(find.text('2.00 M'), findsOneWidget);
    expect(tall.height, greaterThan(short.height));
    // A height model (D64): more pixel rows, same width, not a scaled picture.
    expect(tall.width, short.width);
    expect(heightRows(100).length - heightRows(50).length, 4);
    expect(heightRows(0).length, spriteHeight - 4);
    expect(heightRows(100).where((y) => y == 19).length, 2); // the chest row repeated

    // Tap the head: the head editor (D212, S2d of docs/moodboard/head-editor/swipe.html).
    await t.tap(find.byKey(const ValueKey('creator-head')));
    await _frames(t, 30);
    expect(find.byKey(const ValueKey('head-stage')), findsOneWidget);
    expect(find.byKey(const ValueKey('head-outline')), findsNothing);
    expect(find.text('BUILD YOUR CHARACTER'), findsNothing);
    // The whole lifter with a ring on each part; the chips show the three picks.
    for (final k in ['beard', 'skin', 'hair']) {
      expect(find.byKey(ValueKey('head-ring-$k')), findsOneWidget);
      expect(find.byKey(ValueKey('head-chip-$k')), findsOneWidget);
    }
    expect(find.text('CROP'), findsOneWidget);
    // The editor draws its own lifter, only its own cell coloured (D211).
    final layers = t.widgetList<AtlasSprite>(find.byType(AtlasSprite)).map((a) => a.image).toList();
    expect(layers.whereType<PaletteAtlas>().every((a) => a.cell != null), isTrue);
    // Tap the hair, swipe: the next style, live.
    await t.tapAt(t.getCenter(find.byKey(const ValueKey('head-ring-hair'))));
    await _frames(t, 10);
    // No hint text (the SWIPE tag is gone); the hair chip is open.
    expect(find.byKey(const ValueKey('head-back')), findsOneWidget);
    await t.dragFrom(t.getCenter(find.byKey(const ValueKey('head-stage'))), const Offset(-150, 0));
    await _frames(t, 10);
    expect(find.text('MOHAWK'), findsOneWidget);
    expect(
        t.widgetList<AtlasSprite>(find.byType(AtlasSprite)).map((a) => a.image).whereType<PaletteAtlas>().map((a) => a.asset.split('/').last),
        contains('hair_mohawk.png'));
    // The whole card fits on the screen: nothing scrolls.
    final card = t.getRect(find.byKey(const ValueKey('body-card')));
    expect(card.bottom, lessThanOrEqualTo(t.view.physicalSize.height / t.view.devicePixelRatio));
    // BACK twice: the hair, the whole lifter, then the body card (D213).
    await t.tap(find.byKey(const ValueKey('head-back')));
    await _frames(t, 30);
    await t.tap(find.byKey(const ValueKey('head-back')));
    await _frames(t, 30);
    expect(find.text('BUILD YOUR CHARACTER'), findsOneWidget);

    expect(find.text('NEXT'), findsNothing);
    await t.tap(find.text('NEXT: CLASS')); // NEXT names the next screen (D65)
    await t.pump(const Duration(milliseconds: 200));
    // Mid-transition: both scenes are on screen (no blank frame).
    expect(find.text('BUILD YOUR CHARACTER'), findsOneWidget);
    expect(find.byKey(const ValueKey('class-card')), findsOneWidget);
    await _frames(t);
    expect(find.text('BUILD YOUR CHARACTER'), findsNothing);
    expect(find.text('CLASS · STEP 2 OF 2'), findsOneWidget);

    // Class select (D46): one big card; swipe it to change the class, both
    // ways and round and round. No class buttons, no freeze-frame card.
    final classCard = find.byKey(const ValueKey('class-card'));
    String shown() => t.widgetList<Text>(find.descendant(of: classCard, matching: find.byType(Text)))
        .map((w) => w.data).firstWhere((s) => gameClasses.any((c) => c.name.toUpperCase() == s))!;
    expect(find.byKey(const ValueKey('path-paladin')), findsNothing);
    expect(shown(), 'SCRAPPER');
    expect(find.text('NO GEAR'), findsOneWidget);
    // The card holds the name and the equipment only: no description (D63).
    expect({for (final w in t.widgetList<Text>(find.descendant(of: classCard, matching: find.byType(Text)))) w.data},
        {'SCRAPPER', 'NO GEAR'});
    await t.fling(classCard, const Offset(-300, 0), 1000); // swipe left: next
    await _frames(t, 10);
    expect(shown(), 'BARGAIN BRUISER');
    expect(find.byKey(const ValueKey('intro-card')), findsNothing);
    await t.fling(classCard, const Offset(300, 0), 1000); // swipe right: back
    await _frames(t, 10);
    await t.fling(classCard, const Offset(300, 0), 1000); // and round to the last one
    await _frames(t, 10);
    expect(shown(), 'CABLEMANCER');
    await t.fling(classCard, const Offset(-300, 0), 1000); // and round to the first
    await _frames(t, 10);
    expect(shown(), 'SCRAPPER');
    await t.tap(find.byKey(const ValueKey('class-dot-paladin')));
    await _frames(t, 10);
    expect(shown(), 'PLATE PALADIN');
    expect(find.text('LOTS OF FREE WEIGHTS'), findsOneWidget);
    expect(find.text('A barbell, a rack and a wall of plates.'), findsNothing); // no loadout
    expect(find.text('STRONGMAN'), findsNothing); // no tags
    expect(find.byKey(const ValueKey('intro-card')), findsNothing);
    // Difficulty (D47): a slider on the class step, the mode name on the right.
    // No titles in the view, no freeze-frame card.
    expect(find.text('CHOOSE YOUR PATH'), findsNothing);
    expect(find.text('HOW HARD DO YOU GO?'), findsNothing);
    t.widget<Slider>(find.byKey(const ValueKey('slider-DIFFICULTY'))).onChanged!(2);
    await _frames(t, 4);
    expect(find.text('SWEAT MODE'), findsOneWidget);
    expect(find.byKey(const ValueKey('intro-card')), findsNothing);
    // BACK returns to CHARACTER and keeps the class and mode.
    await t.tap(find.text('BACK'));
    await _frames(t, 10);
    expect(find.text('CHARACTER · STEP 1 OF 2'), findsOneWidget);
    await t.tap(find.text('NEXT: CLASS'));
    await _frames(t);
    expect(shown(), 'PLATE PALADIN');
    expect(find.text('SWEAT MODE'), findsOneWidget);
    await t.tap(find.text("LET'S GO!!!"));
    await _frames(t, 10);
    expect(find.text("LET'S\nGO!!!"), findsOneWidget); // the welcome burst: only LET'S GO (D65)
    expect(find.text('THE BAR IS WAITING.'), findsNothing);
    await _frames(t, 60);

    final saved = Profile.fromJson(jsonDecode(prefs.getString('profile_v1')!) as Map<String, dynamic>);
    expect(saved.character,
        const Character(sex: 'female', height: 100, muscle: 100, hairStyle: 'mohawk')); // one swipe in the head editor
    expect((saved.classId, saved.difficultyId, saved.areaId, saved.schemaVersion), ('paladin', 'sweat', 'gainsgard', 1));
    // The workout is home (D49). LET'S GO!!! built the plan (D402): HOME shows
    // plan day 1 and nothing is started.
    expect(store.started, isFalse);
    expect(store.plan!.days.length, 2); // Sweat: upper / lower
    expect(store.cardKey, store.plan!.days.first.id);
    expect(store.todayIds, store.plan!.days.first.exercises);
    expect(find.byKey(const ValueKey('complete-quest')), findsNothing);
    expect(find.byKey(const ValueKey('cancel-workout')), findsNothing);
    expect(find.textContaining('THIS WEEK'), findsNothing); // no streak (D34)
    expect(pushes.pushes, 1); // the home route
  });

  testWidgets('workout: LOG SET adds a working set, the trash takes one away (D229, D446)', (t) async {
    final (store, _) = await _openApp(t);
    expect(find.byKey(const ValueKey('world-object')), findsOneWidget); // the app opens on the workout
    expect(find.text('TRAIN'), findsNothing);
    expect(find.text('START TRAINING ▶'), findsNothing);
    expect(find.text('I WORKED 💪'), findsNothing);
    final firstCard = _cards(store).first;
    final first = store.variantFor(firstCard).id;
    expect(find.text('NO SETS YET'), findsNothing); // no sets on the card (D74): they show in the world

    final card = find.byKey(const ValueKey('dialogue-done'));
    await setReps(t);
    await t.tap(card);
    await _frames(t, 70); // level-up intro card
    // A tap on a level-up card only closes it; let it close by itself.
    Future<void> closeCard() async {
      if (find.byKey(const ValueKey('intro-card')).evaluate().isNotEmpty) {
        await t.pump(const Duration(milliseconds: 2700)); // a tap would only close it: wait
        await t.pump(const Duration(milliseconds: 80));
      }
    }

    for (var i = 0; i < 5; i++) {
      await closeCard();
      // Past the planned rows the open row is on the next exercise (D454).
      if (openExercise(t) != first) await _tapIn(t, first, 'set-more');
      await setReps(t);
      await t.tap(card);
      await t.pump(const Duration(milliseconds: 80));
    }
    await closeCard();
    await _frames(t, 20);
    expect(store.setsToday(first), 6);
    expect(section(first), findsOneWidget); // no targets: it stays
    await trashSet(t, 5, id: first); // the newest set
    await _frames(t, 70);
    expect(store.setsToday(first), 5);
    expect(find.textContaining('SETS · +'), findsNothing); // no set line on the card (D74)

    expect(find.text('KEEP GOING'), findsNothing); // no hub (D49)
    expect(store.openSession!.totalSets, 5);

    // The lifter profile (D59): today's session is the first page.
    await t.tap(find.byKey(const ValueKey('top-level')));
    await _frames(t, 20);
    // D395: past workouts are the WORKOUTS tab.
    await t.tap(find.byKey(const ValueKey('editor-tab-3')));
    await _frames(t, 20);
    // The running session is not a past session (Q40): it is not listed.
    expect(find.byKey(const ValueKey('profile-sessions')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('profile-sessions')), matching: find.textContaining('TODAY · ')), findsNothing);
    expect(find.text('BUILD YOUR CHARACTER'), findsNothing);
    await t.tap(find.byKey(const ValueKey('profile-back')));
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('profile-sessions')), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('workout: no tools, no add card; the hub and profile show no streak or milestones', (t) async {
    await _openApp(t);
    expect(find.text('THIS WEEK'), findsNothing);
    for (final k in ['tool-swap', 'tool-first', 'tool-skip', 'tool-remove', 'strip-add']) {
      expect(find.byKey(ValueKey(k)), findsNothing, reason: k);
    }
    expect(find.byKey(const ValueKey('exercise-counter')), findsNothing); // D277: no dots
    expect(find.byKey(const ValueKey('card-counter')), findsNWidgets(3)); // one per exercise (D441)
    expect(find.byKey(const ValueKey('world-object')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('workout (D48, D441): the exercises in one list; the world adds to the open one', (t) async {
    final (store, _) = await _openApp(t);
    final ids = store.todayIds; // 3 exercises (D82: only Today shows)
    final list = [for (final id in ids) exerciseCatalog.groupKeyOf(id)];
    for (var i = 0; i < ids.length; i++) {
      // No dots (D277) and no SUGGESTED label (D81). The x / y counter is in
      // the title row (D235).
      expect(find.descendant(of: section(ids[i]), matching: find.text('${i + 1} / ${ids.length}')), findsOneWidget);
    }
    expect(find.byKey(const ValueKey('today-dot-0')), findsNothing);
    expect(find.text('SUGGESTED'), findsNothing);
    // A scroll of the list changes no open row and moves nothing of the world.
    final before = t.getRect(find.byType(AreaScene));
    await t.drag(inSection(ids[0], 'exercise-title-area'), const Offset(0, -200));
    await _frames(t, 10);
    expect(openExercise(t), ids[0]);
    expect(t.getRect(find.byType(AreaScene)), before);
    // No tag row (D82): no class label, no difficulty, class, BODY PART or
    // star tags; the class shows in the outfit and the lifter profile.
    expect(find.byKey(const ValueKey('workout-filters')), findsNothing);
    expect(find.byKey(const ValueKey('class-label')), findsNothing);
    expect(find.text('PLATE PALADIN'), findsNothing);
    for (final k in ['filter-difficulty', 'filter-class', 'filter-body', 'filter-favorites']) {
      expect(find.byKey(ValueKey(k)), findsNothing, reason: k);
    }
    // No "+ CHALK" button by the dots any more: + ADD EXERCISE ends the list.
    expect(find.byKey(const ValueKey('filter-chalk')), findsNothing);
    expect(find.byKey(const ValueKey('today-open-chalk')), findsOneWidget);
    // No muscle / level / equipment line.
    expect(find.byKey(const ValueKey('exercise-info')), findsNothing);
    // The level and XP bar sits in the PUMPLEX bar.
    expect(find.byKey(const ValueKey('top-level')), findsOneWidget);
    await _tapIn(t, ids[1], 'set-row-0'); // the second one is open (D443)
    await _frames(t, 10);
    await setReps(t);
    await t.tap(find.byKey(const ValueKey('dialogue-done')));
    await _frames(t, 70);
    if (find.byKey(const ValueKey('intro-card')).evaluate().isNotEmpty) {
      await t.pump(const Duration(milliseconds: 4100)); // a tap would go through it: wait
      await _frames(t, 4);
    }
    expect((store.groupSetsToday(list[0]), store.groupSetsToday(list[1])), (0, 1));
    expect(t.widget<AreaScene>(find.byType(AreaScene)).count, 1); // the scene's marks (D461)
    expect(openExercise(t), ids[1]);
    expect(find.byKey(const ValueKey('suggested-line')), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('workout (D55): modifier chips pick the exercise of a move', (t) async {
    final (store, _) = await _openApp(t);
    // The Bench Press card joins Today and shows (D79).
    final bench = exerciseCatalog.byKey['move:bench press']!;
    final was = store.variantFor(bench).id;
    addCard(store, was);
    await _frames(t, 8);
    await _tapIn(t, was, 'set-row-0'); // open it
    await _frames(t, 8);
    expect(openExercise(t), was);
    expect(find.descendant(of: section(was), matching: find.text(store.variantFor(bench).name.toUpperCase())), findsOneWidget); // the title (D75)
    expect(find.byKey(const ValueKey('exercise-variant')), findsNothing); // no subtitle (D74)
    // The chips left the card (LAST TIME took their place): the EDIT sheet has them.
    expect(find.byKey(const ValueKey('mod-angle-Incline')), findsNothing);
    await _tapIn(t, was, 'today-edit');
    await _frames(t, 10);
    // Rows for equipment and angle; no Smith machine for a Paladin (greyed).
    expect(find.text('GEAR'), findsOneWidget);
    expect(find.text('ANGLE'), findsOneWidget);
    final angle = find.byKey(const ValueKey('mod-angle-Incline'));
    await t.ensureVisible(angle);
    await t.tap(angle);
    await _frames(t, 6);
    final picked = store.variantFor(bench);
    expect(picked.mods['angle'], 'Incline');
    await t.tapAt(const Offset(10, 10)); // the barrier closes the sheet
    await _frames(t, 10);
    expect(openExercise(t), picked.id);
    expect(find.descendant(of: openSection, matching: find.text(picked.name.toUpperCase())), findsOneWidget); // the picked exercise is the title (D75)
    // The world adds the set to the exercise picked.
    await setReps(t);
    await t.tap(find.byKey(const ValueKey('dialogue-done')));
    await _frames(t, 70);
    expect(store.setsToday(picked.id), 1);
    expect(store.groupSetsToday('move:bench press'), 1);
    expect(t.takeException(), isNull);
  });

  testWidgets('no star button (D190); a favorite no longer picks the variation', (t) async {
    final (store, _) = await _openApp(t);
    await _tapIn(t, store.todayIds[1], 'set-row-0'); // the second one is open
    await _frames(t, 10);
    final card = _cards(store)[1];
    expect(find.byKey(const ValueKey('favorite-star')), findsNothing);
    expect(find.byKey(const ValueKey('filter-favorites')), findsNothing);
    // The data stays, but variantFor ignores it: the rack default.
    final other = card.variants.firstWhere((v) => v.id != store.variantFor(card).id);
    final before = store.variantFor(card).id;
    store.toggleFavorite(other.id);
    expect(store.favorites, {other.id});
    expect(store.variantFor(card).id, before);
    expect(t.takeException(), isNull);
  });

  test('marks (D74): a spot holds the newest set on it; laps start again at the first spot', () {
    // 10 spots: sets 1-10 are lap 0; set 11 lands on spot 0 in lap 1.
    expect([for (var i = 0; i < 3; i++) markLap(i, 10, 10)], [0, 0, 0]);
    expect([for (var i = 0; i < 3; i++) markLap(i, 12, 10)], [1, 1, 0]);
    expect(markLap(0, 21, 10), 2);
    expect(markLap(5, 3, 10), 0); // no set there yet
  });

  testWidgets('D75: no TM; the workout keeps the card picked after leaving', (t) async {
    final (store, prefs) = await _openApp(t);
    expect(find.text('PUMPLEX'), findsWidgets); // drawn in layers
    expect(find.textContaining('™'), findsNothing);
    final second = store.variantFor(_cards(store)[1]).id;
    await _tapIn(t, second, 'set-row-0');
    await _frames(t, 10);
    expect(prefs.getString(LogStore.pickedCardKey), second); // the exercise (D82)
    // Leave and come back: a new app on the same data opens on that card.
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    expect(openExercise(t), second); // its row is open again (D458)
    expect(t.takeException(), isNull);
  });

  testWidgets('D74: many sets show their number in the world; chips have no numbers; difficulty card', (t) async {
    final (store, _) = await _openApp(t);
    final first = store.variantFor(_cards(store).first).id;
    for (var i = 0; i < 25; i++) {
      logSet(store, first);
    }
    await _frames(t, 10);
    await _tapIn(t, first, 'set-more'); // the scene follows the open row (D461)
    await _frames(t, 10);
    final spots = find.byKey(const ValueKey('scene-count'));
    if (store.profile!.areaId != 'arcade') {
      expect(spots, findsOneWidget);
      expect(find.descendant(of: spots, matching: find.text('25 SETS')), findsOneWidget);
      // Inside the screen, never cut off (D75).
      final r = t.getRect(spots);
      expect(r.left, greaterThanOrEqualTo(0));
      expect(r.right, lessThanOrEqualTo(t.view.physicalSize.width / t.view.devicePixelRatio));
    }
    // The class screen: the difficulty in a card with who it is for.
    await t.tap(find.byKey(const ValueKey('top-level')));
    await _frames(t, 20);
    await t.tap(find.byKey(const ValueKey('editor-tab-1')));
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('difficulty-card')), findsOneWidget);
    expect(find.text(difficulties[store.difficulty].line), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('profile (D394): BODY takes the space; the tabs switch; every change saves', (t) async {
    final (store, _) = await _openApp(t);
    for (final k in ['nav-hub', 'nav-history', 'nav-profile', 'menu-open']) {
      expect(find.byKey(ValueKey(k)), findsNothing, reason: k);
    }
    // A tap on the lifter is a TIP (D279), not the profile: the level bar opens it.
    await t.tap(find.byKey(const ValueKey('workout-character')));
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('profile')), findsNothing);
    await t.tap(find.byKey(const ValueKey('top-level')));
    await _frames(t, 20);
    // Full height: the workout is not on the screen; BACK on top, then the editor.
    expect(find.byKey(const ValueKey('profile')), findsOneWidget);
    expect(find.byKey(const ValueKey('world-object')), findsNothing);
    expect(find.byKey(const ValueKey('profile-back')), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-sessions')), findsNothing);
    expect(find.text('BUILD YOUR CHARACTER'), findsOneWidget);
    expect(find.text('NEXT'), findsNothing);
    expect(find.byKey(const ValueKey('profile-lifter')), findsNothing); // no lifter card (D62)
    expect(find.byKey(const ValueKey('body-card')), findsOneWidget); // BODY is a card (D63)
    // The tabs are the only switch (D394).
    await t.tap(find.byKey(const ValueKey('editor-tab-2')));
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('area-card')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('editor-tab-1')));
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('class-card')), findsOneWidget);
    await t.fling(find.byKey(const ValueKey('class-card')), const Offset(-300, 0), 1000);
    await _frames(t, 10);
    expect(store.profile!.classId, 'cablemancer'); // saved at once
    await t.tap(find.byKey(const ValueKey('editor-tab-0')));
    await _frames(t, 20);
    expect(find.text('BUILD YOUR CHARACTER'), findsOneWidget);
    final bodies = store.bodyHistory.length;
    await t.drag(find.byKey(const ValueKey('slider-WEIGHT')), const Offset(400, 0));
    await _frames(t, 4);
    expect(store.profile!.character.fat, 100); // saved when the drag ends
    expect(store.bodyHistory.length, bodies + 1);
    // WORKOUTS is a tab like the others.
    await t.tap(find.byKey(const ValueKey('editor-tab-3')));
    await _frames(t, 10);
    expect(find.byKey(const ValueKey('profile-sessions')), findsOneWidget);
    expect(find.byKey(const ValueKey('lifter-editor')), findsNothing);
    // BACK: the home.
    await t.tap(find.byKey(const ValueKey('profile-back')));
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('profile-sessions')), findsNothing);
    expect(find.byKey(const ValueKey('world-object')), findsOneWidget);
  });

  /// A store with three past days and a set today: 18 Nov (squat with kg
  /// and reps, bench with reps only, a move with no log), 20 Nov (bench),
  /// 5 Nov (one squat set).
  Future<LogStore> pastDays() async {
    Map<String, Object> day(List<Map<String, Object>> exercises) => {'exercises': exercises};
    SharedPreferences.setMockInitialValues({
      'profile_v1': jsonEncode(_profile.toJson()),
      'sessions_v4': v4(jsonEncode({
        '2026-11-05': day([
          {'exerciseId': _squat, 'sets': 1},
        ]),
        '2026-11-18': day([
          {
            'exerciseId': _squat,
            'sets': 2,
            'log': [
              {'kg': 60.0, 'reps': 8},
              {'kg': 62.5, 'reps': 6},
            ],
          },
          {
            'exerciseId': _bench,
            'sets': 2,
            'log': [
              {'reps': 10},
              {'reps': 9},
            ],
          },
          {'exerciseId': 'Pushups', 'sets': 3},
        ]),
        '2026-11-20': day([
          {'exerciseId': _bench, 'sets': 1},
        ]),
      })),
    });
    final store = LogStore(await SharedPreferences.getInstance(), clock: () => _now);
    expect(store.history.length, 3);
    logSet(store, _squat);
    store.finishWorkout(); // a workout finished today is a past session too
    return store;
  }

  String nameOf(String id) => displayName(exerciseCatalog.byId[id]!).toUpperCase();

  testWidgets('past sessions: a vertical list, newest first; a tap opens the day in full; back goes one level up', (t) async {
    _phone(t);
    final store = await pastDays();
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    await t.tap(find.byKey(const ValueKey('top-level')));
    await _frames(t);
    await t.tap(find.byKey(const ValueKey('editor-tab-3')));
    await _frames(t);
    expect(find.byKey(const ValueKey('session-card')), findsNothing); // no carousel
    // One under the other, newest first.
    final today = store.history.first.id; // a new session's id is its start time
    expect(today, '2026-11-21T10:00:00');
    final dates = [today, '2026-11-20', '2026-11-18', '2026-11-05'];
    final rows = [for (final d in dates) t.getRect(find.byKey(ValueKey('session-row-$d')))];
    for (var i = 1; i < rows.length; i++) {
      expect(rows[i].top, greaterThan(rows[i - 1].bottom), reason: dates[i]);
      expect(rows[i].left, closeTo(rows[0].left, 1));
    }
    Finder inRow(String d, Finder f) => find.descendant(of: find.byKey(ValueKey('session-row-$d')), matching: f);
    expect(inRow(today, find.textContaining('TODAY · ')), findsOneWidget);
    expect(inRow('2026-11-18', find.text('3 EX · 7 SETS')), findsOneWidget);
    expect(inRow('2026-11-18', find.text('+${store.xpOfSession(store.sessions['2026-11-18']!)} XP')), findsOneWidget);
    expect(inRow('2026-11-05', find.text('1 EX · 1 SET')), findsOneWidget);
    expect(inRow('2026-11-05', find.text('+${store.xpOfSession(store.sessions['2026-11-05']!)} XP')), findsOneWidget);

    // A tap opens the day: every exercise in order, with kg and reps.
    await t.tap(find.byKey(const ValueKey('session-row-2026-11-18')));
    await _frames(t);
    final detail = find.byKey(const ValueKey('session-detail'));
    expect(detail, findsOneWidget);
    expect(find.byKey(const ValueKey('profile-sessions')), findsNothing);
    Finder inDetail(Finder f) => find.descendant(of: detail, matching: f);
    final names = [_squat, _bench, 'Pushups'].map((id) => inDetail(find.textContaining(nameOf(id))).first).toList();
    for (var i = 1; i < names.length; i++) {
      expect(t.getRect(names[i]).top, greaterThan(t.getRect(names[i - 1]).top));
    }
    String line(String id, int i) => t.widget<Text>(find.descendant(of: find.byKey(ValueKey('set-line-$id-$i')), matching: find.byType(Text))).data!;
    expect(line(_squat, 0), 'SET 1 · 60 KG × 8 REPS');
    expect(line(_squat, 1), 'SET 2 · 62.5 KG × 6 REPS');
    expect(line(_bench, 0), 'SET 1 · 10 REPS');
    expect(find.byKey(const ValueKey('set-line-Pushups-0')), findsNothing); // no log: the set count only
    expect(inDetail(find.textContaining('${nameOf('Pushups')}  3')), findsOneWidget);
    expect(inDetail(find.text('+${store.xpOfSession(store.sessions['2026-11-18']!)} XP')), findsOneWidget);

    // BACK: the list; Android back from the list: the home.
    await t.tap(find.byKey(const ValueKey('profile-back')));
    await _frames(t);
    expect(find.byKey(const ValueKey('profile-sessions')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('session-row-2026-11-20')));
    await _frames(t);
    expect(find.byKey(const ValueKey('session-detail')), findsOneWidget);
    await t.binding.handlePopRoute(); // Android back: the day -> the list
    await _frames(t);
    expect(find.byKey(const ValueKey('profile-sessions')), findsOneWidget);
    await t.binding.handlePopRoute(); // the list -> the home (D397)
    await _frames(t);
    expect(find.byKey(const ValueKey('profile')), findsNothing);
    // The profile opens on BODY again.
    await t.tap(find.byKey(const ValueKey('top-level')));
    await _frames(t);
    expect(find.byKey(const ValueKey('body-card')), findsOneWidget);

    // The oldest day, one set with no log.
    await t.tap(find.byKey(const ValueKey('editor-tab-3')));
    await _frames(t);
    await t.scrollUntilVisible(find.byKey(const ValueKey('session-row-2026-11-05')), 100, scrollable: find.byType(Scrollable).last);
    await t.tap(find.byKey(const ValueKey('session-row-2026-11-05')));
    await _frames(t);
    expect(inDetail(find.textContaining('${nameOf(_squat)}  1')), findsOneWidget);
    expect(inDetail(find.text('+${store.xpOfSession(store.sessions['2026-11-05']!)} XP')), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-back')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('past sessions: two workouts of one day are two rows; the running one is not listed (D150, Q40)', (t) async {
    _phone(t);
    final (store, _) = await _store(setUp: true);
    logSet(store, _squat);
    store.finishWorkout();
    _now = _now.add(const Duration(hours: 2));
    logSet(store, _bench);
    logSet(store, _bench);
    store.finishWorkout();
    _now = _now.add(const Duration(hours: 1));
    logSet(store, _squat); // the running workout
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    await t.tap(find.byKey(const ValueKey('top-level')));
    await _frames(t);
    await t.tap(find.byKey(const ValueKey('editor-tab-3')));
    await _frames(t);
    final h = store.history;
    expect(h.length, 2);
    expect(h.map((s) => s.date).toSet(), {'2026-11-21'});
    final rows = [for (final s in h) t.getRect(find.byKey(ValueKey('session-row-${s.id}')))];
    expect(rows[1].top, greaterThan(rows[0].bottom)); // the newest first
    expect(find.byKey(ValueKey('session-row-${store.openSession!.id}')), findsNothing);
    // SESSION DETAIL opens the session by its id.
    await t.tap(find.byKey(ValueKey('session-row-${h.last.id}')));
    await _frames(t);
    final detail = find.byKey(const ValueKey('session-detail'));
    expect(find.descendant(of: detail, matching: find.textContaining('1 SET')), findsWidgets);
    expect(find.descendant(of: detail, matching: find.textContaining('TODAY · ')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('past sessions: no overflow on a 1080x2340 phone in Romanian with long names', (t) async {
    _phone(t);
    I18n.instance.useJson(langFiles, lang: 'ro');
    addTearDown(() => I18n.instance.useJson(langFiles));
    // The longest Romanian names, with kg and reps on every set.
    final long = [...exerciseCatalog.all]..sort((a, b) => displayName(b).length.compareTo(displayName(a).length));
    SharedPreferences.setMockInitialValues({
      'profile_v1': jsonEncode(_profile.toJson()),
      'sessions_v4': v4(jsonEncode({
        for (var d = 10; d <= 20; d++)
          '2026-11-$d': {
            'exercises': [
              for (final e in long.take(8))
                {
                  'exerciseId': e.id,
                  'sets': 10,
                  'log': [for (var i = 0; i < 10; i++) {'kg': 222.5, 'reps': 1000 + i}],
                },
            ],
          },
      })),
    });
    final store = LogStore(await SharedPreferences.getInstance(), clock: () => _now);
    expect(store.history.length, 11);
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    await t.tap(find.byKey(const ValueKey('top-level')));
    await _frames(t);
    await t.tap(find.byKey(const ValueKey('editor-tab-3')));
    await _frames(t);
    expect(t.takeException(), isNull);
    expect(find.descendant(of: find.byKey(const ValueKey('session-row-2026-11-20')), matching: find.text('8 EX · 80 DE SERII')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('session-row-2026-11-20')));
    await _frames(t);
    expect(t.takeException(), isNull);
    expect(find.descendant(of: find.byKey(const ValueKey('session-detail')), matching: find.textContaining(displayName(long.first).toUpperCase())), findsOneWidget);
    expect(find.text('SERIA 1 · 222,5 KG × 1000 REPETĂRI'), findsWidgets); // the Romanian decimal comma
    await t.drag(find.byKey(const ValueKey('session-detail-scroll')), const Offset(0, -3000));
    await _frames(t);
    expect(t.takeException(), isNull);
    final back = t.getRect(find.byKey(const ValueKey('profile-back')));
    expect(back.bottom, lessThanOrEqualTo(t.view.physicalSize.height / t.view.devicePixelRatio));
  });

  /// 40 past training days, newest 20 Nov.
  Future<LogStore> manyDays() async {
    final days = [for (var i = 0; i < 40; i++) dateKey(DateTime(2026, 11, 20).subtract(Duration(days: i)))];
    SharedPreferences.setMockInitialValues({
      'profile_v1': jsonEncode(_profile.toJson()),
      'sessions_v4': v4(jsonEncode({
        for (final d in days)
          d: {
            'exercises': [
              {'exerciseId': _squat, 'sets': 3},
              {'exerciseId': _bench, 'sets': 2},
            ],
          },
      })),
    });
    final store = LogStore(await SharedPreferences.getInstance(), clock: () => _now);
    expect(store.history.length, 40);
    return store;
  }

  Future<void> openSessions(WidgetTester t, LogStore store) async {
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    await t.tap(find.byKey(const ValueKey('top-level')));
    await _frames(t);
    await t.tap(find.byKey(const ValueKey('editor-tab-3')));
    await _frames(t);
  }

  /// The past-session rows fully inside the list's viewport.
  List<String> rowsInView(WidgetTester t) {
    final view = t.getRect(find.byKey(const PageStorageKey('sessions-list')));
    return [
      for (final e in find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key as ValueKey<String>).value.startsWith('session-row-')).evaluate())
        if (view.contains(t.getRect(find.byWidget(e.widget)).topLeft) && t.getRect(find.byWidget(e.widget)).bottom <= view.bottom)
          (e.widget.key as ValueKey<String>).value.substring('session-row-'.length),
    ];
  }

  testWidgets('past sessions: compact rows fill a 1080x2340 phone; BACK at the top, clear of the title and date', (t) async {
    for (final lang in ['en', 'ro']) {
      _phone(t);
      I18n.instance.useJson(langFiles, lang: lang);
      addTearDown(() => I18n.instance.useJson(langFiles));
      final store = await manyDays();
      await openSessions(t, store);
      expect(t.takeException(), isNull, reason: lang);
      final fit = rowsInView(t).length;
      expect(fit, inInclusiveRange(9, 13), reason: '$lang: $fit rows fit');
      final row = find.byKey(const ValueKey('session-row-2026-11-20'));
      expect(t.getRect(row).height, lessThan(52), reason: lang);
      expect(find.descendant(of: row, matching: find.text(lang == 'en' ? '2 EX · 5 SETS' : '2 EX · 5 SERII')), findsOneWidget);
      // BACK: above the list title, inside the screen.
      final screen = t.view.physicalSize / t.view.devicePixelRatio;
      final back = t.getRect(find.byKey(const ValueKey('profile-back')));
      final title = t.getRect(find.text(t2(lang, 'sessions.title').toUpperCase()));
      expect(back.bottom, lessThan(title.top), reason: lang);
      expect(back.right, lessThanOrEqualTo(screen.width), reason: lang);
      expect(back.top, greaterThanOrEqualTo(0));
      // The day in full: BACK clear of its title and its date.
      await t.tap(row);
      await _frames(t);
      final dayBack = t.getRect(find.byKey(const ValueKey('profile-back')));
      final detail = find.byKey(const ValueKey('session-detail'));
      final dayTitle = t.getRect(find.descendant(of: detail, matching: find.text(t2(lang, 'session.title').toUpperCase())));
      final date = t.getRect(find.descendant(of: detail, matching: find.textContaining(shortDate(DateTime(2026, 11, 20)).toUpperCase())).first);
      expect(dayBack.overlaps(dayTitle), isFalse, reason: lang);
      expect(dayBack.overlaps(date), isFalse, reason: lang);
      expect(dayBack.bottom, lessThan(dayTitle.top), reason: lang);
      expect(t.takeException(), isNull, reason: lang);
      await t.pumpWidget(const SizedBox());
      t.view.reset();
    }
  });

  testWidgets('past sessions: BACK from a day keeps the list where it was', (t) async {
    _phone(t);
    final store = await manyDays();
    await openSessions(t, store);
    await t.drag(find.byKey(const PageStorageKey('sessions-list')), const Offset(0, -900));
    await _frames(t);
    final before = rowsInView(t);
    expect(before, isNot(contains('2026-11-20'))); // scrolled down
    final opened = before[before.length ~/ 2];
    final top = t.getRect(find.byKey(ValueKey('session-row-$opened'))).top;
    await t.tap(find.byKey(ValueKey('session-row-$opened')));
    await _frames(t);
    expect(find.byKey(const ValueKey('session-detail')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('profile-back')));
    await _frames(t);
    expect(rowsInView(t), before);
    expect(t.getRect(find.byKey(ValueKey('session-row-$opened'))).top, closeTo(top, 1));
    // Android back from a day: the same.
    await t.tap(find.byKey(ValueKey('session-row-$opened')));
    await _frames(t);
    await t.binding.handlePopRoute();
    await _frames(t);
    expect(rowsInView(t), before);
    expect(t.takeException(), isNull);
  });

  testWidgets('WORKOUTS opens with the newest day first, after a day was opened too', (t) async {
    _phone(t);
    final store = await manyDays();
    await openSessions(t, store);
    await t.drag(find.byKey(const PageStorageKey('sessions-list')), const Offset(0, -600));
    await _frames(t);
    final opened = rowsInView(t).last;
    expect(opened, isNot('2026-11-20'));
    await t.tap(find.byKey(ValueKey('session-row-$opened')));
    await _frames(t);
    await t.tap(find.byKey(const ValueKey('profile-back')));
    await _frames(t);
    await t.tap(find.byKey(const ValueKey('profile-back')));
    await _frames(t);
    expect(find.byKey(const ValueKey('profile')), findsNothing);
    expect(find.text('LAST SESSION'), findsNothing);
    await t.tap(find.byKey(const ValueKey('top-level')));
    await _frames(t);
    await t.tap(find.byKey(const ValueKey('editor-tab-3')));
    await _frames(t);
    final rows = [for (final s in store.history.take(2)) t.getRect(find.byKey(ValueKey('session-row-${s.id}')))];
    expect(rows[1].top, greaterThan(rows[0].bottom));
  });

  testWidgets('LOAD BACKUP refuses an original-app file (version 2): a clear snack, no data change', (t) async {
    final (store, _) = await _openApp(t);
    logSet(store, _squat);
    final before = store.backupJson();
    var original = File('test/fixtures/original_backup.json').readAsStringSync();
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('pumplex/files'), (call) async => original);
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('pumplex/files'), null));
    await t.tap(find.byKey(const ValueKey('top-level')));
    await _frames(t);
    await t.tap(find.byKey(const ValueKey('editor-tab-3')));
    await _frames(t);
    await t.tap(find.byKey(const ValueKey('backup-load')));
    await _frames(t, 12);
    expect(find.byKey(const ValueKey('backup-replace-dialog')), findsNothing);
    expect(find.text(t2('en', 'backup.notBackup')), findsOneWidget);
    expect(store.backupJson(), before);
    expect(store.setsToday(_squat), 1);
    // Version 2 with no logs: refused too (D421).
    original = jsonEncode({'app': 'pumplex', 'version': 2, 'sessions': []});
    await _frames(t, 40); // the snack goes
    await t.tap(find.byKey(const ValueKey('backup-load')));
    await _frames(t, 12);
    expect(find.byKey(const ValueKey('backup-replace-dialog')), findsNothing);
    expect(find.text(t2('en', 'backup.notBackup')), findsOneWidget);
    expect(store.backupJson(), before);
  });

  testWidgets('3 quick LOG SET taps, the 2nd a level-up: 3 sets, the LEVEL burst takes no tap (D411)', (t) async {
    final (store, _) = await _openApp(t);
    final id = store.pickedCard!;
    _oneSetBeforeLevelUp(store, id);
    final sets = store.setsToday(id);
    final level = levelFor(store.totalXp).level;
    await t.pump();
    // Three rows to log: the planned ones are full (D454). In the store: ONE
    // MORE SET is not there before the last planned row (D447).
    for (var i = 0; i < 3; i++) {
      store.addPlannedSet(id);
    }
    await _frames(t, 100); // the list is still, no burst
    expect(openExercise(t), id);
    final log = find.byKey(const ValueKey('dialogue-done'));
    await setReps(t);
    await t.tap(log); // no level-up
    await t.pump(const Duration(milliseconds: 80));
    expect(levelFor(store.totalXp).level, level);
    await setReps(t);
    await t.tap(log); // the level-up
    await t.pump(const Duration(milliseconds: 80));
    expect(levelFor(store.totalXp).level, greaterThan(level));
    await setReps(t);
    await t.tap(log);
    await t.pump(const Duration(milliseconds: 80));
    expect(store.setsToday(id), sets + 3);
    await _frames(t, 100);
    expect(find.byKey(const ValueKey('level-burst')), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('a level-up shows the LEVEL burst, which goes by itself', (t) async {
    final (store, _) = await _openApp(t);
    await setReps(t);
    await t.tap(find.byKey(const ValueKey('dialogue-done'))); // first set: +50 and more
    await _frames(t, 30);
    final level = levelFor(store.totalXp).level;
    expect(level, greaterThan(1));
    expect(find.byKey(const ValueKey('level-burst')), findsOneWidget);
    expect(find.text('LEVEL $level'), findsOneWidget);
    // A line under it: a level-up line, or the new title on a title level (D96).
    final sub = isTitleLevel(level) ? I18n.instance.t('level.newTitle', {'title': levelTitle(level)}) : levelUpLines[level % 5];
    expect(find.text(sub.toUpperCase()), findsOneWidget);
    await _frames(t, 70);
    expect(find.byKey(const ValueKey('level-burst')), findsNothing);
    expect(find.byKey(const ValueKey('hub-gear')), findsNothing); // no gear (D38)
  });

  testWidgets('new character: the head editor fits a 360 x 780 dp phone, shadow included; no DONE, only BACK (D212, D213)', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    final (store, _) = await _store();
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    expect(find.text('CHARACTER · STEP 1 OF 2'), findsOneWidget);
    final bodyCard = t.getRect(find.byKey(const ValueKey('body-card')));
    await t.tap(find.byKey(const ValueKey('creator-head')));
    await _frames(t, 20);
    for (final part in [null, 'hair']) {
      if (part != null) {
        await t.tap(find.byKey(ValueKey('head-chip-$part')));
        await _frames(t, 10);
      }
      final card = t.getRect(find.byKey(const ValueKey('body-card')));
      expect(card.bottom + 8, lessThanOrEqualTo(780), reason: '$part: card $card');
      // Where the body card was, and all the height down to the bottom (owner, 4 Dec 2026).
      expect(card.top, bodyCard.top, reason: '$part');
      expect(card.height, greaterThan(bodyCard.height), reason: '$part');
      expect(card.bottom + 16, moreOrLessEquals(780, epsilon: 2), reason: '$part: card $card');
      expect(find.widgetWithText(BrutalButton, 'DONE'), findsNothing);
      for (final k in ['head-back', 'head-stage', 'head-chip-beard', 'head-chip-skin', 'head-chip-hair']) {
        final r = t.getRect(find.byKey(ValueKey(k)));
        expect(card.contains(r.topLeft) && card.contains(r.bottomRight - const Offset(0.01, 0.01)), isTrue, reason: '$part: $k at $r');
      }
      expect(find.byKey(const ValueKey('head-done')), findsNothing);
    }
    // The phone's back: the hair -> the whole lifter -> the setup body card, not out of the app (D213).
    await t.binding.handlePopRoute();
    await _frames(t, 10);
    expect(find.byKey(const ValueKey('head-stage')), findsOneWidget);
    await t.binding.handlePopRoute();
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('head-stage')), findsNothing);
    expect(find.text('CHARACTER · STEP 1 OF 2'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  group('head editor, S2d chips + spotlight (D212)', () {
    Future<LogStore> openHead(WidgetTester t) async {
      final (store, _) = await _openApp(t);
      await t.tap(find.byKey(const ValueKey('top-level')));
      await _frames(t);
      await t.tap(find.byKey(const ValueKey('creator-head')));
      await _frames(t, 20);
      return store;
    }

    Character me(LogStore s) => s.profile!.character;
    final stage = find.byKey(const ValueKey('head-stage'));
    Future<void> swipe(WidgetTester t, Offset by) async {
      await t.dragFrom(t.getCenter(stage), by);
      await _frames(t, 10);
    }

    Future<void> tapKey(WidgetTester t, String key, [bool at = false]) async {
      final f = find.byKey(ValueKey(key));
      // Rings let taps through to the lifter: tap the spot.
      at ? await t.tapAt(t.getCenter(f)) : await t.tap(f);
      await _frames(t, 10);
    }

    /// The open part: no tag on it, a tag on each other part.
    void isOpen(String? part) {
      for (final k in ['beard', 'skin', 'hair']) {
        expect(find.byKey(ValueKey('head-tag-$k')), part == null || k == part ? findsNothing : findsOneWidget, reason: '$k tag');
        expect(find.byKey(ValueKey('head-ring-$k')), part == null ? findsOneWidget : findsNothing, reason: '$k ring');
      }
      expect(find.byKey(const ValueKey('head-swipe')), findsNothing); // the owner: it looked tappable
    }

    testWidgets('tap the hair, swipe left / right: the style changes, round and round', (t) async {
      final store = await openHead(t);
      isOpen(null);
      expect(me(store).hairStyle, 'crop');
      await tapKey(t, 'head-ring-hair', true);
      isOpen('hair');
      await swipe(t, const Offset(-150, 0));
      expect(me(store).hairStyle, 'mohawk');
      expect(find.text('MOHAWK'), findsOneWidget); // the open chip: the style, then the colour
      expect(find.text('BROWN'), findsOneWidget);
      await swipe(t, const Offset(150, 0));
      await swipe(t, const Offset(150, 0));
      expect(me(store).hairStyle, 'buzz');
      await swipe(t, const Offset(150, 0));
      expect(me(store).hairStyle, 'pigtails'); // wraps round
      // A short, slow drag snaps back; a tap near the right edge steps to the next style.
      await t.timedDragFrom(t.getCenter(stage), const Offset(-30, 0), const Duration(milliseconds: 600));
      await _frames(t, 10);
      expect(me(store).hairStyle, 'pigtails');
      final r = t.getRect(stage);
      await t.tapAt(Offset(r.right - 10, r.center.dy));
      await _frames(t, 10);
      expect(me(store).hairStyle, 'buzz');
      expect(t.takeException(), isNull);
    });

    testWidgets('on the hair, an up / down swipe changes the colour; a slanted drag picks nothing', (t) async {
      final store = await openHead(t);
      await tapKey(t, 'head-chip-hair');
      isOpen('hair');
      await swipe(t, const Offset(0, -200));
      expect(me(store).hair, 'ginger');
      expect(me(store).hairStyle, 'crop');
      await swipe(t, const Offset(0, 200));
      await swipe(t, const Offset(0, 200));
      expect(me(store).hair, 'black');
      // Slanted and short: no direction yet, and not a tap either.
      await swipe(t, const Offset(20, 18));
      expect((me(store).hair, me(store).hairStyle), ('black', 'crop'));
      isOpen('hair');
      // The skin has no up / down: the swipe goes sideways.
      await tapKey(t, 'head-chip-skin');
      await swipe(t, const Offset(0, -200));
      expect(me(store).hair, 'black');
    });

    testWidgets('the beard has its own colour: up / down on a beard, never following the hair (D215)', (t) async {
      final store = await openHead(t);
      await tapKey(t, 'head-chip-beard');
      isOpen('beard');
      // No beard: nothing to colour, an up swipe picks nothing.
      while (me(store).facialHair != 'none') {
        await swipe(t, const Offset(150, 0));
      }
      final colour = me(store).beardColour;
      await swipe(t, const Offset(0, -200));
      expect((me(store).facialHair, me(store).beardColour), ('none', colour));
      // A beard: up / down is its colour, the hair stays.
      await swipe(t, const Offset(-150, 0));
      expect(me(store).facialHair, 'stubble');
      final hair = me(store).hair;
      await swipe(t, const Offset(0, -200));
      final beard = me(store).beardColour;
      expect(beard, hairIds[(hairIds.indexOf(colour) + 1) % hairIds.length]); // up is the next colour, as on the hair
      expect(me(store).hair, hair);
      expect(find.text(_tr('look.hair.$beard')), findsOneWidget); // the open chip: the beard, then its colour
      // The hair colour does not move the beard.
      await tapKey(t, 'head-tag-hair');
      await swipe(t, const Offset(0, 200));
      expect(me(store).hair, isNot(hair));
      expect(me(store).beardColour, beard);
      expect(t.takeException(), isNull);
    });

    testWidgets('every tag opens its part, the HAIR tag too (from the beard and from the skin)', (t) async {
      await openHead(t);
      // The HAIR tag sits on the hair (no circle, D218): a tap on it opens the hair.
      await t.tapAt(t.getCenter(find.byKey(const ValueKey('head-ring-hair'))));
      await _frames(t, 10);
      isOpen('hair');
      await t.tap(find.byKey(const ValueKey('head-back')));
      await _frames(t, 20);
      isOpen(null);
      for (final (from, to) in [('beard', 'hair'), ('skin', 'hair'), ('hair', 'beard'), ('hair', 'skin'), ('beard', 'skin'), ('skin', 'beard')]) {
        await tapKey(t, 'head-chip-$from');
        isOpen(from);
        await t.tap(find.byKey(ValueKey('head-tag-$to')), warnIfMissed: false);
        await _frames(t, 10);
        isOpen(to);
      }
    });

    testWidgets('tapping the skin while on the hair moves to the skin and keeps the hair', (t) async {
      final store = await openHead(t);
      // In the whole view a tap on the cheek opens the skin.
      await tapKey(t, 'head-ring-skin', true);
      isOpen('skin');
      await tapKey(t, 'head-chip-hair');
      await swipe(t, const Offset(-150, 0));
      expect(me(store).hairStyle, 'mohawk');
      await tapKey(t, 'head-tag-skin');
      isOpen('skin');
      expect(me(store).hairStyle, 'mohawk');
      await swipe(t, const Offset(-150, 0));
      expect(me(store).skin, 'tan');
      // BACK keeps the skin too (D213).
      await tapKey(t, 'head-back');
      isOpen(null);
      expect((me(store).skin, me(store).hairStyle), ('tan', 'mohawk'));
    });

    testWidgets('BACK keeps the open part, and so does a tap on the background (D213)', (t) async {
      final store = await openHead(t);
      await tapKey(t, 'head-chip-beard');
      isOpen('beard');
      expect(find.text('NO BEARD'), findsOneWidget);
      await swipe(t, const Offset(-150, 0));
      await swipe(t, const Offset(-150, 0));
      expect(me(store).facialHair, 'moustache');
      expect(find.text('MOUSTACHE'), findsOneWidget);
      await tapKey(t, 'head-back');
      isOpen(null);
      expect(me(store).facialHair, 'moustache');
      // Keep: the empty background above the hair.
      await tapKey(t, 'head-chip-hair');
      await swipe(t, const Offset(-150, 0));
      final r = t.getRect(stage);
      await t.tapAt(Offset(r.right - 50, r.top + 40));
      await _frames(t, 10);
      isOpen(null);
      expect(me(store).hairStyle, 'mohawk');
    });

    testWidgets('BACK steps back: a part, the whole lifter, then out; every change kept (D213)', (t) async {
      final store = await openHead(t);
      await tapKey(t, 'head-chip-hair');
      await swipe(t, const Offset(0, -200));
      await tapKey(t, 'head-chip-beard');
      await swipe(t, const Offset(150, 0));
      expect(me(store).facialHair, 'long'); // round from none
      expect(find.byKey(const ValueKey('head-done')), findsNothing);
      await tapKey(t, 'head-back');
      isOpen(null);
      await tapKey(t, 'head-back');
      expect(stage, findsNothing);
      expect(find.byKey(const ValueKey('head-outline')), findsOneWidget);
      expect((me(store).hair, me(store).facialHair), ('ginger', 'long'));
    });

    testWidgets('the chips switch parts; the open chip is wide', (t) async {
      await openHead(t);
      final whole = t.getSize(find.byKey(const ValueKey('head-chip-skin'))).width;
      for (final k in ['beard', 'skin', 'hair', 'beard']) {
        await tapKey(t, 'head-chip-$k');
        isOpen(k);
      }
      final open = t.getSize(find.byKey(const ValueKey('head-chip-beard'))).width;
      final closed = t.getSize(find.byKey(const ValueKey('head-chip-skin'))).width;
      expect(open, greaterThan(whole));
      expect(closed, lessThan(whole));
      expect(find.text('1/6'), findsNothing); // the beard chip is open: no count
      await tapKey(t, 'head-chip-skin');
      expect(find.text('1/6'), findsOneWidget); // the narrow beard chip
    });
  });

  for (final (w, dpr) in [(1080.0, 3.0), (1080.0, 2.75), (1440.0, 3.5)]) {
    testWidgets('the body card fits on a ${(w / dpr).round()} dp phone: sliders and head editor, shadow included (D212)',
        (t) async {
      await _openApp(t);
      t.view.physicalSize = Size(w, 2340 * w / 1080);
      t.view.devicePixelRatio = dpr;
      await _frames(t);
      await t.tap(find.byKey(const ValueKey('top-level')));
      await _frames(t);
      final screen = t.view.physicalSize.height / dpr;
      void fits(String what) {
        final card = t.getRect(find.byKey(const ValueKey('body-card')));
        expect(card.bottom + 8, lessThanOrEqualTo(screen), reason: '$what: card $card, screen $screen dp');
        for (final k in ['head-stage', 'head-chip-beard', 'head-chip-skin', 'head-chip-hair', 'head-back']) {
          final r = t.getRect(find.byKey(ValueKey(k)));
          expect(card.contains(r.topLeft) && card.contains(r.bottomRight - const Offset(0.01, 0.01)), isTrue, reason: '$what: $k at $r, card $card');
        }
      }

      final sliders = t.getRect(find.byKey(const ValueKey('body-card')));
      expect(sliders.bottom + 8, lessThanOrEqualTo(screen), reason: 'sliders: card $sliders, screen $screen dp');
      await t.tap(find.byKey(const ValueKey('creator-head')));
      await _frames(t, 30);
      fits('whole lifter');
      // The lifter view is big: about 294 x 349 dp on a 360 dp phone.
      final stage = t.getSize(find.byKey(const ValueKey('head-stage')));
      expect(stage.width, greaterThanOrEqualTo(290));
      expect(stage.height, greaterThanOrEqualTo(300), reason: 'stage $stage');
      expect(t.getSize(find.byKey(const ValueKey('head-chip-skin'))).height, greaterThanOrEqualTo(48));
      await t.tap(find.byKey(const ValueKey('head-chip-hair')));
      await _frames(t, 10);
      fits('hair');
      for (final k in ['beard', 'skin']) {
        final tag = t.getSize(find.byKey(ValueKey('head-tag-$k')));
        expect(tag.width >= 44 && tag.height >= 44, isTrue, reason: '$k tag $tag');
      }
    });
  }

  testWidgets('the phone back button goes one level up in the lifter profile; on the workout it leaves the app (D105)',
      (t) async {
    // What the app asks the phone: SystemNavigator.pop = leave the app.
    final calls = <String>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      calls.add(call.method);
      return null;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    bool left() => calls.contains('SystemNavigator.pop');

    await _openApp(t);
    await t.tap(find.byKey(const ValueKey('top-level'))); // the level bar opens the lifter profile too
    await _frames(t);
    expect(find.byKey(const ValueKey('lifter-editor')), findsOneWidget);

    // The head panel is one level under the editor: back closes it first.
    await t.tap(find.byKey(const ValueKey('creator-head')));
    await _frames(t);
    expect(find.byKey(const ValueKey('head-back')), findsOneWidget);
    // An open part first goes back to the whole lifter, then out (D213).
    await t.tap(find.byKey(const ValueKey('head-chip-hair')));
    await _frames(t);
    expect(find.byKey(const ValueKey('head-tag-skin')), findsOneWidget);
    await t.binding.handlePopRoute();
    await _frames(t);
    expect(find.byKey(const ValueKey('head-tag-skin')), findsNothing);
    expect(find.byKey(const ValueKey('head-back')), findsOneWidget);
    await t.binding.handlePopRoute();
    await _frames(t);
    expect(find.byKey(const ValueKey('head-back')), findsNothing);
    expect(find.byKey(const ValueKey('lifter-editor')), findsOneWidget);
    expect(left(), isFalse);

    // The editor -> the workout, still in the app.
    await t.binding.handlePopRoute();
    await _frames(t, 30);
    expect(find.byKey(const ValueKey('lifter-editor')), findsNothing);
    expect(find.byKey(const ValueKey('profile')), findsNothing);
    expect(left(), isFalse);

    // The workout is home: back leaves the app (D60).
    await t.binding.handlePopRoute();
    await _frames(t);
    expect(left(), isTrue);
  });

  testWidgets('the phone bars are hidden (D81): immersive sticky at start and again on resume', (t) async {
    final modes = <Object?>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemChrome.setEnabledSystemUIMode') modes.add(call.arguments);
      return null;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    hideSystemBars();
    await t.pump();
    expect(modes, ['SystemUiMode.immersiveSticky']);
    await _openApp(t);
    modes.clear();
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump();
    expect(modes, ['SystemUiMode.immersiveSticky']);
  });

  testWidgets('the BODY editor shows the saved body', (t) async {
    await _openApp(t);
    await t.tap(find.byKey(const ValueKey('top-level')));
    await _frames(t, 20);
    expect(find.text('BUILD YOUR CHARACTER'), findsOneWidget);
    final edit = t.widget<AtlasSprite>(find.descendant(of: find.byKey(const ValueKey('edit-lifter')), matching: find.byKey(const ValueKey('character-sprite'))));
    expect(edit.frame, spriteFrame(_profile.character));
    await t.pump(const Duration(seconds: 5));
  });

  for (final (b, lang) in [for (final b in Brightness.values) for (final l in I18n.languages) (b, l)]) {
    testWidgets('every scene renders on a phone ($b, $lang)', (t) async {
      _phone(t);
      I18n.instance.useJson(langFiles, lang: lang);
      final (store, _) = await _store(setUp: true);
      logSet(store, _squat);
      store.finishWorkout(); // a past session of today
      logSet(store, _squat); // and a running one
      await t.pumpWidget(MaterialApp(theme: pumplexTheme(b), home: GameShell(store: store)));
      await _frames(t);
      Future<void> tapAndSettle(Finder f) async {
        await t.tap(f);
        await _frames(t);
        expect(t.takeException(), isNull);
      }

      // The profile (D394): open a past workout in full, back to the list,
      // back to the workout.
      await tapAndSettle(find.byKey(const ValueKey('top-level')));
      await tapAndSettle(find.byKey(const ValueKey('editor-tab-3')));
      await tapAndSettle(find.byKey(ValueKey('session-row-${store.history.first.id}')));
      await tapAndSettle(find.byKey(const ValueKey('profile-back')));
      await tapAndSettle(find.byKey(const ValueKey('profile-back')));
      // The tabs: CLASS, then AREA, then BODY again.
      await tapAndSettle(find.byKey(const ValueKey('top-level')));
      await tapAndSettle(find.byKey(const ValueKey('editor-tab-1')));
      await tapAndSettle(find.byKey(const ValueKey('class-dot-bruiser')));
      await tapAndSettle(find.byKey(const ValueKey('editor-tab-2')));
      await tapAndSettle(find.byKey(const ValueKey('area-dot-arcade')));
      await tapAndSettle(find.byKey(const ValueKey('editor-tab-0')));
      expect(find.byKey(const ValueKey('body-card')), findsOneWidget);
      // The remove dialog (D82), with its longest texts: KEEP closes it.
      await tapAndSettle(find.byKey(const ValueKey('profile-back')));
      // REMOVE is only in the EDIT sheet (D165).
      await tapAndSettle(find.byKey(const ValueKey('today-edit')));
      await t.ensureVisible(find.byKey(const ValueKey('edit-remove')));
      await tapAndSettle(find.byKey(const ValueKey('edit-remove')));
      await tapAndSettle(find.byKey(const ValueKey('today-remove-cancel')));
      expect((store.profile!.classId, store.profile!.areaId), ('bruiser', 'arcade'));
      expect(find.byKey(const ValueKey('world-object')), findsOneWidget); // the workout is home (D49)
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('scenes cross-fade with a camera zoom, never a blank frame', (t) async {
    var scene = 0;
    late StateSetter set;
    await t.pumpWidget(MaterialApp(
      home: StatefulBuilder(builder: (context, s) {
        set = s;
        return SceneSwitcher(scene: scene, motion: Motion.zoomIn, child: Text('scene $scene'));
      }),
    ));
    set(() => scene = 1);
    for (var ms = 0; ms < sceneDuration.inMilliseconds; ms += 60) {
      await t.pump(const Duration(milliseconds: 60));
      expect(find.text('scene 0').evaluate().isNotEmpty || find.text('scene 1').evaluate().isNotEmpty, isTrue);
    }
    await t.pump(const Duration(milliseconds: 100));
    expect(find.text('scene 0'), findsNothing);
    expect(find.text('scene 1'), findsOneWidget);
  });

  // ------------------------------------------------- backup buttons, import

  // Made by `node tools/import_original.mjs test/fixtures/original_backup.json
  // test/fixtures/original_import.json` (no --into: no profile). Version 7.
  final scriptFile = File('test/fixtures/original_import.json').readAsStringSync();

  /// A version-9 file with the training days of [scriptFile].
  String scriptDays() => jsonEncode({
        'app': 'pumplex',
        'version': 9,
        'profile_v1': _profile.toJson(),
        'sessions_v4': jsonDecode(v4(jsonEncode((jsonDecode(scriptFile) as Map)['sessions_v3']))),
      });

  test('the import script\'s file (version 7) is refused and changes nothing (D421)', () async {
    final (store, prefs) = await _store(setUp: true);
    store.toggleFavorite(_squat);
    store.toggleGear('cable');
    logSet(store, _squat);
    Map<String, Object?> all() => {for (final k in prefs.getKeys()) k: prefs.get(k)};
    final before = all();
    await expectLater(store.importBackup(scriptFile), throwsFormatException);
    expect(all(), before);
    expect(store.setsToday(_squat), 1);
  });

  test('the days of the import script in a version-9 file: all sets, logs and XP', () async {
    final (store, _) = await _store(setUp: true);
    await store.importBackup(scriptDays());
    expect(store.openSession, isNull);
    // The owner's file: 9 training days, 175 sets, every id in the list.
    expect(store.history.length, 9);
    expect(store.history.fold(0, (a, s) => a + s.totalSets), 175);
    for (final s in store.history) {
      for (final e in s.exercises) {
        expect(exerciseCatalog.byId[e.exerciseId], isNotNull, reason: e.exerciseId);
        expect(e.log.length, e.sets);
      }
    }
    // 11 Nov: Bench 5 × 72 kg × 5, saved as typed.
    final bench = store.history.last.exercises.first;
    expect((store.history.last.date, bench.exerciseId, bench.sets), ('2026-11-11', _bench, 5));
    expect(bench.log.first, const SetLog(kg: 72, reps: 5, kgTyped: true, repsTyped: true));
    // XP by the normal rules: each day's sets plus the first-set bonus.
    final xp = store.history.fold(0, (a, s) => a + store.xpOfSession(s));
    expect(store.totalXp, xp);
    expect(xp, greaterThan(9 * xpFirstSetOfSession));
  });

  test('a backup replaces everything', () async {
    final (store, _) = await _store(setUp: true);
    store.toggleFavorite(_squat);
    final file = jsonDecode(store.backupJson()) as Map<String, dynamic>;
    file['favorites_v1'] = <String>[];
    file['profile_v1'] = {...file['profile_v1'] as Map, 'difficultyId': 'pain'};
    logSet(store, _squat); // not in the file: it goes
    await store.importBackup(jsonEncode(file));
    expect(store.favorites, isEmpty);
    expect(store.profile!.difficultyId, 'pain');
    expect(store.started, isFalse);
    expect(store.totalXp, 0);
  });

  testWidgets('SAVE BACKUP and LOAD BACKUP sit under the past workouts', (t) async {
    final (store, _) = await _openApp(t);
    final saved = _fakeSaveDialog(true);
    String? open = scriptDays();
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('pumplex/files'), (call) async {
      if (call.method == 'saveText') {
        saved.add((call.arguments as Map)['content'] as String);
        return true;
      }
      return open;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('pumplex/files'), null));
    await t.tap(find.byKey(const ValueKey('top-level')));
    await _frames(t);
    await t.tap(find.byKey(const ValueKey('editor-tab-3')));
    await _frames(t);
    final list = t.getRect(find.byKey(const ValueKey('profile-sessions')));
    final save = t.getRect(find.byKey(const ValueKey('backup-save')));
    final load = t.getRect(find.byKey(const ValueKey('backup-load')));
    expect(save.top, greaterThan(list.bottom));
    expect(load.top, greaterThan(save.bottom));
    expect(save.right, lessThanOrEqualTo(t.view.physicalSize.width / t.view.devicePixelRatio));
    expect(t.takeException(), isNull); // no overflow
    // SAVE: the backup file.
    await t.tap(find.byKey(const ValueKey('backup-save')));
    await _frames(t, 12);
    expect(saved, [store.backupJson()]);
    expect(find.text('BACKUP SAVED.'), findsOneWidget);
    // LOAD, then back out: nothing changes.
    await t.tap(find.byKey(const ValueKey('backup-load')));
    await _frames(t, 12);
    expect(find.textContaining('IT REPLACES ALL THE DATA ON THIS PHONE'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('backup-replace-cancel')));
    await _frames(t, 12);
    expect(store.history, isEmpty);
    // LOAD and confirm.
    await t.tap(find.byKey(const ValueKey('backup-load')));
    await _frames(t, 12);
    await t.tap(find.byKey(const ValueKey('backup-replace-confirm')));
    await _frames(t, 12);
    expect(store.history.length, 9);
    expect(store.profile, isNotNull);
    expect(find.text('BACKUP LOADED.'), findsOneWidget);
    // A file that is not a backup.
    open = '{"some": "json"}';
    await t.ensureVisible(find.byKey(const ValueKey('backup-load')));
    await t.tap(find.byKey(const ValueKey('backup-load')));
    await _frames(t, 12);
    expect(find.byKey(const ValueKey('backup-replace-dialog')), findsNothing);
    expect(find.text('NOT A PUMPLEX BACKUP. NOTHING CHANGED.'), findsOneWidget);
    // No file picked.
    await _frames(t, 100); // the snack of the last load goes: it covers the lower buttons
    open = null;
    await t.ensureVisible(find.byKey(const ValueKey('backup-load')));
    await t.tap(find.byKey(const ValueKey('backup-load')));
    await _frames(t, 12);
    expect(find.text('NO FILE PICKED. NOTHING CHANGED.'), findsOneWidget);
  });

  testWidgets('a backup with a profile asks to replace all the data', (t) async {
    final (store, _) = await _openApp(t);
    logSet(store, _squat);
    final file = store.backupJson();
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('pumplex/files'), (call) async => file);
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('pumplex/files'), null));
    await t.tap(find.byKey(const ValueKey('top-level')));
    await _frames(t);
    await t.tap(find.byKey(const ValueKey('editor-tab-3')));
    await _frames(t);
    await t.tap(find.byKey(const ValueKey('backup-load')));
    await _frames(t, 4);
    expect(find.textContaining('IT REPLACES ALL THE DATA ON THIS PHONE'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('backup-replace-confirm')));
    await _frames(t, 4);
    expect(store.setsToday(_squat), 1);
    expect(find.text('BACKUP LOADED.'), findsOneWidget);
  });
}

/// The i18n lookup, for tests whose WidgetTester is named t.
String _tr(String key) => t(key);
