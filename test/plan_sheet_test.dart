// The PLAN sheet (kinds, add / remove, moves by CHALK and the EDIT sheet, BUILD A PLAN) and the setup
// summary's GOT A PLAN? choice.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/content.dart';
import 'package:gym_app/game/plan.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/pumplex.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/chalk.dart' show chalkWordsOfExercise;
import 'package:gym_app/views/plan_sheet.dart';
import 'open_chalk_helper.dart';
import 'package:gym_app/views/exercise_edit.dart';
import 'package:gym_app/views/forge.dart' show ArcadeKeyboard, showForge;
import 'fixtures/started.dart';

const _profile = Profile(
  character: Character(sex: 'female', height: 80, muscle: 100, fat: 0),
  classId: 'paladin',
  difficultyId: 'sweat',
  areaId: 'gainsgard',
);

Future<void> _frames(WidgetTester t, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

void _phone(WidgetTester t, {double w = 1080, double h = 2340, double dpr = 2.75}) {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = dpr;
  addTearDown(t.view.reset);
}

Future<LogStore> _store({bool profile = true}) async {
  SharedPreferences.setMockInitialValues({if (profile) 'profile_v1': jsonEncode(_profile.toJson())});
  return LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
}

/// Opens the sheet over a bare app; [result] gets what it returns.
Future<void> _open(WidgetTester t, LogStore store,
    {Plan? initial, double scale = 1, void Function(Plan?)? result, String? openDay}) async {
  await t.pumpWidget(MaterialApp(
    theme: pumplexTheme(Brightness.light),
    builder: (c, child) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)), child: child!),
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            key: const ValueKey('open'),
            onPressed: () async {
              final r = await showPlanSheet(context, store, initial: initial, openDay: openDay);
              result?.call(r);
            },
            child: const Text('open'),
          ),
        ),
      ),
    ),
  ));
  await t.tap(find.byKey(const ValueKey('open')));
  await _frames(t, 12);
}

Future<void> _tap(WidgetTester t, String key) async {
  final f = find.byKey(ValueKey(key));
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await _frames(t, 6);
}


