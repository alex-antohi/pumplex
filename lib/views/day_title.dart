// The day title row of the Home (D474, D475): the day's name and progress,
// whose tap opens the DAY sheet, and one square for each day page.

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import '../game/exercises.dart';
import '../game/plan.dart' show dayKindOf;
import '../i18n.dart';
import '../labels.dart';
import '../pumplex.dart';
import '../store.dart';
import 'day_pager.dart' show pagesOf;
import 'day_sheet.dart' show maxDayNameLength;
import 'lift.dart' show LiftHandle, LiftKind;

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

/// The pages that have a square (D475): the plan days in plan order, then
/// + NEW WORKOUT; with no plan LAST TIME and
/// + NEW WORKOUT, and none for the empty card alone.
List<String> daySquares(LogStore store) {
  final plan = store.plan;
  if (plan == null) return store.dayPages.length > 1 ? store.dayPages : const [];
  return [for (final d in plan.days) d.id, LogStore.newKey];
}

/// The start of the day squares window (in squares) that keeps the page
/// position [fill] in view among [whole] squares (D532, 7 at most).
double squareWindow(double start, double fill, {int whole = 7}) => start.clamp(fill - (whole - 1), fill).toDouble();

/// The 44 dp row between the scene and the list (D474): the day's name and
/// progress on the left, a tap on them gives [onName] (null: off), and the
/// day squares on the right, a tap on one gives [onSquare] its page. From the
/// first set the squares only show (D448).
class DayTitleRow extends StatelessWidget {
  const DayTitleRow({
    super.key,
    required this.store,
    required this.onName,
    this.onRename,
    required this.onSquare,
    this.position,
    this.liftIndex,
    this.onMoveEarlier,
    this.onMoveLater,
    this.onRemove,
  });

  final LogStore store;
  final VoidCallback? onName;

  /// A tap on the name of a plan day edits it in place (owner, 16 Dec 2026):
  /// the text field saves on done or when it loses focus; empty goes back to
  /// DAY n. Null: a tap does [onName].
  final ValueChanged<String>? onRename;
  final ValueChanged<String> onSquare;

  /// The place of the open day among the plan days, where it can lift (before
  /// the first set, on a plan day): a long press on the name lifts it (owner,
  /// 16 Dec 2026). Null: no lift, and a long press does what a tap does.
  final int? liftIndex;

  /// Screen readers: move the day, remove it (D484). Null: not offered.
  final VoidCallback? onMoveEarlier, onMoveLater, onRemove;

  /// Where the day pages are (D475): the name slides with its page while the
  /// finger moves them; the squares stay. Null: the open day's name only.
  final ValueListenable<double>? position;

  static const height = 44.0;

  /// A day's name. Only the open page's one has a key.
  static Widget nameBlock(Pal p, String name, {required bool live}) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: ShadowTitle(name, textKey: live ? const ValueKey('day-title') : null, size: 21, maxLines: 1, shadowColor: p.orange),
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

