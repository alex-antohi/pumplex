// Setup in 2 steps (user stories 39-44; D400-D405, D409, D431).
// Ticket 06 builds it: its tests are skipped until then.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/content.dart';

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
  return p;
}

void main() {
  flowSetUp();

  skippedTest('a new player logs the first set in 3 taps: NEXT: CLASS, LET\'S GO!!!, LOG SET (D405)', (t) async {
    final p = await setUpNewPlayer(t);
    await logSet(t);
    expect(p.store.started, isTrue);
    expect(p.store.openSession!.totalSets, 1);
  }, skip: 'until ticket 06');

  skippedTest('CHARACTER shows only sex, the head, HEIGHT and MUSCLE (D401)', (t) async {
    await newPlayer(t);
    expect(k('creator-head'), findsOneWidget);
    expect(k('slider-HEIGHT'), findsOneWidget);
    expect(k('slider-MUSCLE'), findsOneWidget);
    expect(find.textContaining('WEIGHT'), findsNothing);
    expect(find.text('EN'), findsNothing);
    expect(find.text('RO'), findsNothing);
    expect(find.textContaining('SOUND'), findsNothing);
    expect(find.text('NEXT: CLASS'), findsOneWidget);
  }, skip: 'until ticket 06');

  skippedTest('CLASS has the MODE slider and LET\'S GO!!!; BACK returns to CHARACTER (D400, D409)', (t) async {
    await newPlayer(t);
    await tapText(t, 'NEXT: CLASS');
    expect(find.text("LET'S GO!!!"), findsOneWidget);
    expect(find.textContaining('MODE'), findsWidgets);
    expect(find.textContaining('DIFFICULTY'), findsNothing);
    await tapText(t, 'BACK');
    expect(find.text('NEXT: CLASS'), findsOneWidget);
    await tapText(t, 'NEXT: CLASS');
    await phoneBack(t);
    expect(find.text('NEXT: CLASS'), findsOneWidget, reason: 'the phone back is BACK');
  }, skip: 'until ticket 06');

  skippedTest('there is no STARTING AREA step and no READY? step (D400)', (t) async {
    await newPlayer(t);
    await tapText(t, 'NEXT: CLASS');
    expect(find.textContaining('STARTING AREA'), findsNothing);
    expect(find.textContaining('READY?'), findsNothing);
    expect(find.textContaining('OF 4'), findsNothing);
  }, skip: 'until ticket 06');

  skippedTest('LET\'S GO!!! builds the plan and opens plan day 1 with the class home area (D400, D402)', (t) async {
    final p = await setUpNewPlayer(t);
    final classId = p.store.profile!.classId;
    expect(p.store.profile!.areaId, defaultAreaFor(classId).id);
    expect(p.store.plan, isNotNull);
    expect(p.store.plan!.days, isNotEmpty);
    expect(p.store.plan!.days.every((d) => d.exercises!.isNotEmpty), isTrue);
    expect(dayTitle(t), dayName(p, p.store.plan!.days.first.id));
    expect(k('day-today'), findsOneWidget);
    expect(k('set-row-0'), findsOneWidget);
    expect(k('chalk-gear-rack'), findsNothing, reason: 'the GEAR rack does not open');
    expect(p.savedWorkoutOpen, isFalse);
  }, skip: 'until ticket 06');

  skippedTest('the LET\'S GO!!! burst stays, and the first set\'s burst takes its place (D403, D431)', (t) async {
    final p = await newPlayer(t);
    await tapText(t, 'NEXT: CLASS');
    await t.tap(find.text("LET'S GO!!!"));
    await frames(t, 6);
    expect(find.text("LET'S\nGO!!!"), findsOneWidget);
    await logSet(t);
    expect(find.text("LET'S\nGO!!!"), findsNothing);
    expect(p.store.started, isTrue);
  }, skip: 'until ticket 06');

  skippedTest('setup is not repeated after an app restart', (t) async {
    final p = await setUpNewPlayer(t);
    await p.open();
    expect(find.text('NEXT: CLASS'), findsNothing);
    expect(k('dialogue-done'), findsOneWidget);
  }, skip: 'until ticket 06');

  skippedTest('LOAD BACKUP is not in setup (D404)', (t) async {
    await newPlayer(t);
    expect(find.textContaining('BACKUP'), findsNothing);
    await tapText(t, 'NEXT: CLASS');
    expect(find.textContaining('BACKUP'), findsNothing);
  }, skip: 'until ticket 06');

  skippedTest('the mode shapes the plan and not the XP (D409)', (t) async {
    Future<int> planSize(String mode) async {
      final p = await phone(t, profile: null);
      await p.open();
      await tapText(t, 'NEXT: CLASS');
      final slider = t.getRect(k('slider-DIFFICULTY'));
      await t.tapAt(Offset(mode == 'easy' ? slider.left + 4 : slider.right - 4, slider.center.dy));
      await frames(t);
      await tapText(t, "LET'S GO!!!");
      return p.store.plan!.days.fold<int>(0, (sum, d) => sum + d.exercises!.length);
    }

    final easy = await planSize('easy');
    final hard = await planSize('hard');
    expect(hard, greaterThan(easy));
  }, skip: 'until ticket 06');

  skippedTest('both setup steps fit 360 x 780 dp in Romanian at text scale 1.6', (t) async {
    bigRomanian(t);
    await newPlayer(t);
    expect(t.takeException(), isNull);
    await tapOn(t, find.textContaining('CLAS').last);
    expect(t.takeException(), isNull);
    final go = find.textContaining('!!!').last;
    expect((Offset.zero & const Size(360, 780)).contains(t.getRect(go).center), isTrue);
  }, skip: 'until ticket 06');
}
