// The workout (design demo screen 08), with the owner's
// rules (docs/decisions.md): HOME and the workout are one state (D374). The
// open card is a draft until its first LOG SET, which starts the workout; it
// ends at FINISH (SAVE or DISCARD, D376) or by itself after 4 h with no new
// set (D377). There is NO I WORKED button and NO clock (D7).
//
// You act in the world, you read on the card (D163, D164, D165). Top to
// bottom:
// - The sign strip (D163): the day's sign at the right, the day name and its
//   progress; a tap opens the DAY sheet (D449). The coach bubble (D231) hangs
//   under it, next to the buddy. Each area has its own sign look
//   (lib/views/area_signs.dart). On a short screen the strip is a thin band of
//   sky and the sign sits over the top of the scene. The scene keeps one
//   height (D440).
// - The world: the area scene (design PNG layers, lib/views/area_scene.dart)
//   with the lifter in it. The marks and the lifter's move are the open
//   exercise's (D461).
// - The list (D441): every exercise of the day, each title with its set rows,
//   the next one directly below, scrolling freely. One row in the whole list
//   is open with its dials (D443); LOG SET logs it. At the end + ADD EXERCISE
//   and FINISH after the first set (D451). Before it a sideways swipe on the
//   list changes the day; dots under the sign show the pages (D448).
// - The stage front (D164) at the very bottom (D238): the dialogue bar
//   (D229, D230), one row: LOG SET (D276, D379).
// - CHALK is the only way to the catalog. An exercise a CHALK row selected
//   that is not in Today shows at the end of the list as a preview (a thin
//   line on top) until the lifter picks another one; its first set adds it.

import 'dart:math';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/area_art.dart';
import '../game/buddy.dart';
import '../game/chalk.dart' show lifterMoveOf;
import '../game/content.dart';
import '../game/exercises.dart';
import '../game/plan.dart' show dayKindOf;
import '../game/rules.dart' show xpSetsPerExercise;
import '../i18n.dart';
import '../dates.dart';
import '../labels.dart';
import '../pumplex.dart';
import '../store.dart';
import '../sound.dart';
import 'area_life.dart' show LifterFx;
import 'area_scene.dart';
import 'area_signs.dart';
import 'carousel.dart';
import 'chalk.dart';
import 'coach_bubble.dart';
import 'day_sheet.dart';
import 'dialogue_bar.dart';
import 'exercise_edit.dart';
import 'set_log.dart';
import 'set_rows.dart';
import 'workout_layout.dart';

class WorkoutView extends StatefulWidget {
  const WorkoutView({
    super.key,
    required this.stage,
    required this.store,
    required this.onAdd,
    required this.onRemove,
    this.onCompleteQuest,
    this.resultId,
    this.onResultSeen,
  });

  /// FINISH at the end of the list (D376, D451; null: none).
  final VoidCallback? onCompleteQuest;

  /// The workout just saved, whose result lines are in the bubble (D378,
  /// D430); null: none. [onResultSeen]: a Buddy tap ends them.
  final String? resultId;
  final VoidCallback? onResultSeen;

  final Rect stage;
  final LogStore store;

  /// Exercise id -> one set more / one set less.
  final ValueChanged<String> onAdd;

  /// Set [at] (0 = the first) of a move goes.
  final void Function(String id, int at) onRemove;

  @override
  State<WorkoutView> createState() => _WorkoutViewState();
}

class _WorkoutViewState extends State<WorkoutView> with SwipeCarousel {
  /// The DAY sheet of a one-off card is open and the plan is full: the bubble
  /// says so (D390).
  bool _sayFull = false;

  /// Before the first set: how many Buddy taps stepped through the facts
  /// about the open day (D279); 0: the bubble says the card's set line.
  int _factStep = 0;

  void _resetHub() => _factStep = 0;

  /// The day pages (D448): the swipe is locked from the first set (D457).
  @override
  int get count => _store.started ? 1 : _store.dayPages.length;

  @override
  int get index => max(0, _store.dayPages.indexOf(_store.cardKey));

  /// The swipe or a dot came to rest on page [i]: its draft opens (D422).
  @override
  void select(int i) {
    if (_store.started) return;
    final key = _store.dayPages[i];
    if (key == _store.cardKey) return;
    _store.openCard(key);
    setState(_resetHub);
  }

  /// The store's picked card at the last build: a workout that is over takes
  /// its picked card with it, and so its last line goes.
  late String? _seenPick = widget.store.pickedCard;

  /// The exercise the scene still shows while its set's hit plays, after the
  /// open row went on to another one; null: the scene shows the open one.
  String? _held;

  /// The list and the rows it keeps in view (D444): the open row, else
  /// FINISH; and the new row right after ONE MORE SET ([_addedTo]). Each day
  /// has its own keys: the one that slides out keeps its rows a moment.
  final _scroll = ScrollController();
  var _openKey = GlobalKey(), _addedKey = GlobalKey(), _finishKey = GlobalKey();
  String? _addedTo;

  /// The open row and the rows at the last follow, and the day.
  Object? _seen;
  String? _seenDay;

  String? _burst;
  bool _burstMuted = false;
  Color? _burstColor;
  int _hitRun = 0;

  /// Goes up on every delete: the −1 SET sign in the world.
  int _undoRun = 0;

  /// The coach bubble (D231): the newest line, the card it is for, the
  /// event that made it and a count that pops the bubble on a new line.
  String? _line, _lineFor;
  BuddyEvent? _lineEvent;
  int _lineRun = 0;

  /// What the newest line of [_tell] was made from, and its language: a
  /// change of language makes it again. [_history]: it is HISTORY, a list.
  ({String id, BuddyEvent event, bool firstWorkout, int step, int? undone})? _said;
  String? _saidIn;
  bool _history = false;

  String? _words(TodayEntry e, ({String id, BuddyEvent event, bool firstWorkout, int step, int? undone}) said) {
    _said = said;
    _saidIn = I18n.instance.language;
    final line = coachLineFor(_store, e, said.event, firstWorkout: said.firstWorkout, tapStep: said.step, undone: said.undone);
    _history = line?.key == 'buddy.history.list';
    return line == null ? null : coachText(line);
  }

