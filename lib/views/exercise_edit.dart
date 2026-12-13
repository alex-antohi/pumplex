// The EDIT sheet of a Today card: the exercise name and the SWAP icon, the
// variation chips (they left the card), MOVE EARLIER / MOVE LATER, REMOVE and
// DONE. Every chip is open (R3): a combination the list lacks is made up.

import 'package:flutter/material.dart';

import '../game/exercises.dart';
import '../i18n.dart';
import '../labels.dart';
import '../pumplex.dart';
import '../store.dart';
import 'forge.dart' show showForgeEdit;
import 'workout.dart' show ChipFlow;
import 'workout_layout.dart';

/// What the lifter chose in the EDIT sheet besides a chip or a move.
enum ExerciseEditAct { earlier, later, swap, remove }

/// Opens the EDIT sheet of Today card [e]. A chip calls [onPick] with the
/// exercise id and stays open; a move changes the order at once and stays
/// open; the SWAP icon and REMOVE close it and return what was chosen; DONE
/// closes it with nothing chosen. A chip that makes up a variant saves it
/// first ([LogStore.useVariant]), so [onPick] always gets an id of the list.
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

/// Opens the same EDIT sheet for move [at] of a plan day (the PLAN sheet).
/// [ids] gives the day's moves now. A chip calls [onPick] (place, id) and
/// stays open; MOVE EARLIER / LATER call [onShift] (place, -1 or 1) and
/// stay open; SWAP and REMOVE close it. Returns what was chosen and the
/// move's place then. Nothing of Today (sets, the Today order) is used.
Future<(ExerciseEditAct?, int)> showPlanMoveEdit(BuildContext context, LogStore store, List<String> Function() ids, int at,
    {required void Function(int at, String id) onPick, required void Function(int at, int by) onShift}) async {
  ExerciseEditAct? act;
  var j = at;
  await showBrutalSheet(
    context,
    (sheet) => ListenableBuilder(
      listenable: store, // a forged move saved in FORGE shows its new name
      builder: (context, _) => StatefulBuilder(
      builder: (context, setSheet) {
        final list = ids();
        if (j >= list.length) j = list.length - 1;
        final id = list[j];
        // A forged move melted from this sheet is gone from the list.
        final v = exerciseCatalog.byId[id];
        if (v == null) return const SizedBox.shrink();
        final g = exerciseCatalog.byKey[exerciseCatalog.groupKeyOf(id)] ?? ExerciseGroup(id, v.name, [v]);
        void shift(int by) => setSheet(() {
              onShift(j, by);
              j += by;
            });
        return ExerciseEditSheet(
          store: store,
          entry: TodayEntry(v, g),
          onPick: (x) => setSheet(() => onPick(j, x)),
          order: (
            earlier: j > 0 ? () => shift(-1) : null,
            later: j < list.length - 1 ? () => shift(1) : null,
          ),
          onAct: (a) {
            act = a;
            Navigator.pop(sheet);
          },
        );
      },
    ),
    ),
  );
  return (act, j);
}

class ExerciseEditSheet extends StatelessWidget {
  const ExerciseEditSheet({super.key, required this.store, required this.entry, required this.onPick, required this.onAct, this.order});

  final LogStore store;
  final TodayEntry entry;
  final ValueChanged<String> onPick;
  final ValueChanged<ExerciseEditAct> onAct;

  /// MOVE EARLIER / MOVE LATER of a plan-day move (null: off). Null (a Today
  /// card): they move the card in Today.
  final ({VoidCallback? earlier, VoidCallback? later})? order;

