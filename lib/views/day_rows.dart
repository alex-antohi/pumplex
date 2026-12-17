// The day rows of the Home that show while a day is held (owner, 16 Dec
// 2026): each plan day keeps its name and, under it, its exercises with dots
// between. The place numbers and TODAY are a column of their own, so they stay
// while the rows move (D620). The rows are slots of the lift engine
// ([LiftKind.days]): the held row is the same [DayRow], lifted.

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart' show HapticFeedback;

import '../game/plan.dart' show PlanDay;
import '../i18n.dart';
import '../pumplex.dart';
import '../store.dart';
import 'day_title.dart' show dayPageName;
import 'exercise_card.dart' show CardLayout, ExerciseCard;
import 'lift.dart';
import 'set_rows.dart' show ThinRow, setRowGap;

/// The height of one day row, its 4 dp gap included.
const dayRowPitch = 66.0;

/// The gap under a row; the engine takes it off the held view.
const dayRowGap = 8.0;

/// The width of the place column: the number.
const dayPlaceWidth = 44.0;

/// The day's exercises as its cards name them, in one line.
String dayMovesLine(LogStore store, String id) =>
    [for (final x in store.cardsOf(id)) displayName(x.exercise).toUpperCase()].join(' · ');

/// One day: its name, and under it its exercises with dots between. [held]
/// is the view that floats under the finger (its keys differ).
class DayRow extends StatelessWidget {
  const DayRow({super.key, required this.name, required this.moves, required this.open, this.held = false, this.id = ''});

  final String name, moves, id;
  final bool open, held;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Container(
      height: dayRowPitch - dayRowGap,
      decoration: BoxDecoration(color: p.bg, border: Border.all(color: p.ink, width: 2)),
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.only(left: 10, right: 8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                name,
                key: ValueKey(held ? 'day-held-name' : 'day-row-name-$id'),
                maxLines: 1,
                style: display(17, p.ink).copyWith(
                  letterSpacing: 1,
                  height: 1.2,
                  decoration: open ? TextDecoration.underline : null,
                  decorationColor: p.ink,
                  decorationThickness: 2,
                ),
              ),
            ),
          ),
          if (moves.isNotEmpty)
            MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: Text(
                moves,
                key: ValueKey(held ? 'day-held-moves' : 'day-row-moves-$id'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: mono(11, p.ink.withValues(alpha: 0.7)).copyWith(height: 1.2),
              ),
            ),
        ],
      ),
    );
  }
}

/// The view that floats under the finger for day [i]: the row, taking no tap.
/// On the REORDER DAYS screen ([card]) it is the day card.
Widget dayHeldView(LogStore store, int i, {bool card = false}) {
  final d = store.plan!.days[i];
  final name = dayPageName(store, d.id).toUpperCase();
  return IgnorePointer(
    child: ExcludeSemantics(
      child: card
          ? DayCard(id: d.id, name: name, moves: dayMoves(store, d.id), held: true)
          : DayRow(name: name, moves: dayMovesLine(store, d.id), open: d.id == store.cardKey, held: true),
    ),
  );
}

/// The day's exercises as its cards name them, one each.
List<String> dayMoves(LogStore store, String id) => [for (final x in store.cardsOf(id)) displayName(x.exercise).toUpperCase()];

/// One day on the REORDER DAYS screen: an exercise card ([CardLayout]) with
/// the day name as its title and its exercises as the rows, in the look of the
/// set rows ([ThinRow]). It is read only: the rows take no tap.
class DayCard extends StatelessWidget {
  const DayCard({super.key, required this.id, required this.name, required this.moves, this.held = false});

  final String id, name;
  final List<String> moves;

