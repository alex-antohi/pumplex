// OPPO round 5 (docs/tickets/home-list/BUGS-phone.md): the open row stays in
// view when MOVE on LAST TIME makes DAY 1, "1 kilo", and LAST is of the same
// variation only.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/plan.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/coach_bubble.dart';

import 'support.dart';

void main() {
  flowSetUp();

  testWidgets('MOVE on LAST TIME makes DAY 1 and the open row stays in view (D444)', (t) async {
    final p = await phone(t);
    pastWorkout(p, {squat: 3, bench: 3, curl: 3});
    await p.open();
    await tapOn(t, inSection(squat, 'today-edit'));
    await tapKey(t, 'edit-later');
    await tapKey(t, 'edit-later');
    await phoneBack(t); // the sheet closes: DAY 1 is made now
    await frames(t);
    expect(p.store.plan!.days.single.exercises, [bench, curl, squat]);
    expect(openExercise(t), squat);
    final row = t.getRect(k('open-set')), bar = t.getRect(k('dialogue-done'));
    final list = t.getRect(k('exercise-list'));
    expect(row.top, greaterThanOrEqualTo(list.top - 1));
    expect(row.bottom, lessThanOrEqualTo(bar.top + 1), reason: 'not under LOG SET');
  });

  test('1 kilo is singular', () {
    String say(double kg) => coachText((key: 'buddy.setPlan', args: {'n': 1, 'kg': kg, 'reps': 8}));
    expect(say(1), 'Set 1. 1 kilo for 8 reps.');
    expect(say(2), 'Set 1. 2 kilos for 8 reps.');
    expect(coachText((key: 'buddy.history.best', args: {'kg': 1.0, 'reps': 1})), 'Your best: 1 kilo for 1 rep.');
    expect(coachText((key: 'buddy.hub.top', args: {'name': 'Squat', 'kg': 1.0, 'reps': 8})), 'Last time on Squat: 1 kilo for 8 reps.');
  });

  testWidgets('a variation with no history shows LAST —, not the other variation\'s weight', (t) async {
    final group = exerciseCatalog.groupOf(row);
    final other = exerciseCatalog.all
        .firstWhere((e) => e.id != row && e.equipment == 'barbell' && identical(exerciseCatalog.groupOf(e.id), group))
        .id;
    final p = await phone(t, plan: Plan([PlanDay(id: 'd1', kind: 'pull', exercises: [other])]));
    p.store.openCard(LogStore.freeKey);
    p.store.addToToday(row);
    p.store.setNextSetLog(row, kg: 22, reps: 5);
    p.store.addSet(row);
    p.store.finishWorkout();
    p.now = p.now.add(const Duration(days: 1));
    await p.open();
    String text(String key) => t.widget<Text>(k(key)).data!;
    expect(text('log-kg-number'), '—');
    expect(text('log-kg-last'), 'LAST —');
    expect(text('log-reps-last'), 'LAST —');
  });
}
