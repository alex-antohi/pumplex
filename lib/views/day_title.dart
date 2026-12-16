// The day title row of the Home (D474, D475): the day's name and progress,
// whose tap opens the DAY sheet, and one square for each day page.

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;

import '../game/exercises.dart';
import '../game/plan.dart' show dayKindOf;
import '../i18n.dart';
import '../labels.dart';
import '../pumplex.dart';
import '../store.dart';
import 'day_pager.dart' show pagesOf;
import 'lift.dart';

/// The name of day page [key].
String dayPageName(LogStore store, String key) {
  final d = store.plan?.dayById(key);
  if (d != null) return planDayLabel(d, store.plan);
  return t(switch (key) {
    LogStore.lastKey => 'today.quest.last',
    LogStore.newKey => 'dialogue.new',
    _ => 'today.quest.noPlan',
  });
}

/// The name of the open day, in capitals: the plan day's, else the kind of
/// a running one-off, else the page's name.
String openDayName(LogStore store) {
  final key = store.cardKey;
  final d = store.plan?.dayById(key);
  final name = d == null && store.started
      ? planKindLabel(dayKindOf([
          for (final id in store.todayIds)
            if (exerciseCatalog.byId[id] case final m?) m,
        ]))
      : dayPageName(store, key);
  return name.toUpperCase();
}

/// The open day's progress: the exercises with a set, of all, with a check
/// mark when all have one ("2/5"). Null: no exercise.
String? openDayProgress(LogStore store) {
  final ids = store.todayIds;
  if (ids.isEmpty) return null;
  final done = ids.where((id) => store.setsToday(id) > 0).length;
  return '$done/${ids.length}${done == ids.length ? ' ✓' : ''}';
}

/// The pages that have a square (D475): the plan days in plan order, then
/// + NEW WORKOUT; with no plan LAST TIME and
/// + NEW WORKOUT, and none for the empty card alone.
List<String> daySquares(LogStore store) {
  final plan = store.plan;
  if (plan == null) return store.dayPages.length > 1 ? store.dayPages : const [];
  return [for (final d in plan.days) d.id, LogStore.newKey];
}

/// The 44 dp row between the scene and the list (D474): the day's name and
/// progress, a tap on them gives [onName] (null: off). The day grid
/// ([DayGrid]) sits over the right end of the row: the name keeps clear of it
/// when there are squares (D655).
class DayTitleRow extends StatelessWidget {
  const DayTitleRow({
    super.key,
    required this.store,
    required this.onName,
    this.position,
    this.liftIndex,
    this.onMoveEarlier,
    this.onMoveLater,
    this.onRemove,
  });

  final LogStore store;
  final VoidCallback? onName;

  /// Where the day pages are (D475): the name slides with its page while the
  /// finger moves them; the squares stay. Null: the open day's name only.
  final ValueListenable<double>? position;

  /// The place of the open day among the plan days when it can be lifted
  /// (D480): a long press on the name lifts it. Null: it cannot (LAST TIME,
  /// + NEW WORKOUT, a workout that has begun). The same three changes are the
  /// screen-reader actions of the name (D484); null: no such action.
  final int? liftIndex;
  final VoidCallback? onMoveEarlier, onMoveLater, onRemove;

  static const height = 44.0;

  /// The progress of a page that is not open: none of its exercises has a set.
  String? _peekProgress(String key) {
    final n = store.cardsOf(key).length;
    return n == 0 ? null : '0/$n';
  }

