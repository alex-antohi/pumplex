// One exercise of the Home list (D235, D441): the exercise as the title, the
// x / y counter and the EDIT pencil (D191) on one line, then its set rows.
// LAST TIME and the best are in HISTORY (D239), not here. Numbers only: no
// tags, no HARD badge (D189, D192).

import 'package:flutter/material.dart';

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
    required this.onEdit,
    required this.onMore,
    required this.onTapDone,
    required this.onTapGhost,
    required this.onTrash,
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

  /// The EDIT pencil (D191). Not shown on the CHALK preview and off the plan.
  final VoidCallback onEdit;

  /// ONE MORE SET (D447).
  final VoidCallback onMore;

  /// A tap on done row i, on ghost row i, on its trash.
  final ValueChanged<int> onTapDone, onTapGhost, onTrash;

  static const titleHeight = 44.0;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final ids = store.todayIds;
    final at = ids.indexOf(entry.id);
    // The CHALK preview (not in Today): a thin line on top (D82).
    final preview = at < 0;
    // Out of the plan day (D423): the mark, and no EDIT.
    final off = store.isOffPlan(entry.id);
    final counter = preview || off ? null : '${at + 1} / ${ids.length}';
    Widget tag(Key key, String text) => Container(
          key: key,
          constraints: const BoxConstraints(maxWidth: 150),
          margin: const EdgeInsets.only(left: 6),
          padding: const EdgeInsets.fromLTRB(7, 4, 7, 3),
          color: kNight,
          child: FittedBox(fit: BoxFit.scaleDown, child: Text(text, maxLines: 1, style: display(12, p.chalk).copyWith(letterSpacing: 1.1))),
        );
    // The rows have a fixed height: their numbers keep their size up to 1.3x.
    final card = MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 9, 3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: titleHeight,
              child: Row(
                children: [
                  // The exercise picked is the title (D75).
                  Expanded(
                    child: Align(
                      key: const ValueKey('exercise-title-area'),
                      alignment: Alignment.centerLeft,
                      child: ShadowTitle(displayName(entry.exercise).toUpperCase(), textKey: const ValueKey('exercise-title'), size: 22, maxLines: 1, shadowColor: p.orange),
                    ),
                  ),
                  if (counter != null) tag(const ValueKey('card-counter'), counter),
                  // NOT IN THE PLAN (D423), in the counter's and the pencil's room.
                  if (off) tag(const ValueKey('card-off-plan'), t('today.offPlan')),
                  if (!preview && !off)
                    Semantics(
                      container: true,
                      button: true,
                      label: t('today.edit'),
                      excludeSemantics: true,
                      child: Pressable(
                        key: const ValueKey('today-edit'),
                        shift: 2,
                        haptic: false, // the workout view has its own
                        behavior: HitTestBehavior.opaque,
                        onTap: onEdit,
                        child: SizedBox(width: 44, height: 44, child: Center(child: PxIcon('edit', size: 20, color: p.ink))),
                      ),
                    ),
                ],
              ),
            ),
            _ladder(preview),
          ],
        ),
      ),
    );
    return !preview
        ? card
        : DecoratedBox(
            key: const ValueKey('suggested-line'),
            decoration: BoxDecoration(border: Border(top: BorderSide(color: p.ink.withValues(alpha: 0.35)))),
            child: card,
          );
  }

  /// The set rows (D277).
  Widget _ladder(bool preview) {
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
      onTapDone: preview ? null : onTapDone,
      onTapGhost: onTapGhost,
      onTrash: onTrash,
    );
  }
}
