// The profile (user stories 45-51; D394-D399, D401, D414). Ticket 07 builds
// the new shape.

import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

/// A phone with one past workout of 2 squat sets, on the profile.
Future<Phone> onProfile(WidgetTester t) async {
  final p = await phone(t, plan: threeDays());
  pastWorkout(p, {squat: 2}, day: 'd1');
  await p.open();
  await openProfile(t);
  return p;
}

bool onHome() => k('dialogue-done').hitTestable().evaluate().isNotEmpty;

void main() {
  flowSetUp();

  testWidgets('the level bar opens the profile; the Buddy does not (D394)', (t) async {
    final p = await phone(t, plan: threeDays());
    await p.open();
    await tapKey(t, 'workout-character');
    expect(find.text('BODY'), findsNothing);
    await openProfile(t);
    expect(find.text('BODY'), findsOneWidget);
    expect(p.savedWorkoutOpen, isFalse);
  });

  skippedTest('full height with BACK on top and no small workout tile (D394)', (t) async {
    await onProfile(t);
    expect(find.text('BACK'), findsOneWidget);
    expect(k('mini-workout'), findsNothing);
    expect(k('tile-session'), findsNothing);
    expect(k('tile-lifter'), findsNothing);
    expect(t.getCenter(find.text('BACK')).dy, lessThan(200));
    await tapText(t, 'BACK');
    expect(onHome(), isTrue);
  }, skip: 'until ticket 07');

  skippedTest('one tab row BODY | CLASS | AREA | WORKOUTS, no flick, opens on BODY (D394, D414)', (t) async {
    await onProfile(t);
    for (final tab in ['BODY', 'CLASS', 'AREA', 'WORKOUTS']) {
      expect(find.text(tab), findsOneWidget, reason: tab);
    }
    expect(find.text('SESSIONS'), findsNothing);
    expect(k('creator-head'), findsOneWidget);
    await t.fling(k('creator-head'), const Offset(0, -400), 1500);
    await frames(t);
    expect(k('creator-head'), findsOneWidget, reason: 'a flick does not change the tab');
    await tapText(t, 'CLASS');
    expect(k('class-card'), findsOneWidget);
    await tapText(t, 'BACK');
    await openProfile(t);
    expect(k('creator-head'), findsOneWidget, reason: 'opens on BODY again');
  }, skip: 'until ticket 07');

  skippedTest('WORKOUTS lists PAST WORKOUTS; a row opens one, read only; BACK goes to the list (D395, D397)',
      (t) async {
    final p = await onProfile(t);
    await tapText(t, 'WORKOUTS');
    expect(find.textContaining('PAST WORKOUTS'), findsOneWidget);
    expect(kPrefix('session-row-'), findsOneWidget);
    await tapOn(t, kPrefix('session-row-'));
    expect(k('session-detail'), findsOneWidget);
    expect(k('dialogue-done').hitTestable(), findsNothing);
    expect(k('today-edit').hitTestable(), findsNothing);
    await tapText(t, 'BACK');
    expect(k('session-detail'), findsNothing);
    expect(kPrefix('session-row-'), findsOneWidget);
    await tapText(t, 'BACK');
    expect(onHome(), isTrue);
    expect(p.store.history.single.totalSets, 2);
  }, skip: 'until ticket 07');

  skippedTest('the phone back does what BACK does: one workout, the list, home (D397)', (t) async {
    await onProfile(t);
    await tapText(t, 'WORKOUTS');
    await tapOn(t, kPrefix('session-row-'));
    await phoneBack(t);
    expect(k('session-detail'), findsNothing);
    expect(kPrefix('session-row-'), findsOneWidget);
    await phoneBack(t);
    expect(onHome(), isTrue, reason: 'a tab change is not a back step');
  }, skip: 'until ticket 07');

  skippedTest('any tab goes home on back; tab changes are not back steps (D397)', (t) async {
    await onProfile(t);
    await tapText(t, 'CLASS');
    await tapText(t, 'AREA');
    await phoneBack(t);
    expect(onHome(), isTrue);
  }, skip: 'until ticket 07');

  testWidgets('the head editor goes back to BODY (D397)', (t) async {
    await onProfile(t);
    await tapKey(t, 'creator-head');
    expect(k('head-stage'), findsOneWidget);
    await phoneBack(t);
    expect(k('head-stage'), findsNothing);
    expect(k('creator-head'), findsOneWidget);
    expect(find.text('BODY'), findsOneWidget);
  });

  skippedTest('SAVE BACKUP, LOAD BACKUP and DELETE CHARACTER sit under the list (D396)', (t) async {
    await onProfile(t);
    expect(find.textContaining('BACKUP'), findsNothing, reason: 'not on BODY');
    expect(find.text('DELETE CHARACTER'), findsNothing);
    await tapText(t, 'WORKOUTS');
    final rowBottom = t.getRect(kPrefix('session-row-')).bottom;
    for (final key in ['backup-save', 'backup-load', 'delete-character']) {
      await t.ensureVisible(k(key));
      expect(k(key), findsOneWidget, reason: key);
    }
    expect(t.getRect(k('delete-character')).top, greaterThan(rowBottom - 1));
  }, skip: 'until ticket 07');

  skippedTest('with no workouts the list shows only NOTHING HERE YET. (D398)', (t) async {
    final p = await phone(t, plan: threeDays());
    await p.open();
    await openProfile(t);
    await tapText(t, 'WORKOUTS');
    expect(find.textContaining('NOTHING HERE YET.'), findsOneWidget);
    expect(find.textContaining('THE BOOK IS HUNGRY'), findsNothing);
  }, skip: 'until ticket 07');

  skippedTest('DELETE CHARACTER asks DELETE EVERYTHING? and KEEP keeps it (D396)', (t) async {
    final p = await onProfile(t);
    await tapText(t, 'WORKOUTS');
    await tapKey(t, 'delete-character');
    expect(find.text('DELETE EVERYTHING?'), findsOneWidget);
    await tapKey(t, 'delete-character-cancel');
    expect(p.store.profile, isNotNull);
    expect(p.store.history.length, 1);
  }, skip: 'until ticket 07');

  skippedTest('WEIGHT, EN / RO and SOUND are on the BODY tab (D401)', (t) async {
    await onProfile(t);
    expect(find.textContaining('WEIGHT'), findsWidgets);
    expect(find.text('EN'), findsOneWidget);
    expect(find.text('RO'), findsOneWidget);
    expect(find.textContaining('SOUND'), findsWidgets);
  }, skip: 'until ticket 07');

  skippedTest('a class or mode change in the profile does not change the plan (D402)', (t) async {
    final p = await onProfile(t);
    final plan = p.store.plan!.toJson();
    await tapText(t, 'CLASS');
    await t.fling(k('class-card'), const Offset(-300, 0), 1200);
    await frames(t);
    await phoneBack(t);
    expect(p.store.plan!.toJson(), plan);
  }, skip: 'until ticket 07');

  skippedTest('the profile tabs fit 360 x 780 dp in Romanian at text scale 1.6', (t) async {
    bigRomanian(t);
    final p = await phone(t, plan: threeDays());
    pastWorkout(p, {squat: 2}, day: 'd1');
    await p.open();
    await openProfile(t);
    for (var tab = 0; tab < 4; tab++) {
      await tapKey(t, 'editor-tab-$tab');
      expect(t.takeException(), isNull, reason: 'tab $tab');
    }
  }, skip: 'until ticket 07');
}
