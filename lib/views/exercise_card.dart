// One exercise of the Home list (D235, D441), on its own bordered card with a
// shadow (D476): the variant's full name as the title (D490) and the x / y
// counter on one line, then its set rows and + ONE MORE SET. The title
// lifts the card (D477) and has Move up, Move down and REMOVE actions for
// screen readers (D484).
// LAST TIME and the best are in HISTORY (D239), not here. Numbers only: no
// tags, no HARD badge (D189, D192).

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart' show HapticFeedback;

import '../i18n.dart';
import '../pumplex.dart';
import '../store.dart';
import 'lift.dart';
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
    this.liftIndex,
    this.onMoveUp,
    this.onMoveDown,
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

  /// The place of the card in the list: a long press on its title lifts it
  /// (D477). Null: it cannot be lifted (a peek).
  final int? liftIndex;

  /// Move up / Move down for screen readers (D484); null: there is no place.
  final VoidCallback? onMoveUp, onMoveDown;

  static const titleHeight = 44.0;

  /// The room between two cards.
  static const gap = 12.0;

  /// The room around a card for its shadow and between two cards.
  static const spacing = EdgeInsets.fromLTRB(8, 0, 12, gap);

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final ids = this.ids ?? store.todayIds;
    final remove = onRemove;
    // The rows have a fixed height: their numbers keep their size up to 1.3x.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: CardFrame(
          containerKey: const ValueKey('exercise-card'),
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
                        customSemanticsActions: {
                          if (onMoveUp case final up?) CustomSemanticsAction(label: t('today.moveUp')): up,
                          if (onMoveDown case final down?) CustomSemanticsAction(label: t('today.moveDown')): down,
                          if (remove != null) CustomSemanticsAction(label: t('today.removeYes')): remove,
                        },
                        child: _handle(
                          Align(
                            key: const ValueKey('exercise-title-area'),
                            alignment: Alignment.centerLeft,
                            child: _name(p),
                          ),
                        ),
                      ),
                    ),
                    _counter(p, ids),
                  ],
                ),
              ),
              _ladder(),
            ],
          ),
        ),
    );
  }

  Widget _handle(Widget title) => liftIndex == null ? title : LiftHandle(axis: Axis.vertical, index: liftIndex!, child: title);

  Widget _name(Pal p) => cardName(entry, p);

  Widget _counter(Pal p, List<String> ids) => cardCounter(entry, ids, p);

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

/// The frame of a card of the Home list (D476): the panel, the violet border,
/// the shadow, and the room around for the shadow and between two cards. The
/// exercise cards and the add card (D504) share it.
class CardFrame extends StatelessWidget {
  const CardFrame({super.key, this.containerKey, this.padding = const EdgeInsets.fromLTRB(5, 0, 5, 6), required this.child});

  final Key? containerKey;
  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Padding(
      padding: ExerciseCard.spacing,
      child: Container(
        key: containerKey,
        padding: padding,
        decoration: BoxDecoration(
          color: p.panel,
          border: Border.all(color: p.violet, width: 3),
          boxShadow: [BoxShadow(color: p.isLight ? p.ink : Colors.black, offset: const Offset(4, 4))],
        ),
        child: child,
      ),
    );
  }
}

/// The add card (D504): a card of the list with one line, TAP FOR NEW
/// EXERCISE; a tap gives [onTap] (CHALK). It is as tall as a card with a title
/// and one set row.
class AddExerciseCard extends StatelessWidget {
  const AddExerciseCard({super.key, required this.onTap});

  final VoidCallback onTap;

  /// A title row and a set row.
  static const height = ExerciseCard.titleHeight + 52;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final label = t('today.addCard');
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: CardFrame(
        padding: const EdgeInsets.all(5),
        child: Semantics(
          container: true,
          button: true,
          label: label,
          excludeSemantics: true,
          onTap: onTap,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            child: SizedBox(
              height: height - 16,
              child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: ShadowTitle(label, size: 22, maxLines: 1, shadowColor: p.orange))),
            ),
          ),
        ),
      ),
    );
  }
}

/// The title of a card.
Widget cardName(TodayEntry entry, Pal p) =>
    ShadowTitle(displayName(entry.exercise).toUpperCase(), textKey: const ValueKey('exercise-title'), size: 22, maxLines: 1, shadowColor: p.orange);

/// The "x / y" counter of a card.
Widget cardCounter(TodayEntry entry, List<String> ids, Pal p) => Container(
      key: const ValueKey('card-counter'),
      constraints: const BoxConstraints(maxWidth: 150),
      margin: const EdgeInsets.only(left: 6),
      padding: const EdgeInsets.fromLTRB(7, 4, 7, 3),
      color: kNight,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text('${ids.indexOf(entry.id) + 1} / ${ids.length}', maxLines: 1, style: display(12, p.chalk).copyWith(letterSpacing: 1.1)),
      ),
    );

/// The card as it floats while lifted (D477): its title, its first set row and
/// "..", which shrink away in the lift until only the title strip is left
/// (D498) and grow back on the drop. The lift engine draws the border and the shadow around it, and the
/// spacing of the list is not part of it.
class LiftedCardView extends StatelessWidget {
  const LiftedCardView({super.key, required this.store, required this.entry, required this.ids});

  final LogStore store;
  final TodayEntry entry;
  final List<String> ids;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final id = entry.id;
    final rows = setRowsOf(store, id);
    final t = LiftProgress.of(context) ?? 0;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Padding(
        key: const ValueKey('lifted-strip'),
        padding: EdgeInsets.fromLTRB(5, 0, 5, 6 * (1 - t)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: ExerciseCard.titleHeight,
              child: Align(alignment: Alignment.centerLeft, child: cardName(entry, p)),
            ),
            if (t < 1)
              ClipRect(
                child: Align(
                  alignment: Alignment.topCenter,
                  heightFactor: 1 - t,
                  child: Opacity(
                    opacity: 1 - t,
                    child: Column(children: [
                      SetLadder(rows: rows.take(1).toList(), weighted: hasWeight(store, id)),
                      Text('..', key: const ValueKey('lift-more'), textAlign: TextAlign.center, style: display(16, p.chalk)),
                    ]),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