  /// Buddy taps per card: tips, facts, HISTORY, round and round (D452).
  final Map<String, int> _tapStep = {};

  /// The buddy says the line for [event] on card [e] (no setState: the
  /// caller builds).
  void _tell(TodayEntry? e, BuddyEvent event, {bool firstWorkout = false, int? undone}) {
    if (e == null) return;
    final step = event == BuddyEvent.tap ? (_tapStep[e.id] = (_tapStep[e.id] ?? -1) + 1) : 0;
    final text = _words(e, (id: e.id, event: event, firstWorkout: firstWorkout, step: step, undone: undone));
    if (text != _line || e.id != _lineFor) _lineRun++;
    _line = text;
    _lineFor = e.id;
    _lineEvent = event;
  }

  /// The exercises of the list (D441), read on every build.
  List<TodayEntry> _entries = const [];

  LogStore get _store => widget.store;

  TodayEntry? _entry(String? id) => id == null ? null : _entries.where((e) => e.id == id).firstOrNull;

  /// The exercise of the done row picked to fix; null: none.
  String? get _editId {
    final e = _edit;
    return e != null && _editingOf(e.id, _store.setsToday(e.id)) != null ? e.id : null;
  }

  /// The exercise of the open row (D443): a done row picked, else the open
  /// set, else the one picked last (every planned set logged).
  TodayEntry? get _openEntry =>
      _entry(_editId) ?? _entry(_store.openSet?.id) ?? _entry(_store.pickedCard) ?? _entries.firstOrNull;

  /// The exercise the scene, the lifter and the bubble follow (D461).
  TodayEntry? get _current => _entry(_held) ?? _openEntry;

  /// The scene lets the logged exercise go: it follows the open row, and the
  /// buddy names the new one.
  void _release() {
    final held = _held;
    if (held == null) return;
    _held = null;
    final open = _openEntry;
    if (open != null && open.id != held) _tell(open, BuddyEvent.next);
  }

  void _hit() {
    final e = _entry(_store.openSet?.id);
    if (e == null) return;
    widget.onAdd(e.id); // the first set adds this variation (D79, D82)
    _edit = null;
    _tell(e, BuddyEvent.done);
    final sets = _store.setsToday(e.id);
    final area = areaById(_store.profile?.areaId);
    final rw = _store.lastSetReward(e.id);
    final muted = rw.moveSet > xpSetsPerExercise;
    final String text;
    if (muted) {
      text = t('workout.plusOne');
    } else {
      final top = rw.critical
          ? t('workout.critShort')
          : rw.firstOfSession
              ? t('workout.firstSet')
              : sets % 5 == 0
                  ? area.stamp
                  : null;
      final xp = t('workout.xp', {'n': rw.xp});
      text = top == null ? xp : '$top\n$xp';
    }
    // A critical set is orange, the first set of the day lime, the rest white.
    final p = Pal.of(context);
    final color = muted
        ? null
        : rw.critical
            ? p.orange
            : rw.firstOfSession
                ? p.lime
                : null;
    LifterFx.lift.value++; // the buddy's turn (D232)
    playSetHaptic(setHaptic(critical: rw.critical, first: rw.firstOfSession, capped: muted));
    Sfx.playAll(setSounds(area: area.id, critical: rw.critical, first: rw.firstOfSession, capped: muted, fifth: sets % 5 == 0));
    // The open row goes on by itself (D443, D454); the pick follows it, so it
    // stays over an app restart (D458).
    final next = _store.openSet?.id ?? e.id;
    _store.setPickedCard(next);
    setState(() {
      _resetHub();
      _held = next == e.id ? null : e.id;
      _burst = text;
      _burstMuted = muted;
      _burstColor = color;
      _hitRun++;
    });
  }

  /// The trash on open logged set [at] of card [e] (D446): the set goes with
  /// no question, and the XP is counted again from the sets left (D428). The
  /// row open before is open again (D459).
  void _delete(TodayEntry e, int at) {
    if (at >= _store.setsToday(e.id)) return; // nothing to take back
    HapticFeedback.lightImpact(); // a set is medium or heavy: a delete feels different
    Sfx.play('set_back');
    _held = null;
    _edit = null;
    widget.onRemove(e.id, at);
    _tell(e, BuddyEvent.undo, undone: at + 1);
    _lineFor = _openEntry?.id ?? e.id; // the line stays over another open card
    setState(() {
      _burst = null; // no burst, only the −1 SET sign
      _undoRun++;
    });
  }

  /// DONE (D445): the logged set closes; the row open before is open again.
  void _done() {
    HapticFeedback.selectionClick();
    setState(() => _edit = null);
  }

  /// The set the weight strip edits, picked on the card's rows (D235):
  /// for exercise [id] at [sets] sets. A new set or a delete drops it.
  ({String id, int sets, int at})? _edit;

  /// The done set picked for [id] at [sets] sets; null: the coming set (D236).
  int? _editingOf(String id, int sets) {
    final e = _edit;
    return e != null && e.id == id && e.sets == sets && e.at < sets ? e.at : null;
  }

  /// A tap on ghost row [k] of [id] (D443, D453): that exercise is open. A
  /// row after its first unlogged one also gives its values to the coming set;
  /// nothing is logged. A done row left open closes.
  void _tapRow(String id, int k) {
    setState(() {
      _release();
      _edit = null;
    });
    _store.setPickedCard(id);
    if (k > _store.setsToday(id) && _store.isWeighted(id)) {
      final l = _store.plannedSetLog(id, k);
      _store.setNextSetLog(id, kg: l.kg, reps: l.reps);
    } else {
      setState(() {});
    }
  }

  /// ONE MORE SET (D230): one more planned row, and its exercise is open
  /// (D447). No set, no XP.
  void _oneMore(TodayEntry e) {
    _held = null;
    _edit = null;
    _addedTo = e.id;
    _store.setPickedCard(e.id);
    _store.addPlannedSet(e.id); // the row has its own haptic
    setState(() => _tell(e, BuddyEvent.more));
  }

