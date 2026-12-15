// XP, levels and bursts (user stories 52-55, 57, 58, 61; D406-D411, D416,
// D428, D431).

import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/content.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/plan.dart';
import 'package:gym_app/game/rules.dart';
import 'package:gym_app/store.dart';

import 'support.dart';

Profile _mode(String id) => Profile(
      character: paladin.character,
      classId: 'paladin',
      difficultyId: id,
      areaId: 'gainsgard',
    );

/// A one-off card with [ids], shown on HOME.
Future<Phone> freeCard(WidgetTester t, List<String> ids, {DateTime? at, Profile profile = paladin}) async {
  final p = await phone(t, profile: profile, at: at ?? plainXpTime(ids));
  p.store.openCard(LogStore.freeKey);
  for (final id in ids) {
    p.store.addToToday(id);
    while (p.store.plannedSets(id) < 3) {
      p.store.addPlannedSet(id); // a new exercise plans one row (D505)
    }
  }
  p.store.setPickedCard(ids.first);
  await p.show();
  return p;
}

/// The XP of the sets [ids] logged in this order in the workout started at
/// [at], counted by the rules of D406-D408 (CRITICAL! rolls by set number).
int xpOf(DateTime at, List<String> ids) {
  final count = <String, int>{};
  var xp = ids.isEmpty ? 0 : 50;
  for (final id in ids) {
    final key = exerciseCatalog.groupKeyOf(id);
    final n = count[key] = (count[key] ?? 0) + 1;
    if (n <= 10) xp += isCritical(isoNow(at), key, n) ? 30 : 10;
  }
  return xp;
}

