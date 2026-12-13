// The workout (design demo screen 08), with the owner's
// rules (docs/decisions.md): a workout is a session from START WORKOUT to
// FINISH or CANCEL (D150); there is NO I WORKED button and NO clock (D7).
//
// You act in the world, you read on the card (D163, D164, D165). Top to
// bottom:
// - The sign strip (D163): the EXIT sign (CANCEL) at the left, the FINISH
//   sign (the day line and FINISH) at the right. The coach bubble (D231)
//   hangs under it, next to the buddy. Each area has its own sign looks (lib/views/area_signs.dart).
//   While picking it holds WHAT'S TODAY?. On a short screen the strip is a
//   thin band of sky and the signs sit over the top of the scene.
// - The world: the area scene (design PNG layers, lib/views/area_scene.dart)
//   with the lifter in it. TAP THE OBJECT = one working set for the
//   exercise shown below, HOLD IT = take the last set back (D17). The marks
//   stay in the world.
// - The exercise carousel, one card at a time: the title, the set rows
//   and the strip. No trash anywhere (D165): REMOVE is in the EDIT sheet.
//   Swipe it both ways, round and round. No tag row: the class shows in
//   the outfit and the lifter profile (D82).
// - The stage front (D164) at the very bottom (D238): the dialogue bar
//   (D229, D230), one row: NEXT MOVE and LOG SET (D276).
// - TODAY (D79, D82): one card per Today exercise (variation), with dots
//   and no total, and "+ CHALK" at the right end of the dots row (CHALK is
//   the only way to the catalog). An exercise a CHALK row selected that is
//   not in Today shows after them as a preview (a thin line on top) until
//   you swipe away; its first set adds it. An empty Today shows COPY A PAST
//   DAY and OPEN CHALK.

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/area_art.dart';
import '../game/buddy.dart';
import '../game/chalk.dart' show lifterMoveOf;
import '../game/content.dart';
import '../game/exercises.dart';
import '../game/model.dart' show Session, SessionFrom;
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
import 'day_ladder.dart';
import 'dialogue_bar.dart';
import 'exercise_edit.dart';
import 'profile.dart' show sessionXp;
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
    this.mini = false,
    this.onCompleteQuest,
    this.onEditPlan,
    this.onNewPlanDay,
    this.resultId,
    this.resultFrom,
    this.onBackHome,
    this.onSeeSession,
  });

  /// The FINISH sign in the sign strip (D163; null: no EXIT and no FINISH).
  final VoidCallback? onCompleteQuest;

  /// EDIT PLAN on HOME's bar; gets the open plan day (D149) or null. Null:
  /// the button is off, and there is no MAKE A PLAN.
  final ValueChanged<String?>? onEditPlan;

  /// PLAN DAY on HOME's bar (D273): the PLAN sheet on a new day.
  final VoidCallback? onNewPlanDay;

  /// The workout just finished, whose results show (D281); null: none.
  final String? resultId;
  final SessionFrom? resultFrom;

  /// The results' BACK HOME and SEE SESSION.
  final VoidCallback? onBackHome;
  final void Function(String id)? onSeeSession;

  final Rect stage;
  final LogStore store;

  /// The workout is the minimised arena tile (D61): no signs and no hint.
  final bool mini;

  /// Exercise id -> one set more / one set less.
  final ValueChanged<String> onAdd;

  /// A set of a move goes: set [at] (0 = the first), else the newest.
  final void Function(String id, [int? at]) onRemove;

  @override
  State<WorkoutView> createState() => _WorkoutViewState();
}

class _WorkoutViewState extends State<WorkoutView> with SwipeCarousel<WorkoutView> {
  /// The key of the ADD EXERCISE card in the carousel (D82).
  static const _emptyKey = '__empty__';

  /// The days of HOME's ladder (D272): a plan day (its id), LAST TIME, and
  /// NO PLAN, which lists the picked moves when there are some (D152).
  static const _freeKey = 'free', _lastKey = 'last';

  /// The days of HOME, in the ladder's order.
  List<String> _lead = const [];

  /// The day opened by a tap on HOME; null: today, the first one. A workout,
  /// or HOME put away, drops it: HOME always opens on today.
  String? _openDay;

  /// The day open on HOME.
  String get _openKey => _lead.contains(_openDay) ? _openDay! : _lead.first;

  /// HOME's bar and bubble (D273, D279): NEW WORKOUT asks plan day or just
  /// today; the fact a Buddy tap stepped to; HISTORY's line is shown.
  bool _choosing = false, _saysHistory = false;
  int _factStep = 0;

  /// The bubble and the bar go back to the open day's first fact.
  void _resetHub() {
    _choosing = false;
    _saysHistory = false;
    _factStep = 0;
  }

  /// Day [key] opens in the ladder.
  void _openRow(String key) => setState(() {
        _openDay = key;
        _resetHub();
      });

  /// The card shown in a workout (its exercise id or [_emptyKey]). Null:
  /// the first one. Kept in the store, so it is still there after leaving (D75).
  late String? _currentKey = widget.store.pickedCard;

  /// The store's picked card at the last build: when the store picks another
  /// one (a CHALK row, COPY, FORGE IT, a delete), the carousel goes there.
  late String? _seenPick = widget.store.pickedCard;

  /// Today was empty (PICKING) at the last build; [_flashRun] goes up when
  /// a workout starts, for the short white flash.
  bool? _wasEmpty;
  int _flashRun = 0;
  String? _burst;
  bool _burstMuted = false;
  Color? _burstColor;
  int _hitRun = 0;

  /// Goes up on every undo: the −1 SET sign in the world.
  int _undoRun = 0;

  /// The coach bubble (D231): the newest line, the card it is for, the
  /// event that made it and a count that pops the bubble on a new line.
  String? _line, _lineFor;
  BuddyEvent? _lineEvent;
  int _lineRun = 0;

  /// TIP's next cue per card (D234): it steps round and round.
  final Map<String, int> _tipStep = {};

  /// HISTORY's next line per card (D239): last time, the best, round and round.
  final Map<String, int> _historyStep = {};

  /// The buddy says the line for [event] on card [e] (no setState: the
  /// caller builds).
  void _tell(TodayEntry? e, BuddyEvent event, {bool firstWorkout = false, int? undone}) {
    if (e == null) return;
    final step = event == BuddyEvent.tip ? (_tipStep[e.id] = (_tipStep[e.id] ?? -1) + 1) : 0;
    final hist = event == BuddyEvent.history ? (_historyStep[e.id] = (_historyStep[e.id] ?? -1) + 1) : 0;
    final line = coachLineFor(_store, e, event, firstWorkout: firstWorkout, tipStep: step, historyStep: hist, undone: undone);
    final text = line == null ? null : coachText(line);
    if (text != _line || e.id != _lineFor) _lineRun++;
    _line = text;
    _lineFor = e.id;
    _lineEvent = event;
  }