  /// The name. A forged move only (D153): an edit icon after it, and a tap
  /// opens FORGE in edit mode; SAVE and BACK return here, and a MELT closes
  /// this sheet too, the move being gone.
  Widget _nameRow(BuildContext context, Pal p) {
    final name = _FitName(displayName(entry.exercise).toUpperCase());
    final forged = store.forgedById(entry.id);
    if (forged == null) return name;
    return Semantics(
      button: true,
      label: t('today.edit'),
      child: Pressable(
        key: const ValueKey('edit-name-forge'),
        onTap: () async {
          final nav = Navigator.of(context);
          await showForgeEdit(nav, store, forged);
          if (store.forgedById(forged.id) == null && nav.mounted) nav.pop();
        },
        child: Row(
          children: [
            Flexible(child: name),
            const SizedBox(width: 8),
            PxIcon('edit', key: const ValueKey('edit-name-icon'), size: 22, color: p.ink),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final ids = store.editableIds, i = ids.indexOf(entry.id);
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
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: _nameRow(context, p)),
                const SizedBox(width: 8),
                Semantics(
                  button: true,
                  label: t('today.swap'),
                  child: Pressable(
                    key: const ValueKey('edit-swap'),
                    onTap: () => onAct(ExerciseEditAct.swap),
                    child: Container(
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: p.sky,
                        border: Border.all(color: p.ink, width: 3),
                        boxShadow: [BoxShadow(color: p.ink, offset: const Offset(3, 3))],
                      ),
                      child: PxIcon('swap', size: 32, color: p.on),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            // The rows of the selected tool (R2 of the variation fixes): an
            // axis with one value for the tool is hidden.
            if (full.axesFor(entry.exercise) case final axes when axes.isNotEmpty)
              LayoutBuilder(
                builder: (context, c) => ModChips(
                  g: entry.card,
                  v: entry.exercise,
                  axes: axes,
                  width: c.maxWidth,
                  onPick: (x) => onPick(store.useVariant(x).id),
                ),
              ),
            const SizedBox(height: 12),
            Row(
              spacing: 10,
              children: [
                Expanded(
                    child: action('edit-earlier', t('today.moveEarlier'),
                        order != null ? order!.earlier : i > 0 ? () => store.moveInToday(entry.id, -1) : null)),
                Expanded(
                    child: action('edit-later', t('today.moveLater'),
                        order != null
                            ? order!.later
                            : i >= 0 && i < ids.length - 1
                                ? () => store.moveInToday(entry.id, 1)
                                : null)),
              ],
            ),
            const SizedBox(height: 10),
            action('edit-remove', t('today.removeYes'), () => onAct(ExerciseEditAct.remove), color: p.pink),
            const SizedBox(height: 10),
            action('edit-done', t('chalk.done'), () => Navigator.of(context).maybePop()),
          ],
        ),
      ),
    );
  }
}

/// The exercise name, big (display 22, up to 2 lines): the size goes down
/// until the name fits.
class _FitName extends StatelessWidget {
  const _FitName(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, c) {
        var size = 22.0;
        for (; size > 12; size -= 1) {
          final tp = TextPainter(
            text: TextSpan(text: text, style: display(size, p.ink)),
            textDirection: TextDirection.ltr,
            textScaler: scaler,
            maxLines: 2,
          )..layout(maxWidth: c.maxWidth);
          final fits = !tp.didExceedMaxLines;
          tp.dispose();
          if (fits) break;
        }
        return Text(text, key: const ValueKey('edit-name'), maxLines: 2, overflow: TextOverflow.ellipsis, style: display(size, p.ink));
      },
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
  /// Gets the exercise the chip picks: one of [g], or a made-up variant
  /// ([chipVariant]) the caller keeps when it uses it.
  final ValueChanged<CatalogExercise> onPick;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final flow = ChipFlow.of(context, axes, width, oneGroupPerLine: true, v: v);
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
              ChipFlow.chipText(axis, value, v),
              selected: v.mods[axis.id] == value,
              onTap: () => onPick(chipVariant(g, v, axis.id, value, look: I18n.instance.lookup)),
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

  /// One modifier value (key [id]). Always open: a tap sets this axis and
  /// keeps every other value.
  Widget _chip(Pal p, String id, String label, {required bool selected, required VoidCallback onTap}) {
    return Semantics(
      button: true,
      selected: selected,
      child: Pressable(
        key: ValueKey(id),
        onTap: onTap,
        shift: 2,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: selected ? p.lime : p.panel,
            border: Border.all(color: p.ink, width: 2),
            boxShadow: selected ? [BoxShadow(color: p.ink, offset: Offset(2, 2))] : null,
          ),
          child: Text(label.toUpperCase(), style: display(13, selected ? p.on : p.ink)),
        ),
      ),
    );
  }
}