  /// A tap on the Buddy (D279, D452): in a workout the next tip, fact or
  /// HISTORY of the card's exercise, and a lift that plays ends at once
  /// (D232); before the first set the next fact about the open day (it ends
  /// the result lines, D430). It never logs a set (D229).
  void _tapBuddy() {
    if (!_store.started) {
      HapticFeedback.selectionClick();
      if (widget.resultId != null) widget.onResultSeen?.call();
      setState(() => _factStep++);
      return;
    }
    _release();
    final e = _current;
    if (e == null) return;
    HapticFeedback.selectionClick();
    LifterFx.rest.value++;
    setState(() => _tell(e, BuddyEvent.tap));
  }

  /// A chip changes the variation of this card (D82): [id] takes its place.
  void _pick(TodayEntry e, String id) {
    HapticFeedback.selectionClick();
    _held = null;
    _store.changeVariant(e.id, id);
    setState(() {});
  }

  /// REMOVE in the EDIT sheet (D165, the only way): exercise [e] leaves the
  /// card's list. A dialog asks first; with sets today, it says if they stay
  /// (a plan day's card, D387) or go too, with their XP (a one-off).
  Future<void> _remove(TodayEntry e) async {
    if (!await _confirmRemove(context, _store.setsToday(e.id), plan: _onPlanDay)) return;
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    setState(() => _burst = null);
    _store.removeFromToday(e.id);
  }

  /// The card shown is a plan day's (D423).
  bool get _onPlanDay => _store.plan?.dayById(_store.cardKey) != null;

  /// Opens CHALK. A swap that waits (SWAP EXERCISE) ends when CHALK closes
  /// with no pick: the "+" clears it by using it.
  Future<void> _openChalk(BuildContext context) async {
    setState(() {
      _release();
      _edit = null;
    });
    final before = _store.todayIds;
    await showChalkSheet(context, _store);
    _store.clearSwap();
    _keepCards(before);
  }

  /// With no plan, a change of the cards [before] the first set makes DAY 1
  /// of a plan: a pick on the empty card (D455), and a pick, SWAP, MOVE or
  /// REMOVE on LAST TIME (D470). So the swipe keeps it.
  void _keepCards(List<String> before) {
    final store = _store;
    if (store.plan != null || store.started || listEquals(store.todayIds, before)) return;
    if (store.cardKey != LogStore.lastKey && !store.todayIds.any((id) => !before.contains(id))) return;
    final picked = store.pickedCard;
    // With its last exercise removed, DAY 1 is an empty day.
    final made = store.todayIds.isEmpty ? store.addPlanDay() : store.saveTodayAsDay(null) != null;
    if (made && picked != null && store.inToday(picked)) store.setPickedCard(picked);
  }

  /// The EDIT pencil next to the name (D191): the sheet with the variations, the order and SWAP.
  Future<void> _editCard(TodayEntry e) async {
    HapticFeedback.selectionClick();
    final before = _store.todayIds;
    final act = await showExerciseEdit(context, _store, e, onPick: (id) => _pick(e, id));
    if (!mounted) return;
    // MOVE and a variation chip are done in the sheet.
    _keepCards(before);
    if (act == null) return;
    switch (act) {
      case ExerciseEditAct.earlier || ExerciseEditAct.later:
        break; // done in the sheet
      case ExerciseEditAct.remove:
        await _remove(e);
        if (mounted) _keepCards(before);
      case ExerciseEditAct.swap:
        // A plan day's card keeps the sets (D387); a one-off asks first.
        final sets = _store.setsToday(e.id);
        if (!_onPlanDay && sets > 0 && !await _confirmRemove(context, sets)) return;
        if (!mounted) return;
        _store.startSwap(e.id);
        await _openChalk(context);
    }
  }

  /// The bubble's line about the open day before the first set (D279): on
  /// + NEW WORKOUT what it makes, else fact [step] (round and round), the
  /// last one its HISTORY (D379).
  BuddyLine _hubLine(int step) {
    final store = _store;
    final adding = store.cardKey == LogStore.newKey;
    if (_sayFull || (adding && store.planFull)) return (key: 'buddy.hub.planFull', args: const {});
    if (adding) return (key: 'buddy.hub.newWorkout', args: const {});
    final key = store.cardKey;
    final d = store.plan?.dayById(key);
    final last = key == LogStore.lastKey ? store.lastDayQuest : null;
    // LAST TIME goes by its workout's name.
    final name = (d != null ? planDayLabel(d, store.plan) : last?.label ?? '').toUpperCase();
    final moves = store.todayIds;
    if (moves.isEmpty && store.plan != null) return (key: 'buddy.hub.emptyDay', args: {'day': name});
    // The finished workouts of the open day; LAST TIME counts them all.
    final history = store.history;
    final done = d == null ? history : [for (final s in history) if (s.from?.planDayId == key) s];
    final newest = last != null ? history.where((s) => s.id == last.id).firstOrNull : done.firstOrNull;
    final next = store.nextPlanDay;
    final day = switch (next) {
      null when last != null => HubDay.last,
      null => HubDay.noPlan,
      _ when key == next.id => HubDay.today,
      _ => HubDay.other,
    };
    // The empty card has no last time of its own.
    final past = d == null && last == null ? null : newest;
    final facts = [
      ...hubFacts(
        day,
        name: name,
        today: next == null ? '' : planDayLabel(next, store.plan).toUpperCase(),
        moves: moves.length,
        daysAgo: past == null ? null : _daysSince(past.date),
        lastSets: past?.totalSets ?? 0,
        tops: [
          for (final id in moves)
            if (exerciseCatalog.byId[id] case final m?)
              if (topSet(store.lastDaySets(id)?.log ?? const []) case final set?) (name: displayName(m), set: set),
        ],
      ),
      hubHistory(
        day: d == null ? null : name,
        count: done.length,
        date: done.isEmpty ? '' : shortDate(parseDateKey(done.first.date)),
        sets: done.isEmpty ? 0 : done.first.totalSets,
      ),
    ];
    return facts[step % facts.length];
  }

  /// Whole days from the date [key] to today (no daylight-saving hour).
  int _daysSince(String key) {
    DateTime utc(String k) {
      final d = parseDateKey(k);
      return DateTime.utc(d.year, d.month, d.day);
    }

    return utc(_store.today).difference(utc(key)).inDays;
  }

  /// + NEW WORKOUT (D455): a new empty plan day, then CHALK.
  Future<void> _newWorkout() async {
    if (!_store.addPlanDay()) return;
    setState(_resetHub);
    await _openChalk(context);
  }

