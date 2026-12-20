// Setup in 2 steps (user stories 39-44; D400-D405, D409, D431).
// Built by ticket 06.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';


import 'package:gym_app/i18n.dart';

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
  await tapText(t, 'NEXT: CLASS');
  await tapText(t, "LET'S GO!!!");
  await planAccept(t);
  return p;
}

void main() {
  flowSetUp();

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
    await tapText(t, 'ÎNAINTE: CLASA');
    await tapText(t, 'LA ATAC!!!');
    await planAccept(t);
    expect(p.store.profile!.character.sex, 'male', reason: 'the draft stays');
  });

  testWidgets('no EN | RO toggle on Home or in the profile (ticket 07)', (t) async {
    final p = await phone(t, plan: threeDays());
    await p.open();
    expect(k('setup-language'), findsNothing);
    expect(k('top-bar'), findsOneWidget);
  });

  testWidgets('CLASS has the DIFFICULTY slider and LET\'S GO!!!; BACK returns to CHARACTER (D400, D409)', (t) async {
    await newPlayer(t);
    await tapText(t, 'NEXT: CLASS');
    expect(find.text("LET'S GO!!!"), findsOneWidget);
    expect(find.text('DIFFICULTY'), findsOneWidget);
    expect(find.textContaining('MODE'), findsNothing, reason: 'it is DIFFICULTY everywhere the lifter reads');
    await tapText(t, 'BACK');
    expect(find.text('NEXT: CLASS'), findsOneWidget);
    await tapText(t, 'NEXT: CLASS');
    await phoneBack(t);
    expect(find.text('NEXT: CLASS'), findsOneWidget, reason: 'the phone back is BACK');
  });

  testWidgets('there is no STARTING AREA step and no READY? step (D400)', (t) async {
    await newPlayer(t);
    await tapText(t, 'NEXT: CLASS');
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
    await tapText(t, 'NEXT: CLASS');
    await t.tap(find.text("LET'S GO!!!"));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(k('plan-message'));
    await t.pump(const Duration(milliseconds: 500));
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
    await tapText(t, 'NEXT: CLASS');
    expect(find.textContaining('BACKUP'), findsNothing);
  });

  testWidgets('the mode shapes the plan and not the XP (D409)', (t) async {
    Future<int> planSize(String mode) async {
      final p = await phone(t, profile: null);
      await p.open();
      await tapText(t, 'NEXT: CLASS');
      final slider = t.getRect(k('slider-DIFFICULTY'));
      await t.tapAt(Offset(mode == 'easy' ? slider.left + 4 : slider.right - 4, slider.center.dy));
      await frames(t);
      await tapText(t, "LET'S GO!!!");
      await planAccept(t);
      return p.store.plan!.days.fold<int>(0, (sum, d) => sum + d.exercises!.length);
    }

    final easy = await planSize('easy');
    final hard = await planSize('hard');
    expect(hard, greaterThan(easy));
  });

  testWidgets('both setup steps fit 360 x 780 dp in Romanian at text scale 1.6', (t) async {
    bigRomanian(t);
    await newPlayer(t);
    expect(t.takeException(), isNull);
    await tapOn(t, find.textContaining('CLAS').last);
    expect(t.takeException(), isNull);
    final go = find.textContaining('!!!').last;
    expect((Offset.zero & const Size(360, 780)).contains(t.getRect(go).center), isTrue);
  });
}
