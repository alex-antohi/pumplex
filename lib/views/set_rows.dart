// The set rows of one exercise of the list (D277, D441): done rows lime above,
// ghost rows dashed below, 44 dp each (D442), and the one open row of the list
// in place with the controls in it (D443). A tap on a ghost row opens or
// copies it (D453), a hold on a done row removes it (D278). A row fills only
// on LOG SET; the planned rows (up to the target, or past it after ONE MORE
// SET) are ghost rows with the planned values in grey. The open row has the
// history line (last time and the best, D239); ONE MORE SET ends the rows.

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/model.dart';
import '../i18n.dart';
import '../pumplex.dart';
import '../store.dart';
import 'set_log.dart' show kgText, lastSetOf, stripRowHeight;

/// One row of the card: set [log] (done) or its planned values (a ghost).
typedef SetRow = ({SetLog log, bool done});

/// The rows of exercise [id]: the sets done today, then ghost rows up to the
/// planned count (D230, D235, D236).
List<SetRow> setRowsOf(LogStore store, String id) {
  final done = store.setLogs(id);
  final n = max(store.plannedSets(id), done.length);
  return [for (var k = 0; k < n; k++) k < done.length ? (log: done[k], done: true) : (log: store.plannedSetLog(id, k), done: false)];
}

/// The weight of a row: "—" with no weight or 0 kg (a bodyweight move).
String rowKgText(SetLog l) => l.kg == null || l.kg == 0 ? '—' : kgText(l.kg);

/// A row's height (D442), the gap between two rows, the history line, the ONE
/// MORE SET row, and the open row's height (the 88 dp controls of ticket 09,
/// the history line and the 3 dp frame).
const thinRowHeight = 44.0, setRowGap = 3.0, historyLineHeight = 28.0, moreRowHeight = 44.0, openRowHeight = stripRowHeight + historyLineHeight + 6;

/// "LAST 60 × 8 · HISTORY": last time's values for set [k] of exercise [id],
/// or "HISTORY" with none.
String historyText(LogStore store, String id, int k) {
  final l = lastSetOf(store, id, k);
  if (l == null) return t('dialogue.history');
  final kg = l.kg == null || l.kg == 0 ? null : kgText(l.kg);
  final last = switch (l.reps) {
    null => kg == null ? null : '$kg ${t('log.kg')}',
    final reps => kg == null ? '$reps ${t('log.reps')}' : '$kg × $reps',
  };
  return last == null ? t('dialogue.history') : t('card.historyLast', {'last': last});
}

/// The line under the open set's controls (D277): a tap asks the buddy for
/// the history (D239).
class HistoryLine extends StatelessWidget {
  const HistoryLine({super.key, required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    void tap() {
      HapticFeedback.selectionClick();
      onTap();
    }

    return Semantics(
      button: true,
      label: text,
      excludeSemantics: true,
      onTap: tap,
      child: GestureDetector(
        key: const ValueKey('set-history'),
        behavior: HitTestBehavior.opaque,
        onTap: tap,
        child: Container(
          height: historyLineHeight,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(border: Border(top: BorderSide(color: p.inkSoft.withValues(alpha: 0.6), width: 2))),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text('$text ›', maxLines: 1, style: mono(12, p.ink).copyWith(height: 1, fontWeight: FontWeight.bold)),
          ),
        ),
      ),
    );
  }
}

/// One thin row: [filled] is lime (a done set), else a dashed grey outline
/// (a planned one). HOME's closed days use the same look (ticket 07).
class ThinRow extends StatelessWidget {
  const ThinRow({super.key, this.boxKey, this.filled = false, this.height = thinRowHeight, this.label, this.onTap, this.onLongPress, required this.child});

  /// The key of the row's box.
  final Key? boxKey;
  final bool filled;
  final double height;

  /// What a screen reader says for the whole row.
  final String? label;

  /// Null: the row takes no tap.
  final VoidCallback? onTap;

  /// Null: the row takes no hold.
  final VoidCallback? onLongPress;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    Widget row = Container(
      key: boxKey,
      height: height,
      decoration: BoxDecoration(color: filled ? p.lime : null),
      child: child,
    );
    if (!filled) row = CustomPaint(foregroundPainter: DashedBorder(p.inkSoft.withValues(alpha: 0.6), width: 2), child: row);
    return _RowTouch(label: label, onTap: onTap, onLongPress: onLongPress, child: row);
  }
}

/// A row's touches, for the thumb and the screen reader: a tap, a hold.
class _RowTouch extends StatelessWidget {
  const _RowTouch({this.label, this.selected, this.onTap, this.onLongPress, required this.child});

  final String? label;
  final bool? selected;
  final VoidCallback? onTap, onLongPress;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tap = onTap, hold = onLongPress;
    return Semantics(
      label: label,
      button: tap != null,
      selected: selected,
      excludeSemantics: label != null,
      onTap: tap,
      onLongPress: hold,
      child: tap == null && hold == null
          ? child
          : GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: tap == null
                  ? null
                  : () {
                      HapticFeedback.selectionClick();
                      tap();
                    },
              onLongPress: hold == null
                  ? null
                  : () {
                      HapticFeedback.mediumImpact();
                      hold();
                    },
              child: child,
            ),
    );
  }
}