  /// The carousel (D82), refreshed on every build: on an empty Today the
  /// COPY A PAST DAY card (if a past day has cards) and the OPEN CHALK card
  /// (their [String] keys), else the Today cards; then the CHALK preview
  /// card, if any.
  List<Object> _items = const [];

  /// How many Today cards.
  int _todayCount = 0;

  LogStore get _store => widget.store;

  static String _keyOf(Object o) => o is TodayEntry ? o.id : o as String;

  @override
  int get count => _items.length;

  @override
  int get index => max(0, _items.indexWhere((o) => _keyOf(o) == _currentKey));

  @override
  void select(int i) => setState(() => _keep(_keyOf(_items[i])));

  /// Shows card [key] and remembers it (D75; not ADD EXERCISE).
  void _keep(String key) {
    _currentKey = key;
    if (key == _emptyKey) return;
    _store.setPickedCard(key);
    _seenPick = key;
  }

  TodayEntry? get _current {
    if (_items.isEmpty) return null;
    final o = _items[index];
    return o is TodayEntry ? o : null;
  }

  void _hit() {
    final e = _current;
    if (e == null) return;
    widget.onAdd(e.id); // the first set adds this variation (D79, D82)
    _tell(e, BuddyEvent.done);
    final sets = _store.setsToday(e.id);
    final area = areaById(_store.openSession?.areaId ?? _store.profile?.areaId);
    final rw = _store.lastSetReward(e.id);
    final muted = rw.moveSet > xpSetsPerExercise;
    final String text;
    if (muted) {
      text = "${t('workout.plusOne')}\n${t('workout.noXp')}";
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
    setState(() {
      _keep(e.id);
      _burst = text;
      _burstMuted = muted;
      _burstColor = color;
      _hitRun++;
    });
  }

  /// Takes back the last set of the exercise on the card (UNDO in the
  /// dialogue bar, D230).
  void _undo() {
    final e = _current;
    if (e != null) _takeBack(e);
  }

  /// A hold on done row [at] of card [e] (D278): asks, then that set goes.
  Future<void> _askRemove(TodayEntry e, int at) async {
    final ok = await confirmRemove(
      context,
      title: t('set.removeTitle', {'n': at + 1}),
      detail: t('set.removeDetail'),
      yes: t('today.removeYes'),
      yesIcon: 'trash',
      keep: t('today.removeKeep'),
      keyPrefix: 'set-remove',
    );
    if (ok && mounted) _takeBack(e, at);
  }

  /// Set [at] of card [e] goes (null: the newest), with its XP.
  void _takeBack(TodayEntry e, [int? at]) {
    final sets = _store.setsToday(e.id);
    if (sets == 0 || (at != null && at >= sets)) return; // nothing to take back
    HapticFeedback.lightImpact(); // a set is medium or heavy: undo feels different
    Sfx.play('set_back');
    widget.onRemove(e.id, at);
    _edit = null;
    _tell(e, BuddyEvent.undo, undone: at == null ? null : at + 1);
    setState(() {
      _burst = null; // undo has no burst, only the −1 SET sign
      _undoRun++;
    });
  }

  /// The set the weight strip edits, picked on the card's rows (D235):
  /// for exercise [id] at [sets] sets. A new set or an UNDO drops it.
  ({String id, int sets, int at})? _edit;

  /// The done set picked for [id] at [sets] sets; null: the coming set (D236).
  int? _editingOf(String id, int sets) {
    final e = _edit;
    return e != null && e.id == id && e.sets == sets && e.at < sets ? e.at : null;
  }

  /// A tap on ghost row [k] of [id] (D278): the dials and the slider take its
  /// values and nothing is logged. A done row left open closes.
  void _copyRow(String id, int k) {
    setState(() => _edit = null);
    // The coming set's own row has the values already.
    if (k <= _store.setsToday(id)) return;
    final l = _store.plannedSetLog(id, k);
    _store.setNextSetLog(id, kg: l.kg, reps: l.reps);
  }

  /// ONE MORE SET (D230): one more planned row on the card. No set, no XP.
  void _oneMore(TodayEntry e) {
    _store.addPlannedSet(e.id); // the row has its own haptic
    setState(() => _tell(e, BuddyEvent.more));
  }

  /// A tap on the Buddy (D279): in a workout the next TIP cue of the card's
  /// pattern (D234), and a lift that plays ends at once (D232); on HOME the
  /// next fact about the open day. It never logs a set (D229).
  void _tapBuddy() {
    if (!_store.started) {
      if (_choosing || widget.resultId != null) return;
      HapticFeedback.selectionClick();
      setState(() {
        _factStep = _saysHistory ? 0 : _factStep + 1;
        _saysHistory = false;
      });
      return;
    }
    final e = _current;
    if (e == null) return;
    HapticFeedback.selectionClick();
    LifterFx.rest.value++;
    setState(() => _tell(e, BuddyEvent.tip));
  }

  /// NEXT MOVE (D230): the next card, and the buddy names its move.
  void _next() {
    jump(index + 1);
    _tell(_current, BuddyEvent.next);
  }

  /// A chip changes the variation of this card (D82): [id] takes its place.
  void _pick(TodayEntry e, String id) {
    HapticFeedback.selectionClick();
    _store.changeVariant(e.id, id);
    setState(() => _keep(id));
  }

  /// REMOVE in the EDIT sheet (D165, the only way): exercise [e] leaves
  /// Today. A dialog asks first; with sets today, it says their sets and XP
  /// go too.
  Future<void> _remove(TodayEntry e) async {
    if (!await _confirmRemove(context, _store.setsToday(e.id))) return;
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    setState(() => _burst = null);
    _store.removeFromToday(e.id);
  }

  /// Opens CHALK. A swap that waits (SWAP EXERCISE) ends when CHALK closes
  /// with no pick: the "+" clears it by using it.
  Future<void> _openChalk(BuildContext context) async {
    await showChalkSheet(context, _store);
    _store.clearSwap();
    // CHALK picked a card (or BACK TO TODAY): show it, even when it is the
    // card picked before, so the store sees no change.
    final pick = _store.pickedCard;
    if (!mounted) return;
    // From HOME (D152): the moves are picked, no workout starts; the open
    // day stays NO PLAN, which now lists them.
    if (!_store.started) return;
    if (_currentKey == _emptyKey && pick != null && _items.any((o) => _keyOf(o) == pick)) {
      setState(() => _currentKey = pick);
    }
  }

  /// The EXIT sign, CANCEL (D151, D163): the shared confirm dialog first. Yes: the session goes
  /// with its sets and their XP, and HOME opens on today (D272).
  Future<void> _cancel() async {
    final open = _store.openSession;
    if (open == null) return;
    final ok = await confirmRemove(
      context,
      title: t('questDone.cancelTitle'),
      detail: open.totalSets > 0 ? tn('questDone.cancelSets', open.totalSets) : null,
      yes: t('questDone.cancelYes'),
      keep: t('today.removeKeep'),
      keyPrefix: 'cancel',
    );
    if (!ok || !mounted) return;
    HapticFeedback.mediumImpact();
    _store.cancelWorkout();
    setState(() {
      _burst = null;
      _seenPick = null;
      _currentKey = null;
    });
  }

  /// The EDIT pencil next to the name (D191): the sheet with the variations, the order and SWAP.
  Future<void> _editCard(TodayEntry e) async {
    HapticFeedback.selectionClick();
    final act = await showExerciseEdit(context, _store, e, onPick: (id) => _pick(e, id));
    if (!mounted || act == null) return;
    switch (act) {
      case ExerciseEditAct.earlier || ExerciseEditAct.later:
        break; // done in the sheet
      case ExerciseEditAct.remove:
        await _remove(e);
      case ExerciseEditAct.swap:
        final sets = _store.setsToday(e.id);
        if (sets > 0 && !await _confirmRemove(context, sets)) return;
        if (!mounted) return;
        _store.startSwap(e.id);
        await _openChalk(context);
    }
  }

  /// The slide key of carousel item [i]: the move's key, and its number when
  /// the move has an earlier card too. It stays when a chip changes the
  /// variation, so the card does not slide (D79).
  String _slideId(int i) {
    final e = _items[i] as TodayEntry;
    final n = _items.take(i).where((o) => o is TodayEntry && o.card.key == e.card.key).length;
    return n == 0 ? 'exercise-${e.card.key}' : 'exercise-${e.card.key}#${n + 1}';
  }

  /// START WORKOUT (D150): a new session opens with the card's moves and
  /// no sets, a burst in the world, and the carousel goes to the first card
  /// (the store picks it).
  void _accept(String key) {
    final store = _store;
    if (key == _lastKey) {
      store.startLast();
    } else if (key == _freeKey) {
      store.startPicked();
    } else {
      store.acceptQuest(key);
    }
    if (!store.started) return;
    HapticFeedback.mediumImpact();
    final ids = store.todayIds;
    setState(() {
      if (ids.isNotEmpty) _keep(ids.first);
      _burst = t('today.quest.accepted');
      _burstMuted = false;
      _burstColor = Pal.of(context).lime;
      _hitRun++;
    });
  }

  /// The bubble's line on HOME (D271): the question of NEW WORKOUT, the open
  /// day's history, or a fact about it.
  BuddyLine _hubLine() {
    if (_choosing) return (key: 'buddy.hub.newWorkout', args: const {});
    final store = _store;
    final key = _openKey;
    final d = store.plan?.dayById(key);
    final last = key == _lastKey ? store.lastDayQuest : null;
    // LAST TIME goes by its workout's name in the facts, by its row's name
    // in the "instead" line.
    final row = last == null ? null : t('today.quest.last').toUpperCase();
    final name = (d != null ? planDayLabel(d, store.plan) : last?.label ?? t('today.quest.noPlanTitle')).toUpperCase();
    // The finished workouts of the open day; the free card counts them all.
    final history = store.history;
    final done = d == null ? history : [for (final s in history) if (s.from?.planDayId == key) s];
    final newest = key == _lastKey ? history.where((s) => s.id == last?.id).firstOrNull : done.firstOrNull;
    if (_saysHistory) {
      return hubHistory(
        day: d == null ? null : name,
        count: done.length,
        date: done.isEmpty ? '' : shortDate(parseDateKey(done.first.date)),
        sets: done.isEmpty ? 0 : done.first.totalSets,
      );
    }
    final moves = d != null
        ? store.questTemplate(d)
        : last != null
            ? [for (final m in last.moves) m.id]
            : store.pickedMoves;
    final next = store.nextPlanDay;
    final free = key == _freeKey;
    final day = switch (next) {
      null when last != null => HubDay.last,
      null when moves.isEmpty => HubDay.noPlan,
      null => HubDay.picked,
      _ when key == next.id => HubDay.today,
      _ when free => HubDay.oneOff,
      _ => HubDay.other,
    };
    // The free card has no last time of its own.
    final past = d == null && last == null ? null : newest;
    final facts = hubFacts(
      day,
      name: name,
      row: row,
      today: next == null ? '' : planDayLabel(next, store.plan).toUpperCase(),
      moves: moves.length,
      daysAgo: past == null ? null : _daysSince(past.date),
      lastSets: past?.totalSets ?? 0,
      tops: [
        for (final id in moves)
          if (exerciseCatalog.byId[id] case final m?)
            if (topSet(store.lastDaySets(id)?.log ?? const []) case final set?) (name: displayName(m), set: set),
      ],
    );
    return facts[_factStep % facts.length];
  }

  /// Whole days from the date [key] to today (no daylight-saving hour).
  int _daysSince(String key) {
    DateTime utc(String k) {
      final d = parseDateKey(k);
      return DateTime.utc(d.year, d.month, d.day);
    }

    return utc(_store.today).difference(utc(key)).inDays;
  }

  /// NEW WORKOUT, then JUST TODAY (D273): CHALK picks the moves of a one-off
  /// workout; with picks, their card opens.
  Future<void> _justToday() async {
    setState(_resetHub);
    await _openChalk(context);
    if (!mounted || _store.started) return;
    if (_store.pickedMoves.isNotEmpty) _openRow(_freeKey);
  }

  /// HOME's bar (D273): the hub set, or NEW WORKOUT's question.
  BarSet _homeBar() {
    if (_choosing) {
      return BarSet.newWorkout(
        onPlanDay: widget.onNewPlanDay == null
            ? null
            : () {
                setState(_resetHub);
                widget.onNewPlanDay!();
              },
        onJustToday: _justToday,
        onBack: () => setState(_resetHub),
      );
    }
    final key = _openKey;
    final edit = widget.onEditPlan;
    return BarSet.home(
      onStart: key == _freeKey && _store.pickedMoves.isEmpty ? null : () => _accept(key),
      onNew: () => setState(() => _choosing = true),
      onEdit: edit == null ? null : () => edit(_store.plan?.dayById(key)?.id),
      onHistory: () => setState(() => _saysHistory = true),
    );
  }

  /// The moves of catalog ids [ids], unknown ones dropped.
  static List<CatalogExercise> _movesOf(List<String> ids) => [
        for (final id in ids)
          if (exerciseCatalog.byId[id] case final m?) m,
      ];

  static String _date(String key) => shortDate(parseDateKey(key)).toUpperCase();

  /// "5 MOVES · LAST MON 9 NOV" on the open card; [date] null: never done.
  String _cardMeta(int moves, String? date) =>
      [tn('buddy.hub.moves', moves), if (date != null) t('buddy.hub.last', {'date': _date(date)})].join(' · ');

  /// Day [key] of the ladder, for its thin row.
  DayRow _dayRow(String key) {
    final store = _store;
    if (key == _lastKey) {
      final q = store.lastDayQuest!;
      final meta = [q.label.toUpperCase(), tn('buddy.hub.moves', q.moves.length), _date(q.date)].join(' · ');
      return (id: key, name: t('today.quest.last'), meta: meta, today: false);
    }
    if (key == _freeKey) {
      final n = store.pickedMoves.length;
      return (id: key, name: t('today.quest.noPlanTitle'), meta: n == 0 ? null : tn('buddy.hub.moves', n), today: false);
    }
    final d = store.plan!.dayById(key)!;
    final date = store.lastDateOfDay(key);
    return (
      id: key,
      name: planDayLabel(d, store.plan),
      meta: [tn('buddy.hub.moves', store.questTemplate(d).length), if (date != null) _date(date)].join(' · '),
      today: key == store.nextPlanDay?.id,
    );
  }

  /// The full quest card of day [key].
  Widget _questCard(String key) {
    final store = _store;
    // With no plan, the card offers MAKE A PLAN: a lifter who set up before
    // plans existed never sees the setup question (D123).
    final edit = widget.onEditPlan == null ? null : () => widget.onEditPlan!(null);
    // NO PLAN (D142, D274): no moves; MAKE A PLAN and JUST TODAY (CHALK).
    if (key == _freeKey && store.pickedMoves.isEmpty) {
      final makePlan = store.plan == null && edit != null;
      return _QuestCard(
        kicker: t('today.quest.noPlan'),
        title: t('today.quest.noPlanTitle'),
        note: t('today.quest.noPlanNote'),
        moves: const [],
        acceptLabel: t(makePlan ? 'today.quest.makePlan' : 'buddy.hub.justToday'),
        acceptKey: makePlan ? 'quest-make-plan' : 'today-open-chalk',
        onAccept: makePlan ? edit : () => _openChalk(context),
        secondaryLabel: makePlan ? t('buddy.hub.justToday') : null,
        secondaryKey: 'today-open-chalk',
        onSecondary: () => _openChalk(context),
      );
    }
    // The picked moves (D152): the bar's START WORKOUT starts them; more are
    // added in CHALK (NEW WORKOUT, JUST TODAY).
    if (key == _freeKey) {
      final moves = _movesOf(store.pickedMoves);
      return _QuestCard(
        kicker: t('today.quest.noPlan'),
        title: t('today.quest.noPlanTitle'),
        meta: tn('buddy.hub.moves', moves.length),
        moves: moves,
      );
    }
    if (key == _lastKey) {
      final q = store.lastDayQuest!;
      return _QuestCard(
        kicker: t('today.quest.last'),
        title: t('today.quest.again', {'label': q.label}),
        meta: _cardMeta(q.moves.length, q.date),
        moves: q.moves,
      );
    }
    final d = store.plan!.dayById(key)!;
    final moves = _movesOf(store.questTemplate(d));
    final today = key == store.nextPlanDay?.id;
    return _QuestCard(
      kicker: today ? t('buddy.hub.today') : null,
      today: today,
      title: planDayLabel(d, store.plan),
      meta: _cardMeta(moves.length, store.lastDateOfDay(key)),
      moves: moves,
    );
  }

  /// [bubble], scaled down to fit [room] when it is taller (null: as it is).
  static Widget _fitResult(Size? room, Widget bubble) => room == null
      ? bubble
      : ConstrainedBox(
          constraints: BoxConstraints(maxWidth: room.width, maxHeight: max(0, room.height)),
          child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.topLeft, child: bubble),
        );

