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
import 'package:flutter/rendering.dart' show BoxHitTestResult, RenderProxyBox;
import 'package:flutter/services.dart';

import '../game/area_art.dart';
import '../game/buddy.dart';
import '../game/chalk.dart' show lifterMoveOf;
import '../game/content.dart';
import '../game/exercises.dart';
import '../game/model.dart' show SessionFrom;
import '../game/plan.dart' show dayKindOf;
import '../game/rules.dart' show xpSetsPerExercise;
import '../i18n.dart';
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
    this.mini = false,
    this.onCompleteQuest,
    this.onEditPlan,
  });

  /// The FINISH sign in the sign strip (D163; null: no EXIT and no FINISH).
  final VoidCallback? onCompleteQuest;

  /// EDIT PLAN on a plan quest card; gets the plan day of the card (D149) or
  /// null. Null: no button.
  final ValueChanged<String?>? onEditPlan;

  final Rect stage;
  final LogStore store;

  /// The workout is the minimised arena tile (D61): no signs and no hint.
  final bool mini;

  /// Exercise id -> one set more / one set less.
  final ValueChanged<String> onAdd, onRemove;

  @override
  State<WorkoutView> createState() => _WorkoutViewState();
}

class _WorkoutViewState extends State<WorkoutView> with SwipeCarousel<WorkoutView> {
  /// The key of the ADD EXERCISE card in the carousel (D82).
  static const _emptyKey = '__empty__';

  /// The cards of HOME (NOT STARTED, D150): a plan day ([_questPrefix] +
  /// its id), LAST TIME, NO PLAN, and the card with the picked moves that
  /// takes the place of NO PLAN (D152).
  static const _questPrefix = '__quest__:', _noPlanKey = '__noplan__', _lastKey = '__last__', _pickedKey = '__picked__';

  /// The cards of HOME.
  List<String> _lead = const [];

