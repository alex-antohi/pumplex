// Shared set-up for the flow tests: the whole app on a 360 x 780 dp phone,
// with the store in memory. The tests drive it by widget key and by the text
// on screen. Expected values come from the spec
// (docs/tickets/simplify/SPEC.md, D374-D435).

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/plan.dart';
import 'package:gym_app/game/rules.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/labels.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/store.dart';

/// Gym exercises of the catalog, one for each of the three plan days and two
/// spare ones.
const squat = 'Barbell_Squat';
const bench = 'Barbell_Bench_Press_-_Medium_Grip';
const row = 'Bent_Over_Barbell_Row';
const curl = 'Barbell_Curl';
const deadlift = 'Barbell_Deadlift';

const paladin = Profile(
  character: Character(sex: 'female', height: 80, muscle: 100, fat: 0),
  classId: 'paladin',
  difficultyId: 'sweat',
  areaId: 'gainsgard',
);

/// The three plan days: d1 squat + bench, d2 row + curl, d3 deadlift.
Plan threeDays() => Plan([
      const PlanDay(id: 'd1', kind: 'push', exercises: [squat, bench]),
      const PlanDay(id: 'd2', kind: 'pull', exercises: [row, curl]),
      const PlanDay(id: 'd3', kind: 'legs', exercises: [deadlift]),
    ]);

Map<String, String>? _lang;

/// Call once in main(): the catalog and the two languages.
void flowSetUp() {
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));
  setUp(() {
    _lang ??= {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
    I18n.instance.useJson(_lang!, lang: 'en');
  });
}

/// Romanian at text scale 1.6 for this test.
void bigRomanian(WidgetTester t) {
  I18n.instance.useJson(_lang!, lang: 'ro');
  addTearDown(() => I18n.instance.useJson(_lang!, lang: 'en'));
  t.platformDispatcher.textScaleFactorTestValue = 1.6;
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
}

/// The app's clock, the phone store and the store of one test.
class Phone {
  Phone(this.t, this.prefs, this.now);

  final WidgetTester t;
  final SharedPreferences prefs;
  DateTime now;

  late LogStore store = LogStore(prefs, clock: () => now);

  /// Opens the app (again): a fresh store reads the phone, as after a kill.
  Future<void> open() async {
    await t.pumpWidget(const SizedBox());
    store = LogStore(prefs, clock: () => now);
    await t.pumpWidget(GymApp(store: store));
    await frames(t);
  }

  /// Shows the app with the store as it is now.
  Future<void> show() async {
    await t.pumpWidget(GymApp(store: store));
    await frames(t);
  }

  /// Everything on the phone, to see that nothing changed.
  Map<String, Object?> dump() => {for (final k in prefs.getKeys()) k: prefs.get(k)};

  bool get savedWorkoutOpen => prefs.containsKey(LogStore.openSessionKey);
}

/// A test that does not run yet: [skip] is 'until ticket NN' (the ticket that
/// builds it) or 'BUG: ...' (docs/tickets/simplify-build/BUGS-tests.md). Change
/// it back to testWidgets to run it.
void skippedTest(String description, WidgetTesterCallback body, {required String skip}) =>
    group(description, () => testWidgets(skip, body), skip: skip);

/// A 360 x 780 dp phone. [profile] null: a new install. [plan] null: no plan.
Future<Phone> phone(
  WidgetTester t, {
  Profile? profile = paladin,
  Plan? plan,
  DateTime? at,
  Map<String, Object> extra = const {},
}) async {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({
    if (profile != null) 'profile_v1': jsonEncode(profile.toJson()),
    if (profile != null) LogStore.planAskedKey: true,
    ...extra,
  });
  final p = Phone(t, await SharedPreferences.getInstance(), at ?? DateTime(2026, 11, 21, 10));
  if (plan != null) p.store.setPlan(plan);
  return p;
}

/// A finished workout in the past: each exercise of [sets] with that many sets
/// of 40 kg x 8, on the plan day [day] (null: a one-off).
void pastWorkout(Phone p, Map<String, int> sets, {String? day, double kg = 40}) {
  final store = p.store;
  store.openCard(day ?? LogStore.freeKey);
  for (final e in sets.entries) {
    if (!store.inToday(e.key)) store.addToToday(e.key);
    for (var i = 0; i < e.value; i++) {
      store.setNextSetLog(e.key, kg: kg, reps: 8);
      store.addSet(e.key);
    }
  }
  store.finishWorkout();
  p.now = p.now.add(const Duration(days: 1));
}

