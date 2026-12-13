// The days under the open card (D272, D375): thin rows in a fixed order (the
// ghost rows' look, ThinRow) and + NEW WORKOUT at the end (D388). A tap opens
// that day's draft; the rows go after the first set. They scroll when they do
// not fit.

import 'dart:math';

import 'package:flutter/material.dart';

import '../i18n.dart';
import '../pumplex.dart';
import 'set_rows.dart' show ThinRow;

/// One day: its row's [name] and [meta] (moves, last date, or EMPTY); [today]
/// is the plan pointer's day, with the TODAY tag.
typedef DayRow = ({String id, String name, String? meta, bool today});

/// A day row's height and the gap under each entry.
const dayRowHeight = 38.0, dayRowGap = 3.0;

/// The least height the card over the rows keeps: its title and the open set.
const _cardLeast = 148.0;

/// The height of [count] rows in a part [room] high: all of them, else what
/// the card leaves, at least one row.
double dayRowsHeight(int count, double room) =>
    min(count * (dayRowHeight + dayRowGap) + dayRowGap, max(dayRowHeight + 2 * dayRowGap, room - _cardLeast));

class DayRows extends StatelessWidget {
  const DayRows({super.key, required this.rows, required this.onOpen, this.onNew});

  final List<DayRow> rows;
  final ValueChanged<String> onOpen;

  /// + NEW WORKOUT; null: no such row.
  final VoidCallback? onNew;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(8, dayRowGap, 8, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final r in rows) Padding(padding: const EdgeInsets.only(bottom: dayRowGap), child: _row(context, r)),
            if (onNew case final add?)
              Padding(
                padding: const EdgeInsets.only(bottom: dayRowGap),
                child: ThinRow(
                  boxKey: const ValueKey('day-row-new'),
                  height: dayRowHeight,
                  onTap: add,
                  child: _fixed(Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('+ ${t('dialogue.new')}', maxLines: 1, style: display(15, Pal.of(context).ink)),
                    ),
                  )),
                ),
              ),
          ],
        ),
      );

  /// The row's height is fixed: the texts grow to 1.3x, as the set rows.
  static Widget _fixed(Widget child) => MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3, child: child);

  Widget _row(BuildContext context, DayRow r) {
    final p = Pal.of(context);
    final meta = r.meta;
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
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 140),
                child: Text(r.name.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: display(15, p.inkSoft)),
              ),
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