  /// The card shown (its exercise id, a HOME card key or [_emptyKey]). Null:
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
  void _tell(TodayEntry? e, BuddyEvent event, {bool firstWorkout = false}) {
    if (e == null) return;
    final step = event == BuddyEvent.tip ? (_tipStep[e.id] = (_tipStep[e.id] ?? -1) + 1) : 0;
    final hist = event == BuddyEvent.history ? (_historyStep[e.id] = (_historyStep[e.id] ?? -1) + 1) : 0;
    final line = coachLineFor(_store, e, event, firstWorkout: firstWorkout, tipStep: step, historyStep: hist);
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

  /// How many Today cards, and how many cards come before them.
  int _todayCount = 0, _todayStart = 0;

  LogStore get _store => widget.store;

  static String _keyOf(Object o) => o is TodayEntry ? o.id : o as String;

  @override
  int get count => _items.length;

  @override
  int get index => max(0, _items.indexWhere((o) => _keyOf(o) == _currentKey));

  @override
  void select(int i) => setState(() => _keep(_keyOf(_items[i])));

  /// Shows card [key] and remembers it (D75; not a HOME card or ADD EXERCISE).
  void _keep(String key) {
    _currentKey = key;
    if (key == _emptyKey || _lead.contains(key)) return;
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
    if (e == null) return;
    if (_store.setsToday(e.id) == 0) return; // nothing to take back
    HapticFeedback.lightImpact(); // a set is medium or heavy: undo feels different
    Sfx.play('set_back');
    widget.onRemove(e.id);
    _tell(e, BuddyEvent.undo);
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

  /// ONE MORE SET (D230): one more planned row on the card. No set, no XP.
  void _oneMore(TodayEntry e) {
    _store.addPlannedSet(e.id); // the row has its own haptic
    setState(() => _tell(e, BuddyEvent.more));
  }

  /// A tap on the Buddy (D279): the next TIP cue of the card's pattern
  /// (D234), and a lift that plays ends at once (D232). It never logs a set
  /// (D229). HOME has no move: its fact line goes before this (ticket 08).
  void _tapBuddy() {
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
    if (!_store.started) {
      // From HOME (D152): the moves are picked, no workout starts. The card
      // with the picked moves takes the place of NO PLAN.
      if (_store.pickedMoves.isNotEmpty && (_currentKey == _noPlanKey || _currentKey == _pickedKey || !_lead.contains(_currentKey))) {
        setState(() {
          _currentKey = _pickedKey;
          _seenPick = pick;
        });
      }
      return;
    }
    if ((_currentKey == _emptyKey || _currentKey == _noPlanKey) && pick != null && _items.any((o) => _keyOf(o) == pick)) {
      setState(() => _currentKey = pick);
    }
  }

  /// The EXIT sign, CANCEL (D151, D163): the shared confirm dialog first. Yes: the session goes
  /// with its sets and their XP, and HOME shows the card it was started
  /// from (the plan day, LAST TIME or the picked moves).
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
    final from = _store.openSession?.from;
    HapticFeedback.mediumImpact();
    _store.cancelWorkout();
    setState(() {
      _burst = null;
      _seenPick = null;
      _currentKey = switch (from) {
        SessionFrom(kind: 'plan', :final planDayId?) => '$_questPrefix$planDayId',
        SessionFrom(kind: 'last') => _lastKey,
        SessionFrom(kind: 'picked') => _pickedKey,
        _ => null,
      };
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
    } else if (key == _pickedKey) {
      store.startPicked();
    } else {
      store.acceptQuest(key.substring(_questPrefix.length));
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

  /// The quest card for lead key [key], or null when the key is no quest.
  Widget? _questCard(String key) {
    final store = _store;
    List<CatalogExercise> of(List<String> ids) => [
          for (final id in ids)
            if (exerciseCatalog.byId[id] case final m?) m,
        ];
    // With no plan, the no-plan cards offer MAKE A PLAN: a lifter who set
    // up before plans existed never sees the setup question (D123).
    // A plan with only empty days: the same cards, the link stays EDIT PLAN.
    final makePlan = store.questOptions.isEmpty && widget.onEditPlan != null ? () => widget.onEditPlan!(null) : null;
    final makeLabel = store.plan == null ? t('today.quest.makePlan') : null;
    // NO PLAN (D142): no moves; its button opens ADD EXERCISE.
    if (key == _noPlanKey) {
      return _QuestCard(
        kicker: t('today.quest.noPlan'),
        title: t('today.quest.noPlanTitle'),
        note: t('today.quest.noPlanNote'),
        moves: const [],
        acceptLabel: t('today.openChalk'),
        acceptKey: 'today-open-chalk',
        onAccept: () => _openChalk(context),
        // A plan whose days are all empty: the link EDIT PLAN stays. With no
        // plan, a MAKE A PLAN button is under ADD EXERCISE (D174).
        onEditPlan: store.plan != null ? makePlan : null,
        secondaryLabel: store.plan == null && widget.onEditPlan != null ? t('today.quest.makePlan') : null,
        secondaryKey: 'quest-make-plan',
        onSecondary: () => widget.onEditPlan?.call(null),
      );
    }
    // The picked moves (D152): only START WORKOUT; more are added in CHALK
    // before DONE.
    if (key == _pickedKey) {
      return _QuestCard(
        kicker: t('today.quest.noPlan'),
        title: t('today.quest.noPlanTitle'),
        moves: of(store.pickedMoves),
        onAccept: () => _accept(key),
      );
    }
    if (key == _lastKey) {
      final q = store.lastDayQuest!;
      return _QuestCard(
        kicker: t('today.quest.last'),
        title: t('today.quest.again', {'label': q.label}),
        moves: q.moves,
        onAccept: () => _accept(key),
        onEditPlan: makePlan,
        editLabel: makeLabel,
      );
    }
    if (!key.startsWith(_questPrefix)) return null;
    final d = store.plan?.dayById(key.substring(_questPrefix.length));
    if (d == null) return null;
    return _QuestCard(
      kicker: t(_lead.first == key ? 'today.quest.next' : 'today.quest.or'),
      title: planDayLabel(d, store.plan),
      moves: of(store.questTemplate(d)),
      onAccept: () => _accept(key),
      onEditPlan: widget.onEditPlan == null ? null : () => widget.onEditPlan!(d.id),
    );
  }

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
    // NOT STARTED (D150): HOME, the day cards (with a plan: its days, else
    // LAST TIME; then NO PLAN, or the card with the picked moves, D152).
    // STARTED: one card per move, then ADD EXERCISE.
    final empty = !store.started;
    final last = empty && store.questOptions.isEmpty ? store.lastDayQuest : null;
    if (_wasEmpty == true && !empty) _flashRun++;
    _wasEmpty = empty;
    final still = MediaQuery.of(context).disableAnimations;
    _lead = [
      if (empty) ...[
        for (final d in store.questOptions) '$_questPrefix${d.id}',
        if (last != null) _lastKey,
        store.pickedMoves.isEmpty ? _noPlanKey : _pickedKey,
      ],
    ];
    // The ADD EXERCISE card is not a dot of the selection (D142): NO PLAN
    // opens it there. In a workout it stays the last card.
    _items = [..._lead, if (!empty) ...cards, if (!empty) _emptyKey];
    _todayCount = todayIds.length;
    _todayStart = _lead.length;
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
    // A HOME card: not a Today card.
    final onCopy = index < _todayStart;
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
    // EXIT and FINISH: at all times in a started workout, also at 0 sets
    // and on the ADD EXERCISE card (D151, D163). Not in the minimised tile.
    final signs = !widget.mini && widget.onCompleteQuest != null && store.started;
    return LayoutBuilder(builder: (context, box) {
      final inset = MediaQuery.paddingOf(context).bottom;
      // The bar's buttons for this state (D273, D276); its height goes into
      // the layout. HOME (no workout): no move to act on, so all are off.
      final bar = BarSet.workout(
        onDone: e == null ? null : _hit,
        onNext: !empty && index < count - 1 ? _next : null,
      );
      final frame = workoutFrame(box.biggest, inset, bar.height);
      final (scene, scale, strip) = (frame.scene, frame.scale, frame.strip);
      final world = workoutWorld(box.biggest, inset, bar.height);
      // The coach bubble (D231) hangs under the sign strip, next to the
      // buddy's head (off his body), its tail at him. Not in the minimised tile.
      final line = e == null || widget.mini ? null : _line;
      final bubble = coachBubbleRect(world: world, top: strip.bottom + 6, lifter: widget.stage);
      return Stack(
        children: [
          _WorldBackdrop(area: area, scene: scene, scale: scale, floorTop: scene.top + art.floorPos.dy * scale, lit: !empty, still: still),
          // The stage front (D164) with the dialogue bar on it (D229, D230), at
          // the bottom of the view (D238): DONE in the thumb zone, over the
          // bottom inset. The bar is always there, so nothing moves; with no
          // exercise card its buttons are off.
          _StageFront(
            rect: Rect.fromLTRB(frame.front.left, frame.front.top, frame.front.right, frame.front.bottom + inset),
            inset: inset,
            floor: Color(area.floor),
            lit: !empty,
            still: still,
            child: widget.mini ? null : DialogueBar(set: bar),
          ),
          // The card between the world and the bar (D238).
          _ExercisePanel(
            maxHeight: max(0.0, frame.front.top - scene.bottom),
            bottom: box.maxHeight - frame.front.top,
            swipe: swipe,
            card: _card(context, e, onCopy: onCopy, preview: preview),
            // Only HOME has dots; in a workout the title says "n / m" (D277).
            dots: onCopy ? _dotsRow() : null,
          ),
          // The scene. The object takes no tap: DONE logs a set (D229).
          Positioned.fromRect(
            rect: scene,
            child: _Lights(
              key: const ValueKey('scene-lights'),
              lit: !empty,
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
              button: e != null,
              label: e == null ? null : t('dialogue.tip'),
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
              child: IgnorePointer(child: CoachBubble(text: line, width: bubble.width, tail: coachTail(bubble, widget.stage), run: _lineRun)),
            ),
          // PICKING: WHAT'S TODAY? in the strip, over the dim world.
          if (!widget.mini && empty) _PickTitle(strip: strip),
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

  /// The card the carousel shows: a HOME card, ADD EXERCISE or exercise [e].
  Widget _card(BuildContext context, TodayEntry? e, {required bool onCopy, required bool preview}) {
    final store = _store;
    final key = _keyOf(_items[index]);
    if (onCopy) return slide('quest-$key', _questCard(key) ?? const SizedBox());
    if (e == null) return slide('open-chalk', _OpenChalk(onOpen: () => _openChalk(context)));
    final sets = store.setsToday(e.id);
    final today = index - _todayStart;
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

  /// HOME's dots, one per card, in the exact centre of the screen. The row is
  /// 32 dp high; each dot keeps a 44 dp high tap area ([_TapSlop]).
  Widget _dotsRow() {
    return _TapSlop(
      slop: _TodayDots.slop,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Center(
          child: _TodayDots(
            key: const ValueKey('exercise-counter'),
            count: _todayStart,
            current: index,
            onDot: jump,
          ),
        ),
      ),
    );
  }
}

/// Widens the tap area of [child] by [slop] up and down, without a change in
/// layout: a tap in the slop reaches the child as a tap at its edge.
class _TapSlop extends SingleChildRenderObjectWidget {
  const _TapSlop({required this.slop, super.child});

  final double slop;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderTapSlop(slop);

  @override
  void updateRenderObject(BuildContext context, _RenderTapSlop renderObject) => renderObject.slop = slop;
}

class _RenderTapSlop extends RenderProxyBox {
  _RenderTapSlop(this.slop);

  double slop;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (position.dx < 0 || position.dx >= size.width || position.dy < -slop || position.dy >= size.height + slop) {
      return false;
    }
    final edge = Offset(position.dx, position.dy.clamp(0.0, size.height - 0.01));
    return super.hitTest(result, position: edge);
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
/// lights while picking. The plates ([child]) sit on it; null: an empty band.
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
        child: _Lights(
          lit: lit,
          still: still,
          child: CustomPaint(
            key: const ValueKey('stage-front'),
            painter: _StageFrontPainter(face(floor), edge(floor)),
            child: Padding(
              padding: EdgeInsets.fromLTRB(10, 3, 10, inset), // the top edge; the bottom inset
              child: child ?? const SizedBox.expand(),
            ),
          ),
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
  const _PickTitle({required this.strip});

  final Rect strip;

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
                t('today.pick.title'),
                key: const ValueKey('today-pick-title'),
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
/// The exercise part: the [card], and on HOME the [dots] row under it; both
/// swipe the carousel.
class _ExercisePanel extends StatelessWidget {
  const _ExercisePanel({
    required this.maxHeight,
    required this.bottom,
    required this.swipe,
    required this.card,
    this.dots,
  });

  final double maxHeight, bottom;
  final Widget Function({required Key key, required Widget child, String? label}) swipe;
  final Widget card;
  final Widget? dots;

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
          child: Column(
            mainAxisSize: MainAxisSize.max,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 3), // the border
              Expanded(
                child: swipe(
                  key: const ValueKey('exercise-card'),
                  label: t('a11y.exerciseCarousel'),
                  // The card at the top, the dots at the bottom.
                  child: Column(
                    mainAxisSize: MainAxisSize.max,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Bounded, so a tall card is cut off, not overflowing.
                      Expanded(child: LayoutBuilder(builder: (_, box) => _CardRoom(box.maxHeight, card))),
                      ?dots,
                      // The dots' tap slop under the row stays in the card.
                      SizedBox(height: dots == null ? 4 : _TodayDots.slop),
                    ],
                  ),
                ),
              ),
            ],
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

/// Under the carousel (D79): one dot per Today card (the one shown filled),
/// no total, and no label after them (D81). On the offer cards before Today:
/// one dot per page.
class _TodayDots extends StatelessWidget {
  const _TodayDots({
    super.key,
    required this.count,
    required this.current,
    required this.onDot,
  });

  /// How many dots, and the one shown (0-based; >= [count]: a card
  /// after Today; -1: none).
  final int count, current;
  final ValueChanged<int> onDot;

  /// A dot's box: the row is [dotHeight] high and each dot takes [dotPitch]
  /// of its width. The tap area is [slop] higher above and under it, so it
  /// stays 44 dp high (D100).
  static const dotHeight = 32.0, dotPitch = 24.0, slop = 6.0;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return SizedBox(
      height: dotHeight,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < count; i++)
              Semantics(
                button: true,
                selected: i == current,
                child: Pressable(
                  shift: 2,
                  key: ValueKey('today-dot-$i'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onDot(i),
                  child: SizedBox(
                    width: dotPitch,
                    height: dotHeight,
                    child: Center(
                      child: Container(
                        width: 11,
                        height: 11,
                        decoration: BoxDecoration(
                          color: i == current ? p.lime : p.panel,
                          border: Border.all(color: p.ink, width: 2),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A quest card before an empty Today: kicker, title, all the moves
/// and START WORKOUT (and EDIT PLAN on plan days). All
/// cards have the same text sizes. It does not scroll (D65); the texts
/// shrink only on very large fonts.
class _QuestCard extends StatelessWidget {
  const _QuestCard({
    required this.kicker,
    required this.title,
    required this.moves,
    required this.onAccept,
    this.onEditPlan,
    this.editLabel,
    this.acceptLabel,
    this.acceptKey = 'quest-accept',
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
  final String acceptKey;

  final String kicker, title;

  /// The button text; null: START WORKOUT.
  final String? acceptLabel;

  /// A line under the title, for a card with no moves.
  final String? note;
  final List<CatalogExercise> moves;
  final VoidCallback onAccept;
  final VoidCallback? onEditPlan;

  /// The text of the plan link; null: EDIT PLAN.
  final String? editLabel;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    // No scroll (D65: only left / right): on a short card or with large
    // fonts the texts shrink to fit; ACCEPT keeps its 44 dp under them.
    Widget info() => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Flexible(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Tag(kicker, key: const ValueKey('quest-kicker'), bg: p.orange, fg: p.on, size: 11, angle: -2),
                  ),
                ),
              ),
              if (onEditPlan != null)
                Semantics(
                  button: true,
                  child: GestureDetector(
                    key: const ValueKey('quest-edit-plan'),
                    behavior: HitTestBehavior.opaque,
                    onTap: onEditPlan,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
                      child: Align(
                        alignment: Alignment.centerRight,
                        widthFactor: 1,
                        // Never cut: it shrinks, it does not get an ellipsis.
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(editLabel ?? t('today.quest.editPlan'),
                              maxLines: 1,
                              style: mono(11, p.inkQuiet).copyWith(decoration: TextDecoration.underline)),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: ShadowTitle(title.toUpperCase(), textKey: const ValueKey('quest-title'), size: 28, shadowColor: p.orange, maxLines: 1),
          ),
          const SizedBox(height: 4),
          if (note != null) Text(note!, style: mono(11.5, p.ink)),
          for (final m in moves)
            Text('▪ ${displayName(m).toUpperCase()}', maxLines: 1, overflow: TextOverflow.ellipsis, style: mono(11.5, p.ink)),
        ],
      );
    final buttons = <Widget>[
      ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: BrutalButton(
          key: ValueKey(acceptKey),
          color: p.lime,
          onTap: onAccept,
          child: FittedBox(fit: BoxFit.scaleDown, child: Text(acceptLabel ?? t('today.quest.accept'))),
        ),
      ),
      if (secondaryLabel != null) ...[
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: BrutalButton(
            key: ValueKey(secondaryKey),
            color: p.sky,
            onTap: onSecondary,
            child: FittedBox(fit: BoxFit.scaleDown, child: Text(secondaryLabel!)),
          ),
        ),
      ],
    ];
    return Padding(
      key: const ValueKey('quest-card'),
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 4),
      child: LayoutBuilder(
        builder: (context, box) {
          // All the moves (D181). A long list scrolls inside the card; the
          // buttons stay in view. On a card too short for the buttons and a
          // few lines (large fonts), the whole card scrolls.
          final buttonsH = secondaryLabel != null ? 96.0 : 44.0;
          if (box.maxHeight < buttonsH + 8 + 36) {
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 36,
                    child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.topLeft, child: SizedBox(width: box.maxWidth, child: info())),
                  ),
                  const SizedBox(height: 8),
                  ...buttons,
                ],
              ),
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(child: SingleChildScrollView(child: info())),
              const SizedBox(height: 8),
              ...buttons,
            ],
          );
        },
      ),
    );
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