  /// A tap on the sign (D449): the DAY sheet. Off on a one-off card with
  /// nothing to save.
  VoidCallback? _dayEdit() {
    final store = _store;
    final onPlan = store.plan?.dayById(store.cardKey) != null;
    if (!onPlan && store.todayIds.isEmpty) return null;
    return () async {
      HapticFeedback.selectionClick();
      setState(() {
        _resetHub();
        _sayFull = !onPlan && store.planFull;
      });
      await showDaySheet(context, store);
      if (mounted) setState(() => _sayFull = false);
    };
  }

  /// The name of the open day, for the sign: the plan day's, else the kind of
  /// a running one-off, else the page's name.
  String _dayName() {
    final store = _store;
    final key = store.cardKey;
    final d = store.plan?.dayById(key);
    final name = d == null && store.started
        ? planKindLabel(dayKindOf([
            for (final id in store.todayIds)
              if (exerciseCatalog.byId[id] case final m?) m,
          ]))
        : _pageName(key);
    return name.toUpperCase();
  }

  /// The name of day page [key].
  String _pageName(String key) {
    final d = _store.plan?.dayById(key);
    if (d != null) return planDayLabel(d, _store.plan);
    return t(switch (key) {
      LogStore.lastKey => 'today.quest.last',
      LogStore.newKey => 'dialogue.new',
      _ => 'today.quest.noPlan',
    });
  }

  /// The day's progress: the exercises with a set, of all, with a check mark
  /// when all have one ("2/5"). Null: no exercise.
  String? _progress() {
    final ids = _store.todayIds;
    if (ids.isEmpty) return null;
    final done = ids.where((id) => _store.setsToday(id) > 0).length;
    return '$done/${ids.length}${done == ids.length ? ' ✓' : ''}';
  }

