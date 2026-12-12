// MINIMAL weight and reps (D84, D85, docs/moodboard/today-logging/
// MINIMAL.md). On a weighted move, a small strip on the exercise card shows
// from the start: before the first set it sets the coming set (SET 1),
// after a set it fixes the set just done. Doing nothing is fine: the values
// carry over from the set before (muted until touched).
//
// - The header names the set the strip edits (no other text, D85).
// - Weight: two dials (D237, weight_dials.dart); reps: a stepper, a tap
//   steps 1 rep, a hold repeats by 5 (D85). A tap on a number opens the
//   arcade keypad (digits only, D101).
// - The trail: today's sets as pips (weight×reps); a tap edits that set,
//   a tap on the last goes back to the newest.
// Log only: weight and reps never change XP.

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/model.dart';
import '../i18n.dart';
import '../pumplex.dart';
import '../store.dart';
import 'area_life.dart' show LifeFx;
import 'reps_slider.dart';
import 'weight_dials.dart';

/// Weight as text, with the language's decimal sign: 24, 22.5 (22,5 in
/// Romanian); null: —.
String kgText(double? kg) => kg == null ? '—' : (kg == kg.roundToDouble() ? '${kg.toInt()}' : decimal(kg, 1));

/// A weight typed on the [ArcadeKeypad] (either decimal sign); null: none.
double? parseKg(String s) => double.tryParse(s.replaceAll(',', '.'));

/// One set in the trail: 22×10, —×8.
String pipText(SetLog l) => l.kg == 0 ? '×${l.reps ?? '—'}' : '${kgText(l.kg)}×${l.reps ?? '—'}';

/// The strip for exercise [id]: the weight stepper and the reps slider. It
/// sets the coming set (the next DONE logs it, D236), or the done set
/// [editing] (0 = the first) picked on the card's set rows (D235: the SET n
/// label and the trail of pips moved there). Empty on moves that are not
/// weighted.
class LogStrip extends StatefulWidget {
  const LogStrip({super.key, required this.store, required this.id, this.editing});

  final LogStore store;
  final String id;
  final int? editing;

  /// The done set the strip edits for [editing] when there are [sets] sets
  /// today; null: the coming set.
  static int? editedSet(int sets, int? editing) => editing == null || sets == 0 ? null : editing.clamp(0, sets - 1);

  @override
  State<LogStrip> createState() => _LogStripState();
}

/// The height of the strip's row (dials and slider): the strip is 94 dp
/// with its borders (ticket 09).
const stripRowHeight = 88.0;

class _LogStripState extends State<LogStrip> {
  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final p = Pal.of(context);
    final logs = store.setLogs(widget.id);
    if (!store.isWeighted(widget.id)) return const SizedBox.shrink();
    // The coming set (D85, D236), else the done set picked on the rows.
    final picked = LogStrip.editedSet(logs.length, widget.editing);
    final coming = picked == null;
    final at = picked ?? logs.length;
    final l = coming ? store.nextSetLog(widget.id) : logs[at];
    // Last time's reps for this set (the slider's ghost mark): set k of the
    // last day, else its last set.
    final lastLog = store.lastDaySets(widget.id)?.log.where((x) => x.reps != null).toList();
    final ghost = lastLog == null || lastLog.isEmpty ? null : lastLog[min(at, lastLog.length - 1)].reps;
    final lastKg = _lastKg(store, widget.id, at);
    void save({double? kg, int? reps}) => coming
        ? store.setNextSetLog(widget.id, kg: kg, reps: reps)
        : store.setSetLog(widget.id, at, kg: kg, reps: reps);
    void setKg(double v) => save(kg: (v.clamp(0, 999) * 2).round() / 2);
    void setReps(int v) => save(reps: v.clamp(0, 999));

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 18, 6),
      child: Container(
        key: const ValueKey('log-strip'),
        // The stepper tap boxes are 48 x 44 dp around the 34 dp buttons.
        padding: const EdgeInsets.fromLTRB(3, 0, 3, 0),
        decoration: BoxDecoration(
          color: p.panel,
          border: Border.all(color: p.ink, width: 3),
          boxShadow: [BoxShadow(color: p.ink, offset: const Offset(3, 3))],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Ticket 09 (D241), on the 316 dp inside of a 360 dp phone: the
            // 10 kg dial (84 dp box), the total, the 2.5 kg dial (84 dp box),
            // 8 dp, the reps slider (52 dp). 88 dp high: the strip is 94 dp.
            SizedBox(
              height: stripRowHeight,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: WeightDials(
                      kg: l.kg,
                      typed: l.kgTyped,
                      unit: t('log.kg'),
                      last: t('log.last', {'kg': kgText(lastKg)}),
                      lastKg: lastKg,
                      // In memory per notch; a done set is saved when the drag ends.
                      onSet: (v) => coming ? store.setNextSetLog(widget.id, kg: v) : store.setSetLog(widget.id, at, kg: v, persist: false),
                      onEnd: coming ? null : store.saveOpenSession,
                      onType: () => _type(context, kgText(l.kg), decimal: true, unit: t('log.kg'), (s) {
                        final v = parseKg(s);
                        if (v != null) setKg(v);
                      }),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // The reps slider (D236, ticket 05) in place of the reps stepper.
                  SizedBox(
                    width: repsSliderWidth,
                    child: RepsSlider(
                      value: l.reps,
                      ghost: ghost,
                      typed: l.repsTyped,
                      onChanged: setReps,
                      onType: () => _type(context, '${l.reps ?? ''}', decimal: false, unit: t('log.reps'), (s) {
                        final v = int.tryParse(s);
                        if (v != null) setReps(v);
                      }),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Last time's weight for set [k] (0 = the first): set k of the last day
  /// of this move, or its last set when that day had fewer (D237); null: none.
  static double? _lastKg(LogStore store, String id, int k) {
    final log = store.lastDaySets(id, sameMove: true)?.log.where((l) => !l.isEmpty).toList() ?? const [];
    return log.isEmpty ? null : log[k.clamp(0, log.length - 1)].kg;
  }

  Future<void> _type(
    BuildContext context,
    String start,
    ValueChanged<String> done, {
    required bool decimal,
    required String unit,
  }) async {
    final s = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: kNight,
      shape: Border(top: BorderSide(color: Pal.of(context).ink, width: 4)),
      builder: (_) => ArcadeKeypad(start: start == '—' ? '' : start, decimal: decimal, unit: unit),
    );
    if (s != null && s.isNotEmpty) done(s);
  }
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
    Widget key(String id, String label, VoidCallback? onTap, {Color? color}) => Expanded(
      child: Padding(
        padding: const EdgeInsets.all(3),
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
              child: Text(label, style: display(20, color == null ? p.ink : p.on)),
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
            Container(
              height: 48,
              alignment: Alignment.center,
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: _selected ? p.lime : null,
                border: Border.all(color: p.lime, width: 2),
              ),
              child: Row(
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
              ),
            ),
            for (final row in ['123', '456', '789'])
              Row(children: [for (final c in row.split('')) key(c, c, () => _key(c))]),
            Row(
              children: [
                key('point', _point, widget.decimal ? () => _key(_point) : null),
                key('0', '0', () => _key('0')),
                key('del', t('kb.del'), _del, color: p.orange),
              ],
            ),
            Row(children: [key('ok', t('kb.ok'), () => Navigator.of(context).pop(_s), color: p.lime)]),
          ],
        ),
      ),
    );
  }
}