  /// A name with its progress; only the open page's one has keys.
  static Widget nameBlock(Pal p, String name, String? progress, {required bool live, required Color progressColor}) => Row(
        children: [
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: ShadowTitle(name, textKey: live ? const ValueKey('day-title') : null, size: 21, maxLines: 1, shadowColor: p.orange),
            ),
          ),
          const SizedBox(width: 8),
          Text(progress ?? '',
              key: live ? const ValueKey('day-progress') : null, maxLines: 1, style: display(14, progressColor)),
        ],
      );

  Widget _handle(Widget name) => liftIndex == null ? name : LiftHandle(axis: Axis.horizontal, index: liftIndex!, child: name);

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final name = openDayName(store);
    final progress = openDayProgress(store);
    final open = nameBlock(p, name, progress, live: true, progressColor: store.allTodayCardsHaveSets ? p.accentText(p.lime) : p.ink);
    final note = position;
    final title = note == null
        ? open
        : ValueListenableBuilder<double>(
            valueListenable: note,
            builder: (context, pos, _) {
              final pages = pagesOf(store);
              final at = pages.indexOf(store.cardKey);
              if (at < 0 || (pos - at).abs() < 0.001) return open;
              // Moving: the names of the pages in view slide by their pages.
              return LayoutBuilder(
                builder: (context, box) => ClipRect(
                  child: Stack(
                    children: [
                      for (final i in {pos.floor(), pos.ceil()})
                        if (i >= 0 && i < pages.length)
                          Positioned(
                            left: (i - pos) * box.maxWidth,
                            width: box.maxWidth,
                            top: 0,
                            bottom: 0,
                            child: i == at
                                ? open
                                : nameBlock(p, dayPageName(store, pages[i]).toUpperCase(), _peekProgress(pages[i]), live: false, progressColor: p.ink),
                          ),
                    ],
                  ),
                ),
              );
            },
          );
    // The row is 44 dp high: its texts keep their size up to 1.3x.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Container(
        key: const ValueKey('day-title-row'),
        height: height,
        // The day grid sits over the right end (D655).
        padding: EdgeInsets.only(left: 10, right: daySquares(store).isEmpty ? 4 : DayGrid.width + 6),
        child: Semantics(
          key: const ValueKey('day-edit'),
          container: true,
          button: onName != null,
          label: [name, ?progress, if (onName != null) t('day.edit')].join(', '),
          excludeSemantics: true,
          onTap: onName,
          customSemanticsActions: {
            if (onMoveEarlier case final earlier?) CustomSemanticsAction(label: t('day.moveEarlier')): earlier,
            if (onMoveLater case final later?) CustomSemanticsAction(label: t('day.moveLater')): later,
            if (onRemove case final remove?) CustomSemanticsAction(label: t('today.removeYes')): remove,
          },
          child: _handle(
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onName,
              child: SizedBox(height: height, child: title),
            ),
          ),
        ),
      ),
    );
  }
}

/// The day grid (D475, D655-D659): one square for each day page, 3 wide, in
/// rows: 1 2 3, then 4 5 6, and "+" after the last day. No window: every
/// square shows whole. Its bottom is the title row's bottom, at the right
/// end of the row; up to 2 rows fit in the row. More rows grow up over the
/// scene, as a tab of the card panel, so the cards do not move (D656). A grid
/// taller than [maxHeight] scrolls and keeps the open square in view.
/// Today's square has a lime border, and a tap on it goes to today's page as
/// a tap on any square goes to its page (D657, D658). From the first set the
/// squares only show (D448).
class DayGrid extends StatefulWidget {
  const DayGrid({super.key, required this.store, required this.onSquare, this.position, this.maxHeight = double.infinity});

  final LogStore store;

  /// A tap on a square gives its page; off in a workout.
  final ValueChanged<String> onSquare;

  /// Where the day pages are: the fill moves with them (D502).
  final ValueListenable<double>? position;

  /// The most the grid may rise, from the title row's bottom.
  final double maxHeight;

  static const cols = 3;

  /// A square's tap zone, and the squares' step: 18 dp squares, 4 dp apart.
  static const step = _DaySquare.slot;

  /// The tab's ink border, the room left and right of the squares.
  static const border = 3.0, inset = 8.0, end = 4.0;

  /// The room the grid takes at the right end of the row.
  static const width = border + inset + cols * step + end;

  /// The room over the squares in a tab.
  static const _top = border + 4;

  /// Where square [i] sits in the grid: row by row, 3 to a row.
  static Offset place(int i) => Offset((i % cols) * step, (i ~/ cols) * step);

  @override
  State<DayGrid> createState() => _DayGridState();
}

class _DayGridState extends State<DayGrid> {
  final _scroll = ScrollController();
  static final _still = ValueNotifier<double>(0);

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  LogStore get store => widget.store;

