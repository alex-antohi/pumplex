// The numbers of the exercise card (lifting buddy ticket 04, D235): a dark
// LAST TIME / ALL-TIME BEST box and the set rows. A row fills only on DONE;
// the planned rows (up to the target, or past it after ONE MORE SET) are
// ghost rows with the planned values in grey. No ticks.

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/model.dart';
import '../i18n.dart';
import '../pumplex.dart';
import '../store.dart';
import 'set_log.dart' show kgText;

/// One row of the card: set [log] (done) or its planned values (a ghost).
typedef SetRow = ({SetLog log, bool done});

/// The rows of exercise [id]: the sets done today, then ghost rows up to
/// the planned count, and at least the coming set's row (D230, D235, D236).
List<SetRow> setRowsOf(LogStore store, String id) {
  final done = store.setLogs(id);
  // Always one row for the coming set (the mockup's): past the target too.
  final n = max(store.plannedSets(id), done.length + 1);
  return [for (var k = 0; k < n; k++) k < done.length ? (log: done[k], done: true) : (log: store.plannedSetLog(id, k), done: false)];
}

/// The weight of a row: "—" with no weight or 0 kg (a bodyweight move).
String rowKgText(SetLog l) => l.kg == null || l.kg == 0 ? '—' : kgText(l.kg);

/// A set row's height, the gap between two columns, and the columns: three
/// rows on one line, so the usual target of 3 sets fits the least room.
const setRowHeight = 22.0, setColumnGap = 4.0, setColumns = 3;

/// The set rows in [setColumns] columns (sets 1 to 3 on the first line), in a box
/// with a chunky border and a hard shadow. [edit] is the row the weight
/// strip edits (a pink frame); a tap on a done row edits that set
/// ([onTapDone]). The box scrolls, and keeps the edited row in view.
class SetRowsBox extends StatefulWidget {
  const SetRowsBox({super.key, required this.rows, this.edit, this.onTapDone});

  final List<SetRow> rows;
  final int? edit;
  final ValueChanged<int>? onTapDone;

  @override
  State<SetRowsBox> createState() => _SetRowsBoxState();
}

