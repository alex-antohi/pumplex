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

bool onHome() => k('day-title').hitTestable().evaluate().isNotEmpty;

void main() {
  flowSetUp();

  testWidgets('the level bar opens the profile; the Buddy does not (D394)', (t) async {
    final p = await phone(t, plan: threeDays());
    await p.open();
    await tapKey(t, 'workout-character');
    expect(find.text('LIFTER'), findsNothing);
    await openProfile(t);
    expect(find.text('LIFTER'), findsOneWidget);
    expect(p.savedWorkoutOpen, isFalse);
  });

  testWidgets('a sheet of 82% with the arrow, no BACK and no small workout tile (ticket 09)', (t) async {
    await onProfile(t);
    expect(find.text('BACK'), findsNothing);
    expect(k('profile-back'), findsNothing);
    expect(k('sheet-close'), findsOneWidget);
    expect(k('mini-workout'), findsNothing);
    expect(k('tile-session'), findsNothing);
    expect(k('tile-lifter'), findsNothing);
    final view = t.view.physicalSize.height / t.view.devicePixelRatio;
    expect(t.getSize(k('profile')).height, closeTo(view * 0.82, 1));
    await tapKey(t, 'sheet-close');
    expect(onHome(), isTrue);
  });

  testWidgets('one tab row LIFTER | AREA | WORKOUTS, no flick, opens on LIFTER (D394, D414)', (t) async {
    await onProfile(t);
    for (final tab in ['LIFTER', 'AREA', 'WORKOUTS']) {
      expect(find.text(tab), findsOneWidget, reason: tab);
    }
    expect(find.text('BODY'), findsNothing);
    expect(find.text('CLASS'), findsNothing);
    expect(find.text('SESSIONS'), findsNothing);
    expect(k('creator-head'), findsOneWidget);
    await t.fling(k('creator-head'), const Offset(0, -400), 1500);
    await frames(t);
    expect(k('creator-head'), findsOneWidget, reason: 'a flick does not change the tab');
    expect(k('class-swipe'), findsOneWidget, reason: 'the class swipe is on LIFTER');
    await tapText(t, 'AREA');
    expect(k('class-swipe'), findsNothing);
    await tapKey(t, 'sheet-close');
    await openProfile(t);
    expect(k('creator-head'), findsOneWidget, reason: 'opens on LIFTER again');
  });

  testWidgets('WORKOUTS lists the past workouts with no heading; a row opens one, read only; the tab goes to the list (D395, D397)',
      (t) async {
    final p = await onProfile(t);
    await tapText(t, 'WORKOUTS');
    expect(find.textContaining('PAST WORKOUTS'), findsNothing);
    expect(kPrefix('session-row-'), findsOneWidget);
    await tapOn(t, kPrefix('session-row-'));
    expect(k('session-detail'), findsOneWidget);
    expect(k('day-title').hitTestable(), findsNothing);
    expect(k('today-edit').hitTestable(), findsNothing);
    expect(k('editor-tab-0'), findsOneWidget, reason: 'the tabs stay on top');
    await tapText(t, 'WORKOUTS');
    expect(k('session-detail'), findsNothing);
    expect(kPrefix('session-row-'), findsOneWidget);
    await tapKey(t, 'sheet-close');
    expect(onHome(), isTrue);
    expect(p.store.history.single.totalSets, 2);
  });

  testWidgets('the phone back does what BACK does: one workout, the list, home (D397)', (t) async {
    await onProfile(t);
    await tapText(t, 'WORKOUTS');
    await tapOn(t, kPrefix('session-row-'));
    await phoneBack(t);
    expect(k('session-detail'), findsNothing);
    expect(kPrefix('session-row-'), findsOneWidget);
    await phoneBack(t);
    expect(onHome(), isTrue, reason: 'a tab change is not a back step');
  });

  testWidgets('any tab goes home on back; tab changes are not back steps (D397)', (t) async {
    await onProfile(t);
    await tapText(t, 'AREA');
    await tapText(t, 'LIFTER');
    await phoneBack(t);
    expect(onHome(), isTrue);
  });

  testWidgets('the head editor goes back to LIFTER (D397)', (t) async {
    await onProfile(t);
    await tapKey(t, 'creator-head');
    expect(k('head-stage'), findsOneWidget);
    await phoneBack(t);
    expect(k('head-stage'), findsNothing);
    expect(k('creator-head'), findsOneWidget);
    expect(find.text('LIFTER'), findsOneWidget);
  });

  testWidgets('no SAVE BACKUP, LOAD BACKUP or DELETE CHARACTER in the profile: they are in the Menu (D594)', (t) async {
    await onProfile(t);
    expect(find.textContaining('BACKUP'), findsNothing, reason: 'not on BODY');
    expect(find.text('DELETE CHARACTER'), findsNothing);
    await tapText(t, 'WORKOUTS');
    expect(kPrefix('session-row-'), findsOneWidget);
    for (final key in ['backup-save', 'backup-load', 'delete-character']) {
      expect(k(key), findsNothing, reason: key);
    }
  });

  testWidgets('with no workouts the list shows only NOTHING HERE YET. (D398)', (t) async {
    final p = await phone(t, plan: threeDays());
    await p.open();
    await openProfile(t);
    await tapText(t, 'WORKOUTS');
    expect(find.textContaining('NOTHING HERE YET.'), findsOneWidget);
    expect(find.textContaining('THE BOOK IS HUNGRY'), findsNothing);
  });

  testWidgets('DELETE CHARACTER asks DELETE EVERYTHING? and KEEP keeps it (D396, from the Menu D594)', (t) async {
    final p = await onProfile(t);
    await phoneBack(t);
    await openBackupButtons(t);
    await tapKey(t, 'delete-character');
    expect(find.text('DELETE EVERYTHING?'), findsOneWidget);
    await tapKey(t, 'delete-character-cancel');
    expect(p.store.profile, isNotNull);
    expect(p.store.history.length, 1);
  });

  testWidgets('WEIGHT is on the BODY tab (D401); EN / RO and SOUND are in the Menu only (D539)', (t) async {
    await onProfile(t);
    expect(find.textContaining('WEIGHT'), findsWidgets);
    expect(find.text('EN'), findsNothing);
    expect(find.text('RO'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('SOUND')), findsNothing);
  });

  testWidgets('a class or mode change in the profile does not change the plan (D402)', (t) async {
    final p = await onProfile(t);
    final plan = p.store.plan!.toJson();
    await t.fling(k('class-swipe'), const Offset(-300, 0), 1200);
    await frames(t);
    await phoneBack(t);
    expect(p.store.plan!.toJson(), plan);
  });

  testWidgets('the profile tabs fit 360 x 780 dp in Romanian at text scale 1.6', (t) async {
    bigRomanian(t);
    final p = await phone(t, plan: threeDays());
    pastWorkout(p, {squat: 2}, day: 'd1');
    await p.open();
    await openProfile(t);
    for (var tab = 0; tab < 3; tab++) {
      await tapKey(t, 'editor-tab-$tab');
      expect(t.takeException(), isNull, reason: 'tab $tab');
    }
  });
}
