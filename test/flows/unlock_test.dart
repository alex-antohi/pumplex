// The unlock moment (progression 06; D559, D566, D567, D576, D577): a set
// that opens an area makes the LEVEL burst say NEW AREA, one coach line and a
// lime dot on the level button.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/reward_ladder.dart';
import 'package:gym_app/game/rules.dart';
import 'package:gym_app/store.dart';

import 'support.dart';

const _ids = [squat, bench, row, curl, deadlift];

Profile get _riptide => Profile(
      character: paladin.character,
      classId: 'paladin',
      difficultyId: 'sweat',
      areaId: 'riptide',
      highestLevel: 1,
    );

const _lineEn = 'Gainsgard Keep is open. Tap your level to go there.';

/// A phone at level 7, one set below level 8: the next LOG SET opens Gainsgard.
/// The past workouts bring the XP; no set of the open card is a CRITICAL!.
Future<Phone> oneSetBelow8(WidgetTester t, {int level = 8}) async {
  final p = await phone(t, profile: _riptide, at: plainXpTime(_ids));
  var guard = 0;
  while (levelFor(p.store.totalXp).level < level - 1 && guard++ < 200) {
    pastWorkout(p, {squat: 5});
  }
  p.store.openCard(LogStore.freeKey);
  for (final id in _ids) {
    p.store.addToToday(id);
    while (p.store.plannedSets(id) < 3) {
      p.store.addPlannedSet(id);
    }
    p.store.setNextSetLog(id, reps: 8);
  }
  for (final id in _ids) {
    p.store.setPickedCard(id);
    for (var i = 0; i < 10; i++) {
      final l = levelFor(p.store.totalXp);
      if (l.level == level - 1 && l.need - l.into <= 10) {
        await p.show();
        return p;
      }
      p.store.addSet(id);
    }
  }
  throw StateError('no level below the cap');
}

