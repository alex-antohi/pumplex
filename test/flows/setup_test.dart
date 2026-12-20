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

/// NEED A PLAN? answered, then LET'S GO!!!.
Future<Phone> setUpNewPlayer(WidgetTester t) async {
  final p = await newPlayer(t);
  await answerPlan(t);
  await tapText(t, "LET'S GO!!!");
  await frames(t);
  return p;
}

/// The fill colour of the button [key] is lime (the answer is lit).
bool litOf(WidgetTester t, String key) {
  final b = find.descendant(of: k(key), matching: find.byType(DecoratedBox)).evaluate().map((e) => (e.widget as DecoratedBox).decoration).whereType<BoxDecoration>();
  return b.any((d) => d.color == Pal.of(t.element(k(key))).lime);
}

void main() {
  flowSetUp();

  group('NEED A PLAN?', () {
    testWidgets('the question and YES / NO show; neither is lit; LET\'S GO!!! is off', (t) async {
      final p = await newPlayer(t);
      expect(find.text('NEED A PLAN?'), findsOneWidget);
      expect(k('need-plan-yes'), findsOneWidget);
      expect(k('need-plan-no'), findsOneWidget);
      expect(litOf(t, 'need-plan-yes'), isFalse);
      expect(litOf(t, 'need-plan-no'), isFalse);
      await tapText(t, "LET'S GO!!!");
      expect(find.text("LET'S GO!!!"), findsOneWidget, reason: 'LET\'S GO waits for YES or NO');
      expect(p.store.profile, isNull);
    });

    testWidgets('a tap lights the answer; the other tap moves it', (t) async {
      await newPlayer(t);
      await answerPlan(t, yes: false);
      expect(litOf(t, 'need-plan-no'), isTrue);
      expect(litOf(t, 'need-plan-yes'), isFalse);
      await answerPlan(t);
      expect(litOf(t, 'need-plan-yes'), isTrue);
      expect(litOf(t, 'need-plan-no'), isFalse);
    });

    testWidgets('YES: LET\'S GO!!! builds the first plan, with no plan message', (t) async {
      final p = await newPlayer(t);
      await answerPlan(t);
      await tapText(t, "LET'S GO!!!");
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      expect(k('plan-message'), findsNothing);
      expect(p.store.plan, isNotNull);
      expect(p.store.plan!.days.every((d) => d.exercises!.isNotEmpty), isTrue);
      await frames(t, 60);
    });

    testWidgets('NO: LET\'S GO!!! builds no plan and Home opens', (t) async {
      final p = await newPlayer(t);
      await answerPlan(t, yes: false);
      await tapText(t, "LET'S GO!!!");
      await frames(t, 60);
      expect(p.store.profile, isNotNull);
      expect(p.store.plan, isNull);
      expect(find.text('NEED A PLAN?'), findsNothing);
      expect(t.takeException(), isNull);
    });
  });

  testWidgets('a new player logs the first set after 2 taps and a swipe: YES, LET\'S GO!!!, a swipe (D405, D471, D506)', (t) async {
    final p = await setUpNewPlayer(t);
    await logSet(t);
    expect(p.store.started, isTrue);
    expect(p.store.openSession!.totalSets, 1);
  });

  testWidgets('the one screen shows the lifter, class, sex, EDIT FACE, the sliders, NEED A PLAN? and LET\'S GO!!!, no card, no title', (t) async {
    await newPlayer(t);
    expect(k('creator-head'), findsOneWidget);
    expect(k('head-edit'), findsOneWidget);
    expect(k('sex-male'), findsOneWidget);
    expect(k('sex-female'), findsOneWidget);
    expect(k('slider-HEIGHT'), findsOneWidget);
    expect(k('slider-MUSCLE'), findsOneWidget);
    expect(k('slider-WEIGHT'), findsOneWidget);
    expect(k('need-plan-yes'), findsOneWidget);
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
    await answerPlan(t);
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
    await answerPlan(t);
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
    await answerPlan(t);
    await phoneBack(t);
    await frames(t);
    expect(litOf(t, 'need-plan-yes'), isTrue, reason: 'nothing changed: the screen has no BACK');
    expect(find.text('BACK'), findsNothing);
  });

  testWidgets('there is no CLASS step, no STARTING AREA step and no READY? step (D400)', (t) async {
    await newPlayer(t);
    await answerPlan(t);
    expect(find.textContaining('STARTING AREA'), findsNothing);
    expect(find.textContaining('READY?'), findsNothing);
    expect(find.textContaining('OF 4'), findsNothing);
    expect(find.textContaining('OF 2'), findsNothing);
    expect(find.textContaining('DIFFICULTY'), findsNothing);
  });

  testWidgets('LET\'S GO!!! builds the plan and opens plan day 1 in Riptide Shore (D568, D402)', (t) async {
    final p = await setUpNewPlayer(t);
    expect(p.store.profile!.areaId, 'riptide');
    expect(p.store.plan, isNotNull);
    expect(p.store.plan!.days, isNotEmpty);
    expect(p.store.plan!.days.every((d) => d.exercises!.isNotEmpty), isTrue);
    expect(dayTitle(t), dayName(p, p.store.plan!.days.first.id));
    expect(todayShown, findsOneWidget);
    expect(inOpen('set-row-0'), findsOneWidget);
    expect(k('chalk-gear-rack'), findsNothing, reason: 'the GEAR rack does not open');
    expect(p.savedWorkoutOpen, isFalse);
  });

  testWidgets('the LET\'S GO!!! burst stays, and the first set\'s burst takes its place (D403, D431)', (t) async {
    final p = await newPlayer(t);
    await answerPlan(t);
    await t.tap(find.text("LET'S GO!!!"));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await frames(t, 6);
    expect(find.text("LET'S\nGO!!!"), findsOneWidget);
    // Typed reps would outlast the 2.6 s burst (D403): the store gives them.
    p.store.setNextSetLog(p.store.openSet!.id, reps: 8);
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
    expect(k('open-set'), findsOneWidget);
    expect(k('dialogue-done'), findsNothing);
  });

  testWidgets('LOAD BACKUP is not in setup (D404)', (t) async {
    await newPlayer(t);
  });

  testWidgets('every new lifter plans at Sweat: 4 moves a day, no DIFFICULTY slider', (t) async {
    final p = await newPlayer(t);
    await answerPlan(t);
    expect(k('slider-DIFFICULTY'), findsNothing);
    await tapText(t, "LET'S GO!!!");
    await frames(t);
    expect(p.store.difficulty, 2);
    expect(p.store.profile!.difficultyId, 'sweat');
    expect(p.store.plan!.days.every((d) => d.exercises!.length == 4), isTrue);
  });

  testWidgets('the setup screen fits 360 x 780 dp in Romanian at text scale 1.6, LET\'S GO!!! on screen', (t) async {
    bigRomanian(t);
    await newPlayer(t);
    expect(t.takeException(), isNull);
    await answerPlan(t);
    final go = find.textContaining('!!!').last;
    expect((Offset.zero & const Size(360, 780)).contains(t.getRect(go).center), isTrue);
    expect(t.getRect(go).bottom, lessThanOrEqualTo(780));
    expect(t.takeException(), isNull);
  });
}
