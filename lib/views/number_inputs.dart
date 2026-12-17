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
  });

  final Key numberKey;
  final String value, unit;
  final bool typed;

  /// The colour of the input group.
  final Color fill;

  /// Null: the number is off.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final ink = typed ? p.on : p.onSoft;
    return Semantics(
      button: true,
      enabled: onTap != null,
      child: Pressable(
        shift: 2,
        haptic: false,
        onTap: onTap,
        child: Container(
          height: inputHeight,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(color: fill, border: Border.all(color: p.ink, width: 2)),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(value, key: numberKey, style: display(26, ink).copyWith(height: 1.05)),
                const SizedBox(width: 2),
                Text(unit, style: mono(9, ink).copyWith(height: 1)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
