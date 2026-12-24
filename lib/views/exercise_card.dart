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
    this.onBox,
    this.onCheck,
    this.onRow,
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

  /// A tap on the WEIGHT (true) or REPS box of row i; a tap on the check of
  /// row i (it logs the row or, lit, un-logs it). Null: a copy of the list
  /// (held card, peek) that takes no tap.
  final void Function(int row, bool kg)? onBox;
  final ValueChanged<int>? onCheck;

  /// A tap on row i outside its boxes and check: the card is the open one.
  final ValueChanged<int>? onRow;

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
    final remove = onRemove;
    // The exercise picked is the title (D75).
    return CardLayout(
      title: Semantics(
        key: const ValueKey('exercise-title-actions'),
        container: true,
        customSemanticsActions: {
          if (onMoveUp case final up?) CustomSemanticsAction(label: t('today.moveUp')): up,
          if (onMoveDown case final down?) CustomSemanticsAction(label: t('today.moveDown')): down,
          if (remove != null) CustomSemanticsAction(label: t('today.removeYes')): remove,
        },
        child: _handle(
          Row(
            children: [
              // The grip shows that the card moves; a drag on it lifts at once.
              if (liftIndex case final at?) LiftGrip(key: const ValueKey('exercise-grip'), index: at, height: titleHeight),
              Expanded(
                child: Align(
                  key: const ValueKey('exercise-title-area'),
                  alignment: Alignment.centerLeft,
                  child: _name(p),
                ),
              ),
            ],
          ),
        ),
      ),
      body: _ladder(),
    );
  }

  Widget _handle(Widget title) => liftIndex == null ? title : LiftHandle(index: liftIndex!, child: title);

  Widget _name(Pal p) => cardName(entry, p);

  /// The set rows (D277).
  Widget _ladder() {
    final id = entry.id;
    final sets = store.setsToday(id);
    final logs = store.isWeighted(id);
    final rows = setRowsOf(store, id);
    // ONE MORE SET (D447): with a logged set, the open set on the last planned
    // row or every planned row logged.
    final next = store.openSet;
    final more = (sets > 0 || rows.length == 1) && (sets >= rows.length || (next?.id == id && next!.at == rows.length - 1));
    return SetLadder(
      key: const ValueKey('mod-area'),
      rows: rows,
      open: open,
      openKey: open == null ? null : openKey,
      addedKey: addedKey,
      cardio: !logs,
      onMore: more ? onMore : null,
      onBox: onBox,
      onCheck: onCheck,
      onRow: onRow,
    );
  }
}

/// A card of the Home list: the frame, a [title] row and a [body] under it.
/// The exercise card (its set rows) and the day card of REORDER DAYS (its
/// exercises) are both this layout.
class CardLayout extends StatelessWidget {
  const CardLayout({super.key, this.containerKey = const ValueKey('exercise-card'), required this.title, required this.body});

  final Key? containerKey;
  final Widget title, body;

  @override
  Widget build(BuildContext context) {
    // The rows have a fixed height: their numbers keep their size up to 1.3x.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: CardFrame(
        containerKey: containerKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: ExerciseCard.titleHeight,
              child: Row(children: [Expanded(child: title)]),
            ),
            body,
          ],
        ),
      ),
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
          boxShadow: [BoxShadow(color: Colors.black, offset: const Offset(4, 4))],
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
  Widget build(BuildContext context) => EntryCard(label: t('today.addCard'), onTap: onTap);
}

/// A card of the list with one line, [label]; a tap gives [onTap]. The add
/// card, and the + NEW WORKOUT and REORDER DAYS entries of the end page.
class EntryCard extends StatelessWidget {
  const EntryCard({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    const height = AddExerciseCard.height;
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