/// The rows of one exercise, top to bottom. Row [open] is the set the lifter
/// is on: with [controls] it is open in place (they get the row's number, their
/// left end). A tap on a done row opens it ([onTapDone]); a tap on the number
/// of an open done row lets it go. A tap on a ghost row opens or copies it
/// ([onTapGhost]); a hold on a done row asks to remove it ([onHoldDone]).
/// [history] is the history line of the open row (the [controls] place it
/// themselves). ONE MORE SET ([onMore]) ends the rows. No scroll of its own:
/// the whole list scrolls (D441).
class SetLadder extends StatelessWidget {
  const SetLadder({super.key, required this.rows, this.open, this.weighted = true, this.controls, this.onTapDone, this.onTapGhost, this.onHoldDone, this.history, this.onMore, this.openKey, this.moreKey});

  final List<SetRow> rows;
  final int? open;

  /// The rows show a weight; false: reps only (a bodyweight move).
  final bool weighted;

  /// The open row; null (cardio: nothing to set): every row stays thin.
  final Widget Function(Widget number)? controls;
  final ValueChanged<int>? onTapDone, onTapGhost, onHoldDone;
  final Widget? history;
  final VoidCallback? onMore;

  /// The open row and the ONE MORE SET row, for the list to show them (D444).
  final Key? openKey, moreKey;

  @override
  Widget build(BuildContext context) {
    final rows = this.rows;
    return Column(
      key: const ValueKey('set-rows'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) const SizedBox(height: setRowGap),
          if (i == open) _openRow(context, i) else _thin(context, i),
        ],
        if (onMore case final more?) ...[
          if (rows.isNotEmpty) const SizedBox(height: setRowGap),
          KeyedSubtree(key: moreKey, child: _moreRow(context, more)),
        ],
      ],
    );
  }

  /// The open row. A drag on it moves neither the list nor the day (D456).
  Widget _openRow(BuildContext context, int i) => KeyedSubtree(
        key: const ValueKey('open-set'),
        child: GestureDetector(
          key: openKey,
          excludeFromSemantics: true,
          onVerticalDragStart: (_) {},
          onHorizontalDragStart: (_) {},
          child: controls?.call(_number(context, i)) ?? _thin(context, i),
        ),
      );

  String _label(int i) {
    final r = rows[i];
    final reps = r.log.reps == null ? '—' : '${r.log.reps}';
    return t(r.done ? 'card.rowDone' : 'card.rowPlanned', {'n': i + 1, 'kg': rowKgText(r.log), 'reps': reps});
  }

  VoidCallback? _tap(int i) {
    final f = rows[i].done ? onTapDone : onTapGhost;
    return f == null ? null : () => f(i);
  }

  VoidCallback? _hold(int i) {
    final f = rows[i].done ? onHoldDone : null;
    return f == null ? null : () => f(i);
  }

  /// The number at the left of the open row: lime on a done set (a tap lets
  /// the set go), pink on the coming one.
  Widget _number(BuildContext context, int i) {
    final p = Pal.of(context);
    final done = rows[i].done;
    // The coming set is open: a tap on its number copies nothing.
    final tap = done ? _tap(i) : null;
    final box = Container(
      key: ValueKey('set-row-$i'),
      width: 44, // the close target (D100)
      alignment: Alignment.center,
      decoration: BoxDecoration(color: done ? p.lime : null),
      child: FittedBox(fit: BoxFit.scaleDown, child: Text('${i + 1}', style: display(22, done ? p.on : p.pink))),
    );
    return _RowTouch(label: _label(i), selected: true, onTap: tap, onLongPress: _hold(i), child: box);
  }

  /// "+ ONE MORE SET" (D230, D277): one more ghost row; nothing is logged.
  Widget _moreRow(BuildContext context, VoidCallback onMore) {
    final label = t('card.oneMore');
    return ThinRow(
      boxKey: const ValueKey('set-more'),
      height: moreRowHeight,
      label: label,
      onTap: onMore,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(label, maxLines: 1, style: display(14, Pal.of(context).ink).copyWith(letterSpacing: 0.5, height: 1)),
        ),
      ),
    );
  }

  Widget _thin(BuildContext context, int i) {
    final p = Pal.of(context);
    final r = rows[i];
    // A done set with carried values (not typed) is muted, as the dials show
    // it (D84); typed values and ghost rows as they are.
    final fg = r.done ? (r.log.kgTyped || r.log.repsTyped || r.log.isEmpty ? p.on : p.onSoft) : p.inkSoft;
    final val = mono(13, fg).copyWith(height: 1, fontWeight: FontWeight.bold);
    final reps = r.log.reps == null ? '—' : '${r.log.reps}';
    final row = ThinRow(
      boxKey: ValueKey('set-row-$i'),
      filled: r.done,
      label: _label(i),
      onTap: _tap(i),
      onLongPress: _hold(i),
      child: Row(
        children: [
          SizedBox(width: 26, child: Text('${i + 1}', textAlign: TextAlign.center, style: display(15, r.done ? p.on : p.inkSoft))),
          const SizedBox(width: 4),
          // The values shrink to fit, never cut (ticket 08 phone check).
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (weighted) ...[
                    Text(rowKgText(r.log), key: ValueKey('set-row-kg-$i'), maxLines: 1, softWrap: false, style: val),
                    Text(' ${t('log.kg')} × ', style: val),
                  ],
                  Text(reps, key: ValueKey('set-row-reps-$i'), maxLines: 1, softWrap: false, style: val),
                  if (!weighted) Text(' ${t('log.reps')}', style: val),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
    );
    // The current set with nothing to set (cardio): a pink frame.
    if (i != open) return row;
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(border: Border.all(color: p.pink, width: 3)),
      child: history == null
          ? row
          : Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [row, history!]),
    );
  }
}
