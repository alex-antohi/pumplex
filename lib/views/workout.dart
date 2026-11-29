// The workout (design demo screen 08), with the owner's
// rules (docs/decisions.md): one session per calendar day, so there is NO
// I WORKED button and NO clock (D6, D7).
//
// One card, like the starting-area card (D48):
// - The world on top: the area scene (design PNG layers,
//   lib/views/area_scene.dart) with the lifter in it. TAP THE OBJECT = one
//   working set for the exercise shown below, HOLD IT = take the last set
//   back (D17). The marks stay in the world.
// - Under it: the exercise carousel, one card at a time, with a star
//   button and a delete button. Swipe it both ways, round and round. No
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
import '../game/chalk.dart' show ChalkIndex;
import '../game/content.dart';
import '../game/exercises.dart';
import '../game/plan.dart' show dayKindOf;
import '../game/rules.dart' show xpSetsPerExercise;
import '../i18n.dart';
import '../labels.dart';
import '../pumplex.dart';
import '../store.dart';
import 'area_scene.dart';
import 'carousel.dart';
import 'chalk.dart';
import 'exercise_edit.dart';
import 'forge.dart' show showForgeEdit;
import 'quest_done.dart';
import 'set_log.dart';
import 'sprite.dart' show classColor;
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

  /// COMPLETE QUEST tap in the dots row (null: no button).
  final VoidCallback? onCompleteQuest;

  /// EDIT PLAN on a plan quest card. Null: no button.
  final VoidCallback? onEditPlan;

  final Rect stage;
  final LogStore store;

  /// The workout is the minimised arena tile (D61): no hint tag over the sky.
  final bool mini;

  /// Exercise id -> one set more / one set less.
  final ValueChanged<String> onAdd, onRemove;

  /// Tap on the lifter: opens the lifter profile (D59).
  final VoidCallback onBody;

  @override
  State<WorkoutView> createState() => _WorkoutViewState();
}

class _WorkoutViewState extends State<WorkoutView> with SwipeCarousel<WorkoutView> {
  /// The keys of the COPY A PAST DAY card and the OPEN CHALK card in the
  /// carousel (D79, D82).
  static const _copyKey = '__copy__', _emptyKey = '__empty__';

  /// The quest cards before Today on an empty Today: a plan day
  /// ([_questPrefix] + its id), the SIDE QUEST and LAST TIME.
  static const _questPrefix = '__quest__:', _sideKey = '__side__', _lastKey = '__last__';

  /// The cards before Today (quests, then COPY A PAST DAY).
  List<String> _lead = const [];

  /// The card shown (its exercise id, [_copyKey] or [_emptyKey]). Null: the
  /// first one. Kept in the store, so it is still there after leaving (D75).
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

  /// The UNDO chip shows [undoSeconds] s after a set, for the card [_chipId].
  static const undoSeconds = 5;
  Timer? _chipTimer;
  String? _chipId;

  @override
  void dispose() {
    _chipTimer?.cancel();
    super.dispose();
  }

