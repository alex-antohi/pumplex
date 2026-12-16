// The DAY sheet (D390) and BUILD A PLAN (D389, D432): what the PLAN sheet did
// for a day and for the plan, on the card now. Plus the app keyboard of the
// day name (D173, D197).

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/plan.dart';
import 'package:gym_app/i18n.dart' as i18n;
import 'package:gym_app/pumplex.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/forge.dart' show ArcadeKeyboard;

import 'flows/support.dart';

Plan twoDays() => Plan(threeDays().days.take(2).toList());

String nameText(WidgetTester t) => t.widget<Text>(k('day-name-text')).data!;

Future<void> openDay(WidgetTester t) => tapKey(t, 'day-edit');

bool off(WidgetTester t, String key) => t.widget<BrutalButton>(k(key)).onTap == null;

/// The app text of [key] (the tests name their tester `t`).
String t_(String key) => i18n.t(key);

/// A plan of [n] days, DAY 1 to DAY n, each with a squat.
Plan manyDays(int n) => Plan([for (var i = 1; i <= n; i++) PlanDay(id: 'd$i', kind: 'push', exercises: const [squat])]);

/// The day ids of the ORDER rows, top to bottom (D660).
List<String> orderIds(WidgetTester t) {
  final rows = kPrefix('order-row-').evaluate().map((e) => (e.widget.key! as ValueKey<String>).value.substring('order-row-'.length)).toList();
  rows.sort((a, b) => t.getTopLeft(k('order-row-$a')).dy.compareTo(t.getTopLeft(k('order-row-$b')).dy));
  return rows;
}

/// The name shown on day [id]'s ORDER row.
String orderName(WidgetTester t, String id) => t.widget<Text>(k('order-name-$id')).data!;

/// The place (1 = the first) that carries the TODAY tag (D662).
int todayPlace(WidgetTester t) {
  for (var n = 1; k('order-place-$n').evaluate().isNotEmpty; n++) {
    if (find.descendant(of: k('order-place-$n'), matching: k('order-today')).evaluate().isNotEmpty) return n;
  }
  return 0;
}

/// The day id of the row at the TODAY place (D662).
String todayRow(WidgetTester t) => orderIds(t)[todayPlace(t) - 1];

/// The number shown at place [n].
String placeText(WidgetTester t, int n) => t.widget<Text>(k('order-number-$n')).data!;

/// Scrolls the DAY sheet until [key] is built and in view (the rows are built
/// lazily).
Future<void> scrollTo(WidgetTester t, String key) async {
  await t.scrollUntilVisible(k(key), 100, scrollable: find.descendant(of: k('day-sheet'), matching: find.byType(Scrollable)).first);
  await frames(t);
}

/// The phone at [height] dp with real insets: 36 dp on top, 24 dp at the bottom.
void phoneSize(WidgetTester t, double height) {
  t.view.physicalSize = Size(1080, height * 3);
  t.view.padding = const FakeViewPadding(top: 108, bottom: 72);
  t.view.viewPadding = const FakeViewPadding(top: 108, bottom: 72);
}

/// The screen-reader action [label] of day [id]'s ORDER row; false: it has none.
Future<bool> orderAction(WidgetTester t, String id, String label) async {
  final handle = t.ensureSemantics();
  final node = t.getSemantics(k('order-row-$id'));
  final action = CustomSemanticsAction.getIdentifier(CustomSemanticsAction(label: label));
  final has = node.getSemanticsData().customSemanticsActionIds?.contains(action) ?? false;
  if (has) node.owner!.performAction(node.id, SemanticsAction.customAction, action);
  handle.dispose();
  await frames(t);
  return has;
}

/// The rack with none of the class tools.
const noGear = {LogStore.myGearKey: '{"added":[],"removed":["barbell","ezbar","dumbbell","kettlebell","bodyweight"]}'};

