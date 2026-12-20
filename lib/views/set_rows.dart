// The set rows of one exercise of the list (D277, D441), as in
// docs/tickets/rows-setup-sheets/set-rows-photo.jpg (owner, 20 Dec 2026): every
// row is always open: the set number, the WEIGHT box, "×", the REPS box and the
// CHECK. A tap on a box opens the keypad for that row; a tap on the check logs
// the set, a tap on a lit check un-logs it (its values stay). Planned values
// are grey, typed and logged ones white. Each row keeps its own planned value.
// ONE MORE SET ends the rows when it helps (D447). HISTORY is on the Buddy tap
// (D452).

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/model.dart';
import '../i18n.dart';
import '../pumplex.dart';
import '../store.dart';
import 'number_inputs.dart';
import 'set_log.dart' show kgText;

/// One row of the card: set [log] (done) or its planned values (a ghost).
typedef SetRow = ({SetLog log, bool done});

/// The rows of exercise [id]: the sets done today, then ghost rows up to the
/// planned count (D230, D235, D236).
List<SetRow> setRowsOf(LogStore store, String id) {
  final done = store.setLogs(id);
  final n = max(store.plannedSets(id), done.length);
  return [
    for (var k = 0; k < n; k++)
      k < done.length
          ? (log: done[k], done: true)
          : (log: store.plannedSetLog(id, k), done: false),
  ];
}

/// The weight of a row: "—" with no weight or 0 kg (a bodyweight move).
String rowKgText(SetLog l) => l.kg == null || l.kg == 0 ? '—' : kgText(l.kg);

/// A row's height (D442), the gap between two rows, the ONE MORE SET row, and
/// the open row's height (the inputs of D463 and the 3 dp frame).
const thinRowHeight = 44.0, setRowGap = 3.0, moreRowHeight = 44.0;

/// A set row (the photo): its height, and the size of its CHECK.
const setRowHeight = 54.0, checkSize = 46.0;

/// One thin row: [filled] is lime (a done set), else a dashed grey outline
/// (a planned one). HOME's closed days use the same look (ticket 07).
class ThinRow extends StatelessWidget {
  const ThinRow({
    super.key,
    this.boxKey,
    this.filled = false,
    this.height = thinRowHeight,
    this.label,
    this.onTap,
    required this.child,
  });

  /// The key of the row's box.
  final Key? boxKey;
  final bool filled;
  final double height;

  /// What a screen reader says for the whole row.
  final String? label;

  /// Null: the row takes no tap.
  final VoidCallback? onTap;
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
    if (!filled) {
      row = CustomPaint(
        foregroundPainter: DashedBorder(
          p.inkSoft.withValues(alpha: 0.6),
          width: 2,
        ),
        child: row,
      );
    }
    return _RowTouch(label: label, onTap: onTap, child: row);
  }
}

/// A row's tap, for the thumb and the screen reader.
class _RowTouch extends StatelessWidget {
  const _RowTouch({this.label, this.onTap, required this.child});

  final String? label;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tap = onTap;
    return Semantics(
      label: label,
      button: tap != null,
      excludeSemantics: label != null,
      onTap: tap,
      child: tap == null
          ? child
          : GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticFeedback.selectionClick();
                tap();
              },
              child: child,
            ),
    );
  }
}

/// The rows of one exercise, top to bottom. Every row is open: [onBox] (row,
/// weight?) opens the keypad on one of its values, [onCheck] logs the row or,
/// on a logged row, un-logs it. Both null: a copy of the list (held card,
/// peek) that takes no tap. [open] is the row the list scrolls to ([openKey]);
/// ONE MORE SET ([onMore]) ends the rows. No scroll of its own: the whole list
/// scrolls (D441).
class SetLadder extends StatelessWidget {
  const SetLadder({
    super.key,
    required this.rows,
    this.open,
    this.weighted = true,
    this.cardio = false,
    this.onBox,
    this.onCheck,
    this.onRow,
    this.onMore,
    this.openKey,
    this.addedKey,
  });

  final List<SetRow> rows;
  final int? open;

  /// The WEIGHT box is on; false: a bodyweight move, its box shows "—" and is off.
  final bool weighted;

  /// Cardio: a row is its number and its check only.
  final bool cardio;
  final void Function(int row, bool kg)? onBox;
  final ValueChanged<int>? onCheck;

  /// A tap on a row outside its boxes and check: that exercise is the one the
  /// list is on (D443); nothing is logged or typed.
  final ValueChanged<int>? onRow;
  final VoidCallback? onMore;

