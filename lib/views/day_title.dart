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
/// progress on the left, a tap on them gives [onName] (null: off), and the
/// day squares on the right, a tap on one gives [onSquare] its page. From the
/// first set the squares only show (D448).
class DayTitleRow extends StatelessWidget {
  const DayTitleRow({
    super.key,
    required this.store,
    required this.onName,
    required this.onSquare,
    this.onToday,
    this.showToday = false,
    this.position,
    this.liftIndex,
    this.onMoveEarlier,
    this.onMoveLater,
    this.onRemove,
  });

  final LogStore store;
  final VoidCallback? onName;
  final ValueChanged<String> onSquare;

  /// The TODAY button (D497, D503): [showToday] has it on the row (a plan,
  /// not in a workout); a tap goes to today's page ([onToday]). Null on
  /// today's page: the button stays, greyed, and takes no tap.
  final VoidCallback? onToday;
  final bool showToday;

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

  /// [nameBlock], with the progress left out when [tight] and the name and
  /// the progress do not both fit the width they get.
  static Widget _block(Pal p, String name, String? progress,
          {required bool tight, required bool live, required Color progressColor}) =>
      !tight || progress == null
          ? nameBlock(p, name, progress, live: live, progressColor: progressColor)
          : LayoutBuilder(builder: (context, box) {
              final scaler = MediaQuery.textScalerOf(context);
              double width(String text, double size) => (TextPainter(
                    text: TextSpan(text: text, style: display(size, p.ink)),
                    textDirection: TextDirection.ltr,
                    textScaler: scaler,
                    maxLines: 1,
                  )..layout())
                      .width;
              final fits = width(name, 21) + 8 + width(progress, 14) <= box.maxWidth;
              return nameBlock(p, name, fits ? progress : null, live: live, progressColor: progressColor);
            });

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

  static final _still = ValueNotifier<double>(0);

  /// Where the fill is, in squares: the pages' place [pos] turned into the
  /// squares' places. At rest, or with no [position]: the open page's square.
  double? _fillAt(List<String> squares, double pos) {
    final pages = pagesOf(store);
    final at = pages.indexOf(store.cardKey);
    double? square(int page) {
      if (page < 0 || page >= pages.length) return null;
      final i = squares.indexOf(pages[page]);
      return i < 0 ? null : i.toDouble();
    }

    if (position == null || at < 0 || (pos - at).abs() < 0.001) {
      final i = squares.indexOf(store.cardKey);
      return i < 0 ? null : i.toDouble();
    }
    final lo = pos.floor(), hi = pos.ceil();
    final a = square(lo), b = square(hi);
    if (a == null || b == null) return a ?? b;
    return a + (b - a) * (pos - lo);
  }

  Widget _fill(Pal p, List<String> squares, double pos) {
    final at = _fillAt(squares, pos);
    if (at == null) return const SizedBox.shrink();
    final plus = squares.indexOf(LogStore.newKey);
    final left = at * _DaySquare.slot + (_DaySquare.slot - _DaySquare.size) / 2;
    return Stack(
      children: [
        Positioned(
          key: const ValueKey('square-fill'),
          left: left,
          top: (height - _DaySquare.size) / 2,
          width: _DaySquare.size,
          height: _DaySquare.size,
          child: Container(
            color: p.ink,
            // The "+" shows in the background colour where the fill is on it.
            child: plus < 0
                ? null
                : ClipRect(
                    child: CustomPaint(
                      painter: _PlusPainter(
                        p.bg,
                        center: Offset((plus + 0.5) * _DaySquare.slot - left, _DaySquare.size / 2),
                      ),
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _handle(Widget name) => liftIndex == null ? name : LiftHandle(axis: Axis.horizontal, index: liftIndex!, child: name);

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final name = openDayName(store);
    // The TODAY button takes room: the progress goes only when the name and
    // the progress do not both fit the width the name has (measured).
    final progress = openDayProgress(store);
    final tight = showToday;
    final open = _block(p, name, progress, tight: tight, live: true, progressColor: store.allTodayCardsHaveSets ? p.accentText(p.lime) : p.ink);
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
                                : _block(p, dayPageName(store, pages[i]).toUpperCase(), _peekProgress(pages[i]),
                                    tight: tight, live: false, progressColor: p.ink),
                          ),
                    ],
                  ),
                ),
              );
            },
          );
    final next = store.nextPlanDay?.id;
    final squares = daySquares(store);
    // The row is 44 dp high: its texts keep their size up to 1.3x.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Container(
        key: const ValueKey('day-title-row'),
        height: height,
        padding: const EdgeInsets.only(left: 10, right: 4),
        child: Row(
          children: [
            Expanded(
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
            const SizedBox(width: 6),
            if (showToday)
              Semantics(
                key: const ValueKey('today-button'),
                container: true,
                button: true,
                enabled: onToday != null,
                label: t('day.goToday'),
                excludeSemantics: true,
                onTap: onToday,
                child: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  // Never taller than the row, at any text size.
                  child: SizedBox(
                    height: height - 8,
                    child: MediaQuery.withClampedTextScaling(
                      maxScaleFactor: 1,
                      // Greyed on today's page (D503): BrutalButton's own off look.
                      child: FittedBox(fit: BoxFit.scaleDown, child: BrutalButton(small: true, onTap: onToday, child: Text(t('day.today')))),
                    ),
                  ),
                ),
              ),
            if (squares.isNotEmpty)
              _SquareStrip(
                // The TODAY button takes room: fewer whole squares then (5, a window no wider than 7 squares), so
                // the name keeps a readable width (D532).
                whole: showToday ? _SquareStrip.tightWhole : _SquareStrip.maxWhole,
                squares: squares,
                position: position ?? _still,
                fillAt: (pos) => _fillAt(squares, pos),
                square: (id) => _DaySquare(
                  key: ValueKey('day-sq-$id'),
                  label: dayPageName(store, id),
                  plus: id == LogStore.newKey,
                  on: id == store.cardKey,
                  today: id == next,
                  onTap: store.started ? null : () => onSquare(id),
                ),
                // The fill (D502): one, between the squares by the page's
                // place, so it follows the finger.
                fill: (pos) => _fill(p, squares, pos),
              ),
          ],
        ),
      ),
    );
  }
}