  /// The results state's card (D281): the day, the sets, the moves, the XP.
  Widget _resultCard(Session s) => _QuestCard(
        title: resultDayLabel(_store, s),
        meta: [
          tn('sets', s.totalSets),
          tn('buddy.hub.moves', s.exercises.length),
          t('buddy.result.meta', {'xp': sessionXp(_store, s)}),
        ].join(' · '),
        moves: _movesOf([for (final e in s.exercises) e.exerciseId]),
      );

  @override
  void dispose() {
    // After the frame: the sprite may still be mounted while the tree is torn down.
    if (!widget.mini && LifterFx.move.value != null) WidgetsBinding.instance.addPostFrameCallback((_) => LifterFx.move.value = null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = _store;
    final pick = store.pickedCard;
    // The index of the card shown before the store picked another (D194).
    final from = pick != _seenPick ? index : null;
    if (pick != _seenPick) {
      _seenPick = pick;
      _currentKey = pick;
    }
    final todayIds = store.todayIds;
    final cards = store.carousel;
    // NOT STARTED (D150): HOME, the day ladder (D272). With a plan: today
    // (the plan pointer) first, the other days, LAST TIME, then NO PLAN or
    // the picked moves (D152). No plan: NO PLAN is open, LAST TIME under it.
    // STARTED: one card per move, then ADD EXERCISE.
    final empty = !store.started;
    // After FINISH (D281): the results of the workout just saved, before
    // HOME. The world stays lit.
    final resultId = widget.resultId;
    final result = empty && !widget.mini && resultId != null ? store.sessionById(resultId) : null;
    final lit = !empty || result != null;
    if (!empty || widget.mini) {
      _openDay = null;
      _resetHub();
    }
    if (_wasEmpty == true && !empty) _flashRun++;
    _wasEmpty = empty;
    final still = MediaQuery.of(context).disableAnimations;
    final days = empty ? [for (final d in store.questOptions) d.id] : const <String>[];
    final last = empty && store.lastDayQuest != null ? _lastKey : null;
    _lead = !empty
        ? const []
        : days.isEmpty
            ? [_freeKey, ?last]
            // With a plan NEW WORKOUT is the way to a one-off workout: its
            // card shows only with picked moves (D273).
            : [...days, ?last, if (store.pickedMoves.isNotEmpty) _freeKey];
    _items = empty ? const [] : [...cards, _emptyKey];
    _todayCount = todayIds.length;
    // A card the store picked (CHALK "+", COPY, FORGE IT, a delete) slides in
    // from the side it lies on, like a dot tap (D194): it passes no step() or
    // jump(), so the direction is set here.
    if (from != null && index != from) dir = index > from ? 1 : -1;
    final e = _current;
    // The lifter does the move of the card in front (D225), not in the minimised tile.
    if (!widget.mini) {
      final move = e == null ? null : lifterMoveOf(e.exercise);
      if (move != LifterFx.move.value) WidgetsBinding.instance.addPostFrameCallback((_) => LifterFx.move.value = move);
    }
    // The CHALK preview (not in Today, D82) gets a thin line on top.
    final preview = e != null && !todayIds.contains(e.id);
    final area = areaById(store.openSession?.areaId ?? store.profile?.areaId);
    final art = areaArt[area.id]!;
    // The sets of this exercise (variation) today (D82).
    final sets = e == null ? 0 : store.setsToday(e.id);
    // Old-app days have no class; days frozen by D54 keep theirs and count.
    final firstTime = store.history.where((s) => !s.legacy || s.classId.isNotEmpty).isEmpty;
    // The first-workout tip (app-flow §4.2), until the first set.
    final tip = firstTime && sets == 0;
    // The coach bubble (D231): a card with a move says its set plan (kept up
    // to date) until DONE, UNDO, NEXT MOVE or ONE MORE SET says another line.
    if (e != null && !widget.mini && (e.id != _lineFor || _lineEvent == BuddyEvent.show)) _tell(e, BuddyEvent.show, firstWorkout: tip);
    // On HOME the bubble says the hub's line, kept up to date (D271).
    if (empty && !widget.mini) {
      final text = result == null ? coachText(_hubLine()) : resultLinesFor(store, result, from: widget.resultFrom).map(coachText).join('\n');
      if (text != _line) _lineRun++;
      _line = text;
      _lineFor = null; // the first card of a workout says its own line
    }
    // EXIT and FINISH: at all times in a started workout, also at 0 sets
    // and on the ADD EXERCISE card (D151, D163). Not in the minimised tile.
    final signs = !widget.mini && widget.onCompleteQuest != null && store.started;
    return LayoutBuilder(builder: (context, box) {
      final inset = MediaQuery.paddingOf(context).bottom;
      // The bar's buttons for this state (D273, D276); its height goes into
      // the layout.
      final bar = result != null
          ? BarSet.results(
              onHome: widget.onBackHome,
              onSee: widget.onSeeSession == null ? null : () => widget.onSeeSession!(result.id),
            )
          : empty ? _homeBar() : BarSet.workout(
        onDone: e == null ? null : _hit,
        onNext: !empty && index < count - 1 ? _next : null,
      );
      final frame = workoutFrame(box.biggest, inset, bar.height);
      final (scene, scale, strip) = (frame.scene, frame.scale, frame.strip);
      final world = workoutWorld(box.biggest, inset, bar.height);
      // The coach bubble (D231) hangs under the sign strip, next to the
      // buddy's head (off his body), its tail at him. Not in the minimised tile.
      final line = widget.mini || (e == null && !empty) ? null : _line;
      // More than one new best: the results' lines take the world's width.
      final wide = result != null && line != null && '\n'.allMatches(line).length > 2;
      final bubble = coachBubbleRect(world: world, top: strip.bottom + 6, lifter: widget.stage, wide: wide);
      return Stack(
        children: [
          _WorldBackdrop(area: area, scene: scene, scale: scale, floorTop: scene.top + art.floorPos.dy * scale, lit: lit, still: still),
          // The stage front (D164) with the dialogue bar on it (D229, D230), at
          // the bottom of the view (D238): DONE in the thumb zone, over the
          // bottom inset. The bar is always there, so nothing moves; with no
          // exercise card its buttons are off.
          _StageFront(
            rect: Rect.fromLTRB(frame.front.left, frame.front.top, frame.front.right, frame.front.bottom + inset),
            inset: inset,
            floor: Color(area.floor),
            lit: lit,
            still: still,
            child: widget.mini ? null : DialogueBar(set: bar),
          ),
          // The card between the world and the bar (D238).
          _ExercisePanel(
            maxHeight: max(0.0, frame.front.top - scene.bottom),
            bottom: box.maxHeight - frame.front.top,
            child: result != null
                ? Padding(
                    padding: const EdgeInsets.all(8),
                    child: Align(alignment: Alignment.topCenter, child: _resultCard(result)),
                  )
                : empty
                ? DayLadder(
                    rows: [for (final k in _lead) _dayRow(k)],
                    open: _openKey,
                    card: _questCard(_openKey),
                    onOpen: _openRow,
                  )
                : swipe(
                    key: const ValueKey('exercise-card'),
                    label: t('a11y.exerciseCarousel'),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      // Bounded, so a tall card is cut off, not overflowing.
                      child: LayoutBuilder(builder: (_, box) => _CardRoom(box.maxHeight, _card(context, e, preview: preview))),
                    ),
                  ),
          ),
          // The scene. The object takes no tap: DONE logs a set (D229).
          Positioned.fromRect(
            rect: scene,
            child: _Lights(
              key: const ValueKey('scene-lights'),
              lit: lit,
              still: still,
              child: AreaScene(
                art: art,
                scale: scale,
                count: sets,
                hitRun: _hitRun,
                undoRun: _undoRun,
                undoText: t('workout.minusOne'),
                burstText: _burst,
                burstMuted: _burstMuted,
                burstColor: _burstColor,
                live: e != null,
                ink: inkColors[store.profile?.ink],
              ),
            ),
          ),
          // UNDO (D280): one plate at the scene's lower right, on the floor,
          // off the lifter (he stands at the left); off at 0 sets. Not on HOME or in the minimised tile.
          if (e != null && !widget.mini)
            Positioned(
              right: 8,
              bottom: box.maxHeight - scene.bottom + 2,
              child: _Plate(
                key: const ValueKey('undo-plate'),
                icon: 'undo',
                text: t('nav.undo'),
                label: t('nav.undo'),
                haptic: false, // _undo has its own
                onTap: sets > 0 ? _undo : null,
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
              button: e != null || (empty && result == null),
              label: e != null ? t('dialogue.tip') : (empty && result == null ? t('a11y.nextFact') : null),
              child: GestureDetector(
                key: const ValueKey('workout-character'),
                behavior: HitTestBehavior.opaque,
                onTap: _tapBuddy,
              ),
            ),
          ),
          // The sign strip (D163). Not in the minimised tile: the square
          // crop cuts it (D100). The bubble and the title let taps through.
          if (line != null)
            Positioned(
              left: bubble.left,
              top: bubble.top,
              child: IgnorePointer(
                child: _fitResult(
                  // The results may have many lines (one per new best): they
                  // shrink to stay over the card.
                  result == null ? null : Size(bubble.width, scene.bottom - bubble.top),
                  CoachBubble(text: line, width: bubble.width, tail: coachTail(bubble, widget.stage), run: _lineRun, maxLines: result != null ? 60 : (empty ? 4 : 3)),
                ),
              ),
            ),
          // PICKING: WHAT'S TODAY? in the strip, over the dim world.
          if (!widget.mini && empty)
            result == null
                ? _PickTitle(strip: strip, text: t('today.pick.title'), textKey: const ValueKey('today-pick-title'))
                : _PickTitle(strip: strip, text: t('questDone.title'), textKey: const ValueKey('result-title')),
          if (signs) ...[
            Positioned(
              left: 8,
              top: strip.top + 2,
              child: ExitSign(key: const ValueKey('cancel-workout'), areaId: area.id, onTap: _cancel),
            ),
            Positioned(
              right: 8,
              top: strip.top + 2,
              child: FinishSign(
                key: const ValueKey('complete-quest'),
                areaId: area.id,
                day: _dayLine(store),
                loud: store.allTodayCardsHaveSets,
                onTap: widget.onCompleteQuest!,
              ),
            ),
          ],
          // The short white flash when a workout starts (none with reduced motion).
          if (!still && _flashRun > 0)
            Positioned.fill(
              child: IgnorePointer(
                child: TweenAnimationBuilder<double>(
                  key: ValueKey('flash-$_flashRun'),
                  tween: Tween(begin: 0.55, end: 0),
                  duration: const Duration(milliseconds: 120),
                  builder: (_, v, _) => v <= 0 ? const SizedBox.shrink() : ColoredBox(color: Colors.white.withValues(alpha: v)),
                ),
              ),
            ),
        ],
      );
    });
  }

