// The workout (design demo screen 08), with the owner's
// rules (docs/decisions.md): a workout is a session from START WORKOUT to
// FINISH or CANCEL (D150); there is NO I WORKED button and NO clock (D7).
//
// You act in the world, you read on the card (D163, D164, D165). Top to
// bottom:
// - The sign strip (D163): the EXIT sign (CANCEL) at the left, the area
//   hint next to it, the FINISH sign (the day line and FINISH) at the
//   right. Each area has its own sign looks (lib/views/area_signs.dart).
//   While picking it holds WHAT'S TODAY?. On a short screen the strip is a
//   thin band of sky and the signs sit over the top of the scene.
// - The world: the area scene (design PNG layers, lib/views/area_scene.dart)
//   with the lifter in it. TAP THE OBJECT = one working set for the
//   exercise shown below, HOLD IT = take the last set back (D17). The marks
//   stay in the world.
// - The stage front (D164), the front face of the floor: UNDO and the set
//   count at the left, EDIT and the star at the right.
// - The exercise carousel, one card at a time: the title, the history
//   lines and the tags. No buttons on the card, no trash anywhere (D165):
//   REMOVE is in the EDIT sheet. Swipe it both ways, round and round. No
//   targets (D52). No tag row: the class shows in the outfit and the
//   lifter profile (D82).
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

import '../dates.dart';
import '../game/area_art.dart';
import '../game/chalk.dart' show ChalkIndex, lifterMoveOf;
import '../game/content.dart';
import '../game/exercises.dart';
import '../game/model.dart' show SessionFrom, SetLog;
import '../game/plan.dart' show dayKindOf;
import '../game/rules.dart' show xpSetsPerExercise;
import '../i18n.dart';
import '../labels.dart';
import '../pumplex.dart';
import '../store.dart';
import 'area_life.dart' show LifterFx;
import 'area_scene.dart';
import 'area_signs.dart';
import 'carousel.dart';
import 'chalk.dart';
import 'exercise_edit.dart';
import 'set_log.dart';
import 'workout_layout.dart';