  /// [bubble], scaled down to fit [room] when it is taller (null: as it is).
  static Widget _fitBubble(Size room, Widget bubble) => ConstrainedBox(
        constraints: BoxConstraints(maxWidth: room.width, maxHeight: max(0, room.height)),
        child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.topLeft, child: bubble),
      );

  /// Shows the open row, by the least distance (D444, D459); with no open
  /// row, FINISH. Right after ONE MORE SET the new row first.
  void _follow() {
    if (!mounted) return;
    void show(GlobalKey key) {
      final target = key.currentContext;
      if (target == null) return;
      for (final edge in [ScrollPositionAlignmentPolicy.keepVisibleAtEnd, ScrollPositionAlignmentPolicy.keepVisibleAtStart]) {
        Scrollable.ensureVisible(target, alignmentPolicy: edge);
      }
    }

    if (_addedTo != null) {
      show(_addedKey);
      _addedTo = null;
    }
    show(_openKey.currentContext != null ? _openKey : _finishKey);
  }

  @override
  void dispose() {
    _scroll.dispose();
    // After the frame: the sprite may still be mounted while the tree is torn down.
    if (LifterFx.move.value != null) WidgetsBinding.instance.addPostFrameCallback((_) => LifterFx.move.value = null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = _store;
    final pick = store.pickedCard;
    if (pick != _seenPick) {
      _seenPick = pick;
      if (pick == null) _lineFor = null; // the workout is over: its last line goes
    }
    // NOT STARTED (D374): the list is a draft.
    final started = store.started;
    if (!started) _held = null;
    // Another day: its list starts at the top.
    final day = store.cardKey;
    if (_seenDay != null && day != _seenDay) {
      _edit = null;
      if (_scroll.hasClients) _scroll.jumpTo(0);
      _openKey = GlobalKey();
      _addedKey = GlobalKey();
      _finishKey = GlobalKey();
    }
    _seenDay = day;
    // The workout just saved (D378): its result lines are in the bubble.
    final resultId = widget.resultId;
    final result = !started && resultId != null ? store.sessionById(resultId) : null;
    // Before the first set: the day pages and facts about the open day.
    final picking = !started;
    final pages = picking ? store.dayPages : const <String>[];
    final dots = pages.length > 1;
    if (started) _resetHub();
    _entries = store.carousel;
    // Another language: the line on screen is made again in it.
    final said = _said;
    if (_lineFor != null && said != null && _saidIn != I18n.instance.language) {
      final of = _entry(said.id);
      if (of == null) {
        _lineFor = null; // that exercise left the list: the card says its line
      } else {
        _line = _words(of, said);
      }
    }
    final e = _current;
    // The lifter does the move of the open exercise (D225, D461).
    final move = e == null ? null : lifterMoveOf(e.exercise);
    if (move != LifterFx.move.value) WidgetsBinding.instance.addPostFrameCallback((_) => LifterFx.move.value = move);
    final area = areaById(store.profile?.areaId);
    final art = areaArt[area.id]!;
    // The sets of this exercise (variation) today (D82).
    final sets = e == null ? 0 : store.setsToday(e.id);
    // Old-app days have no class; days frozen by D54 keep theirs and count.
    final firstTime = store.history.isEmpty;
    // The first-workout tip (app-flow §4.2), until the first set.
    final tip = firstTime && sets == 0;
    // The coach bubble (D231): a card with a move says its set plan (kept up
    // to date) until a set, a delete or ONE MORE SET says another line.
    // Before the first set a Buddy tap, + NEW WORKOUT and a card with no
    // move show a line about the open day instead; after SAVE the result
    // lines stay until a Buddy tap or a set (D430).
    final saved = day == LogStore.newKey ? null : result;
    final facts = _sayFull || (picking && (e == null || _factStep > 0));
    if (e != null && !facts && (e.id != _lineFor || _lineEvent == BuddyEvent.show)) _tell(e, BuddyEvent.show, firstWorkout: tip);
    if (saved != null || facts) {
      final text = saved != null
          ? resultLinesFor(store, saved).map(coachText).join('\n')
          : coachText(_hubLine(e == null ? _factStep : _factStep - 1));
      if (text != _line) _lineRun++;
      _line = text;
      _lineFor = null; // the card says its own line again
    }
    // The open row (D443). A new one, or new rows, moves the list to show it.
    final open = store.openSet;
    final openEntry = _openEntry;
    final openAt = openEntry == null
        ? null
        : _editingOf(openEntry.id, store.setsToday(openEntry.id)) ?? (open?.id == openEntry.id ? open?.at : null);
    // The order and the rows of every exercise too: a move or REMOVE can take
    // the open row out of view (D444). The day too: its list starts at the top,
    // and a MOVE that makes DAY 1 (D470) leaves the open row the same.
    final seen = (day, openEntry?.id, openAt, [for (final x in _entries) '${x.id} ${setRowsOf(store, x.id).length}'].join(','));
    if (seen != _seen || _addedTo != null) {
      _seen = seen;
      WidgetsBinding.instance.addPostFrameCallback((_) => _follow());
    }
    return LayoutBuilder(builder: (context, box) {
      final inset = MediaQuery.paddingOf(context).bottom;
      // The bar's button (D379): LOG SET, before and in a workout; its
      // height goes into the layout. It is off while the open set has no
      // reps (D468); a set with no inputs (cardio) needs none.
      final ready = open != null && (!store.isWeighted(open.id) || (store.nextSetLog(open.id).reps ?? 0) >= 1);
      final bar = _editId != null
                  ? BarSet.editDone(onDone: _done)
                  : BarSet.workout(onDone: ready ? _hit : null);
      final frame = workoutFrame(box.biggest, inset, bar.height);
      final (scene, scale, strip) = (frame.scene, frame.scale, frame.strip);
      final below = scene.bottom; // where the world ends
      final world = Rect.fromLTRB(0, 0, box.maxWidth, below);
      // The coach bubble (D231) hangs under the sign strip, next to the
      // buddy's head (off his body), its tail at him; under the dots when
      // they show.
      final line = e == null && started ? null : _line;
      // Many result lines take the world's width.
      final wide = saved != null && line != null && '\n'.allMatches(line).length > 2;
      // HISTORY takes the width its lines need, to stay at the normal size.
      final history = _history && _lineFor != null && line != null;
      final bubble = coachBubbleRect(world: world, top: strip.bottom + (dots ? 14 : 6), lifter: widget.stage, wide: wide, need: history ? coachTextWidth(context, line) : 0);
      final dayEdit = _dayEdit();
      return Stack(
        children: [
          _WorldBackdrop(area: area, scene: scene, scale: scale, floorTop: scene.top + art.floorPos.dy * scale),
          // The stage front (D164) with the dialogue bar on it (D229, D230), at
          // the bottom of the view (D238): DONE in the thumb zone, over the
          // bottom inset. The bar is always there, so nothing moves; with no
          // exercise card its buttons are off.
          _StageFront(
            rect: Rect.fromLTRB(frame.front.left, frame.front.top, frame.front.right, frame.front.bottom + inset),
            inset: inset,
            floor: Color(area.floor),
            child: DialogueBar(set: bar),
          ),
          // The list between the world and the bar (D238, D441).
          _ExercisePanel(
            maxHeight: max(0.0, frame.front.top - below),
            bottom: box.maxHeight - frame.front.top,
            child: _list(context, openEntry: openEntry, openAt: openAt),
          ),
          // The scene. The object takes no tap: DONE logs a set (D229).
          Positioned.fromRect(
            rect: scene,
            child: AreaScene(
              art: art,
              scale: scale,
              count: sets,
              hitRun: _hitRun,
              onHitEnd: () {
                if (mounted && _held != null) setState(_release);
              },
              undoRun: _undoRun,
              undoText: t('workout.minusOne'),
              burstText: _burst,
              burstMuted: _burstMuted,
              burstColor: _burstColor,
              live: e != null,
              ink: inkColors[store.profile?.ink],
            ),
          ),
          // More sets than mark spots (the arcade has its own counter).
          // It stays off the signs: under the strip, or off the signs when
          // they sit over the scene, and off the coach bubble.
          if (sets > art.markPositions.length && art.ledRect == null)
            _SetCountBadge(
              art: art,
              scene: scene,
              scale: scale,
              sets: sets,
              bounds: Rect.fromLTRB(world.left + 6, frame.signsOnScene ? world.top + 6 : strip.bottom + 2, world.right - 6, world.bottom - 6),
              avoid: Rect.fromLTRB(world.left, frame.signsOnScene ? world.top : strip.bottom, world.right, line != null ? bubble.bottom : strip.bottom),
            ),
          // Tap the Buddy for a TIP (D279); the profile opens from the level
          // bar. The world tap logs no set (D229), so the whole lifter is the
          // tap zone.
          Positioned.fromRect(
            rect: widget.stage,
            child: Semantics(
              button: e != null || picking,
              label: picking ? t('a11y.nextFact') : (e != null ? t('dialogue.tip') : null),
              child: GestureDetector(
                key: const ValueKey('workout-character'),
                behavior: HitTestBehavior.opaque,
                onTap: _tapBuddy,
              ),
            ),
          ),
          // The coach bubble (D231). The bubble and the title let taps through.
          if (line != null)
            Positioned(
              left: bubble.left,
              top: bubble.top,
              child: IgnorePointer(
                child: _fitBubble(
                  // The bubble grows with the line. Only a line taller than
                  // the scene (many new bests) shrinks, to stay over the card.
                  Size(bubble.width, below - bubble.top),
                  CoachBubble(text: line, width: bubble.width, tail: coachTail(bubble, widget.stage), run: _lineRun, oneEach: history),
                ),
              ),
            ),
          // The day pages' dots, under the sign (D448). The sign is over
          // them, so it keeps its taps.
          if (dots)
            Positioned(
              right: 2,
              top: strip.top + 37,
              child: CarouselDots(
                prefix: 'day',
                height: 32,
                ids: pages,
                names: [for (final id in pages) _pageName(id)],
                current: day,
                colorOf: (_) => Pal.of(context).pink,
                onTap: jump,
              ),
            ),
          // The day's sign (D449): its name and progress; a tap opens the DAY
          // sheet. TODAY stands by it on today's day before the first set.
          Positioned(
            right: 8,
            top: strip.top + 2,
            child: Row(
              children: [
                if (picking && day == store.nextPlanDay?.id) ...[
                  Tag(t('buddy.hub.today'), key: const ValueKey('day-today'), bg: Pal.of(context).pink, fg: Pal.of(context).on, size: 13, angle: -2),
                  const SizedBox(width: 6),
                ],
                DaySign(
                  key: const ValueKey('day-edit'),
                  areaId: area.id,
                  name: _dayName(),
                  progress: _progress(),
                  loud: store.allTodayCardsHaveSets,
                  onTap: dayEdit,
                ),
              ],
            ),
          ),
        ],
      );
    });
  }

  /// The list of the day (D441): every exercise, then the end block. Before
  /// the first set a sideways swipe on it changes the day (D448).
  Widget _list(BuildContext context, {required TodayEntry? openEntry, required int? openAt}) {
    final store = _store;
    final ids = store.todayIds;
    final picking = !store.started;
    final day = store.cardKey;
    final adding = day == LogStore.newKey;
    // With no plan the end of the list also offers BUILD A PLAN (D389).
    final build = store.plan == null && picking ? () => buildPlanFromGear(context, store) : null;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: t('a11y.exerciseList'),
      child: swipe(
        key: const ValueKey('day-swipe'),
        child: SingleChildScrollView(
          key: const ValueKey('exercise-list'),
          controller: _scroll,
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 8),
          child: slide(
            day,
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final x in _entries) _section(x, ids, open: x.id == openEntry?.id ? openAt : null),
                _EndBlock(
                  key: ValueKey(_entries.isEmpty ? 'today-empty-card' : 'list-end'),
                  onBuildPlan: build,
                  onAdd: adding ? null : () => _openChalk(context),
                  onNew: adding ? _newWorkout : null,
                  newOff: store.planFull,
                  finishKey: _finishKey,
                  loud: store.allTodayCardsHaveSets,
                  onFinish: store.started ? widget.onCompleteQuest : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The section of exercise [x]: its title row and its set rows, row [open]
  /// open. [ids]: the Today cards.
  Widget _section(TodayEntry x, List<String> ids, {required int? open}) {
    final at = ids.indexOf(x.id);
    final preview = at < 0;
    // Out of the plan day (D423): the mark, and no EDIT.
    final off = _store.isOffPlan(x.id);
    return KeyedSubtree(
      key: ValueKey('section-${x.id}'),
      child: _TopLine(
        on: preview,
        child: _ExerciseSection(
          v: x.exercise,
          counter: preview || off ? null : '${at + 1} / ${ids.length}',
          offPlan: off,
          onEdit: preview || off ? null : () => _editCard(x),
          ladder: _ladder(x, _store.setsToday(x.id), open: open, preview: preview),
        ),
      ),
    );
  }

  /// The set rows of exercise [e] with [sets] sets today (D277). Row [open]
  /// is the coming set, or a done row picked (a second tap lets go, D236).
  Widget _ladder(TodayEntry e, int sets, {required int? open, required bool preview}) {
    final store = _store;
    final logs = store.isWeighted(e.id);
    final rows = setRowsOf(store, e.id);
    // ONE MORE SET (D447): with a logged set, the open set on the last planned
    // row or every planned row logged.
    final next = store.openSet;
    final more = sets > 0 && (sets >= rows.length || (next?.id == e.id && next!.at == rows.length - 1));
    final editing = open != null && open < sets ? open : null;
    return SetLadder(
      key: const ValueKey('mod-area'),
      rows: rows,
      open: open,
      openKey: open == null ? null : _openKey,
      addedKey: _addedTo == e.id ? _addedKey : null,
      weighted: hasWeight(store, e.id),
      controls: !logs ? null : (number) => LogStrip(key: ValueKey('log-${e.id}'), store: store, id: e.id, editing: editing, leading: number),
      onMore: more ? () => _oneMore(e) : null,
      onTapDone: preview
          ? null
          : (i) => setState(() {
                _release();
                _edit = _editingOf(e.id, sets) == i ? null : (id: e.id, sets: sets, at: i);
              }),
      onTapGhost: (i) => _tapRow(e.id, i),
      onTrash: (i) => _delete(e, i),
    );
  }
}

/// The stage front (D164): the face the dialogue bar sits on, at the
/// bottom of the view (D238), full width. The area's [floor] colour at about half its lightness, a
/// 3 dp lighter top edge and faint vertical seams. Null [child]: an empty band.
class _StageFront extends StatelessWidget {
  const _StageFront({required this.rect, this.inset = 0, required this.floor, this.child});

  /// The face, over the bottom [inset] too (the gesture bar): the bar stays above it.
  final Rect rect;
  final double inset;
  final Color floor;
  final Widget? child;

  /// The face colour: [floor] at half its lightness.
  static Color face(Color floor) {
    final h = HSLColor.fromColor(floor);
    return h.withLightness(h.lightness * 0.5).toColor();
  }

  /// The top edge: lighter than [floor].
  static Color edge(Color floor) {
    final h = HSLColor.fromColor(floor);
    return h.withLightness(min(0.9, h.lightness + 0.15)).toColor();
  }

  @override
  Widget build(BuildContext context) => Positioned.fromRect(
        rect: rect,
        child: Stack(
          key: const ValueKey('stage-front'),
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: _StageFrontPainter(face(floor), edge(floor))),
            Padding(
              padding: EdgeInsets.fromLTRB(10, 3, 10, inset), // the top edge; the bottom inset
              child: child,
            ),
          ],
        ),
      );
}

class _StageFrontPainter extends CustomPainter {
  _StageFrontPainter(this.face, this.edge);

  final Color face, edge;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = face);
    final seam = Paint()..color = const Color(0x2E000000);
    for (var x = 0.0; x < size.width; x += 60) {
      canvas.drawRect(Rect.fromLTWH(x, 3, 2, size.height - 3), seam);
    }
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, 3), Paint()..color = edge);
  }

  @override
  bool shouldRepaint(_StageFrontPainter old) => old.face != face || old.edge != edge;
}