  /// The card the carousel shows: ADD EXERCISE or exercise [e].
  Widget _card(BuildContext context, TodayEntry? e, {required bool preview}) {
    final store = _store;
    if (e == null) return slide('open-chalk', _OpenChalk(onOpen: () => _openChalk(context)));
    final sets = store.setsToday(e.id);
    final today = index;
    return slide(
      _slideId(index),
      _TopLine(
        on: preview,
        child: _ExerciseText(
          v: e.exercise,
          ladder: _ladder(e, sets, preview: preview),
          counter: preview || today < 0 || today >= _todayCount ? null : '${today + 1} / $_todayCount',
          onEdit: preview ? null : () => _editCard(e),
        ),
      ),
    );
  }

  /// The set ladder of card [e] with [sets] sets today (D277). Its open row
  /// is the coming set, or a done row picked (a second tap lets go, D236).
  Widget _ladder(TodayEntry e, int sets, {required bool preview}) {
    final store = _store;
    final logs = store.isWeighted(e.id);
    final editing = logs ? LogStrip.editedSet(sets, _editingOf(e.id, sets)) : null;
    final line = HistoryLine(
      text: historyText(store, e.id, editing ?? sets),
      onTap: () => setState(() => _tell(e, BuddyEvent.history)), // D239
    );
    return SetLadder(
      key: const ValueKey('mod-area'),
      rows: setRowsOf(store, e.id),
      open: editing ?? sets,
      weighted: hasWeight(store, e.id),
      controls: !logs ? null : (number) => LogStrip(key: ValueKey('log-${e.id}'), store: store, id: e.id, editing: editing, leading: number, footer: line),
      history: line,
      onMore: () => _oneMore(e),
      onTapDone: !logs || preview ? null : (i) => setState(() => _edit = _editingOf(e.id, sets) == i ? null : (id: e.id, sets: sets, at: i)),
      onTapGhost: !logs || preview ? null : (i) => _copyRow(e.id, i),
      onHoldDone: preview ? null : (i) => _askRemove(e, i),
    );
  }

