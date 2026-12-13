// The days under the open card (D272, D375): thin rows in a fixed order (the
// ghost rows' look, ThinRow) and + NEW WORKOUT at the end (D388). A tap opens
// that day's draft; the rows go after the first set. The last line stays put:
// + NEW WORKOUT, with LAST TIME (else the one-off picks) at its left. The
// days over it scroll when they do not fit.

import 'dart:math';

import 'package:flutter/material.dart';

import '../i18n.dart';
import '../pumplex.dart';
import '../store.dart' show LogStore;
import 'chalk.dart' show ChalkScroll;
import 'set_rows.dart' show ThinRow;

/// One day: its row's [name] and [meta] (moves, last date, or EMPTY); [today]
/// is the plan pointer's day, with the TODAY tag.
typedef DayRow = ({String id, String name, String? meta, bool today});

/// The right margin of the rows; the scroll bar stands in it.
const _barRoom = 8.0;

/// A day row's height and the gap under each line.
const dayRowHeight = 36.0, dayRowGap = 2.0;

/// The height of [lines] lines of rows.
double _linesHeight(int lines) => lines * (dayRowHeight + dayRowGap) + dayRowGap;

/// The row that shares the last line with + NEW WORKOUT: LAST TIME, else the
/// one-off picks; null: none.
DayRow? _partner(List<DayRow> rows) =>
    rows.where((r) => r.id == LogStore.lastKey).firstOrNull ?? rows.where((r) => r.id == LogStore.freeKey).firstOrNull;

/// The least height the rows take under a card: two lines.
final double dayRowsLeast = _linesHeight(2);

/// The height of [rows] (and + NEW WORKOUT when [add]) in a part [room] high
/// under a card that needs [cardLeast]: every line, else the whole lines the
/// card leaves, at least two (one day and the last line).
double dayRowsHeight(List<DayRow> rows, {required bool add, required double room, required double cardLeast}) {
  final lines = rows.length + (add && _partner(rows) == null ? 1 : 0);
  final fit = ((room - cardLeast - dayRowGap) / (dayRowHeight + dayRowGap)).floor();
  return _linesHeight(max(min(lines, 2), min(lines, fit)));
}

class DayRows extends StatelessWidget {
  const DayRows({super.key, required this.rows, required this.onOpen, this.onNew});

  final List<DayRow> rows;
  final ValueChanged<String> onOpen;

  /// + NEW WORKOUT; null: no such row.
  final VoidCallback? onNew;

  @override
  Widget build(BuildContext context) {
    final add = onNew;
    final partner = add == null ? null : _partner(rows);
    const pad = EdgeInsets.only(bottom: dayRowGap);
    return Padding(
      // The right margin is inside each line: the scroll bar stands in it.
      padding: const EdgeInsets.fromLTRB(8, dayRowGap, 0, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            // The scroll bar says that more days are under the edge (R5-2). It
            // takes the phone's insets as its own, and in a view a row high
            // that leaves nothing to paint, so they are removed (R6-1).
            child: MediaQuery.removePadding(
              context: context,
              removeTop: true,
              removeBottom: true,
              child: ChalkScroll(
                fade: false,
                minThumb: 12,
                builder: (controller) => SingleChildScrollView(
                  controller: controller,
                  physics: const ClampingScrollPhysics(),
                  padding: const EdgeInsets.only(right: _barRoom),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final r in rows)
                        if (r != partner) Padding(padding: pad, child: _row(context, r)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (add != null)
            Padding(
              padding: pad.copyWith(right: _barRoom),
              child: Row(
                children: [
                  if (partner != null) ...[
                    Expanded(flex: 3, child: _row(context, partner, half: true)),
                    const SizedBox(width: 4),
                  ],
                  Expanded(
                    flex: 2,
                    child: ThinRow(
                      boxKey: const ValueKey('day-row-new'),
                      height: dayRowHeight,
                      onTap: add,
                      child: _fixed(Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('+ ${t('dialogue.new')}', maxLines: 1, style: display(15, Pal.of(context).ink)),
                          ),
                        ),
                      )),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// The row's height is fixed: the texts grow to 1.3x, as the set rows.
  static Widget _fixed(Widget child) => MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3, child: child);

  /// Row [r]; [half]: at part of the width the meta goes under the name.
  Widget _row(BuildContext context, DayRow r, {bool half = false}) {
    final p = Pal.of(context);
    final meta = r.meta;
    final name = Text(r.name.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: display(half ? 13 : 15, p.inkSoft));
    if (half) {
      return ThinRow(
        boxKey: ValueKey('day-row-${r.id}'),
        height: dayRowHeight,
        onTap: () => onOpen(r.id),
        child: _fixed(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  name,
                  if (meta != null) Text(meta, maxLines: 1, style: mono(11, p.inkSoft)),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return ThinRow(
      boxKey: ValueKey('day-row-${r.id}'),
      height: dayRowHeight,
      onTap: () => onOpen(r.id),
      child: _fixed(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            children: [
              // At most this wide: the meta takes all the rest.
              ConstrainedBox(constraints: const BoxConstraints(maxWidth: 140), child: name),
              if (r.today) ...[
                const SizedBox(width: 8),
                Tag(t('buddy.hub.today'), bg: p.pink, fg: p.on, size: 10, angle: 0),
              ],
              const SizedBox(width: 8),
              // Shrinks to fit, never cut.
              Expanded(
                child: meta == null
                    ? const SizedBox.shrink()
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(meta, maxLines: 1, style: mono(11, p.inkSoft)),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
