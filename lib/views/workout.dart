// The workout (design demo screen 08), with the owner's
// rules (docs/decisions.md): HOME and the workout are one state (D374). The
// open card is a draft until its first LOG SET, which starts the workout; it
// ends at FINISH (SAVE or DISCARD, D376) or by itself after 4 h with no new
// set (D377). There is NO I WORKED button and NO clock (D7).
//
// You act in the world, you read on the card (D163, D164, D165). Top to
// bottom:
// - The world: the area scene (design PNG layers, lib/views/area_scene.dart)
//   with the lifter in it. The marks and the lifter's move are the open
//   exercise's (D461).
// The parts have their own files: the exercise card (exercise_card.dart), the
// day title row (day_title.dart) and the day pages (day_pager.dart).
//
// - The day title row (D474, D475): the day name and progress, a tap opens
//   the DAY sheet (D449), and one square for each day page. The coach bubble
//   (D231) hangs over the scene, next to the buddy.
// - The list (D441): every exercise of the day, each title with its set rows,
//   the next one directly below, scrolling freely. One row in the whole list
//   is open with its dials (D443); a swipe to the right on it logs it (D506). At the end + ADD EXERCISE
//   and FINISH after the first set (D451). Before it a sideways swipe on the
//   list changes the day (D448).
//   The list runs to the bottom edge, under the system bar (D508, D515); there is no bar.
// - CHALK is the only way to the catalog, and the only way an exercise gets
//   on the list (D493).

import 'dart:math';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/area_art.dart';
import '../game/buddy.dart';
import '../game/chalk.dart' show lifterMoveOf;
import '../game/content.dart';
import '../game/exercises.dart';
import '../i18n.dart';
import '../dates.dart';
import '../labels.dart';
import '../pumplex.dart';
import '../store.dart';
import '../sound.dart';
import 'area_life.dart' show LifterFx;
import 'area_scene.dart';
import 'chalk.dart';
import 'coach_bubble.dart';
import 'day_pager.dart';
import 'day_rows.dart';
import 'day_sheet.dart';
import 'day_title.dart';
import 'exercise_card.dart';
import 'grow_in.dart';
import 'lift.dart';
import 'remove_exercise.dart';
import 'set_rows.dart';
import 'sprite.dart' show headRect, spriteGeometry;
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
    this.areaLine,
  });

  /// The new-area coach line (D567): shown in the bubble in place of the card's
  /// own line; null: none (or the LEVEL burst still shows).
  final String? areaLine;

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

class _WorkoutViewState extends State<WorkoutView> {

  /// Before the first set: how many Buddy taps stepped through the facts
  /// about the open day (D279); 0: the bubble says the card's set line.
  int _factStep = 0;

  void _resetHub() => _factStep = 0;

  /// The store's picked card at the last build: a workout that is over takes
  /// its picked card with it, and so its last line goes.
  late String? _seenPick = widget.store.pickedCard;

  /// The exercise the scene still shows while its set's hit plays, after the
  /// open row went on to another one; null: the scene shows the open one.
  String? _held;

  /// The day pages: the squares jump through it.
  final _pager = GlobalKey<DayPagerState>();

  /// Where the day pages are (D475): the title row's name slides with them.
  final _pagePos = ValueNotifier<double>(0);

  /// The rows the list keeps in view (D444): the open row, else
  /// FINISH; and the new row right after ONE MORE SET ([_addedTo]). Each day
  /// has its own keys: the one that slides out keeps its rows a moment.
  var _openKey = GlobalKey(), _addedKey = GlobalKey(), _finishKey = GlobalKey();

  /// The key of the open row in the held card's view (D518), and its most height.
  final _heldKey = GlobalKey();
  static const _heldCut = 160.0;
  String? _addedTo;

  /// The workout ran at the last build: when it is over (FINISH, or by
  /// itself) the list starts at the top again, so the open card shows with its
  /// title. A set or an exercise removed here moves no list (D444).
  late bool _wasStarted = widget.store.started;

  /// The open row and the rows at the last follow, and the day.
  Object? _seen;
  String? _seenDay;

  String? _burst;
  Color? _burstColor;
  int _hitRun = 0;

  /// Goes up on every delete: the −1 SET sign in the world.
  int _undoRun = 0;