  /// The day line of the FINISH sign: the day name and the Today cards with
  /// a set ("PUSH DAY  2/5"), with a check mark when all have one.
  String _dayLine(LogStore store) {
    final ids = store.todayIds;
    final done = ids.where((id) => store.setsToday(id) > 0).length;
    final all = done == ids.length;
    final label = switch (store.questToday) {
      final d? => planDayLabel(d, store.plan),
      null => planKindLabel(dayKindOf([
          for (final id in ids)
            if (exerciseCatalog.byId[id] case final m?) m,
        ])),
    };
    return '${label.toUpperCase()}  $done/${ids.length}${all ? ' ✓' : ''}';
  }

}

/// The UNDO plate under the scene (D164, D280): night fill, a 2 dp chalk border, a
/// hard 2 dp shadow, the [icon] and an optional [text] in Anton 13. The
/// plate is 32 dp high in a 44 dp high tap area, at least 44 dp wide. With
/// no [onTap] it is off: 35 % opacity and no tap. [label] is for screen
/// readers.
class _Plate extends StatelessWidget {
  const _Plate({
    super.key,
    required this.icon,
    this.text,
    required this.label,
    this.onTap,
    this.haptic = true,
  });

  final String icon, label;
  final String? text;
  final VoidCallback? onTap;
  final bool haptic;