/// The row of day squares (D475, D532, D537). Up to 7 squares all show. With
/// more, a window of 7 whole squares shows, with half a square at each cut
/// edge; its start is kept here and moves with the page position, only when
/// the open square would leave it, and just enough ([railWindow]). The fill
/// sits in the same sliding row, so it and the window move together (D502).
class _SquareStrip extends StatefulWidget {
  const _SquareStrip({required this.whole, required this.squares, required this.position, required this.fillAt, required this.square, required this.fill});

  final int whole;
  final List<String> squares;
  final ValueListenable<double> position;
  final double? Function(double pos) fillAt;
  final Widget Function(String id) square;
  final Widget Function(double pos) fill;

  /// Squares that show whole at once, and the half of a square at each end.
  static const maxWhole = 7, tightWhole = 5;
  static const half = _DaySquare.slot / 2;

  @override
  State<_SquareStrip> createState() => _SquareStripState();
}

class _SquareStripState extends State<_SquareStrip> {
  double _start = 0;

  @override
  Widget build(BuildContext context) {
    final n = widget.squares.length;
    const slot = _DaySquare.slot;
    final windowed = n > _SquareStrip.maxWhole;
    final width = windowed ? widget.whole * slot + 2 * _SquareStrip.half : n * slot;
    return SizedBox(
      key: const ValueKey('square-window'),
      width: width,
      height: DayTitleRow.height,
      child: ValueListenableBuilder<double>(
        valueListenable: widget.position,
        builder: (context, pos, _) {
          var start = 0.0;
          if (windowed) {
            final fill = widget.fillAt(pos) ?? _start;
            _start = start = railWindow(_start, fill, whole: widget.whole).clamp(0.0, (n - widget.whole).toDouble());
          }
          // A half square sits left of the first whole one: the row shifts by it.
          final shift = windowed ? _SquareStrip.half - start * slot : 0.0;
          final first = windowed ? start.floor() - 1 : 0, last = windowed ? start.ceil() + widget.whole : n - 1;
          return ClipRect(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  key: const ValueKey('square-row'),
                  left: shift,
                  top: 0,
                  width: n * slot,
                  height: DayTitleRow.height,
                  child: Stack(
                    children: [
                      for (var i = first.clamp(0, n - 1); i <= last && i < n; i++)
                        Positioned(left: i * slot, top: 0, child: widget.square(widget.squares[i])),
                      Positioned.fill(child: IgnorePointer(child: widget.fill(pos))),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// One day square (D475): filled when its page shows, a lime outline on
/// today's, "+" for + NEW WORKOUT. Its tap zone is the row's height; it is
/// narrower than 44 dp so that seven fit (D486).
class _DaySquare extends StatelessWidget {
  const _DaySquare({super.key, required this.label, required this.plus, required this.on, required this.today, required this.onTap});

  final String label;
  final bool plus, on, today;
  final VoidCallback? onTap;

  static const size = 20.0, slot = 28.0;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final square = Container(
      key: on ? const ValueKey('square-on') : null,
      width: size,
      height: size,
      alignment: Alignment.center,
      // The fill is the row's one moving square (D502), drawn over this one.
      decoration: BoxDecoration(border: Border.all(color: p.ink, width: 2)),
      // Drawn, not a letter: it stays in the middle at every text size.
      child: plus ? CustomPaint(size: const Size.square(10), painter: _PlusPainter(p.ink)) : null,
    );
    return Semantics(
      container: true,
      button: onTap != null,
      selected: on,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: slot,
          height: DayTitleRow.height,
          child: Center(
            child: !today
                ? square
                : Container(
                    key: const ValueKey('square-today'),
                    padding: const EdgeInsets.all(1),
                    decoration: BoxDecoration(border: Border.all(color: p.accentText(p.lime), width: 3)),
                    child: square,
                  ),
          ),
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