  Widget _fill(Pal p, _SquareLayout lay, List<String> squares, double pos) {
    final at = _fillAt(squares, pos);
    if (at == null) return const SizedBox.shrink();
    final plus = squares.indexOf(LogStore.newKey);
    final lo = at.floor(), hi = at.ceil(), f = at - lo;
    final left = lay.x(lo) + _DaySquare.inset + (lay.x(hi) - lay.x(lo)) * f;
    final width = lay.boxWidth(lo) + (lay.boxWidth(hi) - lay.boxWidth(lo)) * f;
    return Stack(
      children: [
        Positioned(
          key: const ValueKey('square-fill'),
          left: left,
          top: (height - _DaySquare.size) / 2,
          width: width,
          height: _DaySquare.size,
          // The "+" and the TODAY word show in the background colour where
          // the fill is on them.
          child: Container(
            color: p.ink,
            child: ClipRect(
              child: Stack(
                children: [
                  if (plus >= 0)
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _PlusPainter(p.bg, center: Offset(lay.x(plus) + _DaySquare.slot / 2 - left, _DaySquare.size / 2)),
                      ),
                    ),
                  if (lay.today >= 0)
                    Positioned(
                      left: lay.x(lay.today) + _DaySquare.inset - left,
                      width: lay.boxWidth(lay.today),
                      top: 0,
                      bottom: 0,
                      child: _TodayWord(color: p.bg),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _lift(Widget name) {
    final at = liftIndex;
    return at == null ? name : LiftHandle(kind: LiftKind.days, index: at, child: name);
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final name = openDayName(store);
    final open = nameBlock(p, name, live: true);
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
                                : nameBlock(p, dayPageName(store, pages[i]).toUpperCase(), live: false),
                          ),
                    ],
                  ),
                ),
              );
            },
          );
    final next = store.nextPlanDay?.id;
    final squares = daySquares(store);
    final lay = _SquareLayout(next == null ? -1 : squares.indexOf(next), _SquareLayout.extraFor(t('day.today')));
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
                label: [name, if (onName != null) t('day.edit')].join(', '),
                excludeSemantics: true,
                onTap: onName,
                customSemanticsActions: {
                  if (onMoveEarlier case final up?) CustomSemanticsAction(label: t('day.moveEarlier')): up,
                  if (onMoveLater case final down?) CustomSemanticsAction(label: t('day.moveLater')): down,
                  if (onRemove case final remove?) CustomSemanticsAction(label: t('today.removeYes')): remove,
                },
                child: _NameField(
                  rename: onRename,
                  start: store.plan?.dayById(store.cardKey)?.name?.trim() ?? '',
                  hint: name,
                  builder: (context, editing, begin, field) {
                    final tap = onRename == null ? onName : begin;
                    final box = GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: editing ? null : tap,
                      // Where the day cannot lift, a long press is a tap.
                      onLongPress: editing || liftIndex != null ? null : tap,
                      // The name sits in a box larger than itself, so it reads as a
                      // field that can be edited (owner, 16 Dec 2026).
                      child: SizedBox(
                        height: height,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Container(
                            key: const ValueKey('day-title-box'),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            alignment: Alignment.centerLeft,
                            decoration: BoxDecoration(color: p.panel, border: Border.all(color: p.ink, width: 2)),
                            child: editing ? field : title,
                          ),
                        ),
                      ),
                    );
                    return editing ? box : _lift(box);
                  },
                ),
              ),
            ),
            const SizedBox(width: 6),
            if (squares.isNotEmpty)
              _SquareStrip(
                whole: _SquareStrip.maxWhole,
                layout: lay,
                squares: squares,
                position: position ?? _still,
                fillAt: (pos) => _fillAt(squares, pos),
                square: (id, width) => _DaySquare(
                  key: ValueKey('day-sq-$id'),
                  width: width,
                  label: dayPageName(store, id),
                  plus: id == LogStore.newKey,
                  on: id == store.cardKey,
                  today: id == next,
                  onTap: store.started ? null : () => onSquare(id),
                ),
                // The fill (D502): one, between the squares by the page's
                // place, so it follows the finger.
                fill: (pos) => _fill(p, lay, squares, pos),
              ),
          ],
        ),
      ),
    );
  }
}

/// The day name as a text field in its box, while it is edited (owner, 16 Dec
/// 2026): a tap on the name ([begin]) opens it with the keyboard; done or a
/// lost focus saves it through [rename].
class _NameField extends StatefulWidget {
  const _NameField({required this.rename, required this.start, required this.hint, required this.builder});

  final ValueChanged<String>? rename;
  final String start, hint;
  final Widget Function(BuildContext context, bool editing, VoidCallback begin, Widget field) builder;

  @override
  State<_NameField> createState() => _NameFieldState();
}

class _NameFieldState extends State<_NameField> {
  final _focus = FocusNode();
  final _text = TextEditingController();
  bool _editing = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) _finish();
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    _text.dispose();
    super.dispose();
  }

  void _begin() {
    HapticFeedback.selectionClick();
    final start = widget.start.length > maxDayNameLength ? widget.start.substring(0, maxDayNameLength) : widget.start;
    _text.value = TextEditingValue(text: start, selection: TextSelection(baseOffset: 0, extentOffset: start.length));
    setState(() => _editing = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _editing) _focus.requestFocus();
    });
  }

  void _finish() {
    if (!_editing) return;
    final name = _text.text.trim();
    setState(() => _editing = false);
    widget.rename?.call(name);
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final field = TextField(
      key: const ValueKey('day-name-input'),
      controller: _text,
      focusNode: _focus,
      maxLines: 1,
      textCapitalization: TextCapitalization.characters,
      textInputAction: TextInputAction.done,
      inputFormatters: [
        LengthLimitingTextInputFormatter(maxDayNameLength),
        TextInputFormatter.withFunction((old, v) => v.copyWith(text: v.text.toUpperCase())),
      ],
      style: display(21, p.ink),
      cursorColor: p.orange,
      decoration: InputDecoration.collapsed(hintText: widget.hint, hintStyle: display(21, p.inkSoft)),
      onSubmitted: (_) => _finish(),
      onTapOutside: (_) => _focus.unfocus(),
    );
    return widget.builder(context, _editing, _begin, field);
  }
}