  @override
  Widget build(BuildContext context) {
    final on = onTap != null;
    final face = Container(
      height: 32,
      constraints: const BoxConstraints(minWidth: 44),
      padding: const EdgeInsets.symmetric(horizontal: 9),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: kNight,
        border: Border.all(color: kChalk, width: 2),
        boxShadow: const [BoxShadow(color: Color(0x8C000000), offset: Offset(2, 2))],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PxIcon(icon, size: 18, color: kChalk),
            if (text != null) ...[
              const SizedBox(width: 6),
              Text(text!, maxLines: 1, style: display(13, kChalk).copyWith(letterSpacing: 1)),
            ],
          ],
        ),
      ),
    );
    return Semantics(
      button: true,
      enabled: on,
      label: label,
      excludeSemantics: true,
      child: Opacity(
        opacity: on ? 1 : 0.35,
        child: Pressable(
          shift: 2,
          haptic: haptic,
          onTap: onTap,
          child: SizedBox(height: 44, child: Center(widthFactor: 1, child: face)),
        ),
      ),
    );
  }
}

/// The stage front (D164): the face the dialogue bar sits on, at the
/// bottom of the view (D238), full width. The area's [floor] colour at about half its lightness, a
/// 3 dp lighter top edge and faint vertical seams. It dims with the world's
/// lights while picking; the plates ([child]) on it do not: HOME's bar is
/// live (D273). Null: an empty band.
class _StageFront extends StatelessWidget {
  const _StageFront({required this.rect, this.inset = 0, required this.floor, required this.lit, required this.still, this.child});