/// The world behind the scene (D75): the area's sky fills the view, with
/// the area's sky art (`sky.png`, 175 x 160 art px) right above the [scene]
/// as on the area card, so it shows in the sign strip; its floor goes from
/// [floorTop] down to the exercise part (the shell draws the lifter in the
/// scene).
class _WorldBackdrop extends StatelessWidget {
  const _WorldBackdrop({required this.area, required this.scene, required this.scale, required this.floorTop});

  final Area area;
  final Rect scene;
  final int scale;
  final double floorTop;

  @override
  Widget build(BuildContext context) => Positioned.fill(
        child: Stack(
            children: [
              Positioned.fill(child: ColoredBox(color: Color(area.sky))),
              Positioned(
                left: scene.left,
                top: scene.top - 160 * scale,
                width: scene.width,
                height: 160.0 * scale,
                child: Image.asset(
                  'assets/areas/${area.id}/sky.png',
                  fit: BoxFit.fill,
                  filterQuality: FilterQuality.none,
                  isAntiAlias: false,
                  gaplessPlayback: true,
                  excludeFromSemantics: true,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
              Positioned(left: 0, right: 0, top: floorTop, bottom: 0, child: ColoredBox(color: Color(area.floor))),
            ],
          ),
      );
}

/// The exercise part: between the scene and the stage front at the bottom
/// (D238), [maxHeight] tall, [bottom] over the view's bottom, so an empty
/// Today has no floor band above it.
/// No tag row (D82): the class shows in the outfit and the lifter profile.
/// [child]: the list of the day.
class _ExercisePanel extends StatelessWidget {
  const _ExercisePanel({required this.maxHeight, required this.bottom, required this.child});

  final double maxHeight, bottom;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Positioned(
      left: 0,
      right: 0,
      bottom: bottom,
      // All the room between the scene and the stage front.
      child: SizedBox(
        height: maxHeight,
        child: DecoratedBox(
          key: const ValueKey('exercise-part'),
          decoration: BoxDecoration(color: p.bg, border: Border(top: BorderSide(color: p.ink, width: 3))),
          child: Padding(
            padding: const EdgeInsets.only(top: 3), // the border
            child: child,
          ),
        ),
      ),
    );
  }
}

/// More sets than mark spots: the number of [sets], next to the marks, in
/// [bounds] (the free world) and never cut off (D74, D75), off [avoid] (the
/// signs over the scene and the first-workout tip).
class _SetCountBadge extends StatelessWidget {
  const _SetCountBadge({
    required this.art,
    required this.scene,
    required this.scale,
    required this.sets,
    required this.bounds,
    required this.avoid,
  });