  /// The view that floats under the finger (its keys differ).
  final bool held;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return CardLayout(
      containerKey: ValueKey(held ? 'day-held-card' : 'day-row-$id'),
      title: Align(
        alignment: Alignment.centerLeft,
        child: ShadowTitle(name, textKey: ValueKey(held ? 'day-held-name' : 'day-row-name-$id'), size: 22, maxLines: 1, shadowColor: p.orange),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < moves.length; i++) ...[
            if (i > 0) const SizedBox(height: setRowGap),
            ThinRow(
              boxKey: ValueKey('${held ? 'day-held' : 'day-row'}-move-$id-$i'),
              label: moves[i],
              child: Row(
                children: [
                  SizedBox(width: 26, child: Text('${i + 1}', textAlign: TextAlign.center, style: display(15, p.inkSoft))),
                  const SizedBox(width: 4),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(moves[i], maxLines: 1, softWrap: false, style: mono(13, p.inkSoft).copyWith(height: 1, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The list of day rows over the exercise list while a day is held, or in
/// the REORDER DAYS mode ([reorder]: a hold on a row lifts it, DONE closes).
/// One scroll view: a row held at its top or bottom edge scrolls it. Today's
/// place has a lime box with the word TODAY in its top line (owner, 16 Dec
/// 2026); the box belongs to the place, so it never moves.
class DayRows extends StatelessWidget {
  const DayRows({super.key, required this.store, this.reorder = false, this.onDone, this.onNew, this.onMove, this.onRemove});

  final LogStore store;
  final bool reorder;
  final VoidCallback? onDone;

  /// NEW DAY at the end of the rows in [reorder]: it adds a day.
  final VoidCallback? onNew;

  /// Screen readers in [reorder]: move day `id` by `by` places, remove it.
  final void Function(String id, int by)? onMove;
  final void Function(String id)? onRemove;

  Widget _row(BuildContext context, List<PlanDay> days, int i) {
    final d = days[i];
    final name = dayPageName(store, d.id).toUpperCase(), moves = dayMovesLine(store, d.id);
    final row = DayRow(key: ValueKey('day-row-${d.id}'), id: d.id, name: name, moves: moves, open: d.id == store.cardKey);
    if (!reorder) return ExcludeSemantics(child: row);
    return Semantics(
      container: true,
      label: ['${i + 1}', name, if (moves.isNotEmpty) moves].join(', '),
      excludeSemantics: true,
      customSemanticsActions: {
        if (i > 0 && onMove != null) CustomSemanticsAction(label: t('day.moveEarlier')): () => onMove!(d.id, -1),
        if (i < days.length - 1 && onMove != null) CustomSemanticsAction(label: t('day.moveLater')): () => onMove!(d.id, 1),
        if (onRemove != null) CustomSemanticsAction(label: t('today.removeYes')): () => onRemove!(d.id),
      },
      child: LiftHandle(kind: LiftKind.days, index: i, child: row),
    );
  }

  /// REORDER DAYS: each day is a card; its place number is in its slot, at
  /// the title, and today's day has the lime TODAY box around its card.
  Widget _card(BuildContext context, List<PlanDay> days, int i) {
    final d = days[i];
    final name = dayPageName(store, d.id).toUpperCase(), moves = dayMoves(store, d.id);
    final p = Pal.of(context);
    final today = d.id == store.nextPlanDay?.id;
    final card = Stack(
      clipBehavior: Clip.none,
      children: [
        DayCard(id: d.id, name: name, moves: moves),
        if (today) const Positioned(left: 4, right: 8, top: -4, bottom: 8, child: IgnorePointer(child: _TodayBox())),
      ],
    );
    return LiftSlot(
      key: ValueKey('day-slot-${d.id}'),
      kind: LiftKind.days,
      index: i,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            key: ValueKey('day-place-${i + 1}'),
            width: dayPlaceWidth,
            height: ExerciseCard.titleHeight + 3,
            child: ExcludeSemantics(
              child: Center(
                child: Text('${i + 1}',
                    key: ValueKey('day-place-number-${i + 1}'), textAlign: TextAlign.center, textScaler: TextScaler.noScaling, style: display(16, p.ink.withValues(alpha: 0.75))),
              ),
            ),
          ),
          Expanded(
            child: Semantics(
              container: true,
              label: ['${i + 1}', name, ...moves].join(', '),
              excludeSemantics: true,
              customSemanticsActions: {
                if (i > 0 && onMove != null) CustomSemanticsAction(label: t('day.moveEarlier')): () => onMove!(d.id, -1),
                if (i < days.length - 1 && onMove != null) CustomSemanticsAction(label: t('day.moveLater')): () => onMove!(d.id, 1),
                if (onRemove != null) CustomSemanticsAction(label: t('today.removeYes')): () => onRemove!(d.id),
              },
              child: LiftHandle(kind: LiftKind.days, index: i, child: card),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final days = store.plan?.days ?? const <PlanDay>[];
    final todayAt = days.indexWhere((d) => d.id == store.nextPlanDay?.id);
    return ColoredBox(
      key: const ValueKey('day-rows'),
      color: p.bg,
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(reorder ? 6 : 14, 12, reorder ? 2 : 14, 8),
              child: reorder
                  ? Column(
                      children: [
                        for (var i = 0; i < days.length; i++) _card(context, days, i),
                        if (onNew != null)
                          Padding(
                            padding: const EdgeInsets.only(left: dayPlaceWidth + 8, right: 12, bottom: 12),
                            child: _NewDay(onTap: onNew!),
                          ),
                      ],
                    )
                  : _rowsColumn(context, days, todayAt),
            ),
          ),
          if (reorder)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
              child: SizedBox(
                height: 44,
                child: BrutalButton(
                  key: const ValueKey('day-reorder-done'),
                  small: true,
                  color: p.sky,
                  onTap: onDone,
                  child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Text(t('chalk.done'), maxLines: 1))),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// The rows shown while a day is held from its name.
  Widget _rowsColumn(BuildContext context, List<PlanDay> days, int todayAt) {
    return Column(
      children: [
                  Stack(
                clipBehavior: Clip.none,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: dayPlaceWidth,
                        child: Column(children: [for (var i = 0; i < days.length; i++) _Place(place: i + 1)]),
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            for (var i = 0; i < days.length; i++)
                              LiftSlot(
                                key: ValueKey('day-slot-${days[i].id}'),
                                kind: LiftKind.days,
                                index: i,
                                child: Padding(padding: const EdgeInsets.only(bottom: dayRowGap), child: _row(context, days, i)),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  // Today's place: a box that stays while the days move.
                  if (todayAt >= 0)
                    Positioned(
                      left: -4,
                      right: -4,
                      top: todayAt * dayRowPitch - 4,
                      height: dayRowPitch - dayRowGap + 8,
                      child: const IgnorePointer(child: _TodayBox()),
                    ),
                ],
              ),
      ],
    );
  }
}

/// NEW DAY: the box of a day row with one line, "+ NEW DAY".
class _NewDay extends StatelessWidget {
  const _NewDay({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final label = '+ ${t('day.newDay')}';
    return Semantics(
      container: true,
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        key: const ValueKey('day-new'),
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          height: dayRowPitch - dayRowGap,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: p.bg, border: Border.all(color: p.ink, width: 2)),
          child: FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1, style: display(17, p.ink).copyWith(letterSpacing: 1, height: 1.2))),
        ),
      ),
    );
  }
}

/// The lime box around today's place; the word TODAY (ro AZI) breaks its top
/// line at the right, like the title of a form box.
class _TodayBox extends StatelessWidget {
  const _TodayBox();

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final color = p.accentText(p.lime);
    return Stack(
      key: const ValueKey('day-today-box'),
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(border: Border.all(color: color, width: 3)))),
        Positioned(
          top: -8,
          right: 12,
          child: Container(
            color: p.bg,
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: Text(t('day.today'), key: const ValueKey('day-today-word'), maxLines: 1, textScaler: TextScaler.noScaling, style: display(11, color).copyWith(height: 1.1)),
          ),
        ),
      ],
    );
  }
}

class _Place extends StatelessWidget {
  const _Place({required this.place});

  final int place;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return SizedBox(
      key: ValueKey('day-place-$place'),
      height: dayRowPitch,
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.only(bottom: dayRowGap, right: 6),
          child: Center(
            child: Text('$place',
                key: ValueKey('day-place-number-$place'),
                textAlign: TextAlign.center,
                textScaler: TextScaler.noScaling,
                style: display(16, p.ink.withValues(alpha: 0.75))),
          ),
        ),
      ),
    );
  }
}

