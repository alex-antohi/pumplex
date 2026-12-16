// The day rows of the Home that show while a day is held (owner, 16 Dec
// 2026): each plan day keeps its name and, under it, its exercises with dots
// between. The place numbers and TODAY are a column of their own, so they stay
// while the rows move (D620). The rows are slots of the lift engine
// ([LiftKind.days]): the held row is the same [DayRow], lifted.

import 'package:flutter/material.dart';

import '../game/plan.dart' show PlanDay;
import '../i18n.dart';
import '../pumplex.dart';
import '../store.dart';
import 'day_title.dart' show dayPageName;
import 'lift.dart';

/// The height of one day row, its 4 dp gap included.
const dayRowPitch = 64.0;

/// The gap under a row; the engine takes it off the held view.
const dayRowGap = 4.0;

/// The width of the place column: the number and the TODAY tag.
const dayPlaceWidth = 80.0;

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
Widget dayHeldView(LogStore store, int i) {
  final d = store.plan!.days[i];
  return IgnorePointer(
    child: ExcludeSemantics(
      child: DayRow(name: dayPageName(store, d.id).toUpperCase(), moves: dayMovesLine(store, d.id), open: d.id == store.cardKey, held: true),
    ),
  );
}

/// The list of day rows over the exercise list while a day is held. One scroll
/// view: a row held at its top or bottom edge scrolls it.
class DayRows extends StatelessWidget {
  const DayRows({super.key, required this.store});

  final LogStore store;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final days = store.plan?.days ?? const <PlanDay>[];
    final todayAt = days.indexWhere((d) => d.id == store.nextPlanDay?.id);
    return ColoredBox(
      key: const ValueKey('day-rows'),
      color: p.bg,
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: dayPlaceWidth,
              child: Column(
                children: [for (var i = 0; i < days.length; i++) _Place(place: i + 1, today: i == todayAt)],
              ),
            ),
            Expanded(
              child: Column(
                children: [
                  for (var i = 0; i < days.length; i++)
                    LiftSlot(
                      key: ValueKey('day-slot-${days[i].id}'),
                      kind: LiftKind.days,
                      index: i,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: dayRowGap),
                        child: ExcludeSemantics(
                          child: DayRow(
                            key: ValueKey('day-row-${days[i].id}'),
                            id: days[i].id,
                            name: dayPageName(store, days[i].id).toUpperCase(),
                            moves: dayMovesLine(store, days[i].id),
                            open: days[i].id == store.cardKey,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Place extends StatelessWidget {
  const _Place({required this.place, required this.today});

  final int place;
  final bool today;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return SizedBox(
      key: ValueKey('day-place-$place'),
      height: dayRowPitch,
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.only(bottom: dayRowGap, right: 6),
          child: Row(
            children: [
              SizedBox(
                width: 30,
                child: Text('$place',
                    key: ValueKey('day-place-number-$place'),
                    textAlign: TextAlign.center,
                    textScaler: TextScaler.noScaling,
                    style: display(16, p.ink.withValues(alpha: 0.75))),
              ),
              if (today)
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Tag(t('day.today'), key: const ValueKey('day-place-today'), bg: p.lime, fg: p.bg, angle: 0, size: 12),
                  ),
                ),
            ],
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