  void _hideChip() {
    _chipTimer?.cancel();
    _chipTimer = null;
    if (_chipId != null) _chipId = null;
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

  /// Shows card [key] and remembers it (D75; not the COPY or OPEN CHALK card).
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
    final area = areaById(_store.todaySession?.areaId ?? _store.profile?.areaId);
    final rw = _store.lastSetReward(e.id);
    final muted = rw.moveSet > xpSetsPerExercise;
    final String text;
    if (muted) {
      text = "${t('workout.plusOne')}\n${t('workout.noXp')}";
    } else {
      final top = rw.critical
          ? t('workout.critShort')
          : rw.firstOfDay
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
            : rw.firstOfDay
                ? p.lime
                : null;
    HapticFeedback.lightImpact();
    _chipTimer?.cancel();
    _chipTimer = Timer(const Duration(seconds: undoSeconds), () {
      if (mounted) setState(_hideChip);
    });
    setState(() {
      _chipId = e.id;
      _keep(e.id);
      _burst = text;
      _burstMuted = muted;
      _burstColor = color;
      _hitRun++;
    });
  }

  /// Takes back the last set of the exercise on the card.
  void _undo() {
    final e = _current;
    if (e == null) return;
    HapticFeedback.mediumImpact();
    widget.onRemove(e.id);
    setState(() {
      _burst = null; // undo has no effect animation
      _hideChip();
    });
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

  /// The delete button (D82): exercise [e] leaves Today. With sets today, a
  /// dialog asks first: its sets and their XP go too.
  Future<void> _remove(TodayEntry e) async {
    if (await _confirmRemove(context, _store.setsToday(e.id)) != true) return;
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
    if (mounted && _currentKey == _emptyKey && pick != null && _items.any((o) => _keyOf(o) == pick)) {
      setState(() => _currentKey = pick);
    }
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
        if (sets > 0 && await _confirmRemove(context, sets) != true) return;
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

  /// ACCEPT QUEST: the quest's cards join Today, a burst in the world, and
  /// the carousel goes to the first Today card (the store picks it).
  void _accept(String key) {
    final store = _store;
    if (key == _sideKey) {
      store.acceptSideQuest();
    } else if (key == _lastKey) {
      final q = store.lastDayQuest;
      if (q == null) return;
      store.copyDay(q.date);
    } else {
      store.acceptQuest(key.substring(_questPrefix.length));
    }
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
    final makePlan = store.questOptions.isEmpty ? widget.onEditPlan : null;
    final makeLabel = store.plan == null ? t('today.quest.makePlan') : null;
    if (key == _sideKey) {
      return _QuestCard(
        kicker: t('today.quest.side'),
        title: t('today.quest.sideTitle'),
        moves: of(store.sideQuest),
        onAccept: () => _accept(key),
        onEditPlan: makePlan,
        editLabel: makeLabel,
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
      onEditPlan: widget.onEditPlan,
    );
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
    // An empty Today (D82): COPY A PAST DAY (D79), then OPEN CHALK when no
    // CHALK preview is there. The carousel never shows the catalog.
    final past = todayIds.isEmpty ? store.pastDays : const <String>[];
    final cards = store.carousel;
    // Quest cards first (with a plan: its days, else LAST TIME; then the
    // SIDE QUEST).
    final empty = todayIds.isEmpty;
    final last = empty && store.questOptions.isEmpty ? store.lastDayQuest : null;
    if (_wasEmpty == true && !empty) _flashRun++;
    _wasEmpty = empty;
    final still = MediaQuery.of(context).disableAnimations;
    _lead = [
      if (empty) ...[
        for (final d in store.questOptions) '$_questPrefix${d.id}',
        if (last != null) _lastKey,
        if (store.sideQuest.isNotEmpty) _sideKey,
      ],
      if (past.isNotEmpty) _copyKey,
    ];
    _items = [..._lead, ...cards, _emptyKey];
    _todayCount = todayIds.length;
    _todayStart = _lead.length;
    final e = _current;
    // A card before Today (a quest or COPY): no Today dot, no weight strip.
    final onCopy = index < _todayStart;
    // The CHALK preview (not in Today, D82) gets a thin line on top.
    final preview = e != null && !todayIds.contains(e.id);
    final area = areaById(store.todaySession?.areaId ?? store.profile?.areaId);
    final art = areaArt[area.id]!;
    // The sets of this exercise (variation) today (D82).
    final sets = e == null ? 0 : store.setsToday(e.id);
    // Old-app days have no class; days frozen by D54 keep theirs and count.
    final firstTime = store.history.where((s) => !s.legacy || s.classId.isNotEmpty).isEmpty;
    // The first-workout tip (app-flow §4.2), until the first set.
    final tip = firstTime && sets == 0;
    return LayoutBuilder(builder: (context, box) {
      final inset = MediaQuery.paddingOf(context).bottom;
      final world = workoutWorld(box.biggest, inset);
      final (scene, scale) = workoutLayout(box.biggest, inset);
      return Stack(
        children: [
          _WorldBackdrop(area: area, floorTop: scene.top + art.floorPos.dy * scale, lit: !empty, still: still),
          _ExercisePanel(
            maxHeight: max(0.0, box.maxHeight - world.bottom),
            inset: inset,
            swipe: swipe,
            card: _card(context, e, onCopy: onCopy, past: past, preview: preview),
            // Weight and reps of the set just done (D84): under the chips,
            // above the dots; only after a set on a weighted move.
            strip: e == null || onCopy || !store.isWeighted(e.id) ? null : LogStrip(key: ValueKey('log-${e.id}'), store: store, id: e.id),
            stripGap: e == null || onCopy ? stripRoom : 0,
            dots: _dotsRow(context, onCopy, sets),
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
          if (sets > art.markPositions.length && art.ledRect == null)
            _SetCountBadge(art: art, scene: scene, scale: scale, world: world, sets: sets, tip: tip),
          // Tap the lifter to open the lifter profile (D59).
          Positioned.fromRect(
            rect: widget.stage,
            child: GestureDetector(
              key: const ValueKey('workout-character'),
              behavior: HitTestBehavior.opaque,
              onTap: widget.onBody,
            ),
          ),
          // Not in the minimised tile: the square crop cuts the tag (D100).
          if (e != null && !widget.mini) _SkyHint(world: world, area: area, tip: tip),
          // PICKING: WHAT'S TODAY? at the top of the dim world. WORKOUT ON:
          // the day bar at the top right (the sky hint is at the left). Both
          // let taps through to the world.
          if (!widget.mini && empty) _PickTitle(world: world),
          if (!widget.mini && !empty) _DayBar(world: world, store: store, still: still),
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

  /// The card the carousel shows: COPY A PAST DAY, OPEN CHALK or exercise [e].
  Widget _card(BuildContext context, TodayEntry? e,
      {required bool onCopy, required List<String> past, required bool preview}) {
    final store = _store;
    final key = _keyOf(_items[index]);
    if (key == _copyKey) return slide('copy-day', _CopyDay(store: store, days: past));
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
          favorite: store.isFavorite(e.id),
          hard: store.isHard(e.exercise),
          onStar: () => _star(e),
          onPick: (id) => _pick(e, id),
          onRemove: preview ? null : () => _remove(e),
          onEditCard: preview ? null : () => _editCard(e),
          onEdit: switch (store.forgedById(e.id)) {
            final f? => () {
                HapticFeedback.mediumImpact();
                showForgeEdit(Navigator.of(context), store, f);
              },
            null => null,
          },
        ),
      ),
    );
  }

  /// Dots for the Today cards (no total, D79; no label after them, D81),
  /// and "+ CHALK" at the right end, in thumb reach (D82). With [sets] on
  /// the card shown, its set count ("2 SETS") at the left end: the world's
  /// count badge shows only past the mark spots.
  Widget _dotsRow(BuildContext context, bool onCopy, int sets) {
    final screen = MediaQuery.sizeOf(context).width;
    final showFinish = widget.onCompleteQuest != null && (_store.todaySession?.totalSets ?? 0) > 0;
    final showCount = sets > 0;
    // No Today cards: a dot for every page, ADD EXERCISE too.
    final picking = _todayCount == 0;
    // The dots sit in the exact centre of the screen: they get the room left
    // by the wider side slot on both sides, so they never touch a side item.
    final reserve = max(showCount ? screen * 0.26 : 0.0, showFinish ? screen * 0.34 : 0.0);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      // A fixed height (48), so the card does not move when the set count shows.
      child: SizedBox(
        height: 48,
        child: LayoutBuilder(
          builder: (context, box) => Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: max(0.0, box.maxWidth - 2 * (reserve > 0 ? reserve + 8 : 0)),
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
              if (showCount)
                Align(
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    width: screen * 0.26,
                    child: Align(alignment: Alignment.centerLeft, child: _CountSlot(
                      label: tn('sets', sets),
                      sets: sets,
                      pulse: _hitRun,
                      chip: _chipId != null && _chipId == _current?.id,
                      onUndo: _undo,
                    )),
                  ),
                ),
              // COMPLETE QUEST: after the first set today, at the right end.
              if (showFinish)
                Align(
                  alignment: Alignment.centerRight,
                  child: SizedBox(
                    width: screen * 0.34,
                    child: Align(alignment: Alignment.centerRight, child: QuestDoneButton(
                      done: _store.questDoneToday,
                      loud: _store.allTodayCardsHaveSets,
                      onTap: widget.onCompleteQuest!,
                    )),
                  ),
                ),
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

/// The set count at the left of the dots row (the "newest set dot", key
/// `undo-dot`): a tap takes the newest set back, and it pulses once after a
/// set ([pulse] counts the sets). Under it the UNDO chip (`undo-chip`) shows
/// while [chip] is true: it takes the same set back. The chip is fitted to the
/// width of the count, so the dots and + CHALK never move.
class _CountSlot extends StatelessWidget {
  const _CountSlot({required this.label, required this.sets, required this.pulse, required this.chip, required this.onUndo});

  final String label;
  final int sets, pulse;
  final bool chip;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final ms = still ? Duration.zero : const Duration(milliseconds: 220);
    final count = TweenAnimationBuilder<double>(
      key: ValueKey('pulse-$pulse'),
      tween: Tween(begin: 0, end: 1),
      duration: sets > 0 && pulse > 0 ? ms * 2 : Duration.zero,
      builder: (context, v, child) => Transform.scale(scale: 1 + 0.18 * sin(v * pi), child: child),
      child: Tag(label, key: const ValueKey('card-set-count'), bg: kNight, fg: Pal.of(context).lime, size: 13, angle: 0),
    );
    final label0 = t('nav.undo');
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: IntrinsicWidth(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44), // the tap area of the count
          child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _TapSlop(
              slop: chip ? 0 : 11, // 44 dp high in all, the row is 48 high
              child: Semantics(
                button: sets > 0,
                label: label,
                excludeSemantics: true,
                child: Pressable(
                  key: const ValueKey('undo-dot'),
                  shift: 0,
                  haptic: false,
                  onTap: sets > 0 ? onUndo : null,
                  child: count,
                ),
              ),
            ),
            AnimatedSwitcher(
              duration: ms,
              transitionBuilder: (child, a) => FadeTransition(
                opacity: a,
                child: SlideTransition(position: Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(a), child: child),
              ),
              child: !chip
                  ? const SizedBox.shrink(key: ValueKey('no-chip'))
                  : CustomSingleChildLayout(
                      // No width of its own (the count sets the width), 20 dp high.
                      key: const ValueKey('chip-slot'),
                      delegate: const _ChipSlot(),
                      child: Semantics(
                        button: true,
                        label: label0,
                        excludeSemantics: true,
                        child: _TapSlop(
                          slop: 6,
                          child: Pressable(
                            key: const ValueKey('undo-chip'),
                            shift: 1,
                            haptic: false,
                            onTap: onUndo,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(color: kNight, border: Border.all(color: kChalk.withValues(alpha: 0.7))),
                                child: DefaultTextStyle(style: display(11, kChalk), child: IconText('undo', label0.toUpperCase())),
                              ),
                            ),
                          ),
                        ),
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

class _ChipSlot extends SingleChildLayoutDelegate {
  const _ChipSlot();

  static const height = 22.0;

  @override
  Size getSize(BoxConstraints c) => Size(c.hasBoundedWidth ? c.maxWidth : 0, height);

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints c) => BoxConstraints.tight(Size(c.hasBoundedWidth ? c.maxWidth : 0, height));

  @override
  bool shouldRelayout(_ChipSlot old) => false;
}

/// The world behind the scene (D75): the area's sky fills the view, and its
/// floor goes from [floorTop] down to the exercise part (the shell draws the
/// lifter in the scene).
class _WorldBackdrop extends StatelessWidget {
  const _WorldBackdrop({required this.area, required this.floorTop, required this.lit, required this.still});

  final Area area;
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

/// PICKING: WHAT'S TODAY? at the top of the world, over the dim scene.
class _PickTitle extends StatelessWidget {
  const _PickTitle({required this.world});

  final Rect world;

  @override
  Widget build(BuildContext context) => Positioned(
        left: world.left + 16,
        right: world.left + 16,
        top: world.top + 10,
        child: IgnorePointer(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              t('today.pick.title'),
              key: const ValueKey('today-pick-title'),
              style: display(26, Colors.white).copyWith(shadows: const [Shadow(color: kNight, offset: Offset(2, 2))]),
            ),
          ),
        ),
      );
}

/// WORKOUT ON: the day name and the Today cards with a set ("PUSH DAY 2/5"),
/// at the top right of the world, on the class colour. It slides in.
class _DayBar extends StatelessWidget {
  const _DayBar({required this.world, required this.store, required this.still});

  final Rect world;
  final LogStore store;
  final bool still;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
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
    final color = classColor(p, store.gameClass.id);
    return Positioned(
      right: 12,
      top: world.top + 8,
      child: IgnorePointer(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: still ? 0 : -1, end: 0),
          duration: still ? Duration.zero : const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          builder: (_, v, child) => FractionalTranslation(translation: Offset(0, v * 1.4), child: child),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: world.width * 0.5),
            child: DecoratedBox(
              key: const ValueKey('today-day-bar'),
              decoration: BoxDecoration(
                color: all ? p.lime : color,
                border: Border.all(color: kNight, width: 2),
                boxShadow: const [BoxShadow(color: kNight, offset: Offset(2, 2))],
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${label.toUpperCase()}  $done/${ids.length}${all ? ' ✓' : ''}',
                    key: const ValueKey('today-day-bar-text'),
                    maxLines: 1,
                    style: display(14, p.on),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The exercise part: at the bottom, [maxHeight] tall (all the room under
/// the world; a taller card is cut off there), so an empty Today has no
/// floor band above it.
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
      // under the world. The room left stays floor: the world's floor colour
      // shows between the scene and this panel, so no band opens inside the
      // card.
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
                      const SizedBox(height: 2),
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
/// the [world] and never cut off (D74, D75), off the sky hint (taller with
/// the first-workout [tip]).
class _SetCountBadge extends StatelessWidget {
  const _SetCountBadge({
    required this.art,
    required this.scene,
    required this.scale,
    required this.world,
    required this.sets,
    required this.tip,
  });

  final AreaArt art;
  final Rect scene, world;
  final int scale, sets;
  final bool tip;

  @override
  Widget build(BuildContext context) {
    final spots = art.markPositions.length;
    return Positioned.fill(
      child: IgnorePointer(
        child: CustomSingleChildLayout(
          delegate: _CountLayout(
            (badge) => sceneCountPos(
              art,
              scene,
              scale,
              badge,
              Rect.fromLTRB(world.left + 6, world.top + 6, world.right - 6, world.bottom - 6),
              avoid: Rect.fromLTWH(world.left + 8, world.top + 4, 230, tip ? 64 : 38),
            ),
          ),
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

/// The hint over the sky, and the first-workout [tip] under it. The HOLD that
/// takes a set back is a hidden shortcut (the UNDO chip shows the way).
class _SkyHint extends StatelessWidget {
  const _SkyHint({required this.world, required this.area, required this.tip});

  final Rect world;
  final Area area;
  final bool tip;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Positioned(
      left: world.left + 12,
      top: world.top + 8,
      child: IgnorePointer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Tag(
              area.hint,
              key: const ValueKey('sky-hint'),
              bg: kNight,
              fg: Color(area.accent),
              size: 13,
              angle: -2,
            ),
            if (tip) ...[
              const SizedBox(height: 4),
              Tag(t('workout.firstTip'), bg: p.lime, fg: p.on, size: 11, angle: 1),
            ],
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
Future<bool?> _confirmRemove(BuildContext context, int sets) => showDialog<bool>(
      context: context,
      builder: (context) {
        final p = Pal.of(context);
        return Dialog(
          key: const ValueKey('today-remove-dialog'),
          backgroundColor: p.bg,
          shape: Border.all(color: p.ink, width: 3),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Shout(t(sets > 0 ? 'today.removeTitle' : 'today.removeEmpty'), size: 18, color: p.ink),
                if (sets > 0) ...[
                  const SizedBox(height: 4),
                  Text(tn('today.removeSets', sets), style: mono(12, p.ink)),
                ],
                const SizedBox(height: 14),
                Row(
                  spacing: 10,
                  children: [
                    Expanded(
                      child: BrutalButton(
                        key: const ValueKey('today-remove-cancel'),
                        small: true,
                        color: p.sky, // the secondary button: night ink on sky
                        onTap: () => Navigator.pop(context, false),
                        child: Text(t('today.removeKeep')),
                      ),
                    ),
                    Expanded(
                      child: BrutalButton(
                        key: const ValueKey('today-remove-confirm'),
                        small: true,
                        color: p.pink,
                        onTap: () => Navigator.pop(context, true),
                        child: Text(t('today.removeYes')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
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
      {bool oneGroupPerLine = false}) {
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
      final texts = [for (final value in values) chipText(axis, value)];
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

  /// The shown text of chip [value] of [axis] (in capitals, as [PickChip]).
  static String chipText(ModifierAxis axis, String? value) =>
      (value == null ? axisNone(axis) : modLabel(value)).toUpperCase();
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

  /// A dot's tap box (D100): the row is as high as the "+ CHALK" button
  /// beside it, and each dot takes [dotPitch] of its width.
  static const dotHeight = 44.0, dotPitch = 24.0;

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

/// COPY A PAST DAY (D79): the first card of an empty Today. ◀ ▶ step
/// through the past days with sessions (newest first); the day's exercises;
/// COPY puts their cards in Today (no sets).
class _CopyDay extends StatefulWidget {
  const _CopyDay({required this.store, required this.days});

  final LogStore store;

  /// Past days with cards, newest first.
  final List<String> days;

  @override
  State<_CopyDay> createState() => _CopyDayState();
}

class _CopyDayState extends State<_CopyDay> {
  int _i = 0;

  /// The most names shown; the rest are "+ n MORE".
  static const _names = 4;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final days = widget.days;
    final i = _i.clamp(0, days.length - 1);
    final day = days[i];
    final moves = widget.store.dayMoves(day);
    Widget arrow(String key, String label, String glyph, int to) {
      final on = to >= 0 && to < days.length;
      return Semantics(
        button: true,
        enabled: on,
        label: label,
        child: Pressable(
          shift: 2,
          key: ValueKey(key),
          behavior: HitTestBehavior.opaque,
          onTap: on ? () => setState(() => _i = to) : null,
          child: Opacity(
            opacity: on ? 1 : 0.3,
            child: Container(
              width: 38,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: p.sky, border: Border.all(color: p.ink, width: 2)),
              child: Text(glyph, style: display(16, p.on)),
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      key: const ValueKey('copy-day-card'),
      // Only left / right moves the carousel (D65).
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Shout(t('today.empty'), size: 15, color: p.ink),
          const SizedBox(height: 2),
          Text(t('today.emptyHint'), style: mono(11, p.inkHint)),
          const SizedBox(height: 8),
          Row(
            children: [
              arrow('copy-older', t('today.olderDay'), '◀', i + 1),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  height: 34,
                  alignment: Alignment.center,
                  color: kNight,
                  child: Text(shortDate(parseDateKey(day)).toUpperCase(), key: const ValueKey('copy-date'), style: display(17, p.onNight)),
                ),
              ),
              const SizedBox(width: 8),
              arrow('copy-newer', t('today.newerDay'), '▶', i - 1),
            ],
          ),
          const SizedBox(height: 6),
          for (final m in moves.take(_names))
            Text('▪ ${displayName(m).toUpperCase()}',
                maxLines: 1, overflow: TextOverflow.ellipsis, style: mono(11.5, p.ink)),
          if (moves.length > _names) Text(t('today.more', {'n': moves.length - _names}), style: mono(11, p.inkQuiet)),
          const SizedBox(height: 8),
          BrutalButton(
            key: const ValueKey('copy-day-button'),
            small: true,
            color: p.lime,
            onTap: () {
              HapticFeedback.selectionClick();
              widget.store.copyDay(day);
            },
            child: FittedBox(fit: BoxFit.scaleDown, child: Text(tn('today.copyCards', moves.length))),
          ),
          const SizedBox(height: 4),
          Text(t('today.copyNote'), style: mono(9.5, p.ink.withValues(alpha: 0.55))),
        ],
      ),
    );
  }
}

/// A quest card before an empty Today: kicker, title, the moves that fit,
/// a "+n MORE" line and START WORKOUT (and EDIT PLAN on plan days). All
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
  });

  final String kicker, title;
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
    Widget infoFor(int names) => Column(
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
          for (final m in moves.take(names))
            Text('▪ ${displayName(m).toUpperCase()}', maxLines: 1, overflow: TextOverflow.ellipsis, style: mono(11.5, p.ink)),
          if (moves.length > names) Text(t('today.quest.more', {'n': moves.length - names}), style: mono(11, p.inkQuiet)),
        ],
      );
    return Padding(
      key: const ValueKey('quest-card'),
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: LayoutBuilder(
              builder: (context, box) {
                // Every card has the same layout: the names that fit at full
                // size (one line each, at least 1); the rest is in "+n MORE",
                // which has its own row.
                final ts = MediaQuery.textScalerOf(context).scale(1);
                final line = 11.5 * ts * 1.4;
                final fixed = 44 + (28 + 10.5) * ts * 1.4 + 4;
                final rows = ((box.maxHeight - fixed) / line).floor();
                final names = moves.length <= rows ? moves.length : (rows - 1).clamp(1, moves.length);
                return FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.topLeft,
                  child: SizedBox(width: box.maxWidth, child: infoFor(names)),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: BrutalButton(
              key: const ValueKey('quest-accept'),
              color: p.lime,
              onTap: onAccept,
              child: FittedBox(fit: BoxFit.scaleDown, child: Text(t('today.quest.accept'))),
            ),
          ),
        ],
      ),
    );
  }
}

/// The card shown under the world: the exercise picked as the title, the
/// HARD badge, the delete button and the star, then the modifier chips that
/// pick the exercise (D55). The sets show in the world (D74).
class _ExerciseText extends StatelessWidget {
  const _ExerciseText({
    required this.g,
    required this.full,
    required this.v,
    required this.favorite,
    this.hard = false,
    required this.onStar,
    required this.onPick,
    this.onRemove,
    this.onEdit,
    this.onEditCard,
  });

  /// The EDIT button: opens the edit sheet. Null: no button.
  final VoidCallback? onEditCard;

  /// The long-press on the title of a forged move (D78); null otherwise.
  final VoidCallback? onEdit;

  /// The card (all its exercises, D82).
  final ExerciseGroup g;

  /// The same move with all its exercises (D89: no chip is greyed by class).
  final ExerciseGroup full;

  /// The exercise picked.
  final CatalogExercise v;
  final bool favorite;


  /// Above your mode (D89): a HARD badge by the title.
  final bool hard;
  final VoidCallback onStar;
  final ValueChanged<String> onPick;

  /// The delete button (D82): the card leaves Today. Null: no button (the
  /// CHALK preview is not in Today).
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final room = _CardRoom.of(context);
    return SizedBox(
      height: room,
      child: Padding(
      // 8 on top, not 10: the 44 dp trash and star make the title row 2 dp
      // higher than the old 42 dp star did, and the chip rows under it need
      // every dp on a 360 x 790 dp phone (D100).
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
              // A forged move (D78): a long-press on the title opens the
              // FORGE card in edit mode. Only here, away from the world's
              // hold (D17, D48).
              Expanded(
                child: GestureDetector(
                  key: const ValueKey('exercise-title-area'),
                  behavior: HitTestBehavior.opaque,
                  onLongPress: onEdit,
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
              if (onEditCard != null)
                IconTapButton(
                  key: const ValueKey('today-edit'),
                  label: t('today.edit'),
                  size: 44,
                  padding: const EdgeInsets.fromLTRB(6, 9, 4, 6),
                  decoration: const BoxDecoration(),
                  onTap: onEditCard!,
                  icon: PxIcon('edit', size: 24, color: cardIconInk(context, p, 0.6, 0.85)),
                ),
              if (onRemove != null)
                IconTapButton(
                  key: const ValueKey('today-remove'),
                  label: t('today.remove'),
                  size: 44, // a full tap target (D100)
                  padding: const EdgeInsets.fromLTRB(6, 9, 4, 6),
                  decoration: const BoxDecoration(),
                  onTap: onRemove!,
                  icon: PxIcon('trash', size: 24, color: cardIconInk(context, p, 0.6, 0.85)),
                ),
              IconTapButton(
                key: const ValueKey('favorite-star'),
                selected: favorite,
                label: favorite ? t('workout.favRemove') : t('workout.favAdd'),
                size: 44,
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(),
                onTap: onStar,
                // Off: still readable (4.8:1 on the floor), not a disabled look.
                icon: PxIcon('star', size: 30, color: favorite ? p.orange : cardIconInk(context, p, 0.5, 0.8)),
              ),
            ],
          ),
          ),
          // No subtitle and no sets here (D74): the sets show in the world.
          // No past days on the card. The body shows the tags (the variation
          // chips moved to the EDIT sheet). The area takes all the room the
          // card has, so the card does not move after a set; on a short
          // screen it scrolls up and down.
          Expanded(
            child: Padding(
              key: const ValueKey('mod-area'),
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
              child: SingleChildScrollView(child: _info(p, top: 0)),
            ),
          ),
        ],
      ),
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

/// The room of the weight strip (D84) when a card has none (a bodyweight
/// move, COPY A PAST DAY, OPEN CHALK): the panel keeps one height.
const stripRoom = 81.0;

/// The ink of a quiet card icon (edit, trash, star): [dark]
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