  /// Where the fill is, in the grid: the pages' place [pos] turned into the
  /// squares' places. At rest, or with no position: the open page's square.
  Offset? _fillAt(List<String> squares, double pos) {
    final pages = pagesOf(store);
    final at = pages.indexOf(store.cardKey);
    Offset? square(int page) {
      if (page < 0 || page >= pages.length) return null;
      final i = squares.indexOf(pages[page]);
      return i < 0 ? null : DayGrid.place(i);
    }

    if (widget.position == null || at < 0 || (pos - at).abs() < 0.001) {
      final i = squares.indexOf(store.cardKey);
      return i < 0 ? null : DayGrid.place(i);
    }
    final lo = pos.floor(), hi = pos.ceil();
    final a = square(lo), b = square(hi);
    if (a == null || b == null) return a ?? b;
    return Offset.lerp(a, b, pos - lo);
  }

  /// The fill (D502): one, between the squares by the page's place, so it
  /// follows the finger. It keeps today's lime border on today's square.
  Widget _fill(Pal p, List<String> squares, double pos) {
    final at = _fillAt(squares, pos);
    if (at == null) return const SizedBox.shrink();
    const inner = (DayGrid.step - _DaySquare.size) / 2;
    final topLeft = at + const Offset(inner, inner);
    final today = squares.indexOf(store.nextPlanDay?.id ?? '');
    final onToday = today >= 0 && (DayGrid.place(today) - at).distance < DayGrid.step / 2;
    final plus = squares.indexOf(LogStore.newKey);
    return Stack(
      children: [
        Positioned(
          key: const ValueKey('square-fill'),
          left: topLeft.dx,
          top: topLeft.dy,
          width: _DaySquare.size,
          height: _DaySquare.size,
          child: Container(
            decoration: BoxDecoration(color: p.ink, border: onToday ? Border.all(color: p.lime, width: 2) : null),
            // The "+" shows in the background colour where the fill is on it.
            child: plus < 0
                ? null
                : ClipRect(
                    child: CustomPaint(
                      painter: _PlusPainter(
                        p.bg,
                        center: DayGrid.place(plus) + const Offset(DayGrid.step / 2, DayGrid.step / 2) - topLeft - (onToday ? const Offset(2, 2) : Offset.zero),
                      ),
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  /// Keeps the open square's row in view in a grid that scrolls.
  void _follow(int open) {
    if (!mounted || open < 0 || !_scroll.hasClients) return;
    final pos = _scroll.position;
    final y = DayGrid.place(open).dy;
    final to = y < pos.pixels
        ? y
        : y + DayGrid.step > pos.pixels + pos.viewportDimension
            ? y + DayGrid.step - pos.viewportDimension
            : pos.pixels;
    if (to != pos.pixels) _scroll.jumpTo(to.clamp(0.0, pos.maxScrollExtent));
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final squares = daySquares(store);
    if (squares.isEmpty) return const SizedBox.shrink();
    final next = store.nextPlanDay?.id;
    final rows = (squares.length / DayGrid.cols).ceil();
    final content = rows * DayGrid.step;
    const row = DayTitleRow.height;
    // Up to 2 rows fit in the row; more make a tab over the scene.
    final tab = content > row;
    final full = tab ? DayGrid._top + content : row;
    final height = full.clamp(row, widget.maxHeight < row ? row : widget.maxHeight).toDouble();
    final scrolls = full > height;
    final grid = SizedBox(
      width: DayGrid.cols * DayGrid.step,
      height: content,
      child: Stack(
        children: [
          for (var i = 0; i < squares.length; i++)
            Positioned(
              left: DayGrid.place(i).dx,
              top: DayGrid.place(i).dy,
              child: _DaySquare(
                key: ValueKey('day-sq-${squares[i]}'),
                label: dayPageName(store, squares[i]),
                plus: squares[i] == LogStore.newKey,
                on: squares[i] == store.cardKey,
                today: squares[i] == next,
                onTap: store.started ? null : () => widget.onSquare(squares[i]),
              ),
            ),
          Positioned.fill(
            child: IgnorePointer(
              child: ValueListenableBuilder<double>(
                valueListenable: widget.position ?? _still,
                builder: (context, pos, _) => _fill(p, squares, pos),
              ),
            ),
          ),
        ],
      ),
    );
    if (scrolls) {
      final open = squares.indexOf(store.cardKey);
      WidgetsBinding.instance.addPostFrameCallback((_) => _follow(open));
    }
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: SizedBox(
        key: const ValueKey('day-grid'),
        width: DayGrid.width,
        height: height,
        child: Stack(
          children: [
            if (tab) ...[
              Positioned.fill(child: ColoredBox(color: p.bg)),
              // The tab's border joins the card panel's top border.
              Positioned(left: 0, right: 0, top: 0, height: DayGrid.border, child: ColoredBox(color: p.ink)),
              Positioned(left: 0, top: 0, bottom: row, width: DayGrid.border, child: ColoredBox(color: p.ink)),
            ],
            Positioned(
              left: DayGrid.border + DayGrid.inset,
              right: DayGrid.end,
              top: tab ? DayGrid._top : (row - content) / 2,
              bottom: tab ? 0 : null,
              child: scrolls ? SingleChildScrollView(controller: _scroll, child: grid) : grid,
            ),
          ],
        ),
      ),
    );
  }
}

/// One day square (D475): filled when its page shows, a lime border on
/// today's (D657), "+" for + NEW WORKOUT. Its tap zone is its grid step.
class _DaySquare extends StatelessWidget {
  const _DaySquare({super.key, required this.label, required this.plus, required this.on, required this.today, required this.onTap});

  final String label;
  final bool plus, on, today;
  final VoidCallback? onTap;

  static const size = 18.0, slot = 22.0;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final square = Container(
      key: on ? const ValueKey('square-on') : null,
      width: size,
      height: size,
      alignment: Alignment.center,
      // The fill is the grid's one moving square (D502), drawn over this one.
      decoration: BoxDecoration(border: Border.all(color: today ? p.lime : p.ink, width: 2)),
      // Drawn, not a letter: it stays in the middle at every text size.
      child: plus ? CustomPaint(size: const Size.square(10), painter: _PlusPainter(p.ink)) : null,
    );
    return Semantics(
      container: true,
      button: onTap != null,
      selected: on,
      label: today ? '$label, ${t('day.today')}' : label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: slot,
          height: slot,
          child: Center(child: today ? KeyedSubtree(key: const ValueKey('square-today'), child: square) : square),
        ),
      ),
    );
  }
}

class _PlusPainter extends CustomPainter {
  _PlusPainter(this.color, {this.center});

  final Color color;

  /// Where the "+" is; null: the middle.
  final Offset? center;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final c = center ?? size.center(Offset.zero);
    final arm = center == null ? size.width : 10.0;
    canvas.drawRect(Rect.fromCenter(center: c, width: arm, height: 2), paint);
    canvas.drawRect(Rect.fromCenter(center: c, width: 2, height: arm), paint);
  }

  @override
  bool shouldRepaint(_PlusPainter old) => old.color != color || old.center != center;
}

/// A day name in the Day rail (D536): on one or two lines at the title size,
/// then smaller until it fits. It is never cut: no word is broken and no
/// line is left out. It takes the width it is given.
class RailDayName extends StatelessWidget {
  const RailDayName(this.name, {super.key});

  final String name;

  static const _size = 21.0, _least = 4.0;

  /// The largest size from 21 down at which [name] fits [width] in two lines.
  static double fit(String name, double width, TextScaler scaler) {
    for (var size = _size; size > _least; size -= 1) {
      final painter = TextPainter(
        text: TextSpan(text: name, style: display(size, const Color(0xFF000000))),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 2,
      )..layout(maxWidth: width);
      final fits = !painter.didExceedMaxLines && painter.minIntrinsicWidth <= width;
      painter.dispose();
      if (fits) return size;
    }
    return _least;
  }

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: LayoutBuilder(builder: (context, box) {
          final p = Pal.of(context);
          final size = fit(name, box.maxWidth, MediaQuery.textScalerOf(context));
          return Text(
            name,
            maxLines: 2,
            style: display(size, p.ink).copyWith(shadows: [Shadow(offset: const Offset(2, 2), color: p.orange)]),
          );
        }),
      );
}