Future<void> logAndWaitForBurst(WidgetTester t) async {
  await logSet(t, settle: 0);
  for (var i = 0; i < 100 && k('level-burst').evaluate().isEmpty; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> burstGone(WidgetTester t) async {
  for (var i = 0; i < 160 && k('level-burst').evaluate().isNotEmpty; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
  await frames(t, 10);
}

void main() {
  flowSetUp();

  test('two areas in one moment: the ladder gives both, the last is the higher one', () {
    final areas = [for (final r in rungsBetween(7, 18)) if (r.areaId != null) r.areaId];
    expect(areas, ['gainsgard', 'rustbelt', 'arcade']);
  });

  testWidgets('a set to level 8 shows NEW AREA, then the coach line, and a dot waits on the level button', (t) async {
    final p = await oneSetBelow8(t);
    expect(p.store.highestLevel, 7);
    expect(k('level-dot'), findsNothing);
    await logAndWaitForBurst(t);
    expect(find.text('LEVEL 8'), findsOneWidget);
    expect(find.text('NEW AREA: GAINSGARD KEEP'), findsOneWidget);
    expect(find.text(_lineEn), findsNothing); // after the burst, not with it
    expect(k('level-dot'), findsOneWidget);
    expect(p.store.profile!.areaId, 'riptide'); // the scene never moves
    await burstGone(t);
    expect(find.text(_lineEn), findsOneWidget);
    // The dot reads to a screen reader.
    final semantics = t.ensureSemantics();
    await frames(t, 2);
    expect(t.getSemantics(k('top-level')).label, endsWith('New area open.'));
    semantics.dispose();
  });

  testWidgets('the line stays until the next set; the dot stays after a restart', (t) async {
    final p = await oneSetBelow8(t);
    await logAndWaitForBurst(t);
    await burstGone(t);
    expect(find.text(_lineEn), findsOneWidget);
    await p.open();
    expect(k('level-dot'), findsOneWidget, reason: 'the dot is kept after the app closes');
    expect(p.store.newArea, 'gainsgard');
  });

  testWidgets('a Buddy tap ends the line', (t) async {
    await oneSetBelow8(t).then((p) async {
      await logAndWaitForBurst(t);
      await burstGone(t);
      expect(find.text(_lineEn), findsOneWidget);
      await tapKey(t, 'workout-character');
      expect(find.text(_lineEn), findsNothing);
      expect(p.store.areaLine, isNull);
    });
  });

  testWidgets('the Level menu clears the dot', (t) async {
    final p = await oneSetBelow8(t);
    await logAndWaitForBurst(t);
    await burstGone(t);
    await tapKey(t, 'top-level');
    expect(p.store.newArea, isNull);
    await phoneBack(t);
    expect(k('level-dot'), findsNothing);
    await p.open();
    expect(k('level-dot'), findsNothing);
  });

  testWidgets('REMOVE and a second rise to level 8 show nothing', (t) async {
    final p = await oneSetBelow8(t);
    await logAndWaitForBurst(t);
    await burstGone(t);
    await tapKey(t, 'top-level'); // looks at it: no dot
    await phoneBack(t);
    await deleteSet(t, 0, id: p.store.openSession!.exercises.last.exerciseId);
    final before = p.store.highestLevel;
    expect(before, 8, reason: 'Gainsgard stays open when sets go');
    await logSet(t, settle: 0);
    await frames(t, 100);
    expect(k('level-burst'), findsNothing);
    expect(find.textContaining('NEW AREA'), findsNothing);
    expect(k('level-dot'), findsNothing);
    expect(find.text(_lineEn), findsNothing);
  });

  testWidgets('a burst dropped by the profile leaves the line for the next return to Home', (t) async {
    final p = await oneSetBelow8(t);
    await logAndWaitForBurst(t);
    await tapKey(t, 'top-level'); // the Level menu (clears the dot)
    await tapKey(t, 'level-menu-profile'); // the profile drops the burst
    await frames(t, 20);
    expect(k('level-burst'), findsNothing);
    expect(p.store.areaLine, 'gainsgard');
    await tapKey(t, 'profile-back');
    await frames(t, 20);
    expect(find.text(_lineEn), findsOneWidget);
  });

  testWidgets('LOAD BACKUP and DELETE CHARACTER clear the dot', (t) async {
    final p = await oneSetBelow8(t);
    await logAndWaitForBurst(t);
    await burstGone(t);
    expect(p.store.newArea, 'gainsgard');
    await p.store.importBackup(p.store.backupJson());
    expect(p.store.newArea, isNull);
    expect(p.prefs.containsKey(LogStore.newAreaKey), isFalse);
    // The same moment again, then DELETE.
    p.store.announceNewArea('gainsgard');
    expect(p.store.newArea, 'gainsgard');
    await p.store.deleteEverything();
    expect(p.store.newArea, isNull);
    expect(p.prefs.containsKey(LogStore.newAreaKey), isFalse);
  });

  testWidgets('the first start of an old character and LOAD open quietly', (t) async {
    final p = await phone(t, profile: Profile(
      character: paladin.character,
      classId: 'paladin',
      difficultyId: 'sweat',
      areaId: 'riptide',
    ));
    for (var i = 0; i < 12; i++) {
      pastWorkout(p, {squat: 10});
    }
    await p.open(); // no field: the level counted now, no unlock moment
    expect(p.store.highestLevel, greaterThanOrEqualTo(8));
    expect(p.store.newArea, isNull);
    expect(k('level-dot'), findsNothing);
    expect(find.textContaining('NEW AREA'), findsNothing);
  });

  testWidgets('the burst and the line fit 360 x 780 dp in Romanian at text scale 1.6', (t) async {
    bigRomanian(t);
    final p = await oneSetBelow8(t);
    await logAndWaitForBurst(t);
    expect(find.text('ZONĂ NOUĂ: CETATEA GAINSGARD'), findsOneWidget);
    expect(t.takeException(), isNull);
    await burstGone(t);
    expect(find.text('Cetatea Gainsgard e deschisă. Atinge nivelul ca să ajungi acolo.'), findsOneWidget);
    expect(k('level-dot'), findsOneWidget);
    expect(t.takeException(), isNull);
    expect(p.store.newArea, 'gainsgard');
  });

  testWidgets('the same at 360 x 791 dp with real insets', (t) async {
    t.view.physicalSize = const Size(1080, 2373);
    t.view.devicePixelRatio = 3;
    t.view.padding = const FakeViewPadding(top: 120, bottom: 72);
    addTearDown(t.view.reset);
    await oneSetBelow8(t);
    await logAndWaitForBurst(t);
    expect(find.text('NEW AREA: GAINSGARD KEEP'), findsOneWidget);
    await burstGone(t);
    expect(find.text(_lineEn), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