class _SetRowsBoxState extends State<SetRowsBox> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// A row ONE MORE SET just added: shown once, then the edited row again.
  int? _added;

  /// The rows and the edited row at the last follow.
  Object? _seen;

  @override
  void didUpdateWidget(SetRowsBox old) {
    super.didUpdateWidget(old);
    final rows = widget.rows;
    if (rows.length > old.rows.length && !rows.last.done) _added = rows.length - 1;
  }

  /// The line of the row just added, else the edited row (else the first
  /// ghost), in view.
  void _follow(double view) {
    if (!_scroll.hasClients) return;
    final rows = widget.rows;
    final focus = _added ?? widget.edit ?? rows.indexWhere((r) => !r.done).clamp(0, max(0, rows.length - 1));
    _added = null;
    final line = focus ~/ setColumns;
    final top = line * setRowHeight, bottom = top + setRowHeight;
    final at = _scroll.offset;
    final to = top < at ? top : (bottom > at + view ? bottom - view : at);
    if (to != at) _scroll.jumpTo(to.clamp(0.0, _scroll.position.maxScrollExtent));
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final rows = widget.rows;
    // Whole lines only: a line cut in half looks broken. The edited row
    // scrolls into view, and the rest of the room stays empty under the box.
    return LayoutBuilder(
      builder: (context, room) {
        final lines = max(1, ((room.maxHeight - 9) / setRowHeight).floor());
        return Align(
          alignment: Alignment.topCenter,
          child: SizedBox(height: lines * setRowHeight + 9, child: _box(p, rows)),
        );
      },
    );
  }

  Widget _box(Pal p, List<SetRow> rows) {
    return Container(
      key: const ValueKey('set-rows'),
      margin: const EdgeInsets.only(right: 3, bottom: 3), // the shadow
      decoration: BoxDecoration(
        color: p.panel,
        border: Border.all(color: p.ink, width: 3),
        boxShadow: [BoxShadow(color: p.ink, offset: const Offset(3, 3))],
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          // Follow only when the rows or the edited row change: a scroll by
          // hand stays until then.
          final seen = (widget.edit, widget.rows.length, widget.rows.where((r) => r.done).length, box.maxHeight);
          if (seen != _seen || _added != null) {
            _seen = seen;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _follow(box.maxHeight);
            });
          }
          return SingleChildScrollView(
            controller: _scroll,
            physics: const ClampingScrollPhysics(),
            child: Column(
              children: [
                for (var line = 0; line * setColumns < rows.length; line++)
                  SizedBox(
                    height: setRowHeight,
                    child: Row(
                      children: [
                        for (var c = 0; c < setColumns; c++) ...[
                          if (c > 0) Container(width: setColumnGap, color: p.ink.withValues(alpha: 0.12)),
                          Expanded(child: line * setColumns + c < rows.length ? _cell(context, p, line * setColumns + c) : const SizedBox()),
                        ],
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

  Widget _cell(BuildContext context, Pal p, int i) {
    final r = widget.rows[i];
    final edited = widget.edit == i;
    // A done set with carried values (not typed) is muted, as the strip
    // shows it (D84); typed values and ghost rows as they are.
    final fg = r.done ? (r.log.kgTyped || r.log.repsTyped || r.log.isEmpty ? p.on : p.onSoft) : p.inkSoft;
    final num = display(13, r.done ? p.lime : p.inkSoft);
    final val = mono(12, fg).copyWith(height: 1);
    final reps = r.log.reps == null ? '—' : '${r.log.reps}';
    final cell = Container(
      key: ValueKey('set-row-$i'),
      decoration: BoxDecoration(
        color: r.done ? p.lime : p.ink.withValues(alpha: 0.05),
        border: Border(top: BorderSide(color: p.ink.withValues(alpha: 0.12), width: 1)),
      ),
      foregroundDecoration: edited ? BoxDecoration(border: Border.all(color: p.pink, width: 2)) : null,
      child: Row(
        children: [
          Container(
            width: 20,
            alignment: Alignment.center,
            color: r.done ? kNight : null,
            child: Text('${i + 1}', style: num),
          ),
          Expanded(
            child: Text(rowKgText(r.log), key: ValueKey('set-row-kg-$i'), textAlign: TextAlign.end, maxLines: 1, style: val),
          ),
          SizedBox(
            width: 12,
            child: Text(
              '×',
              textAlign: TextAlign.center,
              style: val.copyWith(color: fg.withValues(alpha: fg.a * 0.6)),
            ),
          ),
          Expanded(
            child: Text(reps, key: ValueKey('set-row-reps-$i'), maxLines: 1, style: val),
          ),
        ],
      ),
    );
    final label = t(r.done ? 'card.rowDone' : 'card.rowPlanned', {'n': i + 1, 'kg': rowKgText(r.log), 'reps': reps});
    if (!r.done || widget.onTapDone == null) return Semantics(label: label, excludeSemantics: true, child: cell);
    return Semantics(
      label: label,
      button: true,
      selected: edited,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onTapDone!(i);
        },
        child: cell,
      ),
    );
  }
}

/// The dark LAST TIME / ALL-TIME BEST box (D235, D111): the date and every
/// set of the last day, and the best set ever. "—" where there is none.
class LastBestBox extends StatelessWidget {
  const LastBestBox({super.key, required this.lastDate, required this.lastSets, required this.best});

  /// "19 NOV" and "60×5 · 60×5"; null with no last day.
  final String? lastDate, lastSets;

  /// "65×5"; null with no set that has values.
  final String? best;

  /// The box's height with its shadow room at text scale [scaler]: the
  /// taller of the label and the value line, padding, borders, the shadow.
  static double heightFor(TextScaler scaler) => max(scaler.scale(10.5), scaler.scale(11) * 1.1) + 6 + 6 + 3;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final k = display(10.5, p.lime).copyWith(letterSpacing: 1.1);
    final v = mono(11, p.onNight).copyWith(height: 1.1);
    final soft = mono(10, p.onNight.withValues(alpha: 0.7)).copyWith(height: 1.1);
    return Container(
      key: const ValueKey('last-best'),
      margin: const EdgeInsets.only(right: 3, bottom: 3),
      padding: const EdgeInsets.fromLTRB(7, 3, 7, 3),
      decoration: BoxDecoration(
        color: kNight,
        border: Border.all(color: const Color(0xFF0C0816), width: 3),
        boxShadow: [BoxShadow(color: p.pink, offset: const Offset(3, 3))],
      ),
      // The labels and the best set shrink (never cut) when the line is
      // short (large fonts): the best set takes at most 45 % of the line,
      // the LAST TIME label and date 40 %; the last day's sets scroll.
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          Widget fit(double max, Alignment a, List<Widget> children) => ConstrainedBox(
            constraints: BoxConstraints(maxWidth: max),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: a,
              child: Row(mainAxisSize: MainAxisSize.min, children: children),
            ),
          );
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              fit(w * 0.4, Alignment.centerLeft, [
                Text(t('card.lastTime'), style: k),
                if (lastDate != null) ...[const SizedBox(width: 6), Text(lastDate!, key: const ValueKey('last-time-label'), maxLines: 1, style: soft)],
              ]),
              const SizedBox(width: 6),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, room) {
                    final text = lastSets ?? '—';
                    final scroll = SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Text(text, key: lastSets == null ? null : const ValueKey('last-time-sets'), maxLines: 1, softWrap: false, style: v),
                    );
                    final scaler = MediaQuery.textScalerOf(context);
                    final width = (TextPainter(text: TextSpan(text: text, style: v), textDirection: TextDirection.ltr, textScaler: scaler, maxLines: 1)..layout()).width;
                    if (width <= room.maxWidth) return scroll;
                    // Longer than the room: fade the right edge so the cut shows (it scrolls).
                    return ShaderMask(
                      key: const ValueKey('past-sets-fade'),
                      blendMode: BlendMode.dstIn,
                      shaderCallback: (r) => const LinearGradient(colors: [Colors.white, Colors.white, Colors.transparent], stops: [0, 0.85, 1]).createShader(r),
                      child: scroll,
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              fit(w * 0.45, Alignment.centerRight, [
                Text(t('card.best'), style: k),
                const SizedBox(width: 6),
                Text(best ?? '—', key: best == null ? null : const ValueKey('all-time-best'), maxLines: 1, style: v),
              ]),
            ],
          );
        },
      ),
    );
  }
}