/// The row of day squares (D475, D532, D537). Up to 7 squares all show. With
/// more, a window of 7 whole squares shows, with half a square at each cut
/// edge; its start is kept here and moves with the page position, only when
/// the open square would leave it, and just enough ([squareWindow]). The fill
/// sits in the same sliding row, so it and the window move together (D502).
class _SquareStrip extends StatefulWidget {
  const _SquareStrip({required this.whole, required this.layout, required this.squares, required this.position, required this.fillAt, required this.square, required this.fill});

  final int whole;
  final _SquareLayout layout;
  final List<String> squares;
  final ValueListenable<double> position;
  final double? Function(double pos) fillAt;
  final Widget Function(String id, double width) square;
  final Widget Function(double pos) fill;

  /// Squares that show whole at once, and the half of a square at each end.
  static const maxWhole = 7;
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
    final lay = widget.layout;
    // With today's wider square the window shows one whole square less (D691).
    final whole = windowed && lay.today >= 0 ? widget.whole - 1 : widget.whole;
    final width = (windowed ? whole * slot + 2 * _SquareStrip.half : n * slot) + lay.reserved;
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
            _start = start = squareWindow(_start, fill, whole: whole).clamp(0.0, (n - whole).toDouble());
          }
          // A half square sits left of the first whole one: the row shifts by it.
          final shift = windowed ? _SquareStrip.half - lay.x(start) : 0.0;
          final first = windowed ? start.floor() - 1 : 0, last = windowed ? start.ceil() + whole + 1 : n - 1;
          return ClipRect(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  key: const ValueKey('square-row'),
                  left: shift,
                  top: 0,
                  width: lay.total(n),
                  height: DayTitleRow.height,
                  child: Stack(
                    children: [
                      for (var i = first.clamp(0, n - 1); i <= last && i < n; i++)
                        Positioned(left: lay.x(i.toDouble()), top: 0, child: widget.square(widget.squares[i], lay.width(i))),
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

/// Where the squares stand (D675): one slot each, and today's one wider, a
/// rectangle with the word TODAY (D691). [today] is its index, -1 for none.
class _SquareLayout {
  const _SquareLayout(this.today, this.extra);

  final int today;
  final double extra;

  /// The extra width for a word: short words (ro AZI) need less.
  static double extraFor(String word) => word.length > 3 ? 32 : 14;

  /// The width kept for the wider square, in or out of view.
  double get reserved => today < 0 ? 0 : extra;

  /// The left of square [i] (a fraction between two squares allowed).
  double x(num i) => i * _DaySquare.slot + (today < 0 ? 0 : extra * (i - today).clamp(0, 1));

  /// The width of square [i]'s tap zone.
  double width(int i) => _DaySquare.slot + (i == today ? extra : 0);

  /// The width of its drawn box.
  double boxWidth(int i) => width(i) - 2 * _DaySquare.inset;

  double total(int n) => n * _DaySquare.slot + reserved;
}

/// The word TODAY (ro AZI) in the middle of today's square.
class _TodayWord extends StatelessWidget {
  const _TodayWord({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: FittedBox(fit: BoxFit.scaleDown, child: Text(t('day.today'), maxLines: 1, style: display(12, color))),
        ),
      );
}

/// One day square (D475): filled when its page shows, "+" for + NEW WORKOUT.
/// Today's is wider, with a lime outline and the word TODAY (D691; the quiet
/// today mark of D658, a tap on it goes to today's page). Its tap zone is the
/// row's height; the box is narrower than 44 dp so that seven fit (D486).
class _DaySquare extends StatelessWidget {
  const _DaySquare({super.key, required this.label, required this.width, required this.plus, required this.on, required this.today, required this.onTap});

  final String label;
  final double width;
  final bool plus, on, today;
  final VoidCallback? onTap;

  static const size = 20.0, slot = 28.0, inset = 4.0;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final square = Container(
      key: on ? const ValueKey('square-on') : null,
      width: width - 2 * inset,
      height: size,
      alignment: Alignment.center,
      // The fill is the row's one moving square (D502), drawn over this one.
      decoration: BoxDecoration(border: Border.all(color: p.ink, width: 2)),
      // Drawn, not a letter: it stays in the middle at every text size.
      child: plus
          ? CustomPaint(size: const Size.square(10), painter: _PlusPainter(p.ink))
          : today
              ? _TodayWord(color: p.ink)
              : null,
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
          width: width,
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