/// The two layers of the Home list while a day is held (owner, 16 Dec 2026):
/// layer A, the open page's cards, fades out and shrinks toward the title;
/// layer B, the day rows, stands in their final places from the first frame
/// and only fades in. 180 ms each way, ease out; with reduced motion all at
/// once. The cards take no touch while the rows show. No transform sits on a
/// slot of the rows, so the engine measures them true.
class DayLayers extends StatefulWidget {
  const DayLayers({super.key, required this.held, required this.pager, required this.rows});

  /// A day is held: the rows come in. False: they go out.
  final bool held;

  /// The cards' layer, told whether the pages are locked (the rows show).
  final Widget Function(bool locked) pager;
  final Widget rows;

  static const duration = Duration(milliseconds: 180);

  /// How far the cards shrink as they fade out.
  static const shrink = 0.08;

  @override
  State<DayLayers> createState() => _DayLayersState();
}

class _DayLayersState extends State<DayLayers> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: DayLayers.duration);
  late final Animation<double> _v = CurvedAnimation(parent: _c, curve: Curves.easeOut);

  bool get _still => MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    if (widget.held) _c.value = 1;
  }

  @override
  void didUpdateWidget(DayLayers old) {
    super.didUpdateWidget(old);
    if (widget.held == old.held) return;
    if (_still) {
      _c.value = widget.held ? 1 : 0;
    } else {
      widget.held ? _c.forward() : _c.reverse();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _v.value;
          // The rows stay while they fade out.
          final shown = widget.held || _c.value > 0;
          return Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  ignoring: shown,
                  child: Opacity(
                    opacity: 1 - t,
                    child: Transform.scale(scale: 1 - DayLayers.shrink * t, alignment: Alignment.topCenter, child: widget.pager(shown)),
                  ),
                ),
              ),
              if (shown) Positioned.fill(child: IgnorePointer(ignoring: !widget.held, child: Opacity(opacity: t, child: widget.rows))),
            ],
          );
        },
      );
}