  /// The face, over the bottom [inset] too (the gesture bar): the bar stays above it.
  final Rect rect;
  final double inset;
  final Color floor;
  final bool lit, still;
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
            _Lights(lit: lit, still: still, child: CustomPaint(painter: _StageFrontPainter(face(floor), edge(floor)))),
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
  const _WorldBackdrop({required this.area, required this.scene, required this.scale, required this.floorTop, required this.lit, required this.still});

  final Area area;
  final Rect scene;
  final int scale;
  final double floorTop;
  final bool lit, still;

  @override
  Widget build(BuildContext context) => Positioned.fill(
        child: _Lights(
          lit: lit,
          still: still,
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
        ),
      );
}

/// The world's lights: grey and about 35 % darker while picking ([lit]
/// false), full colour when a workout is on. The change takes 400 ms
/// (none with reduced motion, [still]).
class _Lights extends StatelessWidget {
  const _Lights({super.key, required this.lit, required this.still, required this.child});

  final bool lit, still;
  final Widget child;

  /// The colour matrix for [v] (0 = grey and dark, 1 = full colour).
  static List<double> matrix(double v) {
    const k = 0.65; // the brightness while picking
    const r = 0.2126, g = 0.7152, b = 0.0722;
    final d = 1 - v;
    double m(double id, double grey) => v * id + d * grey * k;
    return [
      m(1, r), m(0, g), m(0, b), 0, 0,
      m(0, r), m(1, g), m(0, b), 0, 0,
      m(0, r), m(0, g), m(1, b), 0, 0,
      0, 0, 0, 1, 0,
    ];
  }

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(end: lit ? 1 : 0),
        duration: still ? Duration.zero : const Duration(milliseconds: 400),
        child: child,
        builder: (_, v, child) => v >= 1
            ? child!
            : ColorFiltered(key: const ValueKey('scene-dim'), colorFilter: ColorFilter.matrix(matrix(v)), child: child),
      );
}

/// PICKING: WHAT'S TODAY? in the sign strip, over the dim world.
class _PickTitle extends StatelessWidget {
  const _PickTitle({required this.strip, required this.text, required this.textKey});

  final Rect strip;
  final String text;
  final Key textKey;

  @override
  Widget build(BuildContext context) => Positioned(
        left: strip.left + 16,
        right: 16,
        top: strip.top,
        height: strip.height,
        child: IgnorePointer(
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                text,
                key: textKey,
                style: display(26, Colors.white).copyWith(shadows: const [Shadow(color: kNight, offset: Offset(2, 2))]),
              ),
            ),
          ),
        ),
      );
}

/// The exercise part: between the scene and the stage front at the bottom
/// (D238), [maxHeight] tall, [bottom] over the view's bottom (a taller
/// card is cut off), so an empty Today has no floor band above it.
/// No tag row (D82): the class shows in the outfit and the lifter profile.
/// [child]: HOME's day ladder, or the workout's card carousel.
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

/// The ADD EXERCISE card: last in the carousel (the only one on an empty Today).
/// One button that opens CHALK, the way to the catalog.
class _OpenChalk extends StatelessWidget {
  const _OpenChalk({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Padding(
      key: const ValueKey('today-empty-card'),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BrutalButton(
            key: const ValueKey('today-open-chalk'),
            small: true,
            color: p.lime,
            onTap: () {
              HapticFeedback.selectionClick();
              onOpen();
            },
            child: FittedBox(fit: BoxFit.scaleDown, child: Text(t('today.openChalk'))),
          ),
        ],
      ),
    );
  }
}