/// A start time at which none of the first 12 sets of [ids] is a CRITICAL!
/// set, so that XP is plain: 10 a set and 50 for the first one. The id of a
/// workout is its start time (the CRITICAL! seed, D416).
DateTime plainXpTime(List<String> ids) {
  var at = DateTime(2026, 11, 21, 10);
  while (ids.any((id) => [
        for (var n = 1; n <= 12; n++) isCritical(isoNow(at), exerciseCatalog.groupKeyOf(id), n),
      ].contains(true))) {
    at = at.add(const Duration(seconds: 1));
  }
  return at;
}

Finder k(String key) => find.byKey(ValueKey(key));

/// Every widget whose key starts with [prefix].
Finder kPrefix(String prefix) => find.byWidgetPredicate((w) {
      final key = w.key;
      return key is ValueKey && key.value is String && (key.value as String).startsWith(prefix);
    });

Future<void> frames(WidgetTester t, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> tapOn(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.tap(f);
  await frames(t);
}

Future<void> tapKey(WidgetTester t, String key) => tapOn(t, k(key));

Future<void> tapText(WidgetTester t, String text) => tapOn(t, find.text(text).last);

/// A thumb that stays down on [f] past the long press (D477). It then moves
/// with [dragTo] and lets go with [release].
Future<TestGesture> longPress(WidgetTester t, Finder f) async {
  final thumb = await t.startGesture(t.getCenter(f));
  await frames(t, 12); // 600 ms: past the 400 ms of a lift
  return thumb;
}

/// [thumb] moves to the point [to] of the screen in small steps, and stays.
Future<void> dragTo(WidgetTester t, TestGesture thumb, Offset to, {Offset? from, int steps = 10}) async {
  if (from == null) {
    await thumb.moveTo(to);
  } else {
    for (var i = 1; i <= steps; i++) {
      await thumb.moveTo(Offset.lerp(from, to, i / steps)!);
      await t.pump(const Duration(milliseconds: 16));
    }
  }
  await frames(t);
}

/// [thumb] lets go.
Future<void> release(WidgetTester t, TestGesture thumb) async {
  await thumb.up();
  await frames(t);
}

/// A long press on [f], a move to [to] and a release.
Future<void> longPressDrag(WidgetTester t, Finder f, Offset to) async {
  final from = t.getCenter(f);
  final thumb = await longPress(t, f);
  await dragTo(t, thumb, to, from: from);
  await release(t, thumb);
}

/// The screen-reader action [label] of exercise [id]'s title; false: the
/// title has none.
Future<bool> titleAction(WidgetTester t, String id, String label) async {
  final title = inSection(id, 'exercise-title-actions');
  await t.ensureVisible(title);
  await frames(t);
  final handle = t.ensureSemantics();
  final node = t.getSemantics(title);
  final action = CustomSemanticsAction.getIdentifier(CustomSemanticsAction(label: label));
  final has = node.getSemanticsData().customSemanticsActionIds?.contains(action) ?? false;
  if (has) node.owner!.performAction(node.id, SemanticsAction.customAction, action);
  handle.dispose();
  await frames(t);
  return has;
}

/// Lifts the open plan day by its name and drops it on the trash (it asks
/// REMOVE THIS DAY?).
Future<void> dropDayOnTrash(WidgetTester t) async {
  final from = t.getCenter(k('day-edit'));
  final thumb = await longPress(t, k('day-edit'));
  await dragTo(t, thumb, t.getCenter(k('lift-trash-place')), from: from);
  await release(t, thumb);
}

/// The phone's back button.
Future<void> phoneBack(WidgetTester t) async {
  await t.binding.handlePopRoute();
  await frames(t);
}

/// A lifter with no history has no reps, and LOG SET is off until they are
/// set (D468): type [reps] on the keypad when the open row shows '—'. With
/// reps already there (history, the set before, cardio) nothing happens.
Future<void> setReps(WidgetTester t, [int reps = 8]) async {
  final number = k('log-reps-number');
  if (number.evaluate().isEmpty || t.widget<Text>(number).data != '—') return;
  // ensureVisible would move a list that already shows the number.
  if (k('log-reps-value').hitTestable().evaluate().isEmpty) await t.ensureVisible(k('log-reps-value'));
  await t.tap(k('log-reps-value'));
  await frames(t);
  for (final digit in '$reps'.split('')) {
    await tapKey(t, 'pad-$digit');
  }
  await tapKey(t, 'pad-ok');
}

/// Types [text] ("12.5", "8") on the keypad of the open row's [key]
/// (`log-kg-value` or `log-reps-value`): the first digit replaces the value.
Future<void> typeOnPad(WidgetTester t, String key, String text) async {
  if (k(key).hitTestable().evaluate().isEmpty) await t.ensureVisible(k(key));
  await t.tap(k(key));
  await frames(t);
  expect(k('arcade-keypad'), findsOneWidget);
  for (final c in text.split('')) {
    await tapKey(t, c == '.' ? 'pad-point' : 'pad-$c');
  }
  await tapKey(t, 'pad-ok');
}

Future<void> typeKg(WidgetTester t, String kg) => typeOnPad(t, 'log-kg-value', kg);
Future<void> typeReps(WidgetTester t, int reps) => typeOnPad(t, 'log-reps-value', '$reps');

/// Logs the open set the lifter's way: the reps first when the open row has
/// none, then a tap on LOG SET, scrolled into view when it is out of it.
/// After the tap the app runs [settle] frames of 50 ms (a small number: to
/// see a burst start).
Future<void> logSet(WidgetTester t, {int settle = 20}) async {
  await setReps(t);
  expect(openSwipe, findsOneWidget, reason: 'logSet needs an open set with LOG SET');
  if (openSwipe.hitTestable().evaluate().isEmpty) await t.ensureVisible(openSwipe);
  await frames(t, 4);
  await holdLog(t);
  await frames(t, settle);
}

/// A press and hold on LOG SET (17 Dec 2026): the finger stays down 2.1 s, so
/// the set commits at 2 s, then it lifts. [hold] shorter: a release before
/// the commit, which logs nothing.
Future<void> holdLog(WidgetTester t, {Duration hold = const Duration(milliseconds: 2100)}) async {
  final g = await t.startGesture(t.getCenter(openSwipe));
  for (var ms = 0; ms < hold.inMilliseconds; ms += 50) {
    await t.pump(const Duration(milliseconds: 50));
  }
  await g.up();
}

/// DONE on a logged set open for edit (D507): a tap on its DONE button.
Future<void> swipeDone(WidgetTester t) async {
  final done = find.descendant(of: k('open-set'), matching: k('set-done'));
  expect(done, findsOneWidget, reason: 'swipeDone needs a logged set open for edit');
  if (done.hitTestable().evaluate().isEmpty) await t.ensureVisible(done);
  await t.tap(done);
  await frames(t, 4);
}

/// Logs each open set in turn until no row is open (D505), at most 12 times.
/// Returns how many it logged.
Future<int> logEveryOpenSet(WidgetTester t) async {
  var n = 0;
  for (; n < 12 && openSwipe.evaluate().isNotEmpty; n++) {
    await logSet(t);
  }
  expect(openSwipe, findsNothing, reason: 'no open set after $n sets');
  return n;
}

/// A point of the day pages, near the top of the list: a sideways swipe there
/// changes the day before the first set (D448). No set row swipes now.
Offset dayPoint(WidgetTester t) => Offset(t.getRect(k('day-swipe')).center.dx, t.getRect(k('day-swipe')).top + 24);

/// LOG SET of the open coming set; empty: there is none (or a logged set is
/// open for edit).
Finder get openSwipe => find.descendant(of: k('open-set'), matching: k('log-set'));

/// FINISH and SAVE.
Future<void> finishAndSave(WidgetTester t) async {
  await tapKey(t, 'complete-quest');
  await tapKey(t, 'finish-save');
}

/// FINISH and DISCARD.
Future<void> finishAndDiscard(WidgetTester t) async {
  await tapKey(t, 'complete-quest');
  await tapKey(t, 'finish-discard');
}

/// The line in the Buddy's bubble ('' with no bubble). A list (HISTORY) has
/// one text for each line.
String bubble(WidgetTester t) {
  if (k('coach-line').evaluate().isEmpty) return '';
  final line = t.widget(k('coach-line'));
  // The kilos and the reps hang together with non-breaking spaces.
  if (line is Text) return line.data!.replaceAll('\u00a0', ' ');
  final each = find.descendant(of: k('coach-line'), matching: find.byType(Text));
  return t.widgetList<Text>(each).map((x) => x.data).join('\n').replaceAll('\u00a0', ' ');
}

/// The name over the open card before the first set.
String dayTitle(WidgetTester t) => t.widget<Text>(k('day-title')).data!;

/// Today's outline on the filled square: the page shown is today's (D475).
Finder get todayShown => find.ancestor(of: k('square-on'), matching: k('square-today'));

/// The section of exercise [id] in the list (D441).
Finder section(String id) => k('section-$id');

/// [key] inside the section of exercise [id].
Finder inSection(String id, String key) => find.descendant(of: section(id), matching: k(key));

/// The section with the open row (D443).
Finder get openSection => find.ancestor(of: k('open-set'), matching: kPrefix('section-'));

/// [key] in the section with the open row.
Finder inOpen(String key) => find.descendant(of: openSection, matching: k(key));

/// The exercise whose row is open; null: no row is open.
String? openExercise(WidgetTester t) {
  final found = openSection.evaluate();
  return found.isEmpty ? null : (found.first.widget.key! as ValueKey<String>).value.substring('section-'.length);
}

/// The name of the exercise whose row is open.
String cardName(WidgetTester t) => t.widget<Text>(find.descendant(of: openSection, matching: k('exercise-title'))).data!;

String nameOf(String id) => displayName(exerciseCatalog.byId[id]!).toUpperCase();

/// The name of plan day [id] as the screen writes it.
String dayName(Phone p, String id) => planDayLabel(p.store.plan!.dayById(id)!, p.store.plan).toUpperCase();

/// The text of the XP burst of the newest set.
String burst(WidgetTester t) => k('burst-text').evaluate().isEmpty ? '' : t.widget<Text>(k('burst-text')).data!;

/// The level on the top bar ("LVL 3").
int shownLevel(WidgetTester t) {
  final text = find.descendant(of: k('top-level'), matching: find.textContaining('LVL '));
  return int.parse(t.widget<Text>(text).data!.substring(4));
}

/// How full the XP bar of the level button is, 0 to 1 (the numbers are in the
/// Level menu, D560).
double shownXp(WidgetTester t) =>
    t.widget<FractionallySizedBox>(find.descendant(of: k('level-bar'), matching: find.byType(FractionallySizedBox))).widthFactor!;

/// What the XP bar shows for [xp] points in all.
double barFor(int xp) {
  final l = levelFor(xp);
  return (l.into / l.need).clamp(0.0, 1.0);
}

/// Deletes logged set [at] of exercise [id] (null: the open one) the
/// lifter's way: open it for edit with a tap, then the trash (owner, 16 Dec
/// 2026). The set goes, with no question (D446). After the tap the app runs
/// [settle] frames of 50 ms (a small number: to see the −1 SET sign).
Future<void> deleteSet(WidgetTester t, int at, {String? id, int settle = 20}) async {
  final sec = id == null ? openSection : section(id);
  final trash = find.descendant(of: sec, matching: k('set-delete'));
  final isOpen = find.descendant(of: sec, matching: find.descendant(of: k('open-set'), matching: k('set-row-$at')));
  if (isOpen.evaluate().isEmpty || trash.evaluate().isEmpty) {
    final row = find.descendant(of: sec, matching: k('set-row-$at')).first;
    if (row.hitTestable().evaluate().isEmpty) await t.ensureVisible(row);
    await t.tap(row);
    await frames(t, 4);
  }
  if (trash.hitTestable().evaluate().isEmpty) await t.ensureVisible(trash);
  await t.tap(trash);
  await frames(t, settle);
}

/// Answers Android's file screens: SAVE BACKUP writes into [saved], LOAD
/// BACKUP reads [open] (null: the player backed out).
class Files {
  Files(WidgetTester t) {
    const channel = MethodChannel('pumplex/files');
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'saveText') {
        if (!saveOk) return false;
        saved = (call.arguments as Map)['content'] as String;
        return true;
      }
      if (call.method == 'openLink') {
        links.add((call.arguments as Map)['url'] as String);
        return canOpenLinks;
      }
      if (call.method == 'appVersion') return version;
      return open;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
  }

  String? saved;
  String? open;

  /// False: the player backs out of the save screen.
  bool saveOk = true;

  /// Links the app asked to open; [canOpenLinks] false = no app for them.
  final links = <String>[];
  bool canOpenLinks = true;

  /// What the build reports as its version name.
  String version = '1.0.2';
}

