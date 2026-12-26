// The day drag on the Home (owner, 16 Dec 2026): a long press on the day
// name lifts the open plan day; the day rows show while it is held; a drop in
// the list moves the day; a drop on the trash asks REMOVE THIS DAY?. It
// replaced the ORDER list of the DAY sheet (D660-D665).

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/plan.dart';
import 'package:gym_app/i18n.dart' as i18n;
import 'package:gym_app/pumplex.dart';
import 'package:gym_app/store.dart';

import 'support.dart';

Plan manyDays(int n) => Plan([for (var i = 1; i <= n; i++) PlanDay(id: 'd$i', kind: 'push', exercises: const [squat])]);

/// [r] lies inside [screen] (edges included).
bool within(Rect screen, Rect r) => r.left >= screen.left && r.top >= screen.top && r.right <= screen.right && r.bottom <= screen.bottom;

/// The app text of [key].
String t_(String key) => i18n.t(key);

/// The phone at [height] dp with real insets (36 dp on top, 24 dp at the
/// bottom), the app open on page [at]. [setup] runs before the app opens
/// (past workouts).
Future<Phone> open(WidgetTester t, {double height = 780, bool ro = false, Plan? plan, void Function(Phone p)? setup, String? at}) async {
  if (ro) bigRomanian(t);
  final p = await phone(t, plan: plan ?? threeDays());
  t.view.physicalSize = Size(1080, height * 3);
  t.view.padding = const FakeViewPadding(top: 108, bottom: 72);
  t.view.viewPadding = const FakeViewPadding(top: 108, bottom: 72);
  setup?.call(p);
  await p.open();
  if (at != null) {
    p.store.openCard(at);
    await p.show();
  }
  await frames(t);
  return p;
}

/// The day ids of the rows, top to bottom.
List<String> rowIds(WidgetTester t) {
  final ids = kPrefix('day-row-').evaluate().map((e) => (e.widget.key! as ValueKey<String>).value.substring('day-row-'.length)).where((s) => !s.startsWith('name-') && !s.startsWith('moves-')).toList();
  ids.sort((a, b) => t.getTopLeft(k('day-row-$a')).dy.compareTo(t.getTopLeft(k('day-row-$b')).dy));
  return ids;
}

/// The name shown on day [id]'s row.
String rowName(WidgetTester t, String id) => t.widget<Text>(k('day-row-name-$id')).data!;

/// The exercise line of day [id]'s row.
String rowMoves(WidgetTester t, String id) => t.widget<Text>(k('day-row-moves-$id')).data!;

/// The place (1 = the first) inside the lime TODAY box; 0: no box.
int todayPlace(WidgetTester t) {
  if (k('day-today-box').evaluate().isEmpty) return 0;
  final box = t.getRect(k('day-today-box'));
  for (var n = 1; k('day-place-$n').evaluate().isNotEmpty; n++) {
    if (box.contains(t.getCenter(k('day-place-$n')))) return n;
  }
  return 0;
}

/// The day at the TODAY place of the plan (the held day has no row).
String todayRow(WidgetTester t, Phone p) => ids(p)[todayPlace(t) - 1];

String placeText(WidgetTester t, int n) => t.widget<Text>(k('day-place-number-$n')).data!;

List<String> ids(Phone p) => [for (final d in p.store.plan!.days) d.id];

/// A long press on the open day's name: the day is held.
Future<({TestGesture thumb, Offset from})> lift(WidgetTester t) async {
  final from = t.getCenter(k('day-edit'));
  final thumb = await longPress(t, k('day-edit'));
  expect(k('day-rows'), findsOneWidget, reason: 'the day is held');
  return (thumb: thumb, from: from);
}

/// Lift, look with [look] while held, put down with no move.
Future<void> liftAndLook(WidgetTester t, void Function() look) async {
  final h = await lift(t);
  look();
  await release(t, h.thumb);
}

/// [thumb] goes from [from] to [to] in small steps and does not wait there
/// (dragTo waits a second: at the list's edge the list would run on).
Future<void> moveTo(WidgetTester t, TestGesture thumb, Offset from, Offset to, {int steps = 4}) async {
  for (var i = 1; i <= steps; i++) {
    await thumb.moveTo(Offset.lerp(from, to, i / steps)!);
    await t.pump(const Duration(milliseconds: 16));
  }
}

