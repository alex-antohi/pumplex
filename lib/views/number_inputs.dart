// The open row's number inputs (D463, home list H5): W1 for the weight, R1
// for the reps. The number is big; a tap on it opens the keypad (the only way
// to set it, owner 17 Dec 2026). Each input group has its own fill, with night
// ink on it (D469).

import 'package:flutter/material.dart';

import '../pumplex.dart';

/// The top weight and the most reps (D465).
const topKg = 999.0, topReps = 99;

/// A typed weight as it is kept: to 0.5 kg, 0 to the top (D465).
double typedKg(double kg) => (kg.clamp(0, topKg) * 2).round() / 2;

/// The height of a row (a number and its buttons), the gap, and the width of
/// a weight button. A reps button is as wide as two, so the numbers line up.
const inputHeight = 50.0, inputGap = 4.0;

/// A number as a button: [value] big with [unit] (no LAST line, D527). A tap:
/// [onTap] (the keypad). [typed] false: the value is carried, so muted.
class NumberValue extends StatelessWidget {
  const NumberValue({
    super.key,
    required this.numberKey,
    required this.value,
    required this.unit,
    required this.typed,
    required this.fill,
    required this.onTap,
    this.height = inputHeight,
    this.border,
    this.size = 26,
    this.ink,
    this.softInk,
    this.label,
    this.said,
  });

  final Key numberKey;
  final String value, unit;
  final bool typed;

  /// The colour of the input group.
  final Color fill;

  /// Null: the number is off.
  final VoidCallback? onTap;

  /// The box's height, its border colour (null: ink) and its number size. A
  /// set row's box is the same widget, a little lower, with no unit.
  final double height;
  final Color? border;
  final double size;

  /// The number's colour when typed ([ink]) and when carried ([softInk]); null:
  /// night ink, for the bright fills of the old open row.
  final Color? ink, softInk;

  /// What a screen reader says: the name of the box and its value (null: the
  /// texts of the box).
  final String? label, said;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final color = typed ? (ink ?? p.on) : (softInk ?? p.onSoft);
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      value: said,
      excludeSemantics: label != null,
      onTap: label == null ? null : onTap,
      child: Pressable(
        shift: 2,
        haptic: false,
        onTap: onTap,
        child: Container(
          height: height,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(color: fill, border: Border.all(color: border ?? p.ink, width: border == null ? 2 : 3)),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(value, key: numberKey, style: display(size, color).copyWith(height: 1.05)),
                if (unit.isNotEmpty) ...[
                  const SizedBox(width: 2),
                  Text(unit, style: mono(9, color).copyWith(height: 1)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