/// The profile: the level button, then PROFILE in the Level menu (D394, D562).
Future<void> openProfile(WidgetTester t) async {
  await tapKey(t, 'top-level');
  await tapKey(t, 'level-menu-profile');
}

/// SAVE BACKUP, LOAD BACKUP and DELETE CHARACTER are rows of the Menu, from
/// the burger on Home (D594).
Future<void> openBackupButtons(WidgetTester t) => tapKey(t, 'menu-open');

/// + NEW DAY the way the lifter reaches it: from the + NEW WORKOUT page of a
/// plan, REORDER DAYS first (owner, 16 Dec 2026); with no days, its own card.
Future<void> openNewDay(WidgetTester t) async {
  if (k('day-reorder').evaluate().isNotEmpty) await tapKey(t, 'day-reorder');
  await tapKey(t, 'day-new');
}

/// The plan message after LET'S GO!!!: it slides in; a tap on the button that
/// builds the plan, on YES, or on the message itself (the default) closes it.
Future<void> planAccept(WidgetTester t) async {
  await t.pump(const Duration(milliseconds: 400));
  for (final key in ['plan-create', 'plan-yes', 'plan-message']) {
    final f = find.byKey(ValueKey(key));
    if (f.evaluate().isNotEmpty) {
      await t.tap(f);
      break;
    }
  }
  await frames(t);
}
