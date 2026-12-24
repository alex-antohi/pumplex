// MINIMAL weight and reps (D84, D85). The controls of the card's open set
// row (D277): before DONE they set the coming set, on a done row picked
// they fix that set. Doing nothing is fine: the values carry over from the
// set before (muted until touched).
//
// - W1 weight and R1 reps (D463, number_inputs.dart): a tap on a number opens
//   the arcade keypad (digits only, D101); there are no step buttons (owner,
//   17 Dec 2026). Weight is sky, reps orange (D469).
// - The weight is always editable: a bodyweight move shows a grey "—" until
//   the lifter types extra kg; 0 or a cleared box is "—" again.
// Log only: weight and reps never change XP.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/model.dart';
import '../i18n.dart';
import '../pumplex.dart';
import 'area_life.dart' show LifeFx;

/// Weight as text, with the language's decimal sign: 24, 22.5 (22,5 in
/// Romanian); null: —.
String kgText(double? kg) => kg == null ? '—' : (kg == kg.roundToDouble() ? '${kg.toInt()}' : decimal(kg, 1));

/// A weight typed on the [ArcadeKeypad] (either decimal sign); null: none.
double? parseKg(String s) => double.tryParse(s.replaceAll(',', '.'));

/// One set in the trail: 22×10, —×8.
String pipText(SetLog l) => l.kg == 0 ? '×${l.reps ?? '—'}' : '${kgText(l.kg)}×${l.reps ?? '—'}';

/// Opens the [ArcadeKeypad] on [start] (a "—" starts empty); [done] gets the
/// text typed. Weight and reps are typed here only. [allowEmpty]: OK on an
/// empty box calls [done] with "" (the weight cleared).
Future<void> typeOnKeypad(BuildContext context, String start, ValueChanged<String> done, {required bool decimal, required String unit, bool allowEmpty = false}) async {
  final s = await showBrutalSheet<String>(
    context,
    (_) => ArcadeKeypad(start: start == '—' ? '' : start, decimal: decimal, unit: unit),
    color: kNight,
  );
  if (s != null && (s.isNotEmpty || allowEmpty)) done(s);
}

/// The arcade keypad (D84): digits only (and a point for kg), DEL and OK,
/// in the style of the FORJA keyboard. Pops with the text typed.
class ArcadeKeypad extends StatefulWidget {
  const ArcadeKeypad({super.key, required this.start, required this.decimal, this.unit = ''});

  final String start;
  final bool decimal;

  /// What the lifter edits (KG, REPS), shown after the value.
  final String unit;

  @override
  State<ArcadeKeypad> createState() => _ArcadeKeypadState();
}

class _ArcadeKeypadState extends State<ArcadeKeypad> {
  late String _s = widget.start;

  /// D195: the cursor `_` after the value always shows and blinks (~500 ms).
  /// It stays on when animations are off (system setting, or LifeFx off in tests).
  bool _cursorOn = true;
  Timer? _blink;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _blink?.cancel();
    _blink = null;
    _cursorOn = true;
    if (LifeFx.enabled && !MediaQuery.disableAnimationsOf(context)) {
      _blink = Timer.periodic(const Duration(milliseconds: 500), (_) {
        if (mounted) setState(() => _cursorOn = !_cursorOn);
      });
    }
  }

  @override
  void dispose() {
    _blink?.cancel();
    super.dispose();
  }

  /// The start value is selected: the first digit replaces it, DEL clears it,
  /// "." keeps it. Any key ends this.
  late bool _selected = widget.start.isNotEmpty;

  /// The language's decimal sign ("." or ","), on the point key and in the value.
  String get _point => t('num.decimal');

  void _key(String k) => setState(() {
    _cursorOn = true;
    final sel = _selected;
    _selected = false;
    if (k == _point) {
      if (_s.contains(_point) || _s.isEmpty || _s.length >= 6) return;
      _s += k;
      return;
    }
    if (sel) {
      _s = k;
      return;
    }
    if (_s.length >= 6) return;
    _s += k;
  });

  void _del() => setState(() {
    _s = _selected || _s.isEmpty ? '' : _s.substring(0, _s.length - 1);
    _selected = false;
  });

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    Widget key(String id, String label, VoidCallback? onTap, {Color? color, String? said}) => Expanded(
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Semantics(
          button: true,
          enabled: onTap != null,
          label: said ?? label,
          excludeSemantics: true,
          onTap: onTap,
          child: Pressable(
            shift: 2, haptic: false,
            key: ValueKey('pad-$id'),
            behavior: HitTestBehavior.opaque,
            onTap: onTap == null
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    onTap();
                  },
            child: Opacity(
              opacity: onTap == null ? 0.3 : 1,
              child: Container(
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color ?? p.panel,
                  border: Border.all(color: p.ink, width: 2),
                ),
                // Smaller with a large font, never cut.
                child: FittedBox(fit: BoxFit.scaleDown, child: Text(label, style: display(20, color == null ? p.ink : p.on))),
              ),
            ),
          ),
        ),
      ),
    );
    return SafeArea(
      top: false,
      child: Padding(
        key: const ValueKey('arcade-keypad'),
        padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Read out after each key.
            Semantics(
              container: true,
              liveRegion: true,
              label: '${_s.isEmpty ? t('a11y.empty') : _s} ${widget.unit.toLowerCase()}'.trim(),
              excludeSemantics: true,
              child: Container(
                height: 48,
                alignment: Alignment.center,
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: _selected ? p.lime : null,
                  border: Border.all(color: p.lime, width: 2),
                ),
                child: FittedBox(fit: BoxFit.scaleDown, child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    // D195: the value, then a blinking `_` (also when empty or selected).
                    Text(
                      _s,
                      key: const ValueKey('pad-value'),
                      style: display(28, _selected ? p.on : p.lime),
                    ),
                    ExcludeSemantics(
                      child: Opacity(
                        opacity: _cursorOn ? 1 : 0,
                        child: Text('_', key: const ValueKey('pad-cursor'), style: display(28, _selected ? p.on : p.lime)),
                      ),
                    ),
                    if (widget.unit.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Text(widget.unit, key: const ValueKey('pad-unit'), style: mono(12, _selected ? p.on : p.lime)),
                    ],
                  ],
                )),
              ),
            ),
            for (final row in ['123', '456', '789'])
              Row(children: [for (final c in row.split('')) key(c, c, () => _key(c))]),
            Row(
              children: [
                key('point', _point, widget.decimal ? () => _key(_point) : null, said: t('a11y.decimalPoint')),
                key('0', '0', () => _key('0')),
                key('del', t('kb.del'), _del, color: p.orange, said: t('a11y.delete')),
              ],
            ),
            Row(children: [key('ok', t('kb.ok'), () => Navigator.of(context).pop(_s), color: p.lime)]),
          ],
        ),
      ),
    );
  }
}