/// Taps a trash and says REMOVE in the dialog.
Future<void> _trash(WidgetTester t, String key) async {
  await _tap(t, key);
  expect(find.byKey(const ValueKey('plan-confirm-dialog')), findsOneWidget);
  await t.tap(find.byKey(const ValueKey('plan-confirm-confirm')));
  await _frames(t, 6);
}
Future<void> _done(WidgetTester t) => _tap(t, 'plan-done');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() {
    I18n.instance.useJson(langFiles);
    forgetPlanOpenDay();
  });

  testWidgets('ADD DAY: an open day, no kind, DAY n; a kind keeps it open; the kind again clears it', (t) async {
    _phone(t);
    final store = await _store();
    Plan? got;
    await _open(t, store, initial: Plan(const [PlanDay(id: 'd1', kind: 'push', exercises: ['Barbell_Squat'])]), result: (p) => got = p);
    expect(find.byKey(const ValueKey('plan-pick-0-push')), findsNothing); // a saved day starts closed
    await _tap(t, 'plan-add');
    expect(find.text('DAY 2'), findsOneWidget);
    expect(find.text('0 MOVES'), findsOneWidget);
    expect(find.byKey(const ValueKey('plan-pick-1-legs')), findsOneWidget); // open
    expect(find.byKey(const ValueKey('plan-add-move-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('plan-move-1-0')), findsNothing); // no moves from a kind
    await _tap(t, 'plan-pick-1-legs');
    expect(find.text('LEG DAY'), findsWidgets);
    expect(find.byKey(const ValueKey('plan-pick-1-legs')), findsOneWidget); // still open
    expect(find.byKey(const ValueKey('plan-move-1-0')), findsNothing);
    await _tap(t, 'plan-pick-1-pull');
    await _tap(t, 'plan-pick-1-pull'); // again: no kind
    expect(find.text('DAY 2'), findsOneWidget);
    expect(find.byKey(const ValueKey('plan-preset-ppl')), findsNothing); // no presets
    await _done(t);
    expect(got!.days.map((d) => d.kind), ['push', null]);
    expect(got!.days[1].exercises, isEmpty);
    expect(got!.days[0].exercises, ['Barbell_Squat']);
  });

  testWidgets('a new plan starts with one open empty day', (t) async {
    _phone(t);
    final store = await _store();
    await _open(t, store);
    expect(find.text('DAY 1'), findsOneWidget);
    expect(find.byKey(const ValueKey('plan-add-move-0')), findsOneWidget);
  });

  testWidgets('add and remove keep 1..7 days; no NO PLAN button', (t) async {
    _phone(t);
    final store = await _store();
    Plan? got;
    await _open(t, store, initial: Plan(const [PlanDay(id: 'd1', kind: 'full')]), result: (p) => got = p);
    for (var i = 0; i < 10; i++) {
      if (find.byKey(const ValueKey('plan-add')).evaluate().isEmpty) break;
      await _tap(t, 'plan-add');
    }
    expect(find.byKey(const ValueKey('plan-day-6')), findsOneWidget);
    expect(find.byKey(const ValueKey('plan-day-7')), findsNothing);
    expect(find.byKey(const ValueKey('plan-add')), findsNothing); // 7 days: no add
    for (var i = 0; i < 6; i++) {
      await _trash(t, 'plan-remove-0');
    }
    expect(find.byKey(const ValueKey('plan-day-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('plan-day-1')), findsNothing);
    await _done(t);
    expect(got!.days, hasLength(1));
    expect(find.byKey(const ValueKey('plan-none')), findsNothing);
    expect(find.text('NO PLAN'), findsNothing);
  });

  testWidgets('every day can go: hint shows, DONE gives 0 days, ADD DAY and BUILD A PLAN work from 0', (t) async {
    _phone(t);
    final store = await _store();
    Plan? got;
    await _open(t, store, initial: Plan(const [PlanDay(id: 'd1', kind: 'full')]), result: (p) => got = p);
    expect(find.byKey(const ValueKey('plan-no-days')), findsNothing);
    await _trash(t, 'plan-remove-0');
    expect(find.byKey(const ValueKey('plan-day-0')), findsNothing);
    expect(find.byKey(const ValueKey('plan-no-days')), findsOneWidget);
    await _tap(t, 'plan-add');
    expect(find.byKey(const ValueKey('plan-day-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('plan-no-days')), findsNothing);
    await _trash(t, 'plan-remove-0');
    await _tap(t, 'plan-build');
    // No days: no dialog; the days are built.
    expect(find.byKey(const ValueKey('plan-confirm-dialog')), findsNothing);
    expect(find.byKey(const ValueKey('plan-day-0')), findsOneWidget);
    for (var i = 0; i < 2; i++) {
      await _trash(t, 'plan-remove-0');
    }
    await _done(t);
    expect(got, isNotNull);
    expect(got!.days, isEmpty);
  });

  group('BUILD A PLAN and day names (D166-D173)', () {
    final two = Plan(const [
      PlanDay(id: 'a', kind: 'push', exercises: ['Barbell_Squat']),
      PlanDay(id: 'b', kind: 'pull', exercises: ['Barbell_Squat']),
    ]);

    testWidgets('BUILD A PLAN is in the title row, no paste chip; the weekdays line shows', (t) async {
      _phone(t);
      final store = await _store();
      await _open(t, store, initial: two);
      expect(find.byKey(const ValueKey('plan-paste')), findsNothing);
      expect(find.text('PASTE MY LIST'), findsNothing);
      final build = find.byKey(const ValueKey('plan-build'));
      expect(build, findsOneWidget);
      expect(find.descendant(of: build, matching: find.text('BUILD A PLAN')), findsOneWidget);
      expect((t.getCenter(build).dy - t.getCenter(find.text('YOUR PLAN')).dy).abs(), lessThan(1));
      expect(find.text('NO WEEKDAYS. TRAIN AS OFTEN AS YOU CAN.'), findsOneWidget);
    });

    testWidgets('with days: the dialog asks; KEEP keeps them; REPLACE builds days', (t) async {
      _phone(t);
      final store = await _store();
      Plan? got;
      await _open(t, store, initial: two, result: (p) => got = p);
      await _tap(t, 'plan-build');
      expect(find.byKey(const ValueKey('plan-confirm-dialog')), findsOneWidget);
      expect(find.text('REPLACE YOUR PLAN?'), findsOneWidget);
      expect(find.text('ALL DAYS GO.'), findsOneWidget);
      await _tap(t, 'plan-confirm-cancel');
      expect(find.byKey(const ValueKey('plan-confirm-dialog')), findsNothing);
      expect([for (final d in (store.plan ?? two).days) d.id], ['a', 'b']);
      expect(find.byKey(const ValueKey('plan-day-1')), findsOneWidget);
      await _tap(t, 'plan-build');
      await _tap(t, 'plan-confirm-confirm');
      await _done(t);
      final want = starterCycle('paladin', difficultyIndex('sweat'), fits: store.fitsMyGear);
      expect([for (final d in got!.days) d.exercises], [for (final d in want) d.exercises]);
      expect(got!.days.every((d) => d.exercises!.isNotEmpty), isTrue);
    });

    testWidgets('with no days: no dialog, the days are built', (t) async {
      _phone(t);
      final store = await _store();
      Plan? got;
      await _open(t, store, result: (p) => got = p);
      await _tap(t, 'plan-build');
      expect(find.byKey(const ValueKey('plan-confirm-dialog')), findsNothing);
      await _done(t);
      expect(got!.days.every((d) => d.exercises!.isNotEmpty), isTrue);
      expect(got!.days.length, greaterThanOrEqualTo(2));
    });

    testWidgets('autoBuild presses BUILD A PLAN at once', (t) async {
      _phone(t);
      final store = await _store();
      await t.pumpWidget(MaterialApp(
        theme: pumplexTheme(Brightness.light),
        home: Scaffold(body: PlanSheet(store: store, initial: Plan(const []), autoBuild: true)),
      ));
      await _frames(t, 6);
      expect(find.byKey(const ValueKey('plan-day-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('plan-confirm-dialog')), findsNothing);
    });

    testWidgets('BUILD A PLAN is off while a workout is open', (t) async {
      _phone(t);
      final store = await _store();
      startWorkout(store, ['Barbell_Squat']);
      expect(store.started, isTrue);
      await _open(t, store, initial: two);
      await t.tap(find.byKey(const ValueKey('plan-build')), warnIfMissed: false);
      await _frames(t, 6);
      expect(find.byKey(const ValueKey('plan-confirm-dialog')), findsNothing);
      expect(find.byKey(const ValueKey('plan-day-1')), findsOneWidget);
      expect(t.widget<Opacity>(find.descendant(of: find.byKey(const ValueKey('plan-build')), matching: find.byType(Opacity)).first).opacity, lessThan(1));
    });

    testWidgets('a day with no name shows DAY n by place', (t) async {
      _phone(t);
      final store = await _store();
      await _open(t, store, initial: two);
      expect(find.byKey(const ValueKey('plan-label-0')), findsOneWidget);
      expect(t.widget<Text>(find.byKey(const ValueKey('plan-label-0'))).data, 'DAY 1');
      expect(t.widget<Text>(find.byKey(const ValueKey('plan-label-1'))).data, 'DAY 2');
    });

    testWidgets('a tap on the name opens the app keyboard; OK saves; empty goes back to DAY n', (t) async {
      _phone(t);
      final store = await _store();
      Plan? got;
      await _open(t, store, initial: two, result: (p) => got = p);
      await _tap(t, 'plan-name-0');
      expect(find.byType(ArcadeKeyboard), findsOneWidget);
      for (final k in ['A', 'B']) {
        await t.tap(find.byKey(ValueKey('key-$k')));
        await _frames(t, 2);
      }
      await t.tap(find.byKey(const ValueKey('key-ok')));
      await _frames(t, 12);
      expect(find.byType(ArcadeKeyboard), findsNothing);
      expect(t.widget<Text>(find.byKey(const ValueKey('plan-label-0'))).data, 'AB');
      // Empty: back to the default.
      await _tap(t, 'plan-name-0');
      for (var i = 0; i < 2; i++) {
        await t.tap(find.byKey(const ValueKey('key-del')));
        await _frames(t, 2);
      }
      await t.tap(find.byKey(const ValueKey('key-ok')));
      await _frames(t, 12);
      expect(t.widget<Text>(find.byKey(const ValueKey('plan-label-0'))).data, 'DAY 1');
      await _done(t);
      expect(got!.days.first.name, isNull);
    });
  });

  testWidgets('openDay: only that day shows its moves, the others are collapsed (D149)', (t) async {
    _phone(t);
    final store = await _store();
    await _open(t, store,
        initial: Plan(const [
          PlanDay(id: 'd1', kind: 'push', exercises: ['Barbell_Squat']),
          PlanDay(id: 'd2', kind: 'pull', exercises: ['Barbell_Squat']),
          PlanDay(id: 'd3', kind: 'legs', exercises: ['Barbell_Squat']),
        ]),
        openDay: 'd2');
    expect(find.byKey(const ValueKey('plan-add-move-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('plan-add-move-0')), findsNothing);
    expect(find.byKey(const ValueKey('plan-add-move-2')), findsNothing);
  });

  /// The first CHALK "+" on the screen (CHALK opened with words, so it
  /// shows results): taps it, returns the exercise id it added.
  Future<String> chalkPlus(WidgetTester t) async {
    final add = find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key as ValueKey<String>).value.startsWith('chalk-result-add-'));
    final id = (t.widget(add.first).key as ValueKey<String>).value.substring('chalk-result-add-'.length);
    await t.ensureVisible(add.first);
    await t.pump();
    await t.tap(add.first);
    await _frames(t, 6);
    return id;
  }

  testWidgets('ADD EXERCISE opens CHALK; its "+" adds to this day, not to Today; DONE closes', (t) async {
    _phone(t);
    final store = await _store();
    Plan? got;
    await _open(t, store, initial: Plan(const [PlanDay(id: 'd1', exercises: [])]), result: (p) => got = p);
    await _tap(t, 'plan-kind-0');
    expect(find.text('ADD EXERCISE'), findsOneWidget);
    // CHALK opens fresh (D143); the words are put back before it builds.
    await tapOpeningChalk(t, find.byKey(const ValueKey('plan-add-move-0')), words: {'pattern.pull', 'move.fly'}, store: store);
    await _frames(t, 6);
    expect(find.byKey(const ValueKey('chalk-back-today')), findsOneWidget); // the CHALK sheet
    final id = await chalkPlus(t);
    // Added (D144): CHALK stays on the list, the same card shows IN THE DAY.
    expect(store.chalk, {'pattern.pull', 'move.fly'});
    expect(find.byKey(const ValueKey('chalk-results-view')), findsOneWidget);
    expect(find.byKey(ValueKey('chalk-result-today-$id')), findsOneWidget);
    expect(find.text('IN THE DAY'), findsWidgets);
    expect(find.byKey(ValueKey('chalk-result-add-$id')), findsNothing);
    await _tap(t, 'chalk-back-today');
    expect(store.todayIds, isEmpty);
    expect(find.byKey(const ValueKey('plan-move-0-0')), findsOneWidget);
    await _done(t);
    expect(got!.days[0].exercises, [id]);
  });

  testWidgets('a move row: the edit icon opens the EDIT sheet (a chip switches the move in the day); trash removes', (t) async {
    _phone(t);
    final store = await _store();
    Plan? got;
    final squat = exerciseCatalog.byId[exerciseCatalog.resolveId('Barbell_Squat')]!;
    final initial = Plan([PlanDay(id: 'd1', kind: 'legs', exercises: [squat.id, 'Barbell_Deadlift'])]);
    await _open(t, store, initial: initial, result: (p) => got = p);
    await _tap(t, 'plan-kind-0');
    expect(find.byKey(const ValueKey('plan-move-0-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('plan-var-0-0')), findsNothing); // no tune icon any more
    // The same icons as a Today card.
    PxIcon icon(String key) => t.widget<PxIcon>(find.descendant(of: find.byKey(ValueKey(key)), matching: find.byType(PxIcon)));
    expect(icon('plan-edit-0-0').id, 'edit');
    expect(icon('plan-rm-move-0-1').id, 'trash');
    await _tap(t, 'plan-edit-0-0');
    expect(find.byType(ExerciseEditSheet), findsOneWidget);
    final g = exerciseCatalog.byKey[exerciseCatalog.groupKeyOf(squat.id)]!;
    final (axis, values) = g.axes.first;
    final value = values.firstWhere((v) => v != squat.mods[axis.id]);
    await _tap(t, 'mod-${axis.id}-${value ?? 'none'}');
    expect(find.byType(ExerciseEditSheet), findsOneWidget); // stays open
    await _tap(t, 'edit-later'); // the move goes to place 2
    await _tap(t, 'edit-done');
    expect(find.byType(ExerciseEditSheet), findsNothing);
    expect(store.todayIds, isEmpty);
    await _trash(t, 'plan-rm-move-0-0'); // trash: the deadlift goes
    expect(find.byKey(const ValueKey('plan-move-0-1')), findsNothing);
    await _done(t);
    final ids = got!.days[0].exercises!;
    expect(ids, hasLength(1));
    expect(ids.first, isNot(squat.id));
    expect(exerciseCatalog.groupKeyOf(ids.first), g.key);
    expect(exerciseCatalog.byId[ids.first]!.mods[axis.id], value);
  });

  testWidgets('the EDIT sheet REMOVE and SWAP work on the day', (t) async {
    _phone(t);
    final store = await _store();
    Plan? got;
    final initial = Plan([const PlanDay(id: 'd1', exercises: ['Barbell_Squat', 'Barbell_Deadlift'])]);
    await _open(t, store, initial: initial, result: (p) => got = p);
    await _tap(t, 'plan-kind-0');
    await _tap(t, 'plan-edit-0-1');
    await _tap(t, 'edit-remove');
    await t.tap(find.byKey(const ValueKey('plan-confirm-confirm'))); // asks once
    await _frames(t, 6);
    expect(find.byKey(const ValueKey('plan-confirm-dialog')), findsNothing);
    expect(find.byKey(const ValueKey('plan-move-0-1')), findsNothing);
    await _tap(t, 'plan-edit-0-0');
    await _tap(t, 'edit-swap');
    // The swap icon (D143, item 18): CHALK opens with the swapped move's words.
    expect(store.chalk, chalkWordsOfExercise('Barbell_Squat'));
    expect(store.chalk, isNotEmpty);
    expect(find.byKey(const ValueKey('chalk-results-view')), findsOneWidget);
    final id = await chalkPlus(t);
    await _tap(t, 'chalk-back-today');
    // The next ordinary open of CHALK is fresh again.
    await tapOpeningChalk(t, find.byKey(const ValueKey('plan-add-move-0')), store: store);
    await _frames(t, 6);
    expect(store.chalk, isEmpty);
    expect(find.byKey(const ValueKey('chalk-rows-view')), findsOneWidget);
    await _tap(t, 'chalk-back-today');
    await _done(t);
    expect(got!.days[0].exercises, [id]);
    expect(store.todayIds, isEmpty);
  });

  testWidgets('FORGE from a plan day (D154): the card says ADDED TO THE DAY, has no button, closes by itself on the first CHALK screen', (t) async {
    _phone(t);
    final store = await _store();
    Plan? got;
    await _open(t, store, initial: Plan(const [PlanDay(id: 'd1', exercises: [])]), result: (p) => got = p);
    await _tap(t, 'plan-kind-0');
    // Words with no move: CHALK offers FORGE.
    await tapOpeningChalk(t, find.byKey(const ValueKey('plan-add-move-0')),
        words: {'tool.kettlebell', 'move.pulldown'}, store: store);
    await _frames(t, 6);
    await _tap(t, 'chalk-forge-it');
    await _frames(t, 10);
    await _tap(t, 'forge-it');
    await _frames(t, 40); // the anvil is done: the card is in
    expect(find.byKey(const ValueKey('forge-loot')), findsOneWidget);
    expect(find.text('ADDED TO THE DAY'), findsOneWidget);
    expect(find.text('ADDED TO TODAY'), findsNothing);
    expect(find.byKey(const ValueKey('forge-another')), findsNothing);
    expect(store.todayIds, isEmpty);
    await _frames(t, 100); // past the 3 s
    expect(find.byKey(const ValueKey('forge-reveal')), findsNothing);
    expect(find.byKey(const ValueKey('chalk-rows-view')), findsOneWidget); // the first CHALK screen
    expect(store.chalk, isEmpty);
    // The forged move is in the day, still on its card behind CHALK.
    final forged = store.forged.single;
    await _tap(t, 'chalk-back-today');
    await _done(t);
    expect(got!.days[0].exercises, [forged.id]);
    expect(store.todayIds, isEmpty);
  });

  for (final lang in ['en', 'ro']) {
    testWidgets('360 dp, font 1.6, $lang: the open day with moves, no overflow', (t) async {
      _phone(t, w: 720, h: 1500, dpr: 2);
      I18n.instance.useJson(langFiles, lang: lang);
      final store = await _store();
      await _open(t, store, scale: 1.6, initial: Plan([const PlanDay(id: 'd1', kind: 'legs', exercises: ['Barbell_Squat', 'Barbell_Deadlift'])]));
      await _tap(t, 'plan-kind-0');
      expect(t.takeException(), isNull);
      await _tap(t, 'plan-add');
      expect(find.text(lang == 'ro' ? 'ZIUA 2' : 'DAY 2'), findsOneWidget);
      await _tap(t, 'plan-kind-0'); // day 1 open again
      expect(t.takeException(), isNull);
      await _tap(t, 'plan-edit-0-0');
      expect(t.takeException(), isNull);
    });
  }

  for (final lang in ['en', 'ro']) {
    testWidgets('360 dp wide, font 1.6, $lang: no overflow', (t) async {
      _phone(t, w: 720, h: 1500, dpr: 2);
      I18n.instance.useJson(langFiles, lang: lang);
      final store = await _store();
      await _open(t, store, scale: 1.6, initial: Plan(starterCycle('paladin', 5)));
      await _tap(t, 'plan-kind-0');
      while (find.byKey(const ValueKey('plan-remove-0')).evaluate().isNotEmpty) {
        await _trash(t, 'plan-remove-0');
      }
      expect(find.byKey(const ValueKey('plan-no-days')), findsOneWidget);
      expect(t.takeException(), isNull);
      await _tap(t, 'plan-add');
      await _tap(t, 'plan-kind-0');
      expect(t.takeException(), isNull);
      await t.scrollUntilVisible(find.byKey(const ValueKey('plan-done')), 200, scrollable: find.byType(Scrollable).last);
      expect(t.takeException(), isNull);
    });
  }

  group('setup summary', () {
    Future<LogStore> toSummary(WidgetTester t) async {
      _phone(t);
      final store = await _store(profile: false);
      await t.pumpWidget(MaterialApp(theme: pumplexTheme(Brightness.light), home: GameShell(store: store)));
      await _frames(t);
      await t.tap(find.text('NEXT: CLASS'));
      await _frames(t);
      await t.tap(find.text('NEXT: STARTING AREA'));
      await _frames(t);
      await t.tap(find.text('NEXT: READY?'));
      await _frames(t);
      return store;
    }

    testWidgets('READY rows have no pencil and no tap; the four rows show (D158)', (t) async {
      await toSummary(t);
      for (final l in ['CLASS', 'GEAR', 'DIFFICULTY', 'AREA']) {
        expect(find.text(l), findsOneWidget);
      }
      expect(find.byWidgetPredicate((w) => w is PxIcon && w.id == 'edit'), findsNothing);
      final before = find.text("LET'S GO!!!");
      await t.tap(find.text('CLASS'));
      await _frames(t, 12);
      expect(before, findsOneWidget); // still on READY
      expect(find.text('GOT A PLAN?'), findsOneWidget);
    });

    testWidgets("LET'S GO!!! with no plan choice stays on READY and says so; BUILD ME ONE then leaves (D147)", (t) async {
      final store = await toSummary(t);
      expect(find.byKey(const ValueKey('summary-need-choice')), findsNothing);
      await t.tap(find.text("LET'S GO!!!"));
      await _frames(t, 20);
      expect(find.text('GOT A PLAN?'), findsOneWidget);
      expect(find.byKey(const ValueKey('summary-need-choice')), findsOneWidget);
      expect(find.text('PICK BUILD ME ONE OR I HAVE MY OWN FIRST.'), findsOneWidget);
      expect(store.profile, isNull);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('profile_v1'), isNull);
      await _tap(t, 'plan-build');
      await _done(t);
      expect(find.byKey(const ValueKey('summary-need-choice')), findsNothing);
      await t.tap(find.text("LET'S GO!!!"));
      await _frames(t, 40);
      expect(store.profile, isNotNull);
    });

    testWidgets("LET'S GO!!! needs a plan choice, then lands on HOME with no workout started (D147, D150)", (t) async {
      final store = await toSummary(t);
      await t.tap(find.text("LET'S GO!!!"));
      await _frames(t, 20);
      expect(find.byKey(const ValueKey('summary-need-choice')), findsOneWidget);
      expect(store.profile, isNull);
      await _tap(t, 'plan-own');
      await _done(t);
      await t.tap(find.text("LET'S GO!!!"));
      await _frames(t, 40);
      expect(store.profile, isNotNull);
      expect(store.started, isFalse);
      expect(store.pickedMoves, isEmpty);
      expect(store.todayIds, isEmpty);
      expect(find.text("LET'S GO!!!"), findsNothing);
      expect(find.byKey(const ValueKey('complete-quest')), findsNothing); // no workout card
      expect(t.takeException(), isNull);
    });

    testWidgets('I HAVE MY OWN with no exercise counts as a choice (D147)', (t) async {
      final store = await toSummary(t);
      await _tap(t, 'plan-own');
      await _done(t);
      await t.tap(find.text("LET'S GO!!!"));
      await _frames(t, 40);
      expect(store.profile, isNotNull);
      expect(store.todayIds, isEmpty);
    });

    testWidgets("I HAVE MY OWN opened and closed with no DONE is the plan choice: GO lands on HOME, no workout, NO PLAN card (D147, Q49)", (t) async {
      final store = await toSummary(t);
      await _tap(t, 'plan-own');
      await _frames(t, 12);
      await t.tapAt(const Offset(10, 10)); // the barrier: no DONE, no change
      await _frames(t, 12);
      expect(find.byKey(const ValueKey('summary-need-choice')), findsNothing);
      await t.tap(find.text("LET'S GO!!!"));
      await _frames(t, 40);
      expect(find.byKey(const ValueKey('summary-need-choice')), findsNothing);
      expect(store.profile, isNotNull);
      expect(store.started, isFalse);
      expect(store.todayIds, isEmpty);
      expect(store.plan, isNull);
      expect(find.text('NO PLAN'), findsWidgets);
      expect(t.takeException(), isNull);
    });

    testWidgets('BUILD ME ONE: GO saves the starter cycle, no workout starts (D147)', (t) async {
      final store = await toSummary(t);
      expect(find.text('GOT A PLAN?'), findsOneWidget);
      expect(t.getSize(find.byKey(const ValueKey('plan-build'))).height, greaterThanOrEqualTo(44));
      await _tap(t, 'plan-build');
      await _done(t);
      await t.tap(find.text("LET'S GO!!!"));
      await _frames(t, 40);
      final prof = store.profile!;
      final want = starterCycle(prof.classId, difficultyIndex(prof.difficultyId));
      expect(store.plan!.days.map((d) => d.kind), want.map((d) => d.kind));
      expect(store.planAsked, isTrue);
      expect(store.todayIds, isEmpty);
      expect(store.started, isFalse);
    });

testWidgets('I HAVE MY OWN with 0 days: GO gives no plan, Today starts empty (D138)', (t) async {      final store = await toSummary(t);      await _tap(t, 'plan-own');      await _frames(t, 12);      await _trash(t, 'plan-remove-0');      await _done(t);      expect(find.text('NO DAYS'), findsOneWidget);      expect(t.takeException(), isNull);      await t.tap(find.text("LET'S GO!!!"));      await _frames(t, 40);      expect(store.plan, isNull);      expect(store.planAsked, isTrue);      expect(store.todayIds, isEmpty);    });
    testWidgets('I HAVE MY OWN: the sheet plan is saved; closing the sheet with no DONE keeps the button label', (t) async {
      final store = await toSummary(t);
      await _tap(t, 'plan-own');
      await _frames(t, 12);
      await t.tapAt(const Offset(10, 10)); // the barrier: dismiss the sheet
      await _frames(t, 12);
      expect(find.text('I HAVE MY OWN'), findsOneWidget);
      await _tap(t, 'plan-own');
      await _frames(t, 12);
      // Three days: the first is open; ADD DAY gives two more, open, no kind.
      await _tap(t, 'plan-pick-0-push');
      await _tap(t, 'plan-add');
      await _tap(t, 'plan-pick-1-pull');
      await _tap(t, 'plan-add');
      await _tap(t, 'plan-pick-2-legs');
      await _done(t);
      expect(find.text('MY PLAN · 3 DAYS ✓'), findsOneWidget);
      await t.tap(find.text("LET'S GO!!!"));
      await _frames(t, 40);
      expect(store.plan!.days.map((d) => d.kind), ['push', 'pull', 'legs']);
      expect(store.planAsked, isTrue);
      // The days have no moves: Today starts empty (D138).
      expect(store.todayIds, isEmpty);
    });
  });

  group('PLAN sheet rows and height', () {
    double centreY(WidgetTester t, String key) => t.getCenter(find.byKey(ValueKey(key))).dy;

    testWidgets('no NO PLAN; BUILD A PLAN on the YOUR PLAN row; the count on the title row', (t) async {
      _phone(t);
      final store = await _store();
      await _open(t, store, initial: Plan(const [PlanDay(id: 'd1', kind: 'full', exercises: ['Barbell_Squat', 'Barbell_Deadlift'])]));
      expect(find.byKey(const ValueKey('plan-none')), findsNothing);
      final tag = find.text('YOUR PLAN');
      expect(tag, findsOneWidget);
      final build = find.byKey(const ValueKey('plan-build'));
      expect((t.getCenter(build).dy - t.getCenter(tag).dy).abs(), lessThan(1));
      expect(t.getSize(build).height, greaterThanOrEqualTo(44));
      expect(t.getTopLeft(build).dy, lessThan(t.getTopLeft(find.byKey(const ValueKey('plan-day-0'))).dy));
      expect((centreY(t, 'plan-count-0') - centreY(t, 'plan-label-0')).abs(), lessThan(2));
      expect(find.text('2 MOVES'), findsOneWidget);
    });

    testWidgets('day arrows reorder days; trash removes a day; edit -> check toggles', (t) async {
      _phone(t);
      final store = await _store();
      Plan? got;
      await _open(t, store,
          initial: Plan(const [PlanDay(id: 'a', kind: 'push'), PlanDay(id: 'b', kind: 'pull'), PlanDay(id: 'c', kind: 'legs')]),
          result: (p) => got = p);
      // Ends: no up on the first day, no down on the last.
      expect(t.widget<Pressable>(find.byKey(const ValueKey('plan-day-up-0'))).onTap, isNull);
      expect(t.widget<Pressable>(find.byKey(const ValueKey('plan-day-down-2'))).onTap, isNull);
      await _tap(t, 'plan-day-down-0');
      await _tap(t, 'plan-day-up-2');
      // Edit opens the day, its icon is then a check; the check closes it.
      expect(find.byKey(const ValueKey('plan-add-move-0')), findsNothing);
      PxIcon icon(int i) => t.widget<PxIcon>(find.descendant(of: find.byKey(ValueKey('plan-day-edit-$i')), matching: find.byType(PxIcon)));
      expect(icon(0).id, 'edit');
      await _tap(t, 'plan-day-edit-0');
      expect(find.byKey(const ValueKey('plan-add-move-0')), findsOneWidget);
      expect(icon(0).id, 'check');
      await _tap(t, 'plan-day-edit-0');
      expect(find.byKey(const ValueKey('plan-add-move-0')), findsNothing);
      expect(icon(0).id, 'edit');
      expect(t.widget<PxIcon>(find.descendant(of: find.byKey(const ValueKey('plan-remove-1')), matching: find.byType(PxIcon))).id, 'trash');
      await _trash(t, 'plan-remove-1');
      await _done(t);
      expect([for (final d in got!.days) d.id], ['b', 'a']); // b a c, b c a, then c goes
    });

    testWidgets('CHALK, FORGE and PLAN sheets are the same height on a 1080x2340 phone', (t) async {
      _phone(t);
      final store = await _store();
      await _open(t, store, initial: Plan(const [PlanDay(id: 'd1', exercises: [])]));
      final plan = t.getSize(find.byKey(const ValueKey('plan-sheet'))).height;
      await _tap(t, 'plan-kind-0');
      await _tap(t, 'plan-add-move-0');
      final chalk = t.getSize(find.byKey(const ValueKey('chalk-sheet'))).height;
      final nav = Navigator.of(t.element(find.byKey(const ValueKey('chalk-sheet'))));
      nav.pop();
      await _frames(t, 12);
      showForge(nav, store, const {});
      await _frames(t, 12);
      final forge = t.getSize(find.byKey(const ValueKey('forge-sheet'))).height;
      expect((chalk - plan).abs(), lessThan(1));
      expect((forge - plan).abs(), lessThan(1));
      expect(t.takeException(), isNull);
    });

    testWidgets('360 dp, font 1.6, ro: the YOUR PLAN row and the day rows, no overflow', (t) async {
      _phone(t, w: 720, h: 1500, dpr: 2);
      I18n.instance.useJson(langFiles, lang: 'ro');
      final store = await _store();
      await _open(t, store, scale: 1.6, initial: Plan(starterCycle('paladin', 5)));
      expect(t.takeException(), isNull);
      final build = find.byKey(const ValueKey('plan-build'));
      expect(t.getSize(build).height, greaterThanOrEqualTo(44));
      expect(t.getTopRight(build).dx, lessThanOrEqualTo(360));
      await _tap(t, 'plan-day-edit-0');
      expect(t.takeException(), isNull);
    });
  });

  testWidgets('the day trash asks: KEEP keeps the day, REMOVE removes it', (t) async {
    _phone(t);
    final store = await _store();
    Plan? got;
    await _open(t, store, initial: Plan(const [PlanDay(id: 'd1', exercises: []), PlanDay(id: 'd2', exercises: [])]), result: (p) => got = p);
    await _tap(t, 'plan-remove-0');
    expect(find.byKey(const ValueKey('plan-confirm-dialog')), findsOneWidget);
    expect(find.text('REMOVE THIS DAY?'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('plan-confirm-cancel')));
    await _frames(t, 6);
    expect(find.byKey(const ValueKey('plan-day-1')), findsOneWidget);
    await _trash(t, 'plan-remove-0');
    expect(find.byKey(const ValueKey('plan-day-1')), findsNothing);
    await _done(t);
    expect(got!.days.map((d) => d.id), ['d2']);
  });

  testWidgets('the move trash asks first', (t) async {
    _phone(t);
    final store = await _store();
    await _open(t, store, initial: Plan(const [PlanDay(id: 'd1', exercises: ['Barbell_Squat'])]));
    await _tap(t, 'plan-kind-0');
    await _tap(t, 'plan-rm-move-0-0');
    expect(find.text('REMOVE FROM THE DAY?'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('plan-confirm-cancel')));
    await _frames(t, 6);
    expect(find.byKey(const ValueKey('plan-move-0-0')), findsOneWidget);
  });

  testWidgets('a close with the back button keeps an added day; the open day stays open', (t) async {
    _phone(t);
    final store = await _store();
    var calls = 0;
    Plan? got;
    final initial = Plan(const [PlanDay(id: 'd1', exercises: [])]);
    await _open(t, store, initial: initial, result: (p) {
      calls++;
      got = p;
    });
    await _tap(t, 'plan-add');
    await t.binding.handlePopRoute();
    await _frames(t, 12);
    expect(find.byKey(const ValueKey('plan-sheet')), findsNothing);
    expect(calls, 1);
    expect(got!.days, hasLength(2));
    // Again: the added day (open at the close) is open.
    await _open(t, store, initial: got);
    expect(find.byKey(const ValueKey('plan-pick-1-legs')), findsOneWidget);
    expect(find.byKey(const ValueKey('plan-pick-0-legs')), findsNothing);
  });

  testWidgets('a close with no change gives null', (t) async {
    _phone(t);
    final store = await _store();
    var calls = 0;
    Plan? got = Plan(const []);
    await _open(t, store, initial: Plan(const [PlanDay(id: 'd1', exercises: [])]), result: (p) {
      calls++;
      got = p;
    });
    await t.binding.handlePopRoute();
    await _frames(t, 12);
    expect(calls, 1);
    expect(got, isNull);
  });

  group('GEAR and FOCUS cards (D167)', () {
    testWidgets('both cards show: GEAR with the lit tools, FOCUS with NONE', (t) async {
      _phone(t);
      final store = await _store();
      await _open(t, store);
      expect(find.byKey(const ValueKey('plan-gear-card')), findsOneWidget);
      expect(find.byKey(const ValueKey('plan-focus-card')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const ValueKey('plan-gear-icons')), matching: find.byType(Image)), findsNWidgets(store.litTools.length));
      expect(find.text('NONE'), findsOneWidget);
      expect(find.byKey(const ValueKey('chalk-gear-rack')), findsNothing);
      expect(find.byKey(const ValueKey('chalk-lifter-panel')), findsNothing);
    });

    testWidgets('a tap opens a section, a second tap closes it, one at a time', (t) async {
      _phone(t);
      final store = await _store();
      await _open(t, store);
      await _tap(t, 'plan-gear-card');
      expect(find.byKey(const ValueKey('chalk-gear-rack')), findsOneWidget);
      expect(find.byKey(const ValueKey('chalk-lifter-panel')), findsNothing);
      await _tap(t, 'plan-focus-card');
      expect(find.byKey(const ValueKey('chalk-gear-rack')), findsNothing);
      expect(find.byKey(const ValueKey('chalk-lifter-panel')), findsOneWidget);
      await _tap(t, 'plan-focus-card');
      expect(find.byKey(const ValueKey('chalk-lifter-panel')), findsNothing);
      await _tap(t, 'plan-gear-card');
      await _tap(t, 'plan-gear-card');
      expect(find.byKey(const ValueKey('chalk-gear-rack')), findsNothing);
    });

    testWidgets('a tap on a tool lights it and saves my gear', (t) async {
      _phone(t);
      final store = await _store();
      await _open(t, store);
      expect(store.litTools, isNot(contains('bands')));
      final before = store.litTools.length;
      await _tap(t, 'plan-gear-card');
      await _tap(t, 'chalk-tool.bands');
      expect(store.litTools, contains('bands'));
      expect(store.litTools.length, before + 1);
      final sp = await SharedPreferences.getInstance();
      expect(sp.getString(LogStore.myGearKey), contains('bands'));
      expect(find.descendant(of: find.byKey(const ValueKey('plan-gear-icons')), matching: find.byType(Image)), findsNWidgets(before + 1));
      await _tap(t, 'chalk-tool.bands');
      expect(store.litTools, isNot(contains('bands')));
    });

    testWidgets('FOCUS picks more than one part and saves planFocus', (t) async {
      _phone(t);
      final store = await _store();
      await _open(t, store);
      await _tap(t, 'plan-focus-card');
      await _tap(t, 'chalk-body.arms');
      await _tap(t, 'chalk-body.core');
      expect(store.planFocus, {'arms', 'core'});
      expect(find.text('ARMS + CORE'), findsOneWidget);
      await _tap(t, 'chalk-body.arms');
      expect(store.planFocus, {'core'});
      final sp = await SharedPreferences.getInstance();
      expect(sp.getString(LogStore.planFocusKey), isNotNull);
    });

    testWidgets('BUILD A PLAN with FOCUS ARMS adds an arms move to each day', (t) async {
      _phone(t);
      final store = await _store();
      store.setPlanFocus({'arms'});
      Plan? got;
      await _open(t, store, result: (p) => got = p);
      await _tap(t, 'plan-build');
      await _done(t);
      expect(got!.days, isNotEmpty);
      for (final d in got!.days) {
        final arms = d.exercises!.where((id) => bodyPartOf(exerciseCatalog.byId[id]!.muscle)?.id == 'arms');
        expect(arms, isNotEmpty, reason: '${d.kind}: ${d.exercises}');
      }
    });

    testWidgets('a second BUILD A PLAN builds with the first as previous', (t) async {
      _phone(t);
      final store = await _store();
      Plan? got;
      await _open(t, store, result: (p) => got = p);
      await _tap(t, 'plan-build');
      await _tap(t, 'plan-build');
      await _tap(t, 'plan-confirm-confirm');
      await _done(t);
      final first = buildPlan(classId: 'paladin', difficulty: difficultyIndex('sweat'), fits: store.fitsMyGear);
      final second = buildPlan(classId: 'paladin', difficulty: difficultyIndex('sweat'), fits: store.fitsMyGear, previous: first);
      expect([for (final d in got!.days) d.exercises], [for (final d in second) d.exercises]);
    });
  });
}
