// HOME's day ladder (D272): every day in a fixed order; the open one is a
// full quest card, the others thin rows (the ghost rows' look, ThinRow). A
// tap on a row opens it in place. The ladder scrolls when the days do not
// fit, as little as keeps the open card in view.

import 'dart:math';

import 'package:flutter/material.dart';

import '../i18n.dart';
import '../pumplex.dart';
import 'set_rows.dart' show ThinRow;

/// One day of the ladder: its row's [name] and [meta] (moves, last date);
/// [today] is the plan pointer's day, with the TODAY tag.
typedef DayRow = ({String id, String name, String? meta, bool today});

/// A day row's height and the gap under each entry.
const dayRowHeight = 44.0, dayRowGap = 3.0;

/// The least height of the open card: the title, a few moves and its button.
/// It grows with the text size. With more rows than that leaves room for, the
/// ladder scrolls.
const _cardLeast = 215.0;

class DayLadder extends StatefulWidget {
  const DayLadder({super.key, required this.rows, required this.open, required this.card, required this.onOpen});

  /// Every day, the open one too.
  final List<DayRow> rows;

  /// The open day's id; [card] shows in its place.
  final String open;
  final Widget card;
  final ValueChanged<String> onOpen;

  @override
  State<DayLadder> createState() => _DayLadderState();
}

class _DayLadderState extends State<DayLadder> {
  final _scroll = ScrollController();
  final _card = GlobalKey();

  /// The open day and the room at the last follow.
  Object? _seen;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// The open card in view, from the top of the ladder.
  void _follow() {
    final box = _card.currentContext?.findRenderObject();
    if (!_scroll.hasClients || box == null) return;
    _scroll.jumpTo(0);
    _scroll.position.ensureVisible(box, alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          final others = widget.rows.length - 1;
          final least = min(_cardLeast * MediaQuery.textScalerOf(context).scale(1), box.maxHeight - 2 * dayRowGap);
          final cardMost = max(least, box.maxHeight - others * (dayRowHeight + dayRowGap) - 2 * dayRowGap);
          final seen = (widget.open, box.maxHeight);
          if (seen != _seen) {
            _seen = seen;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _follow();
            });
          }
          return SingleChildScrollView(
            controller: _scroll,
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(8, dayRowGap, 8, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final r in widget.rows)
                  Padding(
                    padding: const EdgeInsets.only(bottom: dayRowGap),
                    child: r.id == widget.open
                        ? ConstrainedBox(
                            key: _card,
                            constraints: BoxConstraints(maxHeight: cardMost),
                            // Each day its own state: the move list starts at its top.
                            child: KeyedSubtree(key: ValueKey(widget.open), child: widget.card),
                          )
                        : _row(context, r),
                  ),
              ],
            ),
          );
        },
      );

  Widget _row(BuildContext context, DayRow r) {
    final p = Pal.of(context);
    final meta = r.meta;
    return ThinRow(
      boxKey: ValueKey('day-row-${r.id}'),
      height: dayRowHeight,
      onTap: () => widget.onOpen(r.id),
      // The row's height is fixed: the texts grow to 1.3x, as the set rows.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: Padding(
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