class WorkoutView extends StatefulWidget {
  const WorkoutView({
    super.key,
    required this.stage,
    required this.store,
    required this.onAdd,
    required this.onRemove,
    required this.onBody,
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

  /// Tap on the lifter: opens the lifter profile (D59).
  final VoidCallback onBody;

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
    HapticFeedback.lightImpact();
    setState(() {
      _keep(e.id);
      _burst = text;
      _burstMuted = muted;
      _burstColor = color;
      _hitRun++;
    });
  }

  /// Takes back the last set of the exercise on the card (the hold on the
  /// world, the UNDO plate on the stage front).
  void _undo() {
    final e = _current;
    if (e == null) return;
    HapticFeedback.mediumImpact();
    widget.onRemove(e.id);
    setState(() => _burst = null); // undo has no effect animation
  }

  /// The star saves the exercise shown (D72), not the card.
  void _star(TodayEntry e) {
    HapticFeedback.selectionClick();
    setState(() => _keep(e.id)); // stay on this card
    _store.toggleFavorite(e.id);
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

  /// The EDIT button: the sheet with the variations, the order and SWAP.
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
    final e = _current;
    // The lifter does the move of the card in front (D207), not in the minimised tile.
    if (!widget.mini) {
      final move = e == null ? null : lifterMoveOf(e.exercise);
      if (move != LifterFx.move.value) WidgetsBinding.instance.addPostFrameCallback((_) => LifterFx.move.value = move);
    }
    // A HOME card: no Today dot, no weight strip.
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
    // EXIT and FINISH: at all times in a started workout, also at 0 sets
    // and on the ADD EXERCISE card (D151, D163). Not in the minimised tile.
    final signs = !widget.mini && widget.onCompleteQuest != null && store.started;
    return LayoutBuilder(builder: (context, box) {
      final inset = MediaQuery.paddingOf(context).bottom;
      final frame = workoutFrame(box.biggest, inset);
      final (scene, scale, strip) = (frame.scene, frame.scale, frame.strip);
      final world = workoutWorld(box.biggest, inset);
      // The hint sits next to the EXIT sign, and never under FINISH.
      final hintLeft = signs ? 66.0 : 12.0;
      final hintMax = min(150.0, strip.width - hintLeft - (signs ? finishSignSize.width + 8 + 6 : 12));
      // The first-workout tip hangs just under the strip, on the scene.
      final tipBox = Rect.fromLTWH(hintLeft - 4, strip.bottom, 230, 30);
      return Stack(
        children: [
          _WorldBackdrop(area: area, scene: scene, scale: scale, floorTop: scene.top + art.floorPos.dy * scale, lit: !empty, still: still),
          // The stage front (D164): the front face of the floor, under the
          // scene. Its plates only with an exercise card in a workout; the
          // band is always there, so nothing moves.
          _StageFront(
            rect: frame.front,
            floor: Color(area.floor),
            lit: !empty,
            still: still,
            child: e == null ? null : _plates(context, e, sets: sets, preview: preview),
          ),
          _ExercisePanel(
            maxHeight: max(0.0, box.maxHeight - frame.front.bottom),
            inset: inset,
            swipe: swipe,
            card: _card(context, e, onCopy: onCopy, preview: preview),
            // Weight and reps of the set just done (D84): under the chips,
            // above the dots; only after a set on a weighted move.
            strip: e == null || onCopy || !store.isWeighted(e.id) ? null : LogStrip(key: ValueKey('log-${e.id}'), store: store, id: e.id),
            // HOME cards (onCopy) take that room too: the day card lists all its moves (D181).
            stripGap: e == null && !onCopy ? stripRoom : 0,
            dots: _dotsRow(onCopy),
          ),
          // The scene. TAP THE OBJECT = one working set, HOLD IT = take one back.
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
                burstText: _burst,
                burstMuted: _burstMuted,
                burstColor: _burstColor,
                hitLabel: t('workout.hitLabel', {'hint': area.hint}),
                onHit: e == null ? null : _hit,
                onUndo: e == null ? null : _undo,
                ink: inkColors[store.profile?.ink],
              ),
            ),
          ),
          // More sets than mark spots (the arcade has its own counter).
          // It stays off the signs: under the strip, or off the signs when
          // they sit over the scene, and off the first-workout tip.
          if (sets > art.markPositions.length && art.ledRect == null)
            _SetCountBadge(
              art: art,
              scene: scene,
              scale: scale,
              sets: sets,
              bounds: Rect.fromLTRB(world.left + 6, frame.signsOnScene ? world.top + 6 : strip.bottom + 2, world.right - 6, world.bottom - 6),
              avoid: frame.signsOnScene
                  ? Rect.fromLTRB(world.left, world.top, world.right, strip.bottom + (tip ? tipBox.height : 0))
                  : (tip ? tipBox : Rect.zero),
            ),
          // Tap the lifter to open the lifter profile (D59). The bigger lifter
          // (D202) stops where the object to hit starts: a tap there is a set.
          Positioned.fromRect(
            rect: Rect.fromLTRB(widget.stage.left, widget.stage.top, max(widget.stage.left + 1, min(widget.stage.right, scene.left + art.hitBox.left * scale)), widget.stage.bottom),
            child: GestureDetector(
              key: const ValueKey('workout-character'),
              behavior: HitTestBehavior.opaque,
              onTap: widget.onBody,
            ),
          ),
          // The sign strip (D163). Not in the minimised tile: the square
          // crop cuts it (D100). The hint and the title let taps through.
          if (e != null && !widget.mini) _SkyHint(strip: strip, left: hintLeft, maxWidth: hintMax, area: area, tip: tip),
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
    return slide(
      _slideId(index),
      _TopLine(
        on: preview,
        child: _ExerciseText(
          g: e.card,
          full: exerciseCatalog.byKey[e.card.key] ?? e.card,
          v: e.exercise,
          hard: store.isHard(e.exercise),
          // The last sessions with this move (D159): finished ones only,
          // a workout finished earlier today too (data-schema 7.4).
          lasts: store.lastDaysSets(e.id, days: maxPastDays, sameMove: true),
        ),
      ),
    );
  }

  /// The plates on the stage front for exercise [e] (D164): UNDO (off at 0
  /// sets) and the set count at the left; EDIT (not on the CHALK [preview],
  /// which is not in Today) and the star at the right. The whole row
  /// shrinks when it is wider than the screen (long words, large text).
  Widget _plates(BuildContext context, TodayEntry e, {required int sets, required bool preview}) {
    final p = Pal.of(context);
    final favorite = _store.isFavorite(e.id);
    final undo = t('nav.undo');
    return LayoutBuilder(
      builder: (context, box) => FittedBox(
        fit: BoxFit.scaleDown,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: box.maxWidth),
          child: IntrinsicWidth(
            child: Row(
              children: [
                _Plate(
                  key: const ValueKey('undo-chip'),
                  icon: 'undo',
                  text: undo.toUpperCase(),
                  label: undo,
                  haptic: false, // _undo has its own
                  onTap: sets > 0 ? _undo : null,
                ),
                if (sets > 0) ...[
                  const SizedBox(width: 8),
                  _CountPlate(label: tn('sets', sets), pulse: _hitRun),
                ],
                const Spacer(),
                const SizedBox(width: 8),
                if (!preview) ...[
                  _Plate(
                    key: const ValueKey('today-edit'),
                    icon: 'edit',
                    text: t('workout.editShort'),
                    label: t('today.edit'),
                    onTap: () => _editCard(e),
                  ),
                  const SizedBox(width: 8),
                ],
                _Plate(
                  key: const ValueKey('favorite-star'),
                  icon: 'star',
                  iconColor: favorite ? p.orange : kChalk,
                  selected: favorite,
                  label: favorite ? t('workout.favRemove') : t('workout.favAdd'),
                  onTap: () => _star(e),
                ),
              ],
            ),
          ),
        ),
      ),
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

  /// Dots for the Today cards (no total, D79; no label after them, D81),
  /// alone in the bottom row, in the exact centre of the screen (D163,
  /// D164: the set count, CANCEL and FINISH left the row). The row is 32 dp
  /// high; each dot keeps a 44 dp high tap area ([_TapSlop]).
  Widget _dotsRow(bool onCopy) {
    // No Today cards: a dot for every page, ADD EXERCISE too.
    final picking = _todayCount == 0;
    return _TapSlop(
      slop: _TodayDots.slop,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Center(
          child: _TodayDots(
            key: const ValueKey('exercise-counter'),
            count: picking ? _items.length : (onCopy ? _todayStart : _todayCount),
            current: picking || onCopy ? index : (_current == null ? -1 : index - _todayStart),
            onDot: (i) => jump(picking || onCopy ? i : _todayStart + i),
            names: [
              if (!onCopy && !picking)
                for (final o in _items.skip(_todayStart).take(_todayCount))
                  if (o is TodayEntry) displayName(o.exercise),
            ],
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

/// A plate on the stage front (D164): night fill, a 2 dp chalk border, a
/// hard 2 dp shadow, the [icon] and an optional [text] in Anton 13. The
/// plate is 32 dp high in a 44 dp high tap area, at least 44 dp wide. With
/// no [onTap] it is off: 35 % opacity and no tap. [label] is for screen
/// readers; [selected] marks a toggle that is on (the star).
class _Plate extends StatelessWidget {
  const _Plate({
    super.key,
    required this.icon,
    this.text,
    required this.label,
    this.onTap,
    this.iconColor,
    this.selected,
    this.haptic = true,
  });

  final String icon, label;
  final String? text;
  final VoidCallback? onTap;
  final Color? iconColor;
  final bool? selected;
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
            PxIcon(icon, size: 18, color: iconColor ?? kChalk),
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
      selected: selected,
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

/// The set count on the stage front ("2 SETS", key `card-set-count`), next
/// to UNDO: lime on night, no button (UNDO is the button). It pulses once
/// after a set ([pulse] counts the sets); no motion with reduced motion.
class _CountPlate extends StatelessWidget {
  const _CountPlate({required this.label, required this.pulse});

  final String label;
  final int pulse;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      key: ValueKey('pulse-$pulse'),
      tween: Tween(begin: 0, end: 1),
      duration: still || pulse == 0 ? Duration.zero : const Duration(milliseconds: 440),
      builder: (context, v, child) => Transform.scale(scale: 1 + 0.18 * sin(v * pi), child: child),
      child: Container(
        key: const ValueKey('card-set-count'),
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: kNight, border: Border.all(color: kNight, width: 2)),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(label, maxLines: 1, style: display(13, Pal.of(context).lime).copyWith(letterSpacing: 1)),
        ),
      ),
    );
  }
}

/// The stage front (D164): the front face of the floor, under the scene,
/// full width. The area's [floor] colour at about half its lightness, a
/// 3 dp lighter top edge and faint vertical seams. It dims with the world's
/// lights while picking. The plates ([child]) sit on it; null: an empty band.
class _StageFront extends StatelessWidget {
  const _StageFront({required this.rect, required this.floor, required this.lit, required this.still, this.child});

  final Rect rect;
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
              padding: const EdgeInsets.fromLTRB(10, 3, 10, 0), // the top edge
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

/// The exercise part: at the bottom, [maxHeight] tall (all the room under
/// the stage front; a taller card is cut off there), so an empty Today has
/// no floor band above it.
/// No tag row (D82): the class shows in the outfit and the lifter profile.
/// The world adds sets to the exercise on the [card]; the [dots] row is
/// under it, and both swipe the carousel.
class _ExercisePanel extends StatelessWidget {
  const _ExercisePanel({
    required this.maxHeight,
    required this.inset,
    required this.swipe,
    required this.card,
    this.strip,
    required this.stripGap,
    required this.dots,
  });

  final double maxHeight, inset;
  final Widget Function({required Key key, required Widget child}) swipe;
  final Widget card, dots;

  /// The weight and reps strip (D84), between the card and the dots.
  final Widget? strip;

  /// The room kept where the strip is not (the strip is null).
  final double stripGap;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      // As tall as its content (the card body has one fixed height, the
      // strip's room is kept on a move with no strip), at most all the room
      // under the stage front.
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
                  // The card at the top, the dots at the bottom.
                  child: Column(
                    mainAxisSize: MainAxisSize.max,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Bounded, so a tall card is cut off, not overflowing.
                      Expanded(child: LayoutBuilder(builder: (_, box) => _CardRoom(box.maxHeight, card))),
                      strip ?? SizedBox(height: stripGap),
                      dots,
                      // The dots' tap slop under the row stays in the card.
                      const SizedBox(height: _TodayDots.slop),
                    ],
                  ),
                ),
              ),
              SizedBox(height: inset),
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

/// The area hint in the sign strip (D163): next to the EXIT sign ([left]),
/// in the middle of the strip, at most [maxWidth] wide (it shrinks when
/// wider). The first-workout [tip] hangs just under the strip, on the scene,
/// while it lasts. The HOLD that takes a set back is a hidden shortcut (the
/// UNDO plate shows the way).
class _SkyHint extends StatelessWidget {
  const _SkyHint({required this.strip, required this.left, required this.maxWidth, required this.area, required this.tip});

  final Rect strip;
  final double left, maxWidth;
  final Area area;
  final bool tip;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Positioned(
      left: left,
      top: strip.top,
      // No width: the tip under the strip may be wider than the hint.
      child: IgnorePointer(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: max(0.0, maxWidth),
              height: strip.height,
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Tag(
                    area.hint,
                    key: const ValueKey('sky-hint'),
                    bg: kNight,
                    fg: Color(area.accent),
                    size: 13,
                    angle: -2,
                  ),
                ),
              ),
            ),
            if (tip)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Tag(t('workout.firstTip'), bg: p.lime, fg: p.on, size: 11, angle: 1),
              ),
          ],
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
    this.names = const [],
  });

  /// How many dots, and the one shown (0-based; >= [count]: a card
  /// after Today; -1: none).
  final int count, current;
  final ValueChanged<int> onDot;

  /// The exercise of each Today card, for screen readers.
  final List<String> names;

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
                label: i < names.length ? names[i] : null,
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