  /// The open row, and the last row right after ONE MORE SET added it, for
  /// the list to show them (D444).
  final Key? openKey, addedKey;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('set-rows'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) const SizedBox(height: setRowGap),
          _wrap(i, _row(context, i)),
        ],
        if (onMore case final more?) ...[
          if (rows.isNotEmpty) const SizedBox(height: setRowGap),
          _moreRow(context, more),
        ],
      ],
    );
  }

  Widget _wrap(int i, Widget row) {
    if (i == open) {
      row = KeyedSubtree(
        key: const ValueKey('open-set'),
        child: KeyedSubtree(key: openKey, child: row),
      );
    }
    if (i == rows.length - 1 && addedKey != null) {
      row = KeyedSubtree(key: addedKey, child: row);
    }
    return row;
  }

  String _label(int i) {
    final r = rows[i];
    if (cardio) {
      return t(r.done ? 'card.rowOnCardio' : 'card.rowOffCardio', {'n': i + 1});
    }
    final reps = r.log.reps == null ? '—' : '${r.log.reps}';
    return t(r.done ? 'card.rowOn' : 'card.rowOff', {
      'n': i + 1,
      'kg': rowKgText(r.log),
      'reps': reps,
      'unit': repsUnit(r.log.reps).toLowerCase(),
    });
  }

  /// One row: number, WEIGHT box, "×", REPS box, CHECK.
  Widget _row(BuildContext context, int i) {
    final p = Pal.of(context);
    final r = rows[i];
    final box = onBox;
    Widget value(bool kg) {
      final off = kg && !weighted;
      final typed = r.done || (kg ? r.log.kgTyped : r.log.repsTyped);
      Widget number = NumberValue(
            key: ValueKey(kg ? 'set-kg-$i' : 'set-reps-$i'),
            numberKey: ValueKey(kg ? 'set-row-kg-$i' : 'set-row-reps-$i'),
            value: kg
                ? rowKgText(r.log)
                : (r.log.reps == null ? '—' : '${r.log.reps}'),
            unit: '',
            typed: typed,
            fill: p.panel2,
            border: p.ink,
            ink: p.ink,
            softInk: p.inkQuiet,
            height: setRowHeight - 6,
            size: 24,
            onTap: off || box == null ? null : () => box(i, kg),
      );
      // A greyed weight box takes its tap: no keypad, no row tap.
      if (off) number = GestureDetector(behavior: HitTestBehavior.opaque, onTap: () {}, child: number);
      return Expanded(child: Opacity(opacity: off ? 0.35 : 1, child: number));
    }

    final check = onCheck;
    return Semantics(
      key: ValueKey('set-row-$i'),
      container: true,
      explicitChildNodes: true,
      label: _label(i),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onRow == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onRow!(i);
              },
        child: SizedBox(
          height: setRowHeight,
          child: Row(
            children: [
              SizedBox(
                width: 30,
                child: ExcludeSemantics(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${i + 1}',
                        style: display(24, p.pink).copyWith(height: 1),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              if (cardio)
                const Spacer()
              else ...[
                value(true),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: ExcludeSemantics(
                    child: Text(
                      '×',
                      style: display(20, p.ink).copyWith(height: 1),
                    ),
                  ),
                ),
                value(false),
              ],
              const SizedBox(width: 10),
              _check(context, i, check),
            ],
          ),
        ),
      ),
    );
  }

  /// The CHECK: lime with a dark check mark when the set is logged, else dark
  /// with a dim one. A tap logs it or, lit, un-logs it.
  Widget _check(BuildContext context, int i, ValueChanged<int>? onCheck) {
    final p = Pal.of(context);
    final done = rows[i].done;
    return Semantics(
      button: true,
      label: t(done ? 'a11y.unlogSet' : 'a11y.logSet'),
      excludeSemantics: true,
      onTap: onCheck == null ? null : () => onCheck(i),
      child: Pressable(
        key: ValueKey('set-check-$i'),
        shift: 2,
        haptic: false,
        onTap: onCheck == null ? null : () => onCheck(i),
        child: Padding(
          padding: const EdgeInsets.only(right: 4, bottom: 4),
          child: Brutal(
            color: done ? p.lime : p.panel,
            shadow: p.ink,
            offset: 4,
            border: 3,
            duration: Duration.zero,
            child: SizedBox(
              width: checkSize - 4,
              height: checkSize - 4,
              child: Center(
                child: PxIcon(
                  'check',
                  size: 28,
                  color: done ? p.on : p.ink.withValues(alpha: 0.25),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// "+ ONE MORE SET" (D230, D277): one more planned row; nothing is logged.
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
          child: Text(
            label,
            maxLines: 1,
            style: display(
              14,
              Pal.of(context).ink,
            ).copyWith(letterSpacing: 0.5, height: 1),
          ),
        ),
      ),
    );
  }
}