/// Asks before a Today card with [sets] sets today goes (D82). True: remove.
Future<bool> _confirmRemove(BuildContext context, int sets) => confirmRemove(
      context,
      title: t(sets > 0 ? 'today.removeTitle' : 'today.removeEmpty'),
      detail: sets > 0 ? tn('today.removeSets', sets) : null,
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

/// The open day of HOME's ladder: kicker, title, the move count and last
/// date, all the moves and START WORKOUT (and EDIT PLAN). Today's has a pink
/// TODAY kicker and a lime frame (D272). All cards have the same text sizes.
class _QuestCard extends StatelessWidget {
  const _QuestCard({
    this.kicker,
    this.today = false,
    this.meta,
    required this.title,
    required this.moves,
    this.onAccept,
    this.acceptLabel,
    this.acceptKey,
    this.note,
    this.secondaryLabel,
    this.secondaryKey = 'quest-secondary',
    this.onSecondary,
  });

  /// A second button under the main one (MAKE A PLAN, D174).
  final String? secondaryLabel;
  final String secondaryKey;
  final VoidCallback? onSecondary;

  /// The button's key (NO PLAN keeps the ADD EXERCISE button's key).
  final String? acceptKey;

  final String? kicker;
  final String title;

  /// The plan pointer's day: a pink kicker and a lime frame.
  final bool today;

  /// The move count and the last date, under the title.
  final String? meta;

  /// The button text. Null, with [onAccept]: no button, the bar's START
  /// WORKOUT starts the day (D273). Only NO PLAN has buttons.
  final String? acceptLabel;

  /// A line under the title, for a card with no moves.
  final String? note;
  final List<CatalogExercise> moves;
  final VoidCallback? onAccept;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final kicker = this.kicker;
    Widget button(String key, String label, Color color, VoidCallback onTap) => ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: BrutalButton(
            key: ValueKey(key),
            color: color,
            onTap: onTap,
            child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
          ),
        );
    final main = onAccept == null ? null : button(acceptKey!, acceptLabel!, p.lime, onAccept!);
    // Side by side (MAKE A PLAN and JUST TODAY), so the card stays low.
    final buttons = main == null || secondaryLabel == null
        ? main
        : Row(children: [
            Expanded(child: main),
            const SizedBox(width: 10),
            Expanded(child: button(secondaryKey, secondaryLabel!, p.sky, onSecondary!)),
          ]);
    // On a short card or with large fonts the texts scroll or shrink to fit;
    // the buttons keep their 44 dp under them.
    Widget info() => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: ShadowTitle(title.toUpperCase(), textKey: const ValueKey('quest-title'), size: 28, shadowColor: p.orange, maxLines: 1),
            ),
            if (meta != null) Text(meta!, style: mono(11, p.inkSoft)),
            const SizedBox(height: 4),
            if (note != null) Text(note!, style: mono(11.5, p.ink)),
            // All the moves (D181), in lines.
            Wrap(
              spacing: 10,
              children: [
                for (final m in moves) Text('▪ ${displayName(m).toUpperCase()}', maxLines: 1, overflow: TextOverflow.ellipsis, style: mono(11.5, p.ink)),
              ],
            ),
          ],
        );
    final card = Container(
      key: const ValueKey('quest-card'),
      padding: EdgeInsets.fromLTRB(8, kicker == null ? 2 : 12, 8, 8),
      // The frame: lime on today's day.
      decoration: BoxDecoration(color: p.panel, border: Border.all(color: today ? p.lime : p.inkSoft, width: today ? 4 : 2)),
      child: LayoutBuilder(
        builder: (context, box) {
          // A long list scrolls inside the card; the buttons stay in view. On
          // a card too short for them and the title, the whole card scrolls.
          if (box.maxHeight < 44 + 8 + 36) {
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [info(), if (buttons != null) ...[const SizedBox(height: 8), buttons]],
              ),
            );
          }
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(child: SingleChildScrollView(child: info())),
              if (buttons != null) ...[const SizedBox(height: 8), buttons],
            ],
          );
        },
      ),
    );
    if (kicker == null) return card;
    // The tag sits on the frame's top edge.
    final tagged = Stack(
      children: [
        Padding(padding: const EdgeInsets.only(top: 10), child: card),
        Positioned(
          left: 10,
          top: 0,
          // A fixed size: a larger one would cover the title.
          child: MediaQuery.withNoTextScaling(
            child: Tag(kicker, key: const ValueKey('quest-kicker'), bg: today ? p.pink : p.orange, fg: p.on, size: today ? 13 : 11, angle: -2),
          ),
        ),
      ],
    );
    return today ? KeyedSubtree(key: const ValueKey('today-frame'), child: tagged) : tagged;
  }
}

/// The card shown under the world (lifting buddy ticket 04, D235): the
/// exercise picked as the title, the x / y counter and the EDIT pencil
/// (D191) on one line; then the set rows (done rows filled, planned rows
/// ghosts). LAST TIME and the best are in HISTORY (D239), not on the card.
/// Numbers only: no tags, no HARD badge (D189, D192).
class _ExerciseText extends StatelessWidget {
  const _ExerciseText({required this.v, required this.ladder, this.counter, this.onEdit});

  /// The exercise picked.
  final CatalogExercise v;

  /// The set ladder (D277).
  final Widget ladder;

  /// "2 / 5": the card's place among the Today cards; null on a preview.
  final String? counter;

  /// The EDIT pencil at the right end of the title row (D191); null on the
  /// CHALK preview (not in Today): no button, the same room.
  final VoidCallback? onEdit;

  /// The title row's height: [titleHeight] with room, down to
  /// [titleLeast] on a short card (large fonts), so the open row always
  /// shows.
  static const titleHeight = 41.0, titleLeast = 20.0;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final room = _CardRoom.of(context);
    final counter = this.counter;
    // The open row.
    const rowsLeast = openRowHeight;
    const pad = 0.0;
    var gap = 3.0;
    var title = room - pad - gap - rowsLeast;
    if (title < 24) {
      gap = 2;
      title = room - pad - gap - rowsLeast;
    }
    final titleH = title.clamp(titleLeast, titleHeight);
    // On less room still (a tiny screen) the card is cut off at the bottom.
    final least = max(room, pad + titleH + gap + rowsLeast);
    return SizedBox(
      height: room,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topCenter,
          minHeight: least,
          maxHeight: least,
          // The numbers keep their size up to 1.3x: the room is fixed.
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: Stack(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(12, pad, 9, 0),
                  child: Column(
                    mainAxisSize: MainAxisSize.max,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: titleH,
                        child: Row(
                          children: [
                            // The exercise picked is the title (D75).
                            Expanded(
                              child: GestureDetector(
                                key: const ValueKey('exercise-title-area'),
                                behavior: HitTestBehavior.opaque,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: ShadowTitle(displayName(v).toUpperCase(), textKey: const ValueKey('exercise-title'), size: 22, maxLines: 1, shadowColor: p.orange),
                                ),
                              ),
                            ),
                            if (counter != null)
                              Container(
                                key: const ValueKey('card-counter'),
                                margin: const EdgeInsets.only(left: 6),
                                padding: const EdgeInsets.fromLTRB(7, 4, 7, 3),
                                color: kNight,
                                child: Text(counter, style: display(12, p.chalk).copyWith(letterSpacing: 1.1)),
                              ),
                            // The pencil's room, the same with and without it: no jump (D191).
                            const SizedBox(width: 40),
                          ],
                        ),
                      ),
                      SizedBox(height: gap),
                      Expanded(child: ladder),
                    ],
                  ),
                ),
                // EDIT (D191): a 44 x 44 dp tap box at the right end of the title
                // row; the icon sits in the row's middle, the box reaches down
                // over the rows' right end.
                if (onEdit != null)
                  // With the whole title row it ends above the ladder, so it
                  // never takes a tap meant for the open row's controls.
                  Positioned(
                    top: pad,
                    right: 7,
                    width: 44,
                    height: 44,
                    child: Semantics(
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
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: Padding(
                            padding: EdgeInsets.only(top: max(0.0, (titleH - 20) / 2)),
                            child: PxIcon('edit', size: 20, color: p.ink),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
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

/// The height the card has in the panel (the room left under the scene).
class _CardRoom extends InheritedWidget {
  const _CardRoom(this.height, Widget child) : super(child: child);

  final double height;

  static double of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_CardRoom>()?.height ?? 400;

  @override
  bool updateShouldNotify(_CardRoom old) => height != old.height;
}