  /// The coach bubble (D231): the newest line, the card it is for, the
  /// event that made it and a count that pops the bubble on a new line.
  String? _line, _lineFor;
  BuddyEvent? _lineEvent;
  int _lineRun = 0;
  bool _areaLineOn = false;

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
    final top = rw.critical
        ? t('workout.critShort')
        : rw.firstOfSession
            ? t('workout.firstSet')
            : sets % 5 == 0
                ? area.stamp
                : null;
    final xp = t('workout.xp', {'n': rw.xp});
    final text = top == null ? xp : '$top\n$xp';
    // A critical set is orange, the first set of the day lime, the rest white.
    final p = Pal.of(context);
    final color = rw.critical
        ? p.orange
        : rw.firstOfSession
            ? p.lime
            : null;
    LifterFx.lift.value++; // the buddy's turn (D232)
    playSetHaptic(setHaptic(critical: rw.critical, first: rw.firstOfSession));
    Sfx.playAll(setSounds(area: area.id, critical: rw.critical, first: rw.firstOfSession, fifth: sets % 5 == 0));
    // The open row goes on by itself (D443, D454); the pick follows it, so it
    // stays over an app restart (D458).
    final next = _store.openSet?.id ?? e.id;
    _store.setPickedCard(next);
    setState(() {
      _resetHub();
      _held = next == e.id ? null : e.id;
      _burst = text;
      _burstColor = color;
      _hitRun++;
    });
  }

  /// The trash on logged set [at] of card [e] (open for edit): it goes with
  /// no question, the XP is counted again (D428), and the row open before
  /// opens again (D459).
  void _delete(TodayEntry e, int at) {
    if (at >= _store.setsToday(e.id)) return; // nothing to take back
    HapticFeedback.lightImpact(); // a set is medium or heavy: a delete feels different
    Sfx.play('set_back');
    _held = null;
    _edit = null;
    widget.onRemove(e.id, at);
    _wasStarted = false;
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
    _store.tappedDays.add(_store.cardKey); // a tap opens a row on a greyed page (D501)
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
    _store.clearAreaLine(); // a Buddy tap ends the new-area line (D567)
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

  /// REMOVE of exercise [e] (D479): it leaves the day with its sets. It asks
  /// when sets or the day go too ([askRemoveExercise]).
  Future<void> _remove(TodayEntry e) async {
    final before = _store.todayIds;
    if (!await askRemoveExercise(context, _store, e) || !mounted) return;
    _wasStarted = false;
    setState(() {
      _held = null;
      _edit = null;
      _burst = null;
      _resetHub();
    });
    // The only card gone leaves nothing to keep: the cards shown now are
    // another page's, and they make no plan day (D483).
    if (before.length > 1) _keepCards(before);
  }

  /// Opens CHALK.
  Future<void> _openChalk(BuildContext context) async {
    setState(() {
      _release();
      _edit = null;
    });
    final before = _store.todayIds;
    await showChalkSheet(context, _store);
    _keepCards(before);
  }

  /// With no plan, a change of the cards [before] the first set makes DAY 1
  /// of a plan: a pick on the empty card (D455), and a pick or a REMOVE on
  /// LAST TIME (D470). So the swipe keeps it.
  void _keepCards(List<String> before) {
    final store = _store;
    if (store.plan != null || store.started || listEquals(store.todayIds, before)) return;
    if (store.cardKey != LogStore.lastKey && !store.todayIds.any((id) => !before.contains(id))) return;
    final picked = store.pickedCard;
    if (store.saveTodayAsDay(null) != null && picked != null && store.inToday(picked)) store.setPickedCard(picked);
  }

  /// The bubble's line about the open day before the first set (D279): on
  /// + NEW WORKOUT what it makes, else fact [step] (round and round), the
  /// last one its HISTORY (D379).
  BuddyLine _hubLine(int step) {
    final store = _store;
    final adding = store.cardKey == LogStore.newKey;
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

  /// + NEW WORKOUT: CHALK; the first pick makes the plan day (D483).
  Future<void> _newWorkout() {
    setState(_resetHub);
    return _openChalk(context);
  }

  /// A tap on the day's name (D449, D474): the DAY sheet. Off on a one-off card with
  /// nothing to save.
  VoidCallback? _dayEdit() {
    final store = _store;
    final onPlan = store.plan?.dayById(store.cardKey) != null;
    if (!onPlan && store.todayIds.isEmpty) return null;
    return () async {
      HapticFeedback.selectionClick();
      setState(() {
        _resetHub();
      });
      await showDaySheet(context, store);
    };
  }

  /// The y of the Buddy's chin from the top of [bubble] (D495).
  double _headY(Rect bubble) {
    final stage = widget.stage;
    final height = _store.profile?.character.height ?? 100;
    return headRect(spriteGeometry(stage.size, height, pedestal: false).sprite).shift(stage.topLeft).bottom - bubble.top;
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
    // The greyed FINISH before the first set is not scrolled to (D692).
    if (_openKey.currentContext != null) {
      show(_openKey);
    } else if (_store.started) {
      show(_finishKey);
    }
  }

  /// The list from its top, then as far as the open row needs.
  void _toTop() {
    if (!mounted) return;
    _pager.currentState?.toTop();
    _follow();
  }

  @override
  void dispose() {
    // After the frame: the sprite may still be mounted while the tree is torn down.
    if (LifterFx.move.value != null) WidgetsBinding.instance.addPostFrameCallback((_) => LifterFx.move.value = null);
    // Leaving the Home keeps the open done set for when you come back.
    final day = _seenDay;
    if (day != null) _store.keepOpenEdit(day, _editId == null ? null : _edit);
    _pagePos.dispose();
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
    if (_wasStarted && !started) WidgetsBinding.instance.addPostFrameCallback((_) => _toTop());
    _wasStarted = started;
    // Another day: its list starts at the top.
    final day = store.cardKey;
    if (_seenDay != null && day != _seenDay) {
      // The open done set stays open for the day it is on (in memory).
      _store.keepOpenEdit(_seenDay!, _editId == null ? null : _edit);
      // Its open card is kept by the store (openCard).
      _edit = _store.openEditOf(day);
      _openKey = GlobalKey();
      _addedKey = GlobalKey();
      _finishKey = GlobalKey();
    }
    if (_seenDay == null) _edit = _store.openEditOf(day);
    _seenDay = day;
    // The workout just saved (D378): its result lines are in the bubble.
    final resultId = widget.resultId;
    final result = !started && resultId != null ? store.sessionById(resultId) : null;
    // Before the first set: the day pages and facts about the open day.
    final picking = !started;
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
    final facts = (picking && (e == null || _factStep > 0));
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
    // A greyed page opens no row before a tap (D501).
    final openEntry = _openEntry;
    final openAt = _openAt(openEntry);
    // The order and the rows of every exercise too: a move or REMOVE can take
    // the open row out of view (D444). And the day: LAST TIME can become DAY 1
    // after a move (D470), which starts the list at the top.
    final seen = (day, openEntry?.id, openAt, [for (final x in _entries) '${x.id} ${setRowsOf(store, x.id).length}'].join(','));
    if (seen != _seen || _addedTo != null) {
      _seen = seen;
      WidgetsBinding.instance.addPostFrameCallback((_) => _follow());
    }
    return LayoutBuilder(builder: (context, box) {
      final inset = MediaQuery.paddingOf(context).bottom;
      final frame = workoutFrame(box.biggest, inset);
      final (scene, scale) = (frame.scene, frame.scale);
      final below = scene.bottom; // where the world ends
      final world = Rect.fromLTRB(0, 0, box.maxWidth, below);
      // The coach bubble (D231) hangs over the scene, next to the buddy's
      // head (off his body), its tail at him.
      final areaLine = widget.areaLine;
      if (areaLine != null && !_areaLineOn) _lineRun++;
      _areaLineOn = areaLine != null;
      final line = areaLine ?? (e == null && started ? null : _line);
      // HISTORY: one entry for each workout; a wide one wraps (D495).
      final history = areaLine == null && _history && _lineFor != null && line != null;
      // The arcade counter stays whole: the bubble starts under it.
      final led = art.ledRect;
      final bubbleTop = led == null ? coachBubbleTop : max(coachBubbleTop, scene.top + led.bottom * scale + 6);
      final bubble = coachBubbleRect(world: world, top: bubbleTop, lifter: widget.stage);
      final dayEdit = _dayEdit();
      return PopScope(
        // Back on REORDER DAYS goes to the page before it; while a row is
        // held it only puts the row down (the lift engine does that).
        canPop: !_reorder,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && !_dayLifted && !_dayJustDown) _leaveReorder();
        },
        child: LiftLayer(
        cards: _liftCards(),
        days: _liftDays(),
        child: Stack(
        children: [
          _WorldBackdrop(area: area, scene: scene, scale: scale, floorTop: scene.top + art.floorPos.dy * scale),
          // The list from the world down to the bottom edge (D508, D515): its
          // background runs under the bottom inset; the rows end above it.
          _ExercisePanel(
            maxHeight: max(0.0, box.maxHeight - below),
            inset: inset,
            title: _titleRow(dayEdit),
            child: _list(context, openEntry: openEntry, openAt: openAt),
          ),
          // Where the trash shows while a card is lifted (D478): the top right of
          // the part of the scene in view, never up in the header (the scene is
          // cut above the view).
          Positioned(top: max(0.0, scene.top) + 6, right: 6, child: const LiftTrash(key: ValueKey('lift-trash-place'))),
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
              burstColor: _burstColor,
              live: e != null,
              ink: inkColors[store.profile?.ink],
            ),
          ),
          // More sets than mark spots (the arcade has its own counter).
          // It stays off the coach bubble.
          if (sets > art.markPositions.length && art.ledRect == null)
            _SetCountBadge(
              art: art,
              scene: scene,
              scale: scale,
              sets: sets,
              bounds: Rect.fromLTRB(world.left + 6, world.top + 6, world.right - 6, world.bottom - 6),
              avoid: Rect.fromLTRB(world.left, world.top, world.right, line != null ? bubble.bottom : world.top),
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
          // The coach bubble (D231). It lets taps through.
          if (line != null)
            Positioned(
              left: bubble.left,
              top: bubble.top,
              child: IgnorePointer(
                child: history
                    // HISTORY wraps at the full size; a list taller than the
                    // scene shows fewer lines of its longest entries (D495).
                    ? CoachBubble(text: line, width: bubble.width, tail: coachTail(bubble, widget.stage), run: _lineRun, oneEach: true, headY: _headY(bubble), maxHeight: below - bubble.top)
                    : _fitBubble(
                        // The bubble grows with the line. Only a line taller than
                        // the scene (many new bests) shrinks, to stay over the card.
                        Size(bubble.width, below - bubble.top),
                        CoachBubble(text: line, width: bubble.width, tail: coachTail(bubble, widget.stage), run: _lineRun, headY: _headY(bubble), announce: areaLine == null),
                      ),
              ),
            ),
        ],
      )));
    });
  }

  /// The open set can be logged: it has 1 rep or more (D468); a set with no
  /// inputs (cardio) needs none.
  bool _ready() {
    final open = _store.openSet;
    return open != null && (!_store.isWeighted(open.id) || (_store.nextSetLog(open.id).reps ?? 0) >= 1);
  }

  /// The open row of [openEntry] (D443): null when its page is greyed and no
  /// row was tapped (D501).
  int? _openAt(TodayEntry? openEntry) =>
      openEntry == null || (_dim(_store.cardKey) && !_store.tappedDays.contains(_store.cardKey))
          ? null
          : _editingOf(openEntry.id, _store.setsToday(openEntry.id)) ?? (_store.openSet?.id == openEntry.id ? _store.openSet?.at : null);

  /// The cards that can be lifted (D477): the open day's. The trash is off for
  /// the only card of LAST TIME (D486).
  LiftList _liftCards() {
    final entries = _entries;
    final ids = [for (final x in entries) x.id];
    return LiftList(
      count: entries.length,
      // The card as the list shows it, with its open row (D518); it takes no tap.
      view: (context, i) {
        final openEntry = _openEntry;
        final x = entries[i];
        return IgnorePointer(
          child: _greyed(
            _store.cardKey,
            ExerciseCard(
              store: _store,
              entry: x,
              open: x.id == openEntry?.id ? _openAt(openEntry) : null,
              openKey: _heldKey,
              addedKey: null,
              onRemove: null,
              onMore: () {},
              onTapDone: (_) {},
              onTapGhost: (_) {},
            ),
          ),
        );
      },
      cutAt: (_) => _heldCut,
      inset: ExerciseCard.spacing,
      canTrash: (_) => !(_store.cardKey == LogStore.lastKey && entries.length == 1),
      onDropped: (from, to) => _moveCard(ids, from, to),
      onTrash: (i) {
        if (i < entries.length) _remove(entries[i]);
      },
    );
  }

  /// The drop of the card at place [from] on place [to] (D477). It is written
  /// at once; on LAST TIME it makes DAY 1 (D470).
  void _moveCard(List<String> before, int from, int to) {
    if (from == to || from >= before.length || !listEquals(_store.todayIds, before)) return;
    _store.moveInTodayTo(before[from], to);
    _keepCards(before);
  }

  Widget _titleRow(VoidCallback? dayEdit) {
    final at = _dayLiftIndex();
    final days = _store.plan?.days ?? const [];
    return DayTitleRow(
      store: _store,
      onName: dayEdit,
      // A plan day's name is edited in place; other pages keep the DAY sheet.
      onRename: _store.plan?.dayById(_store.cardKey) == null
          ? null
          : (name) {
              final id = _store.cardKey;
              if (_store.plan?.dayById(id) != null) _store.renameDay(id, name);
            },
      onSquare: _openPage,
      position: _pagePos,
      liftIndex: at,
      onMoveEarlier: at == null || at == 0 ? null : () => _store.moveDayTo(days[at].id, at - 1),
      onMoveLater: at == null || at == days.length - 1 ? null : () => _store.moveDayTo(days[at].id, at + 1),
      onRemove: at == null ? null : () => _removeDay(days[at].id),
    );
  }

  /// A day is held: its rows show over the list (owner, 16 Dec 2026).
  bool _dayHeld = false;

  /// A day is lifted (from its name or on REORDER DAYS): back puts it down.
  bool _dayLifted = false;

  /// REORDER DAYS: the same rows as a screen of their own. It is the + NEW
  /// WORKOUT page of a plan: it shows as soon as that page opens, with no tap
  /// and no DONE (owner, 17 Dec 2026). A drag on a row lifts it; back, or a
  /// day square, goes to another page.
  bool get _reorder => !_store.started && _store.cardKey == LogStore.newKey && (_store.plan?.days.isNotEmpty ?? false);

  /// A held day was put down in this frame: a back press that did it closes no screen.
  bool _dayJustDown = false;

  /// Back on REORDER DAYS: the page before it opens.
  void _leaveReorder() {
    final pages = pagesOf(_store);
    final at = pages.indexOf(LogStore.newKey);
    if (at > 0) _openPage(pages[at - 1]);
  }

  /// The place of the open day among the plan days, where it can lift: before
  /// the first set, on a plan day. Not on LAST TIME or + NEW WORKOUT (D457).
  int? _dayLiftIndex() {
    final store = _store;
    if (store.started) return null;
    final i = store.plan?.days.indexWhere((d) => d.id == store.cardKey) ?? -1;
    return i < 0 ? null : i;
  }

  /// The plan days, lifted from the day name: the rows show while it is
  /// held, a drop on the trash asks REMOVE THIS DAY? (D480), a drop in the
  /// list moves the day, and the pages jump to it at its new place.
  LiftList? _liftDays() {
    if (_dayLiftIndex() == null && !(_reorder && _store.plan != null)) return null;
    final store = _store;
    final days = store.plan!.days;
    void down() {
      _dayJustDown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _dayJustDown = false);
      WidgetsBinding.instance.scheduleFrame();
      _dayLifted = false;
      if (mounted && _dayHeld) setState(() => _dayHeld = false);
    }

    return LiftList(
      count: days.length,
      // From the name (outside the rows), or from a row in REORDER DAYS.
      outside: !_reorder,
      // A hold lifts a day, from its name or on REORDER DAYS, as it lifts an
      // exercise card (owner, 17 Dec 2026).
      inset: _reorder ? ExerciseCard.spacing : const EdgeInsets.only(bottom: dayRowGap),
      view: (context, i) => dayHeldView(store, i, card: _reorder),
      cutAt: _reorder ? (full) => full < 220.0 ? full : 220.0 : null,
      // From the day name the day rows come in; on REORDER DAYS the days are
      // the page already.
      onLifted: (_) {
        _dayLifted = true;
        if (!_reorder) setState(() => _dayHeld = true);
      },
      onMoved: (_) {},
      onDropped: (from, to) {
        down();
        if (from != to && from < days.length) store.moveDayTo(days[from].id, to);
      },
      onTrash: (i) async {
        down();
        if (i >= days.length) return;
        await _removeDay(days[i].id);
      },
      onCancelled: (_) => down(),
    );
  }

  /// REMOVE THIS DAY? asks every time (D480); the last plan day ends the plan.
  Future<void> _removeDay(String id) async {
    final ok = await confirmRemove(context,
        title: t('plan.removeDay'), yes: t('today.removeYes'), keep: t('today.removeKeep'), keyPrefix: 'day-remove');
    if (!ok || !mounted) return;
    _store.removePlanDay(id);
    setState(_resetHub);
  }

  /// Move up / Move down for screen readers (D484).
  void _step(TodayEntry x, int by) {
    final ids = _store.todayIds;
    final i = ids.indexOf(x.id);
    if (i >= 0) _moveCard(ids, i, i + by);
  }


  /// Plan day [key] is greyed (D496): not today's, and no set logged yet.
  bool _dim(String key) => !_store.started && _store.plan?.dayById(key) != null && key != _store.nextPlanDay?.id;

  /// A card of page [key]: at 60% when the day is greyed (D496). It still takes taps.
  Widget _greyed(String key, Widget card) => _dim(key) ? Opacity(opacity: 0.6, child: card) : card;

  /// A tap on a day square (D475): its page opens; on today's square,
  /// today's page (D658).
  void _openPage(String key) {
    final at = pagesOf(_store).indexOf(key);
    if (at < 0 || key == _store.cardKey) return;
    HapticFeedback.selectionClick();
    _pager.currentState?.jump(at);
  }

  /// The list of the day (D441): every exercise, then the end block. Before
  /// the first set a sideways swipe on it changes the day (D448).
  Widget _list(BuildContext context, {required TodayEntry? openEntry, required int? openAt}) {
    final store = _store;
    final picking = !store.started;
    final day = store.cardKey;
    final adding = day == LogStore.newKey;
    // With no plan the end of the list also offers BUILD A PLAN (D389).
    final build = store.plan == null && picking ? () => buildPlanFromGear(context, store) : null;
    Widget pager(bool locked) => DayPager(
      key: _pager,
      store: store,
      day: day,
      hold: locked,
      onOpened: () => setState(_resetHub),
      position: _pagePos,
      peek: _peek,
      children: [
        // REORDER DAYS: the + page of a plan is its days (owner, 17 Dec 2026).
        if (_reorder)
          ReorderDays(
            store: store,
            onNew: _newWorkout,
            onMove: (id, by) {
              final at = store.plan!.days.indexWhere((d) => d.id == id);
              if (at >= 0) store.moveDayTo(id, at + by);
            },
            onRemove: _removeDay,
          )
        else ...[
        for (var i = 0; i < _entries.length; i++) _card(_entries[i], i, open: _entries[i].id == openEntry?.id ? openAt : null),
        DayEndBlock(
          key: ValueKey(_entries.isEmpty ? 'today-empty-card' : 'list-end'),
          onBuildPlan: build,
          onAdd: adding ? null : () => _openChalk(context),
          onNew: adding ? _newWorkout : null,
          finishKey: _finishKey,
          loud: store.allTodayCardsHaveSets,
          // Shown before the first set too, greyed and off (D692).
          showFinish: !adding && _entries.isNotEmpty,
          grow: true,
          onFinish: store.started ? widget.onCompleteQuest : null,
        ),
        ],
      ],
    );
    // The day rows come in over the list while a day is held (180 ms).
    return DayLayers(held: _dayHeld, pager: pager, rows: DayRows(store: store));
  }

  /// The cards and the end of page [key], as it would open: to peek at while
  /// the pages move. It takes no tap.
  Widget _peek(String key) {
    // REORDER DAYS slides in as its days (owner, 17 Dec 2026).
    if (key == LogStore.newKey && !_store.started && (_store.plan?.days.isNotEmpty ?? false)) {
      return ReorderDays(store: _store, live: false);
    }
    final entries = _store.cardsOf(key);
    // The page slides in as it will stand (D525): its open card (kept for the
    // day, else the first) with its open row and LOG SET, unless it is greyed
    // and no row was tapped open there (D501).
    final opens = entries.isNotEmpty && (!_dim(key) || _store.tappedDays.contains(key));
    final openId = _store.dayPickOf(key) ?? entries.firstOrNull?.id;
    int? openAt(String id) {
      final sets = _store.setsToday(id);
      return sets < setRowsOf(_store, id).length ? sets : null;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final x in entries)
          _greyed(
            key,
            ExerciseCard(
              store: _store,
              entry: x,
              open: opens && x.id == openId ? openAt(x.id) : null,
              openKey: GlobalKey(),
              addedKey: null,
              onRemove: null,
              onMore: () {},
              onTapDone: (_) {},
              onTapGhost: (_) {},
              // LOG SET shows as it will on the page, not a moment later.
              onLog: () {},
              canLog: () => !_store.isWeighted(x.id) || (_store.nextSetLog(x.id).reps ?? 0) >= 1,
            ),
          ),
        DayEndBlock(
          onBuildPlan: _store.plan == null ? () {} : null,
          onAdd: key == LogStore.newKey ? null : () {},
          onNew: key == LogStore.newKey ? () {} : null,
        ),
      ],
    );
  }

  /// The cards of the open day that were not there when it opened: they grow
  /// in (D693). The day's first cards do not.
  String? _knownDay;
  Set<String> _known = {};
  final Set<String> _grown = {};

  bool _isNew(String id) {
    final day = _store.cardKey;
    if (_knownDay != day) {
      _knownDay = day;
      _known = {for (final e in _entries) e.id};
      _grown.clear();
    }
    if (_known.add(id)) _grown.add(id);
    return _grown.contains(id);
  }

  Widget _card(TodayEntry x, int at, {required int? open}) {
    final card = _greyed(_store.cardKey, _plainCard(x, at, open: open));
    return LiftSlot(
      key: ValueKey('slot-${x.id}'),
      index: at,
      child: _isNew(x.id) ? GrowIn(key: ValueKey('grow-${x.id}'), child: card) : card,
    );
  }

  Widget _plainCard(TodayEntry x, int at, {required int? open}) => ExerciseCard(
        liftIndex: at,
        onMoveUp: at > 0 ? () => _step(x, -1) : null,
        onMoveDown: at < _entries.length - 1 ? () => _step(x, 1) : null,
        store: _store,
        entry: x,
        open: open,
        openKey: _openKey,
        addedKey: _addedTo == x.id ? _addedKey : null,
        // The only card of LAST TIME stays (D486).
        onRemove: _store.cardKey == LogStore.lastKey && _entries.length == 1 ? null : () => _remove(x),
        onMore: () => _oneMore(x),
        onTapDone: (i) => setState(() {
          final sets = _store.setsToday(x.id);
          _store.tappedDays.add(_store.cardKey); // a greyed page shows it (D501)
          _release();
          _edit = _editingOf(x.id, sets) == i ? null : (id: x.id, sets: sets, at: i);
        }),
        onTapGhost: (i) => _tapRow(x.id, i),
        // The trash and DONE of the logged set open for edit.
        onDelete: (i) => _delete(x, i),
        onDone: _done,
        // LOG SET logs the open set.
        onLog: _hit,
        canLog: _ready,
      );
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

