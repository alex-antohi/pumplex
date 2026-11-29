// The EDIT sheet of a Today card: the variation chips (they left the card),
// MOVE EARLIER / MOVE LATER, SWAP EXERCISE and REMOVE.

import 'package:flutter/material.dart';

import '../game/exercises.dart';
import '../i18n.dart';
import '../labels.dart';
import '../pumplex.dart';
import '../store.dart';
import 'workout.dart' show ChipFlow;
import 'workout_layout.dart';

/// What the lifter chose in the EDIT sheet besides a chip or a move.
enum ExerciseEditAct { earlier, later, swap, remove }

/// Opens the EDIT sheet of Today card [e]. A chip calls [onPick] with the
/// exercise id and stays open; a move changes the order at once and stays
/// open; SWAP EXERCISE and REMOVE close it and return what was chosen.
Future<ExerciseEditAct?> showExerciseEdit(BuildContext context, LogStore store, TodayEntry e,
    {required ValueChanged<String> onPick}) async {
  ExerciseEditAct? act;
  await showBrutalSheet(
    context,
    (sheet) => ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        // After a chip the card shows another exercise: follow it.
        final cur = store.carousel.where((c) => c.card.key == e.card.key && store.inToday(c.id)).toList();
        final now = cur.firstWhere((c) => c.id == store.pickedCard, orElse: () => cur.isEmpty ? e : cur.first);
        return ExerciseEditSheet(
          store: store,
          entry: now,
          onPick: onPick,
          onAct: (a) {
            act = a;
            Navigator.pop(sheet);
          },
        );
      },
    ),
  );
  return act;
}

class ExerciseEditSheet extends StatelessWidget {
  const ExerciseEditSheet({super.key, required this.store, required this.entry, required this.onPick, required this.onAct});

  final LogStore store;
  final TodayEntry entry;
  final ValueChanged<String> onPick;
  final ValueChanged<ExerciseEditAct> onAct;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final ids = store.todayIds, i = ids.indexOf(entry.id);
    final full = exerciseCatalog.byKey[entry.card.key] ?? entry.card;
    Widget action(String key, String label, VoidCallback? onTap, {Color? color}) => BrutalButton(
          key: ValueKey(key),
          color: color ?? p.sky,
          onTap: onTap,
          child: Text(label, textAlign: TextAlign.center),
        );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Shout(t('today.editTitle'), size: 18, color: p.ink),
            const SizedBox(height: 4),
            Text(displayName(entry.exercise).toUpperCase(), style: mono(12, p.inkSoft)),
            const SizedBox(height: 10),
            // All axes and values of the group, whatever is selected: the
            // rows never change (not axesFor, which hides rows by equipment).
            if (full.axes.isNotEmpty)
              LayoutBuilder(
                builder: (context, c) => ModChips(
                  g: entry.card,
                  v: entry.exercise,
                  axes: full.axes,
                  width: c.maxWidth,
                  onPick: onPick,
                ),
              ),
            const SizedBox(height: 12),
            Row(
              spacing: 10,
              children: [
                Expanded(child: action('edit-earlier', t('today.moveEarlier'), i > 0 ? () => store.moveInToday(entry.id, -1) : null)),
                Expanded(
                    child: action('edit-later', t('today.moveLater'),
                        i >= 0 && i < ids.length - 1 ? () => store.moveInToday(entry.id, 1) : null)),
              ],
            ),
            const SizedBox(height: 10),
            action('edit-swap', t('today.swap'), () => onAct(ExerciseEditAct.swap)),
            const SizedBox(height: 10),
            action('edit-remove', t('today.removeYes'), () => onAct(ExerciseEditAct.remove), color: p.pink),
          ],
        ),
      ),
    );
  }
}

/// The variation chips of a card (D106): the first group's name on its own
/// line, then the chips of all the groups in lines, packed by [ChipFlow].
/// A later group's name is a small label before its first chip. The part of
/// a group that holds its first chip has the key `mod-row-<axis>`.
class ModChips extends StatelessWidget {
  const ModChips({super.key, required this.g, required this.v, required this.axes, required this.width, required this.onPick});

  final ExerciseGroup g;
  final CatalogExercise v;
  final List<(ModifierAxis, List<String?>)> axes;
  final double width;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final flow = ChipFlow.of(context, axes, width, oneGroupPerLine: true);
    Widget segment(ChipSegment s) {
      final (axis, values) = axes[s.group];
      return Wrap(
        key: s.from == 0 ? ValueKey('mod-row-${axis.id}') : null,
        spacing: chipGap,
        runSpacing: chipLineGap,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (s.label && flow.labels[s.group] != null)
            Text(flow.labels[s.group]!, key: ValueKey('mod-label-${axis.id}'), style: mono(10.5, p.inkSoft)),
          for (final value in values.sublist(s.from, s.to))
            _chip(
              p,
              'mod-${axis.id}-${value ?? 'none'}',
              ChipFlow.chipText(axis, value),
              selected: v.mods[axis.id] == value,
              target: v.mods[axis.id] == value ? null : chipTarget(g, v, axis.id, value),
            ),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(0, chipTopGap, 0, chipBottomGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(axisLabel(axes.first.$1).toUpperCase(), style: mono(10.5, p.inkSoft)),
          const SizedBox(height: chipHeaderGap),
          for (final (i, line) in flow.lines.indexed) ...[
            if (i > 0) const SizedBox(height: chipLineGap),
            Wrap(
              spacing: chipGroupGap,
              runSpacing: chipLineGap,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [for (final s in line) segment(s)],
            ),
          ],
        ],
      ),
    );
  }

  /// One modifier value (key [id]). Greyed out when no exercise of the move
  /// has it ([target] null and not [selected]). A thin border means a tap
  /// also changes another modifier (D57).
  Widget _chip(Pal p, String id, String label, {required bool selected, required ({CatalogExercise v, bool exact})? target}) {
    final off = !selected && target == null;
    final jump = target != null && !target.exact;
    return Semantics(
      button: true,
      selected: selected,
      enabled: !off,
      child: Pressable(
        key: ValueKey(id),
        onTap: target == null ? null : () => onPick(target.v.id),
        shift: jump ? 1 : 2,
        child: Opacity(
          opacity: off ? 0.3 : jump ? 0.7 : 1,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: selected ? p.lime : p.panel,
              border: Border.all(color: p.ink, width: jump ? 1 : 2),
              boxShadow: selected ? [BoxShadow(color: p.ink, offset: Offset(2, 2))] : null,
            ),
            child: Text(label.toUpperCase(), style: display(13, selected ? p.on : p.ink)),
          ),
        ),
      ),
    );
  }
}
