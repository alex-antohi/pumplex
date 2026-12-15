// The variation chips of a CHALK loot card (D106): measured, packed in lines
// ([ChipFlow]) and drawn ([ModChips]). Every chip is open (R3): a combination
// the list lacks is made up.

import 'package:flutter/material.dart';

import '../game/exercises.dart';
import '../i18n.dart';
import '../labels.dart';
import '../pumplex.dart';
import 'workout_layout.dart';

/// The variation chips of a CHALK card (D106): the first group's name on its own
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

/// The chip rows the fixed chip area holds (D79): the most any card of the
/// catalog has (Bench Press, Pull-Up, Lat Pulldown). A test checks it.
const chipAreaRows = 5;

/// The chip's side padding and border (as [PickChip] draws it; the thin
/// border of a chip that also changes another modifier is measured as the
/// full one, so a tap never moves the chips).
const _chipPadX = 9.0, _chipBorder = 2.0, _chipPadY = 5.0;

/// The text style of a group's name: the header line and the inline labels.
TextStyle _axisNameStyle(Color c) => mono(10.5, c);

/// The modifier chips of a card, measured and packed (D106): the inline
/// label of each group (null: none, as for the first group, whose name is
/// the header line, and for a self-describing group), the lines, and the
/// height the chip area needs for them.
class ChipFlow {
  const ChipFlow(this.labels, this.groups, this.lines, this.height);

  final List<String?> labels;

  /// The measured groups, as [packChipLines] took them.
  final List<ChipGroupSize> groups;
  final List<List<ChipSegment>> lines;
  final double height;

  /// Measures the chips of [axes] for a chip area [areaWidth] wide (its 14
  /// dp side margins included) with the text styles and the text scale of
  /// [context].
  factory ChipFlow.of(BuildContext context, List<(ModifierAxis, List<String?>)> axes, double areaWidth,
      {bool oneGroupPerLine = false, CatalogExercise? v}) {
    final scaler = MediaQuery.textScalerOf(context);
    final bold = MediaQuery.boldTextOf(context);
    final base = DefaultTextStyle.of(context).style;
    Size measure(String text, TextStyle style) {
      var s = base.merge(style);
      if (bold) s = s.merge(const TextStyle(fontWeight: FontWeight.bold));
      final tp = TextPainter(text: TextSpan(text: text, style: s), textDirection: TextDirection.ltr, textScaler: scaler)
        ..layout();
      final size = tp.size;
      tp.dispose();
      return size;
    }

    final nameStyle = _axisNameStyle(const Color(0xFF000000)), chipStyle = display(13);
    final labels = <String?>[];
    final groups = <ChipGroupSize>[];
    for (final (i, (axis, values)) in axes.indexed) {
      final texts = [for (final value in values) chipText(axis, value, v)];
      final name = axisLabel(axis).toUpperCase();
      final label = i == 0 || chipGroupNamesItself(name, texts) ? null : name;
      labels.add(label);
      groups.add(ChipGroupSize(
        label == null ? 0 : measure(label, nameStyle).width,
        [for (final s in texts) measure(s, chipStyle).width + 2 * (_chipPadX + _chipBorder)],
      ));
    }
    // A little slack, so a sum of widths never wraps a line by rounding.
    final lines = packChipLines(groups, areaWidth - 28 - 0.1, oneGroupPerLine: oneGroupPerLine);
    final chip = measure('X', chipStyle).height + 2 * (_chipPadY + _chipBorder);
    return ChipFlow(labels, groups, lines, chipFlowHeight(lines.length, header: measure('X', nameStyle).height, chip: chip));
  }

  /// The shown text of chip [value] of [axis] on variant [v]'s card (in
  /// capitals, as [PickChip]; chipLabel).
  static String chipText(ModifierAxis axis, String? value, [CatalogExercise? v]) =>
      chipLabel(axis, value, v).toUpperCase();
}
