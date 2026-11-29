// The PLAN sheet (presets, kinds, add / remove, PASTE MY LIST) and the setup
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
import 'package:gym_app/views/plan_sheet.dart';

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
Future<void> _open(WidgetTester t, LogStore store, {Plan? initial, double scale = 1, void Function(Plan?)? result}) async {
  await t.pumpWidget(MaterialApp(
    theme: pumplexTheme(Brightness.light),
    builder: (c, child) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)), child: child!),
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            key: const ValueKey('open'),
            onPressed: () async {
              final r = await showPlanSheet(context, store, initial: initial);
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

Future<void> _done(WidgetTester t) => _tap(t, 'plan-done');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));

  testWidgets('presets replace the days', (t) async {
    _phone(t);
    final store = await _store();
    Plan? got;
    await _open(t, store, result: (p) => got = p);
    await _tap(t, 'plan-preset-ppl');
    expect(find.byKey(const ValueKey('plan-day-2')), findsOneWidget);
    await _tap(t, 'plan-preset-ul');
    expect(find.byKey(const ValueKey('plan-day-2')), findsNothing);
    await _tap(t, 'plan-preset-fb');
    await _done(t);
    expect(got!.days.map((d) => d.kind), ['fullA', 'fullB']);
    expect(got!.days.every((d) => d.exercises == null), isTrue);
  });

  testWidgets('a kind change clears the template', (t) async {
    _phone(t);
    final store = await _store();
    Plan? got;
    final initial = Plan([
      const PlanDay(id: 'd1', kind: 'push', exercises: ['Barbell_Squat']),
      const PlanDay(id: 'd2', kind: 'pull', exercises: ['Barbell_Squat']),
    ]);
    await _open(t, store, initial: initial, result: (p) => got = p);
    expect(find.text('1 MOVE'), findsNWidgets(2));
    await _tap(t, 'plan-kind-0');
    await _tap(t, 'plan-pick-0-legs');
    await _done(t);
    expect(got!.days[0].kind, 'legs');
    expect(got!.days[0].exercises, isNull);
    expect(got!.days[0].id, 'd1');
    expect(got!.days[1].kind, 'pull');
    expect(got!.days[1].exercises, ['Barbell_Squat']); // untouched
  });

  testWidgets('add and remove keep 1..7 days; NO PLAN returns an empty plan', (t) async {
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
      await _tap(t, 'plan-remove-0');
    }
    expect(find.byKey(const ValueKey('plan-day-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('plan-day-1')), findsNothing);
    await _done(t);
    expect(got!.days, hasLength(1));
    // NO PLAN.
    await _open(t, store, initial: got, result: (p) => got = p);
    await _tap(t, 'plan-none');
    expect(got!.days, isEmpty);
  });

  testWidgets('every day can go: hint shows, DONE gives 0 days, ADD DAY and PASTE work from 0', (t) async {
    _phone(t);
    final store = await _store();
    Plan? got;
    await _open(t, store, initial: Plan(const [PlanDay(id: 'd1', kind: 'full')]), result: (p) => got = p);
    expect(find.byKey(const ValueKey('plan-no-days')), findsNothing);
    await _tap(t, 'plan-remove-0');
    expect(find.byKey(const ValueKey('plan-day-0')), findsNothing);
    expect(find.byKey(const ValueKey('plan-no-days')), findsOneWidget);
    await _tap(t, 'plan-add');
    expect(find.byKey(const ValueKey('plan-day-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('plan-no-days')), findsNothing);
    await _tap(t, 'plan-remove-0');
    await _tap(t, 'plan-paste');
    await t.enterText(find.byKey(const ValueKey('paste-field')), 'Push day\nBench press 3x8\n');
    await _tap(t, 'paste-read');
    await _tap(t, 'paste-use');
    expect(find.byKey(const ValueKey('plan-day-0')), findsOneWidget);
    await _tap(t, 'plan-remove-0');
    await _done(t);
    expect(got, isNotNull);
    expect(got!.days, isEmpty);
  });

  testWidgets('paste: a 2-day text makes 2 days with templates', (t) async {
    _phone(t);
    final store = await _store();
    Plan? got;
    await _open(t, store, result: (p) => got = p);
    await _tap(t, 'plan-paste');
    await t.enterText(
      find.byKey(const ValueKey('paste-field')),
      'Push day\nBench press 3x8\nOverhead press 3x10\nxyzzy nonsense move\n\nPull day\nLat pulldown 3x10\nBicep curl 3x12\n',
    );
    await _tap(t, 'paste-read');
    expect(find.text('PUSH DAY'), findsOneWidget);
    expect(find.text('PULL DAY'), findsOneWidget);
    expect(find.text('2 MOVES FOUND'), findsNWidgets(2));
    expect(find.text('NOT FOUND:'), findsOneWidget);
    expect(find.text('xyzzy nonsense move'), findsOneWidget);
    await _tap(t, 'paste-use');
    expect(find.text('2 MOVES'), findsNWidgets(2));
    await _done(t);
    expect(got!.days, hasLength(2));
    expect(got!.days.map((d) => d.exercises!.length), [2, 2]);
    expect(got!.days.map((d) => d.name), ['PUSH DAY', 'PULL DAY']);
    expect(got!.days.map((d) => d.kind), ['push', 'pull']);
    expect(got!.days.map((d) => d.id).toSet(), hasLength(2));
  });

  testWidgets('day moves: list, variation, remove, add', (t) async {
    _phone(t);
    final store = await _store();
    Plan? got;
    final initial = Plan([const PlanDay(id: 'd1', kind: 'legs', exercises: ['Barbell_Squat', 'Barbell_Deadlift'])]);
    await _open(t, store, initial: initial, result: (p) => got = p);
    await _tap(t, 'plan-kind-0');
    expect(find.byKey(const ValueKey('plan-move-0-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('plan-move-0-1')), findsOneWidget);
    // Variation: another squat.
    final g = exerciseCatalog.byKey[exerciseCatalog.groupKeyOf('Barbell_Squat')]!;
    final other = g.variants.firstWhere((v) => v.id != 'Barbell_Squat' && store.fitsMyGear(v));
    await _tap(t, 'plan-var-0-0');
    await _tap(t, 'plan-vpick-0-0-${other.id}');
    // Remove the second move.
    await _tap(t, 'plan-rm-move-0-1');
    expect(find.byKey(const ValueKey('plan-move-0-1')), findsNothing);
    // Add a move.
    await _tap(t, 'plan-add-move-0');
    final pick = find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key as ValueKey<String>).value.startsWith('move-pick-'));
    final pickId = (t.widget(pick.first).key as ValueKey<String>).value.substring('move-pick-'.length);
    await t.tap(pick.first);
    await _frames(t, 12);
    await _done(t);
    expect(got!.days[0].exercises, [other.id, pickId]);
    expect(exerciseCatalog.groupKeyOf(got!.days[0].exercises!.first), g.key);
  });

  testWidgets('removing every move goes back to the kind default', (t) async {
    _phone(t);
    final store = await _store();
    Plan? got;
    await _open(t, store, initial: Plan([const PlanDay(id: 'd1', kind: 'legs', exercises: ['Barbell_Squat'])]), result: (p) => got = p);
    await _tap(t, 'plan-kind-0');
    await _tap(t, 'plan-rm-move-0-0');
    expect(find.byKey(const ValueKey('plan-move-0-0')), findsOneWidget); // the default moves show
    await _done(t);
    expect(got!.days[0].exercises, isNull);
  });

  for (final lang in ['en', 'ro']) {
    testWidgets('360 dp, font 1.6, $lang: day moves and picker, no overflow', (t) async {
      _phone(t, w: 720, h: 1500, dpr: 2);
      I18n.instance.useJson(langFiles, lang: lang);
      final store = await _store();
      await _open(t, store, scale: 1.6, initial: Plan([const PlanDay(id: 'd1', kind: 'legs', exercises: ['Barbell_Squat'])]));
      await _tap(t, 'plan-kind-0');
      await _tap(t, 'plan-var-0-0');
      expect(t.takeException(), isNull);
      await _tap(t, 'plan-add-move-0');
      expect(find.byKey(const ValueKey('move-search')), findsOneWidget);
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
        await _tap(t, 'plan-remove-0');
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

    testWidgets('BUILD ME ONE (default): GO saves the starter cycle, Today gets day 1', (t) async {
      final store = await toSummary(t);
      expect(find.text('GOT A PLAN?'), findsOneWidget);
      expect(t.getSize(find.byKey(const ValueKey('plan-build'))).height, greaterThanOrEqualTo(44));
      await t.tap(find.text("LET'S GO!!!"));
      await _frames(t, 40);
      final prof = store.profile!;
      final want = starterCycle(prof.classId, difficultyIndex(prof.difficultyId));
      expect(store.plan!.days.map((d) => d.kind), want.map((d) => d.kind));
      expect(store.planAsked, isTrue);
      expect(store.todayIds, isNotEmpty);
    });

testWidgets('I HAVE MY OWN with 0 days: GO gives no plan, Today still gets a day', (t) async {      final store = await toSummary(t);      await _tap(t, 'plan-own');      await _frames(t, 12);      await _tap(t, 'plan-remove-0');      await _done(t);      expect(find.text('NO DAYS'), findsOneWidget);      expect(t.takeException(), isNull);      await t.tap(find.text("LET'S GO!!!"));      await _frames(t, 40);      expect(store.plan, isNull);      expect(store.planAsked, isTrue);      expect(store.todayIds, isNotEmpty);    });
    testWidgets('I HAVE MY OWN: the sheet plan is saved; cancel goes back to BUILD ME ONE', (t) async {
      final store = await toSummary(t);
      await _tap(t, 'plan-own');
      await _frames(t, 12);
      await t.tapAt(const Offset(10, 10)); // the barrier: dismiss the sheet
      await _frames(t, 12);
      expect(find.text('I HAVE MY OWN'), findsOneWidget);
      await _tap(t, 'plan-own');
      await _frames(t, 12);
      await _tap(t, 'plan-preset-ppl');
      await _done(t);
      expect(find.text('MY PLAN · 3 DAYS ✓'), findsOneWidget);
      await t.tap(find.text("LET'S GO!!!"));
      await _frames(t, 40);
      expect(store.plan!.days.map((d) => d.kind), ['push', 'pull', 'legs']);
      expect(store.planAsked, isTrue);
      expect(store.todayIds, isNotEmpty);
    });
  });
}
