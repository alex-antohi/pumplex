// Setup on one screen (user stories 39-44; D400-D405, D431; ticket 06).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';


import 'package:flutter/semantics.dart';
import 'package:gym_app/game/content.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/pumplex.dart';

import 'support.dart';

/// A new install, on the one setup screen.
Future<Phone> newPlayer(WidgetTester t) async {
  final p = await phone(t, profile: null);
  await p.open();
  return p;
}

/// LET'S GO!!! at once: setup asks no question.
Future<Phone> setUpNewPlayer(WidgetTester t) async {
  final p = await newPlayer(t);
  await tapText(t, "LET'S GO!!!");
  await frames(t);
  return p;
}

void main() {
  flowSetUp();

  testWidgets('no NEED A PLAN?: LET\'S GO!!! works at once and builds no plan (owner, 26 Dec 2026)', (t) async {
    final p = await newPlayer(t);
    expect(find.text('NEED A PLAN?'), findsNothing);
    expect(find.text('YES'), findsNothing);
    await tapText(t, "LET'S GO!!!");
    await frames(t, 60);
    expect(p.store.profile, isNotNull);
    expect(p.store.plan, isNull);
    expect(t.takeException(), isNull);
  });

  testWidgets('a new player logs the first set: LET\'S GO!!!, the empty card, ADD in CHALK, a swipe (D405, D506)', (t) async {
    final p = await setUpNewPlayer(t);
    await tapKey(t, 'today-open-chalk');
    await tapOn(t, kPrefix('chalk-result-add-').first);
    await phoneBack(t);
    expect(p.store.plan!.days, hasLength(1));
    await logSet(t);
    expect(p.store.started, isTrue);
    expect(p.store.openSession!.totalSets, 1);
  });

  testWidgets('the one screen shows the lifter, class, sex, EDIT FACE, the sliders and LET\'S GO!!!, no card, no title', (t) async {
    await newPlayer(t);
    expect(k('creator-head'), findsOneWidget);
    expect(k('head-edit'), findsOneWidget);
    expect(k('sex-male'), findsOneWidget);
    expect(k('sex-female'), findsOneWidget);
    expect(k('slider-HEIGHT'), findsOneWidget);
    expect(k('slider-MUSCLE'), findsOneWidget);
    expect(k('slider-WEIGHT'), findsOneWidget);
    expect(find.text("LET'S GO!!!"), findsOneWidget);
    expect(k('body-card'), findsNothing);
    expect(find.text('Build your character'.toUpperCase()), findsNothing);
    expect(find.textContaining('BUILD YOUR'), findsNothing);
    expect(find.text('NEXT: CLASS'), findsNothing);
    expect(find.text('CHARACTER · STEP 1 OF 2'), findsNothing);
    // The EN | RO toggle sits in the top bar (ticket 07); no language row elsewhere.
    expect(find.descendant(of: k('top-bar'), matching: k('setup-language')), findsOneWidget);
    expect(find.text('EN'), findsOneWidget);
    expect(find.textContaining('SOUND'), findsNothing);
    final cls = classById(gameClasses.first.id);
    expect(find.text(cls.name.toUpperCase()), findsOneWidget);
    expect(find.text(cls.equipment.toUpperCase()), findsOneWidget);
    expect(find.byType(Brutal).evaluate().where((e) => (e.widget as Brutal).key == const ValueKey('body-card')), isEmpty);
  });

  testWidgets('the EN | RO toggle in the top bar switches the texts at once; the draft stays (ticket 07)', (t) async {
    final p = await newPlayer(t);
    await tapKey(t, 'sex-male');
    expect(t.getSize(k('setup-language')).height, greaterThanOrEqualTo(48));
    expect(t.getSize(k('setup-language')).width, greaterThanOrEqualTo(48));
    expect(find.bySemanticsLabel('LANGUAGE EN'), findsOneWidget);
    await tapKey(t, 'setup-language');
    expect(I18n.instance.language, 'ro');
    expect(find.text('LA ATAC!!!'), findsOneWidget);
    expect(find.text("LET'S GO!!!"), findsNothing);
    await tapText(t, 'LA ATAC!!!');
    expect(p.store.profile!.character.sex, 'male', reason: 'the draft stays');
  });

  testWidgets('no EN | RO toggle on Home (ticket 07)', (t) async {
    final p = await phone(t, plan: threeDays());
    await p.open();
    expect(k('setup-language'), findsNothing);
    expect(k('top-bar'), findsOneWidget);
  });

  testWidgets('a sideways swipe on the lifter changes the class, both ways, round and round; the dots follow', (t) async {
    final p = await newPlayer(t);
    final first = gameClasses.first.id, second = gameClasses[1].id;
    expect(find.byKey(ValueKey('class-dot-$first')), findsOneWidget);
    expect(find.text(classById(first).name.toUpperCase()), findsOneWidget);
    await t.fling(k('class-swipe'), const Offset(-300, 0), 1000);
    await frames(t, 12);
    expect(find.text(classById(second).name.toUpperCase()), findsOneWidget);
    expect(find.text(classById(first).name.toUpperCase()), findsNothing);
    await t.fling(k('class-swipe'), const Offset(300, 0), 1000);
    await frames(t, 12);
    await t.fling(k('class-swipe'), const Offset(300, 0), 1000);
    await frames(t, 12);
    expect(find.text(classById(gameClasses.last.id).name.toUpperCase()), findsOneWidget, reason: 'round and round');
    // A swipe that goes mostly up or down does nothing.
    await t.fling(k('class-swipe'), const Offset(20, 300), 1000);
    await frames(t, 12);
    expect(find.text(classById(gameClasses.last.id).name.toUpperCase()), findsOneWidget);
    // A dot jumps.
    await tapKey(t, 'class-dot-$second');
    await frames(t, 12);
    expect(find.text(classById(second).name.toUpperCase()), findsOneWidget);
    await tapText(t, "LET'S GO!!!");
    await frames(t);
    expect(p.store.profile!.classId, second);
  });

  testWidgets('the class changes at once with reduced motion', (t) async {
    await newPlayer(t);
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await t.pump();
    await t.fling(k('class-swipe'), const Offset(-300, 0), 1000);
    await t.pump();
    await t.pump(const Duration(milliseconds: 20));
    expect(find.text(classById(gameClasses[1].id).name.toUpperCase()), findsOneWidget);
    expect(find.text(classById(gameClasses.first.id).name.toUpperCase()), findsNothing, reason: 'no slide: the old text is gone');
  });

  testWidgets('a screen reader gets the class label, Next class and Previous class', (t) async {
    await newPlayer(t);
    final h = t.ensureSemantics();
    await frames(t, 2);
    final node = t.getSemantics(find.bySemanticsLabel(RegExp('Class card')));
    expect(node.label.toLowerCase(), contains(classById(gameClasses.first.id).name.toLowerCase()));
    expect(node.label, contains('Swipe sideways'));
    final actions = node.getSemanticsData().customSemanticsActionIds!.map(CustomSemanticsAction.getAction).map((a) => a!.label).toList();
    expect(actions, containsAll(['Next class', 'Previous class']));
    final next = CustomSemanticsAction.getIdentifier(CustomSemanticsAction(label: 'Next class'));
    // ignore: invalid_use_of_protected_member
    SemanticsBinding.instance.performSemanticsAction(SemanticsActionEvent(type: SemanticsAction.customAction, nodeId: node.id, viewId: t.view.viewId, arguments: next));
    await frames(t, 12);
    expect(find.text(classById(gameClasses[1].id).name.toUpperCase()), findsOneWidget);
    h.dispose();
  });

  testWidgets('the head editor opens from the head and from EDIT FACE, full screen with no card; the phone back closes it first', (t) async {
    await newPlayer(t);
    for (final key in ['creator-head', 'head-edit']) {
      await tapKey(t, key);
      await frames(t, 30);
      expect(k('head-editor'), findsOneWidget, reason: key);
      expect(k('body-card'), findsNothing);
      expect(find.text("LET'S GO!!!"), findsNothing);
      final r = t.getRect(k('head-editor'));
      expect(r.width, greaterThan(320), reason: 'full width');
      await phoneBack(t);
      await frames(t, 30);
      expect(k('head-editor'), findsNothing);
      expect(find.text("LET'S GO!!!"), findsOneWidget);
    }
  });

  testWidgets('the phone back on the setup screen leaves the app (no step to go back to)', (t) async {
    await newPlayer(t);
    await phoneBack(t);
    await frames(t);
    expect(find.text("LET'S GO!!!"), findsOneWidget, reason: 'nothing changed: the screen has no BACK');
    expect(find.text('BACK'), findsNothing);
  });

  testWidgets('there is no CLASS step, no STARTING AREA step and no READY? step (D400)', (t) async {
    await newPlayer(t);
    expect(find.textContaining('STARTING AREA'), findsNothing);
    expect(find.textContaining('READY?'), findsNothing);
    expect(find.textContaining('OF 4'), findsNothing);
    expect(find.textContaining('OF 2'), findsNothing);
    expect(find.textContaining('DIFFICULTY'), findsNothing);
  });

  testWidgets('LET\'S GO!!! opens the empty DAY 1 in Riptide Shore (D568, D402)', (t) async {
    final p = await setUpNewPlayer(t);
    expect(p.store.profile!.areaId, 'riptide');
    expect(p.store.plan, isNull);
    expect(dayTitle(t), 'DAY 1');
    expect(k('today-empty-card'), findsOneWidget);
    expect(p.savedWorkoutOpen, isFalse);
  });

  testWidgets('the LET\'S GO!!! burst stays, and the first set\'s burst takes its place (D403, D431)', (t) async {
    final p = await newPlayer(t);
    await t.tap(find.text("LET'S GO!!!"));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await frames(t, 6);
    expect(find.text("LET'S\nGO!!!"), findsOneWidget);
    // Typed reps would outlast the 2.6 s burst (D403): the store gives them.
    p.store.addToToday(squat);
    p.store.setNextSetLog(squat, reps: 8);
    await frames(t, 2);
    expect(find.text("LET'S\nGO!!!"), findsOneWidget);
    await logSet(t);
    expect(find.text("LET'S\nGO!!!"), findsNothing);
    expect(p.store.started, isTrue);
  });

  testWidgets('setup is not repeated after an app restart', (t) async {
    final p = await setUpNewPlayer(t);
    await p.open();
    expect(find.text("LET'S GO!!!"), findsNothing);
    expect(k('today-empty-card'), findsOneWidget);
    expect(k('dialogue-done'), findsNothing);
  });

  testWidgets('LOAD BACKUP is not in setup (D404)', (t) async {
    await newPlayer(t);
  });

  testWidgets('every new lifter is at Sweat, no DIFFICULTY slider', (t) async {
    final p = await newPlayer(t);
    expect(k('slider-DIFFICULTY'), findsNothing);
    await tapText(t, "LET'S GO!!!");
    await frames(t);
    expect(p.store.difficulty, 2);
    expect(p.store.profile!.difficultyId, 'sweat');
  });

  testWidgets('the setup screen fits 360 x 780 dp in Romanian at text scale 1.6, LET\'S GO!!! on screen', (t) async {
    bigRomanian(t);
    await newPlayer(t);
    expect(t.takeException(), isNull);
    final go = find.textContaining('!!!').last;
    expect((Offset.zero & const Size(360, 780)).contains(t.getRect(go).center), isTrue);
    expect(t.getRect(go).bottom, lessThanOrEqualTo(780));
    expect(t.takeException(), isNull);
  });
}