void main() {
  flowSetUp();

  group('the DAY sheet (D390)', () {
    testWidgets('the name: the app keyboard; OK saves; empty goes back to DAY n', (t) async {
      final p = await phone(t, plan: twoDays());
      await p.open();
      await openDay(t);
      expect(nameText(t), 'DAY 1');
      await tapKey(t, 'day-name');
      expect(find.byType(ArcadeKeyboard), findsOneWidget);
      await tapKey(t, 'key-A');
      await tapKey(t, 'key-B');
      await tapKey(t, 'key-ok');
      expect(find.byType(ArcadeKeyboard), findsNothing);
      expect(nameText(t), 'AB');
      expect(dayTitle(t), 'AB');
      await tapKey(t, 'day-name');
      await tapKey(t, 'key-del');
      await tapKey(t, 'key-del');
      await tapKey(t, 'key-ok');
      expect(nameText(t), 'DAY 1');
      expect(p.store.plan!.days.first.name, isNull);
    });

    testWidgets('no MOVE EARLIER, MOVE LATER or REMOVE DAY buttons: ORDER does them (D481, D660)', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await openDay(t);
      expect(k('day-name'), findsOneWidget);
      expect(k('day-earlier'), findsNothing);
      expect(k('day-later'), findsNothing);
      expect(k('day-remove'), findsNothing);
    });

    testWidgets('a long press on the day name opens the DAY sheet, as a tap; nothing lifts (D664)', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      final thumb = await longPress(t, k('day-edit'));
      expect(k('lift-float'), findsNothing);
      expect(k('lift-trash'), findsNothing);
      await release(t, thumb);
      expect(k('day-sheet'), findsOneWidget);
      expect(k('day-order'), findsOneWidget);
      expect(p.store.plan!.days.map((d) => d.id), ['d1', 'd2', 'd3']);
    });

    testWidgets('the day name has no move or remove action for screen readers: the ORDER rows have them (D664)', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      final handle = t.ensureSemantics();
      final data = t.getSemantics(k('day-edit')).getSemanticsData();
      for (final label in ['Move earlier', 'Move later', t_('today.removeYes')]) {
        final id = CustomSemanticsAction.getIdentifier(CustomSemanticsAction(label: label));
        expect(data.customSemanticsActionIds?.contains(id) ?? false, isFalse, reason: label);
      }
      expect(data.hasAction(SemanticsAction.tap), isTrue);
      handle.dispose();
    });

    testWidgets('after the first set a long press on the day name opens the sheet with no ORDER', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await logSet(t);
      final thumb = await longPress(t, k('day-edit'));
      expect(k('lift-float'), findsNothing);
      await release(t, thumb);
      expect(k('day-sheet'), findsOneWidget);
      expect(k('day-order'), findsNothing);
    });

    testWidgets('a LAST TIME card: the sign opens the sheet; SAVE AS PLAN DAY opens the new day', (t) async {
      final p = await phone(t); // no plan: it opens on LAST TIME (D450)
      pastWorkout(p, {curl: 1});
      await p.open();
      await openDay(t);
      expect(k('day-remove'), findsNothing);
      expect(k('day-order'), findsNothing);
      await tapKey(t, 'day-save');
      expect(k('day-sheet'), findsNothing);
      expect(p.store.plan!.days.single.exercises, [curl]);
      expect(p.store.cardKey, p.store.plan!.days.single.id);
      expect(p.savedWorkoutOpen, isFalse);
    });

    testWidgets('a one-off card with no exercise: the day name takes no tap', (t) async {
      final p = await phone(t, plan: twoDays());
      p.store.openCard(LogStore.freeKey);
      await p.show();
      expect(t.widget<Semantics>(k('day-edit')).properties.onTap, isNull);
      await openDay(t);
      expect(k('day-sheet'), findsNothing);
    });

  });

  group('ORDER in the DAY sheet (D660, D662, D663, D664)', () {
    testWidgets('one row for each plan day: place, name, trash; TODAY on today\'s place', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await openDay(t);
      expect(k('day-order'), findsOneWidget);
      expect(orderIds(t), ['d1', 'd2', 'd3']);
      expect([for (final id in orderIds(t)) orderName(t, id)], [for (final id in ['d1', 'd2', 'd3']) dayName(p, id)]);
      expect([placeText(t, 1), placeText(t, 2), placeText(t, 3)], ['1', '2', '3']);
      expect(k('order-trash-d3'), findsOneWidget);
      expect(k('order-today'), findsOneWidget);
      expect(todayRow(t), p.store.nextPlanDay!.id);
      expect(kPrefix('order-row-${LogStore.lastKey}'), findsNothing);
      expect(kPrefix('order-row-${LogStore.newKey}'), findsNothing);
    });

    testWidgets('DAY n names follow the place', (t) async {
      final p = await phone(t, plan: manyDays(3));
      await p.open();
      await openDay(t);
      expect([for (final id in orderIds(t)) orderName(t, id)], ['DAY 1', 'DAY 2', 'DAY 3']);
      await orderAction(t, 'd1', t_('today.moveDown'));
      expect(orderIds(t), ['d2', 'd1', 'd3']);
      expect([for (final id in orderIds(t)) orderName(t, id)], ['DAY 1', 'DAY 2', 'DAY 3']);
    });

    testWidgets('screen reader: Move up, Move down, Remove; TODAY stays on its place (D620)', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await openDay(t);
      final today = todayRow(t);
      final place = orderIds(t).indexOf(today);
      expect(await orderAction(t, 'd1', t_('today.moveUp')), isFalse);
      expect(await orderAction(t, 'd3', t_('today.moveDown')), isFalse);
      expect(await orderAction(t, 'd1', t_('today.moveDown')), isTrue);
      expect(p.store.plan!.days.map((d) => d.id), ['d2', 'd1', 'd3']);
      expect(orderIds(t), ['d2', 'd1', 'd3']);
      expect(orderIds(t).indexOf(todayRow(t)), place);
      expect(todayRow(t), p.store.nextPlanDay!.id);
      expect(await orderAction(t, 'd3', t_('today.moveUp')), isTrue);
      expect(p.store.plan!.days.map((d) => d.id), ['d2', 'd3', 'd1']);
      final handle = t.ensureSemantics();
      expect(t.getSemantics(k('order-row-d3')).label, contains(dayName(p, 'd3')));
      handle.dispose();
    });

    testWidgets('the trash asks REMOVE THIS DAY?; KEEP keeps, REMOVE removes', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await openDay(t);
      await tapKey(t, 'order-trash-d2');
      expect(find.text(t_('plan.removeDay')), findsOneWidget);
      await tapKey(t, 'day-remove-cancel');
      expect(p.store.plan!.days.length, 3);
      await tapKey(t, 'order-trash-d2');
      await tapKey(t, 'day-remove-confirm');
      expect(p.store.plan!.days.map((d) => d.id), ['d1', 'd3']);
      expect(k('day-sheet'), findsOneWidget);
      expect(orderIds(t), ['d1', 'd3']);
      await orderAction(t, 'd3', t_('today.removeYes'));
      expect(find.text(t_('plan.removeDay')), findsOneWidget);
    });

    testWidgets('1 plan day: one row with its trash and no move', (t) async {
      final p = await phone(t, plan: manyDays(1));
      await p.open();
      await openDay(t);
      expect(orderIds(t), ['d1']);
      expect(k('order-trash-d1'), findsOneWidget);
      expect(await orderAction(t, 'd1', t_('today.moveUp')), isFalse);
      expect(await orderAction(t, 'd1', t_('today.moveDown')), isFalse);
    });

    testWidgets('after the first set there is no ORDER', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await logSet(t);
      expect(p.store.started, isTrue);
      await openDay(t);
      expect(k('day-sheet'), findsOneWidget);
      expect(k('day-order'), findsNothing);
      expect(kPrefix('order-row-'), findsNothing);
    });

    for (final h in const [780.0, 791.0]) {
      testWidgets('360 x $h with insets: three days fit, a drag moves a day', (t) async {
        final p = await phone(t, plan: threeDays());
        phoneSize(t, h);
        await p.open();
        await openDay(t);
        expect(t.takeException(), isNull);
        final screen = Offset.zero & Size(360, h);
        expect(screen.contains(t.getRect(k('order-trash-d3')).center), isTrue);
        await longPressDrag(t, k('order-name-d1'), t.getCenter(k('order-row-d3')) + const Offset(0, 14));
        expect(p.store.plan!.days.map((d) => d.id), ['d2', 'd3', 'd1']);
        await t.ensureVisible(k('day-done'));
        await frames(t);
        expect(screen.contains(t.getRect(k('day-done')).center), isTrue);
      });

      testWidgets('360 x $h with insets: 15 days, a held row at the bottom edge scrolls the list', (t) async {
        final p = await phone(t, plan: manyDays(15));
        phoneSize(t, h);
        await p.open();
        await openDay(t);
        final from = t.getCenter(k('order-name-d1'));
        final thumb = await longPress(t, k('order-name-d1'));
        await dragTo(t, thumb, Offset(from.dx, h - 50), from: from); // the 64 dp row (D665) reaches 40 dp under the finger
        await frames(t, 60); // 3 s at the edge
        final held = t.getRect(k('order-held'));
        expect(held.bottom, lessThanOrEqualTo(h), reason: 'the held row is not cut by the screen edge');
        await release(t, thumb);
        expect(p.store.plan!.days.indexWhere((d) => d.id == 'd1'), greaterThanOrEqualTo(9));
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('a long press on a row lifts it; a drop sets the order; the open day stays open (D661)', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      final open = p.store.cardKey;
      await openDay(t);
      final today = todayPlace(t);
      final places = [for (var n = 1; n <= 3; n++) t.getRect(k('order-place-$n'))];
      final from = t.getCenter(k('order-name-d1'));
      final thumb = await longPress(t, k('order-name-d1'));
      expect(k('order-held'), findsOneWidget);
      await dragTo(t, thumb, t.getCenter(k('order-row-d3')) + const Offset(0, 14), from: from);
      // The place numbers and TODAY stay while the row is held.
      expect([for (var n = 1; n <= 3; n++) t.getRect(k('order-place-$n'))], places);
      expect([placeText(t, 1), placeText(t, 2), placeText(t, 3)], ['1', '2', '3']);
      expect(todayPlace(t), today);
      await release(t, thumb);
      expect(k('order-held'), findsNothing);
      expect(p.store.plan!.days.map((d) => d.id), ['d2', 'd3', 'd1']);
      expect(orderIds(t), ['d2', 'd3', 'd1']);
      expect(todayPlace(t), today);
      expect(todayRow(t), p.store.nextPlanDay!.id);
      expect(p.store.cardKey, open);
    });

    testWidgets('a drag up moves a day earlier', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await openDay(t);
      await longPressDrag(t, k('order-name-d3'), t.getCenter(k('order-row-d1')) - const Offset(0, 14));
      expect(p.store.plan!.days.map((d) => d.id), ['d3', 'd1', 'd2']);
    });

    testWidgets('a long press on the trash lifts nothing', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await openDay(t);
      final from = t.getCenter(k('order-trash-d1'));
      final thumb = await longPress(t, k('order-trash-d1'));
      expect(k('order-held'), findsNothing);
      await dragTo(t, thumb, t.getCenter(k('order-row-d3')), from: from);
      await release(t, thumb);
      expect(p.store.plan!.days.map((d) => d.id), ['d1', 'd2', 'd3']);
    });

    testWidgets('1 plan day: a long press lifts nothing', (t) async {
      final p = await phone(t, plan: manyDays(1));
      await p.open();
      await openDay(t);
      final thumb = await longPress(t, k('order-name-d1'));
      expect(k('order-held'), findsNothing);
      await release(t, thumb);
    });

    group('TODAY keeps its place after a move (D620, D662)', () {
      /// 4 days, the last workout on d2: today is d3, place 3.
      Future<Phone> fourDaysTodayThird(WidgetTester t) async {
        final p = await phone(t, plan: manyDays(4));
        pastWorkout(p, {squat: 1}, day: 'd2');
        await p.open();
        expect(p.store.nextPlanDay!.id, 'd3');
        await openDay(t);
        expect(todayPlace(t), 3);
        return p;
      }

      void todayAtPlace3(WidgetTester t, Phone p, String day) {
        expect(todayPlace(t), 3, reason: 'TODAY stays on its place');
        expect(todayRow(t), day, reason: 'the day that lands there is today');
        expect(p.store.nextPlanDay!.id, day);
      }

      testWidgets('drag the today day up: the day that lands on its place is today', (t) async {
        final p = await fourDaysTodayThird(t);
        await longPressDrag(t, k('order-name-d3'), t.getCenter(k('order-row-d1')) - const Offset(0, 14));
        expect(orderIds(t), ['d3', 'd1', 'd2', 'd4']);
        todayAtPlace3(t, p, 'd2');
      });

      testWidgets('drag another day across today: the day that lands on its place is today', (t) async {
        final p = await fourDaysTodayThird(t);
        await longPressDrag(t, k('order-name-d1'), t.getCenter(k('order-row-d4')) + const Offset(0, 14));
        expect(orderIds(t), ['d2', 'd3', 'd4', 'd1']);
        todayAtPlace3(t, p, 'd4');
      });

      testWidgets('screen reader Move up and Move down keep TODAY on its place', (t) async {
        final p = await fourDaysTodayThird(t);
        expect(await orderAction(t, 'd3', t_('today.moveUp')), isTrue);
        expect(orderIds(t), ['d1', 'd3', 'd2', 'd4']);
        todayAtPlace3(t, p, 'd2');
        expect(await orderAction(t, 'd4', t_('today.moveUp')), isTrue);
        expect(orderIds(t), ['d1', 'd3', 'd4', 'd2']);
        todayAtPlace3(t, p, 'd4');
      });

      testWidgets('12 days, today at place 10: Move up twice on it, TODAY stays at 10 (OPPO)', (t) async {
        final p = await phone(t, plan: manyDays(12));
        pastWorkout(p, {squat: 1}, day: 'd9');
        await p.open();
        expect(p.store.nextPlanDay!.id, 'd10');
        p.store.moveDayTo('d10', 8);
        p.store.moveDayTo('d10', 7);
        expect(p.store.plan!.days[9].id, 'd9');
        expect(p.store.nextPlanDay!.id, 'd9', reason: 'place 10 is today');
        p.store.moveDayTo('d1', 11);
        expect(p.store.plan!.days[9].id, 'd11');
        expect(p.store.nextPlanDay!.id, 'd11');
      });

      testWidgets('the next workout counts again: after a workout on today the day after it is next', (t) async {
        final p = await phone(t, plan: manyDays(4));
        pastWorkout(p, {squat: 1}, day: 'd2');
        p.store.moveDayTo('d3', 0); // d3 d1 d2 d4: today is d2 (place 3)
        expect(p.store.nextPlanDay!.id, 'd2');
        pastWorkout(p, {squat: 1}, day: 'd2');
        expect(p.store.nextPlanDay!.id, 'd4');
      });

      testWidgets('TODAY stays on its place after the app restarts', (t) async {
        final p = await phone(t, plan: manyDays(4));
        pastWorkout(p, {squat: 1}, day: 'd2');
        p.store.moveDayTo('d3', 0);
        expect(p.store.nextPlanDay!.id, 'd2');
        final again = LogStore(p.prefs, clock: () => p.now);
        expect(again.nextPlanDay!.id, 'd2');
      });
    });

    group('a real drag and drop sticks (OPPO build 2028)', () {
      /// 12 unnamed days, the last workout on d10: today is place 11 (d11).
      /// The page shown is [open].
      Future<Phone> twelve(WidgetTester t, String open) async {
        final p = await phone(t, plan: manyDays(12));
        pastWorkout(p, {squat: 1}, day: 'd10');
        await p.open();
        expect(p.store.nextPlanDay!.id, 'd11');
        // As on the phone: Home opens on today (d11); a swipe goes back a day.
        while (p.store.cardKey != open) {
          final before = p.store.cardKey;
          await t.dragFrom(dayPoint(t), const Offset(220, 0));
          await frames(t, 20);
          expect(p.store.cardKey, isNot(before), reason: 'the swipe changes the day');
        }
        await openDay(t);
        await scrollTo(t, 'order-row-d12');
        return p;
      }

      Future<void> dropOn(WidgetTester t, String id, String target) async {
        final to = t.getCenter(k('order-row-$target'));
        final from = t.getCenter(k('order-name-$id'));
        await longPressDrag(t, k('order-name-$id'), Offset(from.dx, to.dy - 14));
      }

      List<String> ids(Phone p) => [for (final d in p.store.plan!.days) d.id];

      testWidgets('another day: d11 up onto place 9; the open day d10 stays open', (t) async {
        final p = await twelve(t, 'd10');
        await dropOn(t, 'd11', 'd9');
        expect(ids(p), ['d1', 'd2', 'd3', 'd4', 'd5', 'd6', 'd7', 'd8', 'd11', 'd9', 'd10', 'd12']);
        expect(p.store.cardKey, 'd10', reason: 'the open day stays open');
        expect(orderIds(t).contains('d10'), isTrue);
        expect(t.widget<Text>(k('day-name-text')).data, 'DAY 11', reason: 'd10 is now at place 11');
        await frames(t, 20);
        expect(ids(p)[8], 'd11', reason: 'the order sticks');
        expect(p.store.cardKey, 'd10');
        expect(todayPlace(t), 11);
        expect(p.store.nextPlanDay!.id, 'd10', reason: 'the day at place 11 is today');
      });

      testWidgets('the open day: d10 up onto place 8; it stays open', (t) async {
        final p = await twelve(t, 'd10');
        await dropOn(t, 'd10', 'd8');
        expect(ids(p), ['d1', 'd2', 'd3', 'd4', 'd5', 'd6', 'd7', 'd10', 'd8', 'd9', 'd11', 'd12']);
        await frames(t, 20);
        expect(p.store.cardKey, 'd10');
        expect(todayPlace(t), 11);
        expect(p.store.nextPlanDay!.id, 'd11');
      });

      testWidgets('two drags in a row (today already moved once): the order and the open day stick', (t) async {
        final p = await twelve(t, 'd10');
        await dropOn(t, 'd12', 'd11'); // d12 onto place 11: d12 is today now
        expect(p.store.nextPlanDay!.id, 'd12');
        expect(p.store.cardKey, 'd10');
        await dropOn(t, 'd11', 'd9');
        await frames(t, 20);
        expect(ids(p), ['d1', 'd2', 'd3', 'd4', 'd5', 'd6', 'd7', 'd8', 'd11', 'd9', 'd10', 'd12']);
        expect(p.store.cardKey, 'd10');
        expect(todayPlace(t), 11);
        expect(p.store.nextPlanDay!.id, 'd10');
        await scrollTo(t, 'day-done');
        await tapKey(t, 'day-done');
        await frames(t, 20);
        expect(p.store.cardKey, 'd10');
        expect(ids(p)[8], 'd11');
        await p.open();
        expect(ids(p)[8], 'd11', reason: 'saved');
      });

      testWidgets('the OPPO steps: open today d11 up one place, then the new today up two; the open day stays open', (t) async {
        final p = await twelve(t, 'd11'); // Home opens on today
        await dropOn(t, 'd11', 'd10'); // d11 to place 10: d10 lands on place 11 and is today
        expect(ids(p).sublist(8), ['d9', 'd11', 'd10', 'd12']);
        expect(p.store.cardKey, 'd11');
        expect(p.store.nextPlanDay!.id, 'd10');
        await dropOn(t, 'd10', 'd9'); // today's day d10 up to place 9
        await frames(t, 20);
        expect(ids(p).sublist(8), ['d10', 'd9', 'd11', 'd12']);
        expect(p.store.cardKey, 'd11', reason: 'the open day stays open, not the day dropped');
        expect(t.widget<Text>(k('day-name-text')).data, 'DAY 11');
        expect(p.store.nextPlanDay!.id, 'd11', reason: 'the day on place 11 is today');
      });

      testWidgets('the store changes while a row is held (a rebuild mid-drag): the drop still sticks', (t) async {
        final p = await twelve(t, 'd10');
        final from = t.getCenter(k('order-name-d11'));
        final to = t.getCenter(k('order-row-d9'));
        final thumb = await longPress(t, k('order-name-d11'));
        await dragTo(t, thumb, Offset(from.dx, to.dy - 14), from: from);
        p.store.setPlanAsked(); // any change of the store rebuilds the sheet
        await frames(t, 4);
        await release(t, thumb);
        await frames(t, 20);
        expect(ids(p).sublist(8), ['d11', 'd9', 'd10', 'd12']);
        expect(p.store.cardKey, 'd10');
      });

      testWidgets('after DONE the Home shows the open day and the new order', (t) async {
        final p = await twelve(t, 'd10');
        await dropOn(t, 'd11', 'd9');
        await scrollTo(t, 'day-done');
        await tapKey(t, 'day-done');
        await frames(t, 20);
        expect(ids(p)[8], 'd11');
        expect(p.store.cardKey, 'd10');
        expect(dayTitle(t), 'DAY 11');
      });
    });

    group('the exercise line under the name (D665)', () {
      String line(WidgetTester t, String id) => t.widget<Text>(k('order-moves-$id')).data!;

      testWidgets('each row shows its day\'s exercises, as the cards name them, one line', (t) async {
        final p = await phone(t, plan: threeDays());
        await p.open();
        await openDay(t);
        expect(line(t, 'd1'), '${nameOf(squat)} · ${nameOf(bench)}');
        expect(line(t, 'd2'), '${nameOf(row)} · ${nameOf(curl)}');
        expect(line(t, 'd3'), nameOf(deadlift));
        final text = t.widget<Text>(k('order-moves-d1'));
        expect(text.maxLines, 1);
        expect(text.overflow, TextOverflow.ellipsis);
        expect(p.store.plan!.days.length, 3);
      });

      testWidgets('a day with no exercises shows no line', (t) async {
        final p = await phone(t, plan: Plan([...threeDays().days, const PlanDay(id: 'd4', kind: 'push', exercises: [])]));
        await p.open();
        await openDay(t);
        expect(k('order-row-d4'), findsOneWidget);
        expect(k('order-moves-d4'), findsNothing);
      });

      testWidgets('a drag of an unnamed day: its exercise line goes with it; the held row keeps the line', (t) async {
        final p = await phone(t, plan: threeDays());
        await p.open();
        await openDay(t);
        final d1 = line(t, 'd1');
        final from = t.getCenter(k('order-name-d1'));
        final thumb = await longPress(t, k('order-name-d1'));
        expect(find.descendant(of: k('order-held'), matching: find.text(d1)), findsOneWidget, reason: 'the held row keeps the line');
        await dragTo(t, thumb, t.getCenter(k('order-row-d3')) + const Offset(0, 14), from: from);
        await release(t, thumb);
        expect(p.store.plan!.days.map((d) => d.id), ['d2', 'd3', 'd1']);
        expect(orderName(t, 'd1'), 'DAY 3', reason: 'an unnamed day is named by its place');
        expect(line(t, 'd1'), d1, reason: 'its exercises show the move');
        expect(t.getTopLeft(k('order-moves-d1')).dy, greaterThan(t.getTopLeft(k('order-moves-d3')).dy), reason: 'the line is at the bottom now');
      });

      testWidgets('screen reader: the exercises are read after the name', (t) async {
        final p = await phone(t, plan: threeDays());
        await p.open();
        await openDay(t);
        final handle = t.ensureSemantics();
        final label = t.getSemantics(k('order-row-d1')).label;
        expect(label, contains('${dayName(p, 'd1')}, ${line(t, 'd1')}'));
        handle.dispose();
      });

      for (final h in const [780.0, 791.0]) {
        testWidgets('RO at 1.6, 360 x $h: rows with long names and many exercises fit', (t) async {
          bigRomanian(t);
          final p = await phone(t, plan: Plan([
            for (var i = 1; i <= 6; i++) PlanDay(id: 'd$i', kind: 'push', exercises: const [squat, bench, row, curl, deadlift]),
          ]));
          phoneSize(t, h);
          p.store.renameDay('d2', 'PICIOARE GREU');
          await p.open();
          await openDay(t);
          expect(t.takeException(), isNull);
          await scrollTo(t, 'order-row-d6');
          expect(t.takeException(), isNull);
          final box = t.getRect(k('order-row-d2'));
          expect(box.contains(t.getRect(k('order-moves-d2')).center), isTrue);
          expect(t.getRect(k('order-moves-d2')).right, lessThanOrEqualTo(360));
        });
      }
    });

    testWidgets('15 days: the sheet scrolls to the last row and DONE', (t) async {
      final p = await phone(t, plan: manyDays(15));
      await p.open();
      await openDay(t);
      await scrollTo(t, 'order-row-d15');
      expect((Offset.zero & const Size(360, 780)).contains(t.getRect(k('order-trash-d15')).center), isTrue);
      await scrollTo(t, 'day-done');
      expect((Offset.zero & const Size(360, 780)).contains(t.getRect(k('day-done')).center), isTrue);
      expect(t.takeException(), isNull);
    });
  });

  group('BUILD A PLAN (D389, D432)', () {
    testWidgets('days with exercises, day 1 open; the CHALK focus ARMS is in each day', (t) async {
      final p = await phone(t);
      p.store.setPlanFocus({'arms'});
      await p.open();
      await tapKey(t, 'today-build-plan');
      final days = p.store.plan!.days;
      expect(days.length, greaterThanOrEqualTo(2));
      for (final d in days) {
        final arms = d.exercises!.where((id) => bodyPartOf(exerciseCatalog.byId[id]!.muscle)?.id == 'arms');
        expect(arms, isNotEmpty, reason: '${d.kind}: ${d.exercises}');
      }
      expect(p.store.cardKey, days.first.id);
      expect(k('day-title'), findsOneWidget);
    });

    testWidgets('with no plan but a past workout it is at the end of the list', (t) async {
      final p = await phone(t);
      pastWorkout(p, {curl: 1});
      await p.open();
      // Under the LAST TIME exercise, in the end block.
      expect(t.getRect(k('today-build-plan')).top, greaterThanOrEqualTo(t.getRect(section(curl)).bottom));
      await tapKey(t, 'today-build-plan');
      expect(p.store.plan, isNotNull);
      expect(p.store.cardKey, p.store.plan!.days.first.id);
    });

    testWidgets('with no gear the rack opens first; a tool and its BUILD A PLAN build', (t) async {
      final p = await phone(t, extra: noGear);
      await p.open();
      await tapKey(t, 'today-build-plan');
      expect(k('chalk-gear-rack'), findsOneWidget);
      expect(off(t, 'gear-build'), isTrue);
      await tapKey(t, 'chalk-tool.dumbbell');
      await tapKey(t, 'gear-build');
      expect(k('chalk-gear-rack'), findsNothing);
      expect(p.store.plan, isNotNull);
    });

    testWidgets('the rack closed with no BUILD A PLAN builds nothing', (t) async {
      final p = await phone(t, extra: noGear);
      await p.open();
      await tapKey(t, 'today-build-plan');
      await phoneBack(t);
      expect(p.store.plan, isNull);
    });
  });

  group('360 x 780 dp at text scale 1.6 in Romanian', () {
    testWidgets('the DAY sheet of a plan day and its keyboard fit', (t) async {
      bigRomanian(t);
      final p = await phone(t, plan: threeDays());
      await p.open();
      await openDay(t);
      expect(t.takeException(), isNull);
      await t.ensureVisible(k('day-done'));
      await frames(t);
      expect((Offset.zero & const Size(360, 780)).contains(t.getRect(k('day-done')).center), isTrue);
      await tapKey(t, 'day-name');
      expect(t.takeException(), isNull);
    });

    testWidgets('ORDER with 15 days and long names fits', (t) async {
      bigRomanian(t);
      final p = await phone(t, plan: manyDays(15));
      p.store.renameDay('d3', 'PICIOARE GREU');
      await p.open();
      await openDay(t);
      expect(t.takeException(), isNull);
      await scrollTo(t, 'order-row-d15');
      expect(t.takeException(), isNull);
      expect((Offset.zero & const Size(360, 780)).contains(t.getRect(k('order-trash-d15')).center), isTrue);
    });

    testWidgets('SAVE AS PLAN DAY, the list end with no plan and the gear rack fit', (t) async {
      bigRomanian(t);
      final p = await phone(t, extra: noGear);
      pastWorkout(p, {curl: 1});
      await p.open();
      await openDay(t);
      expect(t.takeException(), isNull);
      await phoneBack(t);
      await tapKey(t, 'today-build-plan');
      expect(t.takeException(), isNull);
      await t.ensureVisible(k('gear-build'));
      await frames(t);
      expect((Offset.zero & const Size(360, 780)).contains(t.getRect(k('gear-build')).center), isTrue);
    });
  });
}