/// The held day goes to place [place] (1 = the first). The place column is
/// fixed, so it is the aim (the rows slide aside while the day is held);
/// [later]: the day moves down the list (the finger goes a little past the
/// middle of the place, else a little before it). With the place out of view
/// the finger waits at the list's edge to scroll, then leaves the edge zone.
Future<Offset> dragOnto(WidgetTester t, ({TestGesture thumb, Offset from}) h, int place, {required bool later}) async {
  final list = t.getRect(k('day-rows'));
  var from = h.from;
  double at() => t.getRect(k('day-place-$place')).center.dy;
  if (at() < list.top + 100 || at() > list.bottom - 100) {
    final edge = Offset(from.dx, at() > list.center.dy ? list.bottom - 12 : list.top + 12);
    await moveTo(t, h.thumb, from, edge);
    from = edge;
    // One frame at a time: the edge scroll goes about 40 dp in a frame.
    for (var i = 0; i < 120 && (at() < list.top + 100 || at() > list.bottom - 100); i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
  }
  // Out of the edge zone, then aimed again: the list stands still now.
  for (var i = 0; i < 2; i++) {
    final to = Offset(from.dx, at() + (later ? 14 : -14));
    await moveTo(t, h.thumb, from, to);
    from = to;
    await frames(t, 2);
  }
  return from;
}

/// Lifts the open day, drags it onto the place day [target] has now and lets go.
Future<void> dropOn(WidgetTester t, Phone p, String target, {required bool later}) async {
  final h = await lift(t);
  await dragOnto(t, h, ids(p).indexOf(target) + 1, later: later);
  await release(t, h.thumb);
}

/// The screen-reader action [label] of the day name; false: it has none.
Future<bool> dayAction(WidgetTester t, String label) async {
  final handle = t.ensureSemantics();
  final node = t.getSemantics(k('day-edit'));
  final action = CustomSemanticsAction.getIdentifier(CustomSemanticsAction(label: label));
  final has = node.getSemanticsData().customSemanticsActionIds?.contains(action) ?? false;
  if (has) node.owner!.performAction(node.id, SemanticsAction.customAction, action);
  handle.dispose();
  await frames(t);
  return has;
}

/// The page shown by the day pager.
int pageAt(WidgetTester t) => t.widget<PageView>(k('day-swipe')).controller!.page!.round();

/// Goes back by swipes from the first open page to day [id].
Future<void> swipeTo(WidgetTester t, Phone p, String id) async {
  while (p.store.cardKey != id) {
    final before = p.store.cardKey;
    await t.dragFrom(dayPoint(t), const Offset(220, 0));
    await frames(t, 20);
    expect(p.store.cardKey, isNot(before), reason: 'the swipe changes the day');
  }
}

void main() {
  flowSetUp();

  group('the day rows while a day is held (D660, D662, D665)', () {
    testWidgets('a long press on the day name shows one row for each plan day: place, name, TODAY on today\'s place', (t) async {
      final p = await open(t);
      expect(k('day-rows'), findsNothing);
      final h = await lift(t);
      expect(k('lift-float'), findsOneWidget);
      expect(k('day-sheet'), findsNothing);
      // The held day floats under the finger; the other days keep their rows.
      expect(rowIds(t), ['d2', 'd3']);
      expect(t.widget<Text>(k('day-held-name')).data, dayName(p, 'd1'));
      expect([for (final id in rowIds(t)) rowName(t, id)], [for (final id in ['d2', 'd3']) dayName(p, id)]);
      expect([placeText(t, 1), placeText(t, 2), placeText(t, 3)], ['1', '2', '3']);
      expect(k('day-today-box'), findsOneWidget);
      expect(find.descendant(of: k('day-today-box'), matching: find.text(i18n.t('day.today'))), findsOneWidget, reason: 'the word TODAY breaks the top line');
      expect(t.getRect(k('day-today-word')).center.dy, closeTo(t.getRect(k('day-today-box')).top + 1.5, 6), reason: 'on the top line');
      expect(t.getRect(k('day-today-word')).right, lessThan(t.getRect(k('day-today-box')).right), reason: 'at the right');
      expect(t.getRect(k('day-today-word')).left, greaterThan(t.getRect(k('day-today-box')).center.dx), reason: 'in the right half');
      expect(todayRow(t, p), p.store.nextPlanDay!.id);
      expect(kPrefix('day-row-${LogStore.lastKey}'), findsNothing);
      expect(kPrefix('day-row-${LogStore.newKey}'), findsNothing);
      await release(t, h.thumb);
      expect(k('day-rows'), findsNothing);
      expect(k('lift-float'), findsNothing);
    });

    testWidgets('a still hold moves nothing', (t) async {
      final p = await open(t);
      final h = await lift(t);
      await release(t, h.thumb);
      expect(ids(p), ['d1', 'd2', 'd3']);
      expect(k('day-rows'), findsNothing);
      expect(k('day-sheet'), findsNothing);
    });

    testWidgets('a drop in the list moves the day; the open day stays open', (t) async {
      final p = await open(t);
      await dropOn(t, p, 'd3', later: true);
      expect(k('lift-float'), findsNothing);
      expect(k('day-rows'), findsNothing);
      expect(ids(p), ['d2', 'd3', 'd1']);
      expect(p.store.cardKey, 'd1');
    });

    testWidgets('a drag up moves a day earlier', (t) async {
      final p = await open(t, at: 'd3');
      expect(p.store.cardKey, 'd3');
      await dropOn(t, p, 'd1', later: false);
      expect(ids(p), ['d3', 'd1', 'd2']);
      expect(p.store.cardKey, 'd3');
    });

    testWidgets('DAY n names follow the place', (t) async {
      final p = await open(t, plan: manyDays(3));
      await liftAndLook(t, () {
        expect(t.widget<Text>(k('day-held-name')).data, 'DAY 1');
        expect([for (final id in rowIds(t)) rowName(t, id)], ['DAY 2', 'DAY 3']);
      });
      expect(dayTitle(t), 'DAY 1');
      await dropOn(t, p, 'd2', later: true);
      expect(ids(p), ['d2', 'd1', 'd3']);
      expect(dayTitle(t), 'DAY 2', reason: 'd1 is at place 2 now, and still open');
      await liftAndLook(t, () {
        expect(t.widget<Text>(k('day-held-name')).data, 'DAY 2', reason: 'd1 is the held day, at place 2');
        expect(rowIds(t), ['d2', 'd3']);
        expect([for (final id in rowIds(t)) rowName(t, id)], ['DAY 1', 'DAY 3']);
      });
    });

    testWidgets('the place numbers and TODAY stay while the day is held; the day that lands on TODAY\'s place is today', (t) async {
      final p = await open(t);
      final h = await lift(t);
      final places = [for (var n = 1; n <= 3; n++) t.getRect(k('day-place-$n'))];
      final today = todayPlace(t);
      await dragOnto(t, h, 3, later: true);
      expect([for (var n = 1; n <= 3; n++) t.getRect(k('day-place-$n'))], places);
      expect([placeText(t, 1), placeText(t, 2), placeText(t, 3)], ['1', '2', '3']);
      expect(todayPlace(t), today);
      await release(t, h.thumb);
      expect(ids(p), ['d2', 'd3', 'd1']);
      await liftAndLook(t, () {
        expect(todayPlace(t), today);
        expect(todayRow(t, p), p.store.nextPlanDay!.id);
      });
    });
  });

  group('TODAY keeps its place after a move (D620, D662)', () {
    /// 4 days, the last workout on d2: today is d3, place 3. [open] is shown.
    Future<Phone> fourDaysTodayThird(WidgetTester t, String open) async {
      final p = await open_(t, open);
      expect(p.store.nextPlanDay!.id, 'd3');
      await liftAndLook(t, () => expect(todayPlace(t), 3));
      return p;
    }

    void todayAtPlace3(WidgetTester t, Phone p, String day) {
      expect(p.store.nextPlanDay!.id, day, reason: 'the day that lands on place 3 is today');
      expect(ids(p).indexOf(day), 2);
    }

    testWidgets('drag the today day up: the day that lands on its place is today', (t) async {
      final p = await fourDaysTodayThird(t, 'd3');
      await dropOn(t, p, 'd1', later: false);
      expect(ids(p), ['d3', 'd1', 'd2', 'd4']);
      todayAtPlace3(t, p, 'd2');
      await liftAndLook(t, () {
        expect(todayPlace(t), 3, reason: 'TODAY stays on its place');
        expect(todayRow(t, p), 'd2');
      });
    });

    testWidgets('drag another day across today: the day that lands on its place is today', (t) async {
      final p = await fourDaysTodayThird(t, 'd1');
      await dropOn(t, p, 'd4', later: true);
      expect(ids(p), ['d2', 'd3', 'd4', 'd1']);
      todayAtPlace3(t, p, 'd4');
      await liftAndLook(t, () {
        expect(todayPlace(t), 3);
        expect(todayRow(t, p), 'd4');
      });
    });

    testWidgets('screen reader Move earlier and Move later keep TODAY on its place', (t) async {
      final p = await fourDaysTodayThird(t, 'd3');
      expect(await dayAction(t, t_('day.moveEarlier')), isTrue);
      expect(ids(p), ['d1', 'd3', 'd2', 'd4']);
      todayAtPlace3(t, p, 'd2');
      p.store.openCard('d4');
      await p.show();
      expect(await dayAction(t, t_('day.moveEarlier')), isTrue);
      expect(ids(p), ['d1', 'd3', 'd4', 'd2']);
      todayAtPlace3(t, p, 'd4');
    });
  });

  group('a real drag and drop sticks (OPPO build 2028)', () {
    /// 12 unnamed days, the last workout on d10: today is place 11 (d11).
    /// The page shown is [at].
    Future<Phone> twelve(WidgetTester t, String at) async {
      final p = await open(t, plan: manyDays(12), setup: (p) => pastWorkout(p, {squat: 1}, day: 'd10'));
      expect(p.store.nextPlanDay!.id, 'd11');
      await swipeTo(t, p, at);
      return p;
    }

    testWidgets('the open day d10 up onto place 8; it stays open and shows at its new place', (t) async {
      final p = await twelve(t, 'd10');
      await dropOn(t, p, 'd8', later: false);
      expect(ids(p), ['d1', 'd2', 'd3', 'd4', 'd5', 'd6', 'd7', 'd10', 'd8', 'd9', 'd11', 'd12']);
      await frames(t, 20);
      expect(ids(p).sublist(7, 9), ['d10', 'd8']);
      expect(p.store.cardKey, 'd10');
      expect(dayTitle(t), 'DAY 8');
      expect(p.store.nextPlanDay!.id, 'd11', reason: 'place 11 is today');
      expect(pageAt(t), 7);
    });

    testWidgets('the open day, today: d11 up onto place 9; the day on place 11 is today', (t) async {
      final p = await twelve(t, 'd11');
      await dropOn(t, p, 'd9', later: false);
      await frames(t, 20);
      expect(ids(p).indexOf('d11'), 8);
      expect(p.store.cardKey, 'd11');
      expect(p.store.nextPlanDay!.id, 'd10', reason: 'the day that lands on place 11 is today');
      expect(dayTitle(t), 'DAY 9');
    });

    testWidgets('two drags in a row (today already moved once): the order and the open day stick', (t) async {
      final p = await twelve(t, 'd10');
      await dropOn(t, p, 'd9', later: false); // d10 onto place 9
      expect(ids(p).indexOf('d10'), 8);
      await frames(t, 20);
      expect(p.store.cardKey, 'd10');
      await dropOn(t, p, 'd7', later: false); // and again: onto place 7
      await frames(t, 20);
      expect(ids(p).indexOf('d10'), 6);
      expect(ids(p).toSet().length, 12);
      expect(p.store.cardKey, 'd10');
      expect(dayTitle(t), 'DAY 7');
      await p.open();
      expect(ids(p).indexOf('d10'), 6, reason: 'saved');
    });

    testWidgets('the store changes while the day is held (a rebuild mid-drag): the drop still sticks', (t) async {
      final p = await twelve(t, 'd10');
      final h = await lift(t);
      await dragOnto(t, h, 8, later: false);
      p.store.setPlanAsked(); // any change of the store rebuilds the Home
      await frames(t, 4);
      await release(t, h.thumb);
      await frames(t, 20);
      expect(ids(p).indexOf('d10'), 7);
      expect(p.store.cardKey, 'd10');
    });
  });

  group('the trash: REMOVE THIS DAY? (D480, D663)', () {
    testWidgets('a drop on the trash asks; KEEP keeps; REMOVE removes', (t) async {
      final p = await open(t, at: 'd2');
      await dropDayOnTrash(t);
      expect(find.text(t_('plan.removeDay')), findsOneWidget);
      expect(k('lift-float'), findsNothing, reason: 'the day stays gone while the question shows');
      expect(k('day-rows'), findsOneWidget, reason: 'still held until the answer');
      expect(rowIds(t), ['d1', 'd3']);
      await tapKey(t, 'day-remove-cancel');
      await frames(t);
      expect(k('lift-float'), findsNothing);
      expect(k('day-rows'), findsNothing, reason: 'KEEP: it is back, the rows go');
      expect(ids(p), ['d1', 'd2', 'd3']);
      expect(p.store.cardKey, 'd2');
      await dropDayOnTrash(t);
      await tapKey(t, 'day-remove-confirm');
      expect(ids(p), ['d1', 'd3']);
      expect(k('lift-float'), findsNothing);
      expect(k('day-rows'), findsNothing);
      await liftAndLook(t, () => expect(rowIds(t), ['d3'], reason: 'd1 is open and held'));
    });

    testWidgets('screen reader Remove asks REMOVE THIS DAY?', (t) async {
      final p = await open(t);
      expect(await dayAction(t, t_('today.removeYes')), isTrue);
      expect(find.text(t_('plan.removeDay')), findsOneWidget);
      await tapKey(t, 'day-remove-confirm');
      expect(ids(p), ['d2', 'd3']);
    });

    testWidgets('1 plan day: it lifts for the trash only; no place to move to', (t) async {
      final p = await open(t, plan: manyDays(1));
      expect(await dayAction(t, t_('day.moveEarlier')), isFalse);
      expect(await dayAction(t, t_('day.moveLater')), isFalse);
      final h = await lift(t);
      expect(rowIds(t), isEmpty, reason: 'the only day is the held one');
      expect(k('lift-trash'), findsOneWidget);
      final list = t.getRect(k('day-rows'));
      await dragTo(t, h.thumb, Offset(h.from.dx, list.top + 40), from: h.from);
      await release(t, h.thumb);
      expect(ids(p), ['d1']);
      expect(k('day-remove-confirm'), findsNothing);
      await dropDayOnTrash(t);
      expect(k('day-remove-confirm'), findsOneWidget);
      await tapKey(t, 'day-remove-confirm');
      expect(p.store.plan, isNull);
      expect(k('lift-float'), findsNothing);
    });
  });

  group('the exercise line under the name (D665)', () {
    testWidgets('each row shows its day\'s exercises, as the cards name them, one line', (t) async {
      final p = await open(t);
      await liftAndLook(t, () {
        expect(t.widget<Text>(k('day-held-moves')).data, '${nameOf(squat)} · ${nameOf(bench)}', reason: 'the held day');
        expect(rowMoves(t, 'd2'), '${nameOf(row)} · ${nameOf(curl)}');
        expect(rowMoves(t, 'd3'), nameOf(deadlift));
        final text = t.widget<Text>(k('day-row-moves-d2'));
        expect(text.maxLines, 1);
        expect(text.overflow, TextOverflow.ellipsis);
      });
      expect(p.store.plan!.days.length, 3);
    });

    testWidgets('a day with no exercises shows no line', (t) async {
      await open(t, plan: Plan([...threeDays().days, const PlanDay(id: 'd4', kind: 'push', exercises: [])]));
      await liftAndLook(t, () {
        expect(k('day-row-d4'), findsOneWidget);
        expect(k('day-row-moves-d4'), findsNothing);
      });
    });

    testWidgets('the held day keeps the line; a moved unnamed day takes its place\'s name and keeps its exercises', (t) async {
      final p = await open(t);
      final h = await lift(t);
      final d1 = '${nameOf(squat)} · ${nameOf(bench)}';
      expect(k('day-held-name'), findsOneWidget);
      expect(find.descendant(of: k('lift-float'), matching: find.text(d1)), findsOneWidget, reason: 'the held view keeps the line');
      expect(t.widget<Text>(k('day-held-moves')).data, d1);
      await dragOnto(t, h, 3, later: true);
      await release(t, h.thumb);
      expect(ids(p), ['d2', 'd3', 'd1']);
      p.store.openCard('d2');
      await p.show();
      await liftAndLook(t, () {
        expect(rowName(t, 'd1'), 'DAY 3', reason: 'an unnamed day is named by its place');
        expect(rowMoves(t, 'd1'), d1, reason: 'its exercises go with it');
        expect(t.getTopLeft(k('day-row-moves-d1')).dy, greaterThan(t.getTopLeft(k('day-row-moves-d3')).dy), reason: 'the line is at the bottom now');
      });
    });
  });

  group('the other pages and moments', () {
    testWidgets('after the first set a long press edits the name; nothing lifts (D664)', (t) async {
      final p = await open(t);
      await logSet(t);
      expect(p.store.started, isTrue);
      final thumb = await longPress(t, k('day-edit'));
      expect(k('lift-float'), findsNothing);
      expect(k('day-rows'), findsNothing);
      await release(t, thumb);
      expect(k('arcade-keyboard'), findsOneWidget);
      expect(await dayAction(t, t_('today.removeYes')), isFalse);
      expect(ids(p), ['d1', 'd2', 'd3']);
    });

    testWidgets('a LAST TIME card (no plan): a long press opens the DAY sheet; nothing lifts', (t) async {
      final p = await phone(t);
      pastWorkout(p, {curl: 1});
      await p.open();
      final thumb = await longPress(t, k('day-edit'));
      expect(k('lift-float'), findsNothing);
      expect(k('day-rows'), findsNothing);
      await release(t, thumb);
      expect(k('day-sheet'), findsOneWidget);
      expect(k('day-save'), findsOneWidget);
    });

    testWidgets('+ NEW WORKOUT: nothing lifts', (t) async {
      final p = await phone(t, plan: threeDays());
      await p.open();
      await tapKey(t, 'day-sq-${LogStore.newKey}');
      await frames(t);
      expect(p.store.cardKey, LogStore.newKey);
      final thumb = await longPress(t, k('day-edit'));
      expect(k('lift-float'), findsNothing);
      expect(k('day-rows'), findsNothing, reason: 'no held day: the page is REORDER DAYS itself');
      await release(t, thumb);
      expect(ids(p), ['d1', 'd2', 'd3']);
      expect(await dayAction(t, t_('today.removeYes')), isFalse);
    });

    testWidgets('a tap on the day name opens the app keyboard', (t) async {
      final p = await open(t);
      await tapKey(t, 'day-edit');
      expect(k('arcade-keyboard'), findsOneWidget);
      expect(k('day-sheet'), findsNothing);
      expect(k('day-rows'), findsNothing);
      expect(k('day-order'), findsNothing);
      expect(ids(p), ['d1', 'd2', 'd3']);
    });

    testWidgets('the back button while the day is held puts it down and changes nothing', (t) async {
      final p = await open(t);
      final h = await lift(t);
      await dragOnto(t, h, 3, later: true);
      await phoneBack(t);
      expect(k('day-rows'), findsNothing);
      expect(k('lift-float'), findsNothing);
      expect(ids(p), ['d1', 'd2', 'd3']);
      expect(p.store.cardKey, 'd1');
      await h.thumb.up();
      await frames(t);
      expect(ids(p), ['d1', 'd2', 'd3']);
      expect(t.takeException(), isNull);
    });

    testWidgets('reduced motion: the lift and the drop work', (t) async {
      t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final p = await open(t);
      await dropOn(t, p, 'd3', later: true);
      expect(ids(p), ['d2', 'd3', 'd1']);
      expect(p.store.cardKey, 'd1');
      expect(k('lift-float'), findsNothing);
      await dropDayOnTrash(t);
      await tapKey(t, 'day-remove-confirm');
      expect(ids(p), ['d2', 'd3']);
      expect(t.takeException(), isNull);
    });

    group('the in and out motion (owner, 16 Dec 2026)', () {
      double opacityOf(WidgetTester t, String key) =>
          t.widget<Opacity>(find.ancestor(of: k(key), matching: find.byType(Opacity)).first).opacity;

      testWidgets('the rows fade in over 180 ms while the cards fade out and shrink', (t) async {
        await open(t);
        final cards = t.getRect(k('day-swipe'));
        final thumb = await t.startGesture(t.getCenter(k('day-edit')));
        await t.pump(const Duration(milliseconds: 410)); // the lift starts
        await t.pump(const Duration(milliseconds: 60));
        final mid = opacityOf(t, 'day-rows');
        expect(mid, inExclusiveRange(0.0, 1.0), reason: 'the rows are coming in');
        expect(opacityOf(t, 'day-swipe'), closeTo(1 - mid, 0.001));
        expect(t.getRect(k('day-swipe')).width, lessThan(cards.width), reason: 'the cards shrink');
        await frames(t);
        expect(opacityOf(t, 'day-rows'), 1);
        expect(opacityOf(t, 'day-swipe'), 0);
        // The cards take no touch under the rows.
        expect(find.ancestor(of: k('day-swipe'), matching: find.byType(IgnorePointer)).evaluate().any((e) => (e.widget as IgnorePointer).ignoring), isTrue);
        await thumb.up();
        await t.pump(const Duration(milliseconds: 100));
        expect(k('day-rows'), findsOneWidget, reason: 'the rows are still going out');
        await frames(t);
        expect(k('day-rows'), findsNothing);
        expect(opacityOf(t, 'day-swipe'), 1);
        expect(t.getRect(k('day-swipe')).width, cards.width);
      });

      testWidgets('reduced motion: the layers change at once', (t) async {
        t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
        await open(t);
        final thumb = await t.startGesture(t.getCenter(k('day-edit')));
        await t.pump(const Duration(milliseconds: 410));
        await t.pump(const Duration(milliseconds: 16));
        expect(opacityOf(t, 'day-rows'), 1);
        expect(opacityOf(t, 'day-swipe'), 0);
        await thumb.up();
        await t.pump(const Duration(milliseconds: 16));
        await t.pump(const Duration(milliseconds: 16));
        expect(k('day-rows'), findsNothing);
      });
    });

    testWidgets('the held look: pink border, 1.03 scale, the cut view', (t) async {
      final p = await open(t);
      final h = await lift(t);
      final pal = Pal.of(t.element(k('lift-float')));
      expect(k('lift-float'), findsOneWidget);
      expect(find.descendant(of: k('lift-float'), matching: k('lifted-cut')), findsOneWidget);
      final scale = t.widget<Transform>(find.descendant(of: k('lift-float'), matching: find.byType(Transform)).first);
      expect(scale.transform.getMaxScaleOnAxis(), closeTo(1.03, 0.001));
      final borders = find.descendant(
        of: k('lift-float'),
        matching: find.byWidgetPredicate((w) => w is Container && w.foregroundDecoration is BoxDecoration && (w.foregroundDecoration! as BoxDecoration).border == Border.all(color: pal.pink, width: 3)),
      );
      expect(borders, findsOneWidget);
      await release(t, h.thumb);
      expect(ids(p), ['d1', 'd2', 'd3']);
    });
  });

  for (final h in const [780.0, 791.0]) {
    for (final ro in const [false, true]) {
      for (final n in const [1, 7, 15]) {
        final label = '360 x $h, ${ro ? 'RO at 1.6' : 'EN'}, $n day${n == 1 ? '' : 's'}';
        Future<Phone> go(WidgetTester t) => open(t, height: h, ro: ro, plan: manyDays(n), setup: (p) {
              if (ro && n > 2) p.store.renameDay('d2', 'PICIOARE GREU');
            });

        group(label, () {
          testWidgets('the rows, the held day and the trash fit; the trash is clear of the level bar', (t) async {
            await go(t);
            final screen = Offset.zero & Size(360, h);
            final x = await lift(t);
            expect(t.takeException(), isNull);
            final rows = t.getRect(k('day-rows'));
            expect(within(screen, rows), isTrue, reason: '$rows');
            if (n > 1) {
              final first = t.getRect(k('day-row-d2'));
              expect(first.left, greaterThanOrEqualTo(0));
              expect(first.right, lessThanOrEqualTo(360));
              expect(first.top, greaterThanOrEqualTo(rows.top));
            }
            for (final id in rowIds(t)) {
              final box = t.getRect(k('day-row-$id'));
              if (box.bottom > rows.bottom) continue; // scrolls
              expect(box.contains(t.getRect(k('day-row-name-$id')).center), isTrue, reason: id);
              if (k('day-row-moves-$id').evaluate().isNotEmpty) {
                final line = t.getRect(k('day-row-moves-$id'));
                expect(box.contains(line.center), isTrue, reason: id);
                expect(line.right, lessThanOrEqualTo(360));
              }
            }
            final float = t.getRect(k('lift-float'));
            expect(screen.contains(float.center), isTrue);
            final trash = t.getRect(k('lift-trash'));
            expect(within(screen, trash), isTrue, reason: '$trash');
            expect(trash.overlaps(t.getRect(k('top-level'))), isFalse, reason: '$trash / ${t.getRect(k('top-level'))}');
            await release(t, x.thumb);
            expect(t.takeException(), isNull);
          });

          testWidgets('the aim rule: a still hold, and a finger in the title row or scene, move nothing', (t) async {
            final p = await go(t);
            final x = await lift(t);
            await frames(t, 20); // a long still hold
            final rows = t.getRect(k('day-rows'));
            final name = x.from;
            // Down to just above the list: the title row and the scene.
            await dragTo(t, x.thumb, Offset(name.dx, rows.top - 2), from: name);
            await dragTo(t, x.thumb, Offset(name.dx + 30, name.dy - 40), from: Offset(name.dx, rows.top - 2));
            await dragTo(t, x.thumb, Offset(name.dx, (name.dy + rows.top) / 2), from: Offset(name.dx + 30, name.dy - 40));
            expect(k('lift-trash-hot'), findsNothing);
            await release(t, x.thumb);
            expect(ids(p), [for (var i = 1; i <= n; i++) 'd$i']);
            expect(k('day-remove-confirm'), findsNothing);
            expect(k('day-rows'), findsNothing);
          });

          testWidgets('the pager is locked while held; after the drop it shows the same day at its new index', (t) async {
            final p = await go(t);
            final at = n > 1 ? 'd1' : 'd1';
            expect(p.store.cardKey, at);
            final x = await lift(t);
            expect(t.widget<PageView>(k('day-swipe')).physics, isA<NeverScrollableScrollPhysics>());
            final page = pageAt(t);
            await t.dragFrom(Offset(180, t.getRect(k('day-rows')).center.dy), const Offset(-220, 0));
            await frames(t, 10);
            expect(p.store.cardKey, at);
            expect(pageAt(t), page);
            await release(t, x.thumb);
            expect(p.store.cardKey, at);
            if (n > 1) {
              await dropOn(t, p, 'd${n < 4 ? n : 4}', later: true);
              await frames(t, 20);
              final to = ids(p).indexOf('d1');
              expect(to, n < 4 ? n - 1 : 3);
              expect(p.store.cardKey, 'd1', reason: 'the same day');
              expect(pageAt(t), to, reason: 'at its new index');
              expect(t.widget<PageView>(k('day-swipe')).physics, isNot(isA<NeverScrollableScrollPhysics>()));
            }
            expect(t.takeException(), isNull);
          });

          if (n == 15) {
            testWidgets('the held day at the bottom edge scrolls the list; a drop moves the day', (t) async {
              final p = await go(t);
              final x = await lift(t);
              final list = find.descendant(of: k('day-rows'), matching: find.byType(Scrollable)).first;
              expect(t.state<ScrollableState>(list).position.pixels, 0);
              final to = Offset(x.from.dx, t.getRect(k('day-rows')).bottom - 14);
              await dragTo(t, x.thumb, to, from: x.from);
              await frames(t, 60); // 3 s at the edge
              expect(t.state<ScrollableState>(list).position.pixels, greaterThan(100), reason: 'the edge scrolled the list');
              expect(t.getRect(k('lift-float')).bottom, lessThanOrEqualTo(h));
              await release(t, x.thumb);
              expect(ids(p).indexOf('d1'), greaterThanOrEqualTo(9));
              expect(p.store.cardKey, 'd1');
              expect(t.takeException(), isNull);
            });

            testWidgets('the held day at the top edge scrolls the list back up', (t) async {
              final p = await go(t);
              final x = await lift(t);
              final list = find.descendant(of: k('day-rows'), matching: find.byType(Scrollable)).first;
              final rows = t.getRect(k('day-rows'));
              final down = Offset(x.from.dx, rows.bottom - 14);
              await dragTo(t, x.thumb, down, from: x.from);
              await frames(t, 60);
              final far = t.state<ScrollableState>(list).position.pixels;
              expect(far, greaterThan(0));
              await dragTo(t, x.thumb, Offset(x.from.dx, rows.top + 14), from: down);
              await frames(t, 60);
              expect(t.state<ScrollableState>(list).position.pixels, lessThan(far));
              await release(t, x.thumb);
              expect(t.takeException(), isNull);
              expect(p.store.plan!.days.length, 15);
            });
          }
        });
      }
    }
  }
}

/// 4 days, the last workout on d2 (today is d3), the page [at] shown.
Future<Phone> open_(WidgetTester t, String at) =>
    open(t, plan: manyDays(4), at: at, setup: (p) => pastWorkout(p, {squat: 1}, day: 'd2'));