  final AreaArt art;
  final Rect scene, bounds, avoid;
  final int scale, sets;

  @override
  Widget build(BuildContext context) {
    final spots = art.markPositions.length;
    return Positioned.fill(
      child: IgnorePointer(
        child: CustomSingleChildLayout(
          delegate: _CountLayout((badge) => sceneCountPos(art, scene, scale, badge, bounds, avoid: avoid)),
          child: Container(
            key: const ValueKey('scene-count'),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            color: kNight,
            child: Text(tn('sets', sets), style: display(15, markLaps[(markLap(0, sets, spots) - 1) % markLaps.length])),
          ),
        ),
      ),
    );
  }
}

/// Puts the set-count badge where [pos] says for its size.
class _CountLayout extends SingleChildLayoutDelegate {
  _CountLayout(this.pos);

  final Offset Function(Size badge) pos;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) => constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) => pos(childSize);

  @override
  bool shouldRelayout(_CountLayout old) => true;
}

/// The end of the list (D451): BUILD A PLAN (with [onBuildPlan]), + ADD
/// EXERCISE, which opens CHALK, the way to the catalog ([onAdd]), or on the
/// + NEW WORKOUT page its button ([onNew]; [newOff]: the plan is full), and
/// FINISH after the first set ([onFinish]; lime when every exercise has a
/// set).
class _EndBlock extends StatelessWidget {
  const _EndBlock({super.key, this.onAdd, this.onNew, this.newOff = false, this.onBuildPlan, this.onFinish, this.finishKey, this.loud = false});

  final VoidCallback? onAdd, onNew, onBuildPlan, onFinish;
  final Key? finishKey;
  final bool newOff, loud;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    Widget button(String key, String label, Color color, VoidCallback? onTap) => SizedBox(
          height: 44, // a full tap target (D100)
          child: BrutalButton(
            key: ValueKey(key),
            small: true,
            color: color,
            onTap: onTap == null
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    onTap();
                  },
            child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1))),
          ),
        );
    final build = onBuildPlan, finish = onFinish, add = onAdd;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (build != null) ...[
            button('today-build-plan', t('summary.planBuildPlan'), p.sky, build),
            const SizedBox(height: 10),
          ],
          if (add != null) button('today-open-chalk', '+ ${t('today.openChalk')}', p.lime, add),
          if (onNew != null) button('day-new', '+ ${t('dialogue.new')}', p.lime, newOff ? null : onNew),
          if (finish != null) ...[
            const SizedBox(height: 10),
            // With the room of its shadow: the list shows FINISH whole.
            Padding(key: finishKey, padding: const EdgeInsets.only(bottom: 4), child: button('complete-quest', t('questDone.button'), loud ? p.lime : p.pink, finish)),
          ],
        ],
      ),
    );
  }
}

/// Asks before a card with [sets] sets today goes (D82). [plan]: a plan
/// day's card, whose sets stay (D387). True: remove.
Future<bool> _confirmRemove(BuildContext context, int sets, {bool plan = false}) => confirmRemove(
      context,
      title: t(plan ? 'today.removePlan' : sets > 0 ? 'today.removeTitle' : 'today.removeEmpty'),
      detail: sets > 0 ? tn(plan ? 'today.staySets' : 'today.removeSets', sets) : null,
      yes: t('today.removeYes'),
      keep: t('today.removeKeep'),
      keyPrefix: 'today-remove',
    );

/// The chip rows the fixed chip area holds (D79): the most any card of the
/// catalog has (Bench Press, Pull-Up, Lat Pulldown). A test checks it.
const chipAreaRows = 5;

/// The chip's side padding and border (as [PickChip] draws it; the thin
/// border of a chip that also changes another modifier is measured as the
/// full one, so a tap never moves the chips).
const _chipPadX = 9.0, _chipBorder = 2.0, _chipPadY = 5.0;

/// The text style of a group's name: the header line and the inline labels.
TextStyle _axisNameStyle(Color c) => mono(10.5, c);

