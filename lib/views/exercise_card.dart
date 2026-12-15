// One exercise of the Home list (D235, D441), on its own bordered card with a
// shadow (D476): the variant's full name as the title (D490) and the x / y
// counter on one line, then its set rows and + ONE MORE SET. The title
// has a REMOVE action for screen readers (D484).
// LAST TIME and the best are in HISTORY (D239), not here. Numbers only: no
// tags, no HARD badge (D189, D192).

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../i18n.dart';
import '../pumplex.dart';
import '../store.dart';
import 'set_log.dart';
import 'set_rows.dart';

/// The card of exercise [entry], keyed `section-<id>`, row [open] open. The
/// workout view holds which row is open and what a tap does.
class ExerciseCard extends StatelessWidget {
  ExerciseCard({
    required this.store,
    required this.entry,
    required this.open,
    required this.openKey,
    required this.addedKey,
    required this.onRemove,
    required this.onMore,
    required this.onTapDone,
    required this.onTapGhost,
    required this.onTrash,
    this.ids,
  }) : super(key: ValueKey('section-${entry.id}'));

  final LogStore store;
  final TodayEntry entry;

  /// The open row (0 = the first): the coming set, or a done row picked
  /// (a second tap lets go, D236); null: no row of this card is open.
  final int? open;

  /// The keys the list scrolls by (D444): of the open row, and of the row just
  /// added (null: none added here).
  final Key openKey;
  final Key? addedKey;

  /// REMOVE of the exercise (D479); null: it cannot go.
  final VoidCallback? onRemove;

  /// ONE MORE SET (D447).
  final VoidCallback onMore;

  /// A tap on done row i, on ghost row i, on its trash.
  final ValueChanged<int> onTapDone, onTapGhost, onTrash;

  /// The exercises of the page the card is on (null: the open day's).
  final List<String>? ids;

  static const titleHeight = 44.0;

  /// The room between two cards.
  static const gap = 12.0;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final ids = this.ids ?? store.todayIds;
    final remove = onRemove;
    // The rows have a fixed height: their numbers keep their size up to 1.3x.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Padding(
        // Room for the shadow at the right and under, and between two cards.
        padding: const EdgeInsets.fromLTRB(8, 0, 12, gap),
        child: Container(
          key: const ValueKey('exercise-card'),
          padding: const EdgeInsets.fromLTRB(5, 0, 5, 6),
          decoration: BoxDecoration(
            color: p.panel,
            border: Border.all(color: p.violet, width: 3),
            boxShadow: [BoxShadow(color: p.isLight ? p.ink : Colors.black, offset: const Offset(4, 4))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
            SizedBox(
              height: titleHeight,
              child: Row(
                children: [
                  // The exercise picked is the title (D75).
                  Expanded(
                    child: Semantics(
                      key: const ValueKey('exercise-title-actions'),
                      container: true,
                      customSemanticsActions:
                          remove == null ? null : {CustomSemanticsAction(label: t('today.removeYes')): remove},
                      child: Align(
                        key: const ValueKey('exercise-title-area'),
                        alignment: Alignment.centerLeft,
                        child: ShadowTitle(displayName(entry.exercise).toUpperCase(), textKey: const ValueKey('exercise-title'), size: 22, maxLines: 1, shadowColor: p.orange),
                      ),
                    ),
                  ),
                  Container(
                    key: const ValueKey('card-counter'),
                    constraints: const BoxConstraints(maxWidth: 150),
                    margin: const EdgeInsets.only(left: 6),
                    padding: const EdgeInsets.fromLTRB(7, 4, 7, 3),
                    color: kNight,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('${ids.indexOf(entry.id) + 1} / ${ids.length}', maxLines: 1, style: display(12, p.chalk).copyWith(letterSpacing: 1.1)),
                    ),
                  ),
                ],
              ),
            ),
              _ladder(),
            ],
          ),
        ),
      ),
    );
  }

  /// The set rows (D277).
  Widget _ladder() {
    final id = entry.id;
    final sets = store.setsToday(id);
    final logs = store.isWeighted(id);
    final rows = setRowsOf(store, id);
    // ONE MORE SET (D447): with a logged set, the open set on the last planned
    // row or every planned row logged.
    final next = store.openSet;
    final more = sets > 0 && (sets >= rows.length || (next?.id == id && next!.at == rows.length - 1));
    final open = this.open;
    final editing = open != null && open < sets ? open : null;
    return SetLadder(
      key: const ValueKey('mod-area'),
      rows: rows,
      open: open,
      openKey: open == null ? null : openKey,
      addedKey: addedKey,
      weighted: hasWeight(store, id),
      controls: !logs ? null : (number) => LogStrip(key: ValueKey('log-$id'), store: store, id: id, editing: editing, leading: number),
      onMore: more ? onMore : null,
      onTapDone: onTapDone,
      onTapGhost: onTapGhost,
      onTrash: onTrash,
    );
  }
}