/// The card shown under the world: the exercise picked as the title (the
/// full width: its buttons are on the stage front, D164), the HARD badge,
/// then the history lines and the tags. The sets show in the world (D74).
class _ExerciseText extends StatelessWidget {
  const _ExerciseText({
    required this.g,
    required this.full,
    required this.v,
    this.hard = false,
    this.lasts = const [],
  });

  /// The last sessions with this exercise, newest first (at most
  /// [maxPastDays]): the history lines (D111, D116, D159).
  final List<({String date, List<SetLog> log, int sets, String? other})> lasts;

  /// The card (all its exercises, D82).
  final ExerciseGroup g;

  /// The same move with all its exercises (D89: no chip is greyed by class).
  final ExerciseGroup full;

  /// The exercise picked.
  final CatalogExercise v;

  /// Above your mode (D89): a HARD badge by the title.
  final bool hard;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final room = _CardRoom.of(context);
    return SizedBox(
      height: room,
      child: Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Column(
        mainAxisSize: MainAxisSize.max,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The exercise picked is the title (D75).
              Expanded(
                child: GestureDetector(
                  key: const ValueKey('exercise-title-area'),
                  behavior: HitTestBehavior.opaque,
                  child: ShadowTitle(
                    displayName(v).toUpperCase(),
                    textKey: const ValueKey('exercise-title'),
                    size: 28,
                    shadowColor: p.orange,
                  ),
                ),
              ),
              if (hard)
                Padding(
                  padding: const EdgeInsets.only(left: 6, top: 6),
                  child: Tag(t('workout.hard'), key: const ValueKey('hard-badge'), bg: p.pink, fg: p.on, size: 11, angle: -3),
                ),
            ],
          ),
          ),
          // No subtitle and no sets here (D74): the sets show in the world.
          // The history lines (D159, put back after commit 0a275b3): the
          // date of each last session with this move, then its weight, reps
          // and sets, newest first; then the tags (the variation chips moved
          // to the EDIT sheet). The area takes all the room the card has
          // (the same for every card on a phone, so nothing jumps): as many
          // past sessions as fit (1 to 5), then the tags; on a short screen
          // it scrolls up and down.
          Expanded(
            child: LayoutBuilder(
              key: const ValueKey('mod-area'),
              builder: (context, box) {
                final fit = ((box.maxHeight - 6 - tagsReserve) / pastLineHeight).floor().clamp(1, maxPastDays);
                final shown = lasts.take(fit).toList();
                return Padding(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < shown.length; i++) _pastLine(context, p, shown[i], i),
                        _info(p, top: shown.isEmpty ? 0 : 6),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      ),
    );
  }

  /// One past session on one line: the date in a fixed column (the sets of
  /// every line start at the same x), then the sets in full (they scroll
  /// sideways only when longer than the line), then, only if room is left,
  /// the short name of the other variation in the soft style.
  Widget _pastLine(BuildContext context, Pal p, ({String date, List<SetLog> log, int sets, String? other}) day, int i) {
    final other = exerciseCatalog.byId[day.other];
    final setsText = lastSetsText(day), setsStyle = mono(15, p.ink), softStyle = _axisNameStyle(p.inkSoft);
    final scaler = MediaQuery.textScalerOf(context);
    double width(String s, TextStyle st) =>
        (TextPainter(text: TextSpan(text: s, style: st), textDirection: TextDirection.ltr, textScaler: scaler, maxLines: 1)..layout()).width;
    return SizedBox(
      height: pastLineHeight,
      child: LayoutBuilder(
        builder: (context, box) {
          final sets = Text(setsText, maxLines: 1, softWrap: false, key: i == 0 ? const ValueKey('last-time-sets') : null, style: setsStyle);
          final dateText = lastDateText(day.date);
          final dateW = max(max(pastDateWidth, width('88 MMM', softStyle)), width(dateText, softStyle)).ceilToDouble() + 2;
          final setsW = width(setsText, setsStyle);
          final left = box.maxWidth - dateW - 8 - setsW - 8;
          return Row(
            children: [
              SizedBox(
                width: dateW,
                child: Text(dateText, maxLines: 1, softWrap: false, key: i == 0 ? const ValueKey('last-time-label') : ValueKey('past-day-$i'), style: softStyle),
              ),
              const SizedBox(width: 8),
              if (other != null && left >= 36) ...[
                sets,
                const SizedBox(width: 8),
                Expanded(child: Text(displayName(other).toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: softStyle)),
              ] else
                Expanded(
                  child: LayoutBuilder(builder: (context, room) {
                    final scroll = SingleChildScrollView(scrollDirection: Axis.horizontal, child: sets);
                    if (setsW <= room.maxWidth) return scroll;
                    // Longer than the line: fade the right edge so the cut shows.
                    return ShaderMask(
                      key: const ValueKey('past-sets-fade'),
                      blendMode: BlendMode.dstIn,
                      shaderCallback: (r) => const LinearGradient(colors: [Colors.white, Colors.white, Colors.transparent], stops: [0, 0.85, 1]).createShader(r),
                      child: scroll,
                    );
                  }),
                ),
            ],
          );
        },
      ),
    );
  }

  /// "BODY · MUSCLE", or the name once when both are equal in this language.
  String _bodyMuscle(String partId) {
    final b = bodyPartLabel(partId), m = muscleLabel(v.muscle);
    return b.toLowerCase() == m.toLowerCase() ? b : '$b · $m';
  }

  /// The tool and body · muscle of [v] as read-only chips (no tap, no
  /// lime: nothing to pick).
  Widget _info(Pal p, {double top = 10}) {
    final tags = ChalkIndex.of(exerciseCatalog).tagsOf(v);
    Widget chip(String id, String label) => Container(
          key: ValueKey(id),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(color: p.panel, border: Border.all(color: p.ink.withValues(alpha: 0.5), width: 2)),
          child: Text(label.toUpperCase(), style: display(13, p.inkSoft)),
        );
    return Padding(
      key: const ValueKey('card-info'),
      padding: EdgeInsets.only(top: top),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          if (tags.tool case final tool?) chip('card-info-tool', chalkLabel(tool)),
          if (tags.part case final part?) chip('card-info-body', _bodyMuscle(part.id)),
        ],
      ),
    );
  }
}

/// The history lines of the card's body under the title (D159): one line per
/// past session, a fixed height, so the card never jumps after a set.
const pastLineHeight = 26.0;
const pastDateWidth = 46.0;
const maxPastDays = 5;

/// The room kept for the tag row (two chip lines) when the past days are counted.
const tagsReserve = 80.0;

/// "19 NOV": the start day of a past session (yyyy-MM-dd).
String lastDateText(String date) {
  final d = parseDateKey(date);
  return '${d.day} ${t('date.month.${d.month}')}'.toUpperCase();
}

/// The sets of a past session as "102×4 · 72×12"; with no values at all (a
/// bodyweight move) "3 SETS".
String lastSetsText(({String date, List<SetLog> log, int sets, String? other}) last) =>
    last.log.every((l) => l.isEmpty) ? tn('sets', last.sets) : last.log.map((l) => pipText(l).replaceAll('.', t('num.decimal'))).join(' · ');

/// The room of the weight strip (D84) when a card has none (a bodyweight
/// move, a HOME card, ADD EXERCISE): the panel keeps one height.
const stripRoom = 81.0;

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