/// The modifier chips of a card, measured and packed (D106): the inline
/// label of each group (null: none, as for the first group, whose name is
/// the header line, and for a self-describing group), the lines, and the
/// height the chip area needs for them.
class ChipFlow {
  const ChipFlow(this.labels, this.groups, this.lines, this.height);

  final List<String?> labels;

  /// The measured groups, as [packChipLines] took them.
  final List<ChipGroupSize> groups;
  final List<List<ChipSegment>> lines;
  final double height;

  /// Measures the chips of [axes] for a chip area [areaWidth] wide (its 14
  /// dp side margins included) with the text styles and the text scale of
  /// [context].
  factory ChipFlow.of(BuildContext context, List<(ModifierAxis, List<String?>)> axes, double areaWidth,
      {bool oneGroupPerLine = false, CatalogExercise? v}) {
    final scaler = MediaQuery.textScalerOf(context);
    final bold = MediaQuery.boldTextOf(context);
    final base = DefaultTextStyle.of(context).style;
    Size measure(String text, TextStyle style) {
      var s = base.merge(style);
      if (bold) s = s.merge(const TextStyle(fontWeight: FontWeight.bold));
      final tp = TextPainter(text: TextSpan(text: text, style: s), textDirection: TextDirection.ltr, textScaler: scaler)
        ..layout();
      final size = tp.size;
      tp.dispose();
      return size;
    }

    final nameStyle = _axisNameStyle(const Color(0xFF000000)), chipStyle = display(13);
    final labels = <String?>[];
    final groups = <ChipGroupSize>[];
    for (final (i, (axis, values)) in axes.indexed) {
      final texts = [for (final value in values) chipText(axis, value, v)];
      final name = axisLabel(axis).toUpperCase();
      final label = i == 0 || chipGroupNamesItself(name, texts) ? null : name;
      labels.add(label);
      groups.add(ChipGroupSize(
        label == null ? 0 : measure(label, nameStyle).width,
        [for (final s in texts) measure(s, chipStyle).width + 2 * (_chipPadX + _chipBorder)],
      ));
    }
    // A little slack, so a sum of widths never wraps a line by rounding.
    final lines = packChipLines(groups, areaWidth - 28 - 0.1, oneGroupPerLine: oneGroupPerLine);
    final chip = measure('X', chipStyle).height + 2 * (_chipPadY + _chipBorder);
    return ChipFlow(labels, groups, lines, chipFlowHeight(lines.length, header: measure('X', nameStyle).height, chip: chip));
  }

  /// The shown text of chip [value] of [axis] on variant [v]'s card (in
  /// capitals, as [PickChip]; chipLabel).
  static String chipText(ModifierAxis axis, String? value, [CatalogExercise? v]) =>
      chipLabel(axis, value, v).toUpperCase();
}
/// The CHALK preview card, not in Today: a thin line on top (D82).
class _TopLine extends StatelessWidget {
  const _TopLine({required this.on, required this.child});

  final bool on;
  final Widget child;

  @override
  Widget build(BuildContext context) => !on
      ? child
      : DecoratedBox(
          key: const ValueKey('suggested-line'),
          decoration: BoxDecoration(border: Border(top: BorderSide(color: Pal.of(context).ink.withValues(alpha: 0.35)))),
          child: child,
        );
}

/// One exercise of the list (D235, D441): the exercise picked as the title,
/// the x / y counter and the EDIT pencil (D191) on one line, then the set rows.
/// LAST TIME and the best are in HISTORY (D239), not here. Numbers only: no
/// tags, no HARD badge (D189, D192).
class _ExerciseSection extends StatelessWidget {
  const _ExerciseSection({required this.v, required this.ladder, this.counter, this.offPlan = false, this.onEdit});

  /// The exercise picked.
  final CatalogExercise v;

  /// The set rows (D277).
  final Widget ladder;

  /// "2 / 5": the card's place among the Today cards; null on a preview.
  final String? counter;

  /// NOT IN THE PLAN (D423), in the counter's and the pencil's room.
  final bool offPlan;

  /// The EDIT pencil at the right end of the title row (D191); null on the
  /// CHALK preview (not in Today) and off the plan: no button.
  final VoidCallback? onEdit;

  static const titleHeight = 44.0;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final counter = this.counter;
    Widget tag(Key key, String text) => Container(
          key: key,
          constraints: const BoxConstraints(maxWidth: 150),
          margin: const EdgeInsets.only(left: 6),
          padding: const EdgeInsets.fromLTRB(7, 4, 7, 3),
          color: kNight,
          child: FittedBox(fit: BoxFit.scaleDown, child: Text(text, maxLines: 1, style: display(12, p.chalk).copyWith(letterSpacing: 1.1))),
        );
    // The rows have a fixed height: their numbers keep their size up to 1.3x.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 9, 3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: titleHeight,
              child: Row(
                children: [
                  // The exercise picked is the title (D75).
                  Expanded(
                    child: Align(
                      key: const ValueKey('exercise-title-area'),
                      alignment: Alignment.centerLeft,
                      child: ShadowTitle(displayName(v).toUpperCase(), textKey: const ValueKey('exercise-title'), size: 22, maxLines: 1, shadowColor: p.orange),
                    ),
                  ),
                  if (counter != null) tag(const ValueKey('card-counter'), counter),
                  if (offPlan) tag(const ValueKey('card-off-plan'), t('today.offPlan')),
                  if (onEdit != null)
                    Semantics(
                      container: true,
                      button: true,
                      label: t('today.edit'),
                      excludeSemantics: true,
                      child: Pressable(
                        key: const ValueKey('today-edit'),
                        shift: 2,
                        haptic: false, // _editCard has its own
                        behavior: HitTestBehavior.opaque,
                        onTap: onEdit,
                        child: SizedBox(width: 44, height: 44, child: Center(child: PxIcon('edit', size: 20, color: p.ink))),
                      ),
                    ),
                ],
              ),
            ),
            ladder,
          ],
        ),
      ),
    );
  }
}

/// The ink of a quiet icon (the PLAN sheet's row icons): [dark]
/// alpha in the dark theme, a stronger [light] alpha in the light theme,
/// where the pale background hides a thin ink.
Color cardIconInk(BuildContext context, Pal p, double dark, double light) =>
    p.ink.withValues(alpha: Theme.of(context).brightness == Brightness.light ? light : dark);