/// The exercise part: from the scene down to the bottom edge of the view
/// (D508, D515), [maxHeight] tall: its background runs under the bottom
/// [inset] (the gesture bar), and the list ends above it with a small margin,
/// so the last row and the open set are never under the system bar.
/// No tag row (D82): the class shows in the outfit and the lifter profile.
/// [title]: the day title row (D474); [child]: the list of the day under it.
class _ExercisePanel extends StatelessWidget {
  const _ExercisePanel({required this.maxHeight, required this.inset, required this.title, required this.child});

  /// The room between the list's last row and the system bar.
  static const margin = 8.0;

  final double maxHeight, inset;
  final Widget title, child;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: SizedBox(
        height: maxHeight,
        child: DecoratedBox(
          key: const ValueKey('exercise-part'),
          decoration: BoxDecoration(color: p.bg, border: Border(top: BorderSide(color: p.ink, width: 3))),
          child: Padding(
            padding: const EdgeInsets.only(top: 3), // the border
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [title, Expanded(child: Padding(padding: EdgeInsets.only(bottom: inset + margin), child: child))],
            ),
          ),
        ),
      ),
    );
  }
}

/// More sets than mark spots: the number of [sets], next to the marks, in
/// [bounds] (the free world) and never cut off (D74, D75), off [avoid] (the
/// coach bubble).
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