void main() {
  flowSetUp();

  for (final mode in ['sofa', 'sweat', 'nightmare']) {
    testWidgets('10 XP a set in mode $mode, +50 once (D406, D408)', (t) async {
      final p = await freeCard(t, [squat], profile: _mode(mode));
      await logSet(t);
      expect(shownXp(t), barFor(60));
      await logSet(t);
      await logSet(t);
      expect(p.store.totalXp, 80);
      expect(shownXp(t), barFor(80));
    });
  }

  testWidgets('a forged exercise pays like any exercise (D406)', (t) async {
    final at = DateTime(2026, 11, 21, 10);
    final p = await phone(t, at: at);
    final move = p.store.forge({'move.curl', 'tool.dumbbell'}, 'biceps', null);
    p.store.openCard(LogStore.freeKey);
    p.store.addToToday(move.id);
    while (p.store.plannedSets(move.id) < 3) {
      p.store.addPlannedSet(move.id);
    }
    p.store.setPickedCard(move.id);
    await p.show();
    await logSet(t);
    await logSet(t);
    expect(p.store.totalXp, xpOf(at, [move.id, move.id]));
    expect(shownXp(t), barFor(p.store.totalXp));
  });

  testWidgets('FIRST SET! comes once in a workout, not again for a second exercise', (t) async {
    await freeCard(t, [squat, bench]);
    await setReps(t);
    await t.tap(k('dialogue-done'));
    await frames(t, 4);
    expect(burst(t), startsWith('FIRST SET!'));
    await frames(t, 40);
    await t.tap(k('dialogue-done'));
    await frames(t, 4);
    expect(burst(t), isNot(contains('FIRST SET!')));
    await frames(t, 40);
    await tapOn(t, inSection(bench, 'set-row-0'));
    await setReps(t);
    await t.tap(k('dialogue-done'));
    await frames(t, 4);
    expect(burst(t), isNot(contains('FIRST SET!')));
    expect(shownXp(t), barFor(80));
  });

  testWidgets('FIRST SET! does not fire again when the first set is removed and others are left', (t) async {
    final p = await freeCard(t, [squat]);
    await logSet(t);
    await logSet(t);
    await trashSet(t, 0);
    await t.tap(k('dialogue-done'));
    await frames(t, 4);
    expect(burst(t), isNot(contains('FIRST SET!')));
    expect(p.store.totalXp, 70);
  });

  testWidgets('after the trash of the only set the next set is a first set again (D457)', (t) async {
    final p = await freeCard(t, [squat]);
    await logSet(t);
    await trashSet(t, 0);
    await t.tap(k('dialogue-done'));
    await frames(t, 4);
    expect(burst(t), startsWith('FIRST SET!'));
    expect(p.store.totalXp, 60);
  });

  testWidgets('each new workout has its own FIRST SET!', (t) async {
    final p = await freeCard(t, [squat]);
    await logSet(t);
    await finishAndSave(t);
    p.now = p.now.add(const Duration(days: 1));
    await t.tap(k('dialogue-done'));
    await frames(t, 4);
    expect(burst(t), anyOf(startsWith('FIRST SET!'), startsWith('CRITICAL!')));
    expect(p.store.totalXp, greaterThanOrEqualTo(120));
  });

  testWidgets('CRITICAL! pays 3 times and the trash takes it all back (D408)', (t) async {
    var at = DateTime(2026, 11, 21, 10);
    while (!isCritical(isoNow(at), exerciseCatalog.groupKeyOf(squat), 2) ||
        isCritical(isoNow(at), exerciseCatalog.groupKeyOf(squat), 1)) {
      at = at.add(const Duration(seconds: 1));
    }
    final p = await freeCard(t, [squat], at: at);
    await logSet(t);
    await t.tap(k('dialogue-done'));
    await frames(t, 4);
    expect(burst(t), startsWith('CRITICAL!'));
    expect(p.store.totalXp, 90);
    await frames(t);
    await trashSet(t, 1, id: squat);
    expect(p.store.totalXp, 60);
    expect(shownXp(t), barFor(60));
    await t.tap(k('dialogue-done'));
    await frames(t, 4);
    expect(burst(t), startsWith('CRITICAL!'), reason: 'the roll is the same again (D416)');
    expect(p.store.totalXp, 90);
  });

  testWidgets('the 11th set pays like any set: there is no cap (D491)', (t) async {
    final p = await freeCard(t, [squat]);
    p.store.setNextSetLog(squat, reps: 8);
    for (var i = 0; i < 9; i++) {
      p.store.addSet(squat);
    }
    await frames(t);
    await tapOn(t, inSection(squat, 'set-more'));
    await t.tap(k('dialogue-done'));
    await frames(t, 4);
    expect(p.store.totalXp, 150);
    await frames(t, 40);
    await tapOn(t, inSection(squat, 'set-more'));
    await t.tap(k('dialogue-done'));
    await frames(t, 4);
    expect(burst(t), contains('+10 XP'));
    expect(find.text('+1 SET'), findsNothing);
    expect(p.store.totalXp, 160);
  });

  testWidgets('after 10 sets of one exercise, the next exercise pays too (D491)', (t) async {
    final p = await freeCard(t, [squat, bench]);
    for (var i = 0; i < 10; i++) {
      p.store.addSet(squat);
    }
    p.store.setPickedCard(bench);
    await frames(t);
    await logSet(t);
    expect(p.store.totalXp, 160);
  });

  testWidgets('with 11 sets, the trash takes the XP of one set; the total is a fresh count (D428, D491)', (t) async {
    final p = await freeCard(t, [squat]);
    for (var i = 0; i < 11; i++) {
      p.store.addSet(squat);
    }
    await frames(t);
    expect(p.store.totalXp, 160);
    await trashSet(t, 10, id: squat);
    expect(p.store.openSession!.totalSets, 10);
    expect(p.store.totalXp, 150);
    await tapOn(t, inSection(squat, 'set-more'));
    await logSet(t);
    expect(p.store.totalXp, 160);
    await trashSet(t, 2, id: squat);
    expect(p.store.openSession!.totalSets, 10);
    expect(p.store.totalXp, 150, reason: 'a fresh count of the 10 sets left');
  });

  testWidgets('a set removed in the middle gives a fresh count of the sets left (D408, D428)', (t) async {
    final at = DateTime(2026, 11, 21, 10);
    final p = await freeCard(t, [squat], at: at);
    for (var i = 0; i < 4; i++) {
      if (i == 3) await tapOn(t, inSection(squat, 'set-more'));
      await logSet(t);
    }
    expect(p.store.totalXp, xpOf(at, List.filled(4, squat)));
    await trashSet(t, 1, id: squat);
    expect(p.store.openSession!.totalSets, 3);
    expect(p.store.totalXp, xpOf(at, List.filled(3, squat)));
    expect(shownXp(t), barFor(p.store.totalXp));
    await p.open();
    expect(p.store.totalXp, xpOf(at, List.filled(3, squat)), reason: 'the same after a restart (D416)');
  });

  group('levels (D411, D431)', () {
    /// A workout one set below the next level: the next LOG SET levels up.
    Future<Phone> oneSetBelow(WidgetTester t) async {
      final ids = [squat, bench, row, curl, deadlift];
      final p = await freeCard(t, ids);
      for (final id in ids) {
        p.store.setNextSetLog(id, reps: 8); // LOG SET needs reps (D468)
      }
      for (final id in ids) {
        p.store.setPickedCard(id);
        for (var i = 0; i < 10; i++) {
          final l = levelFor(p.store.totalXp);
          if (l.need - l.into <= 10) {
            await frames(t);
            return p;
          }
          p.store.addSet(id);
        }
      }
      throw StateError('no level below the cap');
    }

    testWidgets('a level-up is a burst: LEVEL n, no tap, LOG SET free, and it goes by itself', (t) async {
      final p = await oneSetBelow(t);
      final level = shownLevel(t);
      final sets = p.store.openSession!.totalSets;
      await t.tap(k('dialogue-done'));
      for (var i = 0; i < 100 && find.text('LEVEL ${level + 1}').evaluate().isEmpty; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(find.text('LEVEL ${level + 1}'), findsOneWidget);
      expect(find.text('SEE IT'), findsNothing);
      expect(shownLevel(t), level + 1);
      await t.tap(k('dialogue-done'));
      await frames(t, 4);
      expect(p.store.openSession!.totalSets, sets + 2, reason: 'LOG SET works under the burst');
      await frames(t, 120);
      expect(k('level-burst'), findsNothing);
    });

    testWidgets('the trash on the level set takes the level back (level-down, D408)', (t) async {
      final p = await oneSetBelow(t);
      final level = shownLevel(t);
      final xp = p.store.totalXp;
      await logSet(t);
      expect(shownLevel(t), level + 1);
      final id = p.store.openSession!.setOrder.last;
      await frames(t, 120); // the LEVEL burst goes
      await trashSet(t, p.store.setsToday(id) - 1, id: id);
      expect(shownLevel(t), level);
      expect(p.store.totalXp, xp);
      expect(shownXp(t), barFor(xp));
    });

    testWidgets('DISCARD can take a level back', (t) async {
      final p = await oneSetBelow(t);
      expect(shownLevel(t), greaterThan(1));
      await logSet(t);
      await finishAndDiscard(t);
      expect(shownLevel(t), 1);
      expect(p.store.totalXp, 0);
    });

    testWidgets('on one tap the set burst plays first, then LEVEL (D431)', (t) async {
      final p = await oneSetBelow(t);
      final level = shownLevel(t);
      await t.tap(k('dialogue-done'));
      await frames(t, 2);
      expect(find.text('LEVEL ${level + 1}'), findsNothing, reason: "the set's own burst comes first");
      expect(burst(t), isNotEmpty);
      expect(p.store.started, isTrue);
      await frames(t, 120);
    });
  });

  testWidgets('a mark colour opens only on a title level: SKY at 6, not 5 (D410)', (t) async {
    final p = await phone(t, plan: Plan(threeDays().days));
    await p.open();
    expect(inkAtLevel(5), isNull);
    expect(inkAtLevel(6), 'sky');
    expect(inkAtLevel(10), 'orange');
    expect(inkAtLevel(15), 'violet');
    expect(inkAtLevel(20), 'pink');
    for (var l = 2; l <= 25; l++) {
      if (inkAtLevel(l) != null) expect(isTitleLevel(l), isTrue, reason: 'level $l');
    }
  });

  testWidgets('the LEVEL burst fits 360 x 780 dp in Romanian at text scale 1.6', (t) async {
    bigRomanian(t);
    final p = await freeCard(t, [squat, bench]);
    for (final id in [squat, bench]) {
      p.store.setNextSetLog(id, reps: 8);
    }
    for (var i = 0; i < 10; i++) {
      final l = levelFor(p.store.totalXp);
      if (l.need - l.into <= 10) break;
      p.store.addSet(squat);
    }
    await frames(t);
    await t.tap(k('dialogue-done'));
    for (var i = 0; i < 120 && k('level-burst').evaluate().isEmpty; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    await frames(t, 6);
    expect(t.takeException(), isNull);
    await frames(t, 120);
  });
}
