// Setup in 2 steps (user stories 39-44; D400-D405, D409, D431).
// Built by ticket 06.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';


import 'package:gym_app/i18n.dart';
import 'package:gym_app/pumplex.dart';

import 'support.dart';

/// A new install, on the CHARACTER step.
Future<Phone> newPlayer(WidgetTester t) async {
  final p = await phone(t, profile: null);
  await p.open();
  return p;
}

/// CHARACTER then CLASS then LET'S GO!!!.
Future<Phone> setUpNewPlayer(WidgetTester t) async {
  final p = await newPlayer(t);
  await toClassStep(t);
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
    testWidgets('the question and YES / NO show; neither is lit; NEXT is off', (t) async {
      final p = await newPlayer(t);
      expect(find.text('NEED A PLAN?'), findsOneWidget);
      expect(k('need-plan-yes'), findsOneWidget);
      expect(k('need-plan-no'), findsOneWidget);
      expect(litOf(t, 'need-plan-yes'), isFalse);
      expect(litOf(t, 'need-plan-no'), isFalse);
      await tapText(t, 'NEXT: CLASS');
      expect(find.text("LET'S GO!!!"), findsNothing, reason: 'NEXT waits for YES or NO');
      expect(find.text('NEXT: CLASS'), findsOneWidget);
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
      await toClassStep(t);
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
      await toClassStep(t, yes: false);
      await tapText(t, "LET'S GO!!!");
      await frames(t, 60);
      expect(p.store.profile, isNotNull);
      expect(p.store.plan, isNull);
      expect(find.text('NEED A PLAN?'), findsNothing);
      expect(t.takeException(), isNull);
    });
  });

  testWidgets('a new player logs the first set after 2 taps and a swipe: NEXT: CLASS, LET\'S GO!!!, a swipe (D405, D471, D506)', (t) async {
    final p = await setUpNewPlayer(t);
    await logSet(t);
    expect(p.store.started, isTrue);
    expect(p.store.openSession!.totalSets, 1);
  });

  testWidgets('CHARACTER shows sex, the head, HEIGHT, WEIGHT and MUSCLE', (t) async {
    await newPlayer(t);
    expect(k('creator-head'), findsOneWidget);
    expect(k('slider-HEIGHT'), findsOneWidget);
    expect(k('slider-MUSCLE'), findsOneWidget);
    expect(k('slider-WEIGHT'), findsOneWidget);
    // The EN | RO toggle sits in the top bar (ticket 07); no language row elsewhere.
    expect(find.descendant(of: k('top-bar'), matching: k('setup-language')), findsOneWidget);
    expect(find.text('EN'), findsOneWidget);
    expect(find.text('RO'), findsOneWidget);
    expect(find.textContaining('SOUND'), findsNothing);
    expect(find.text('NEXT: CLASS'), findsOneWidget);
  });

  testWidgets('the EN | RO toggle in the top bar switches the texts at once; the draft stays (ticket 07)', (t) async {
    final p = await newPlayer(t);
    await tapKey(t, 'sex-male');
    expect(t.getSize(k('setup-language')).height, greaterThanOrEqualTo(48));
    expect(t.getSize(k('setup-language')).width, greaterThanOrEqualTo(48));
    expect(find.bySemanticsLabel('LANGUAGE EN'), findsOneWidget);
    await tapKey(t, 'setup-language');
    expect(I18n.instance.language, 'ro');
    expect(find.text('ÎNAINTE: CLASA'), findsOneWidget);
    expect(find.text('NEXT: CLASS'), findsNothing);
    await answerPlan(t);
    await tapText(t, 'ÎNAINTE: CLASA');
    await tapText(t, 'LA ATAC!!!');
    expect(p.store.profile!.character.sex, 'male', reason: 'the draft stays');
  });

  testWidgets('no EN | RO toggle on Home or in the profile (ticket 07)', (t) async {
    final p = await phone(t, plan: threeDays());
    await p.open();
    expect(k('setup-language'), findsNothing);
    expect(k('top-bar'), findsOneWidget);
  });

  testWidgets('CLASS has no DIFFICULTY and has LET\'S GO!!!; BACK returns to CHARACTER (D400, D409)', (t) async {
    await newPlayer(t);
    await toClassStep(t);
    expect(find.text("LET'S GO!!!"), findsOneWidget);
    expect(find.text('DIFFICULTY'), findsNothing);
    expect(find.byKey(const ValueKey('difficulty-card')), findsNothing);
    await tapText(t, 'BACK');
    expect(find.text('NEXT: CLASS'), findsOneWidget);
    expect(litOf(t, 'need-plan-yes'), isTrue, reason: 'BACK shows the answer still lit');
    await toClassStep(t);
    await phoneBack(t);
    expect(find.text('NEXT: CLASS'), findsOneWidget, reason: 'the phone back is BACK');
  });

  testWidgets('there is no STARTING AREA step and no READY? step (D400)', (t) async {
    await newPlayer(t);
    await toClassStep(t);
    expect(find.textContaining('STARTING AREA'), findsNothing);
    expect(find.textContaining('READY?'), findsNothing);
    expect(find.textContaining('OF 4'), findsNothing);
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
    await toClassStep(t);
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
    expect(find.text('NEXT: CLASS'), findsNothing);
    expect(k('open-set'), findsOneWidget);
    expect(k('dialogue-done'), findsNothing);
  });

  testWidgets('LOAD BACKUP is not in setup (D404)', (t) async {
    await newPlayer(t);
    expect(find.textContaining('BACKUP'), findsNothing);
    await toClassStep(t);
    expect(find.textContaining('BACKUP'), findsNothing);
  });

  testWidgets('every new lifter plans at Sweat: 4 moves a day, no DIFFICULTY slider', (t) async {
    final p = await newPlayer(t);
    await toClassStep(t);
    expect(k('slider-DIFFICULTY'), findsNothing);
    await tapText(t, "LET'S GO!!!");
    await frames(t);
    expect(p.store.difficulty, 2);
    expect(p.store.profile!.difficultyId, 'sweat');
    expect(p.store.plan!.days.every((d) => d.exercises!.length == 4), isTrue);
  });

  testWidgets('both setup steps fit 360 x 780 dp in Romanian at text scale 1.6', (t) async {
    bigRomanian(t);
    await newPlayer(t);
    expect(t.takeException(), isNull);
    await answerPlan(t);
    await tapOn(t, find.textContaining('CLAS').last);
    expect(t.takeException(), isNull);
    final go = find.textContaining('!!!').last;
    expect((Offset.zero & const Size(360, 780)).contains(t.getRect(go).center), isTrue);
  });
}
