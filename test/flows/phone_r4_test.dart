// OPPO round 4 (docs/tickets/home-list/BUGS-phone.md): one rep is "1 REP" /
// "1 REPETARE", and MOVE of a closed exercise does not open it.

import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/plan.dart';
import 'package:gym_app/views/play.dart';

import 'support.dart';

const pushups = 'Pushups';

Plan _day() => Plan([const PlanDay(id: 'd1', kind: 'push', exercises: [pushups, squat, bench])]);

void main() {
  flowSetUp();

  for (final (lang, one, many) in [('en', 'REP', 'REPS'), ('ro', 'REPETARE', 'REPETĂRI')]) {
    testWidgets('$lang: 1 rep is singular in the row a screen reader hears', (t) async {
      final h = t.ensureSemantics();
      final p = await phone(t, plan: _day());
      if (lang == 'ro') bigRomanian(t);
      await p.open();
      expect(inOpen('set-reps-0'), findsOneWidget);
      p.store.setNextSetLog(pushups, reps: 1);
      await p.show();
      await frames(t);
      expect(t.getSemantics(inSection(pushups, 'set-row-0')).label, contains(' 1 ${one.toLowerCase()},'));
      await logSet(t); // set 1; set 2 opens
      expect(t.getSemantics(inSection(pushups, 'set-row-0')).label, contains(' 1 ${one.toLowerCase()},'));
      expect(SessionPage.setValues(const SetLog(reps: 1)), '1 $one');
      expect(SessionPage.setValues(const SetLog(reps: 2)), '2 $many');
      h.dispose();
    });
  }

  // A move is the lift of a card (ticket 07): the store's own call.
  for (final (way, id, to) in [('earlier', bench, 1), ('later', squat, 2)]) {
    testWidgets('a move $way of a closed exercise: the open row stays on its exercise', (t) async {
      final p = await phone(t, plan: _day());
      await p.open();
      expect(openExercise(t), pushups);
      p.store.moveInTodayTo(id, to);
      await frames(t);
      expect(p.store.todayIds, [pushups, bench, squat]);
      expect(openExercise(t), pushups);
      expect(p.store.pickedCard, pushups);
    });
  }
}
