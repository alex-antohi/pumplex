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

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/model.dart';
import '../i18n.dart';
import '../pumplex.dart';
import '../store.dart';
import 'area_life.dart' show LifeFx;
import 'weight_dials.dart';

/// Weight as text, with the language's decimal sign: 24, 22.5 (22,5 in
/// Romanian); null: —.
String kgText(double? kg) => kg == null ? '—' : (kg == kg.roundToDouble() ? '${kg.toInt()}' : decimal(kg, 1));

/// A weight typed on the [ArcadeKeypad] (either decimal sign); null: none.
double? parseKg(String s) => double.tryParse(s.replaceAll(',', '.'));

/// One set in the trail: 22×10, —×8.
String pipText(SetLog l) => l.kg == 0 ? '×${l.reps ?? '—'}' : '${kgText(l.kg)}×${l.reps ?? '—'}';

/// The strip for exercise [id]: the weight and reps steppers. Before the
/// first set it sets the coming set; after it, the set [editing] (0 = the
/// first; null: the newest). The card's set rows show which set that is and
/// pick it (lifting buddy ticket 04, D235: the SET n label and the trail
/// of pips moved there). Empty on moves that are not weighted.
class LogStrip extends StatefulWidget {
  const LogStrip({super.key, required this.store, required this.id, this.editing});

  final LogStore store;
  final String id;
  final int? editing;

  /// The set the strip edits for [editing] when there are [sets] sets
  /// today: 0 before the first set (the coming set).
  static int editedSet(int sets, int? editing) => sets == 0 ? 0 : (editing ?? sets - 1).clamp(0, sets - 1);

  @override
  State<LogStrip> createState() => _LogStripState();
}

class _LogStripState extends State<LogStrip> {
  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final p = Pal.of(context);
    final logs = store.setLogs(widget.id);
    if (!store.isWeighted(widget.id)) return const SizedBox.shrink();
    // Before the first set: the coming set (D85).
    final coming = logs.isEmpty;
    final at = LogStrip.editedSet(logs.length, widget.editing);
    final l = coming ? store.nextSetLog(widget.id) : logs[at];
    void save({double? kg, int? reps}) {
      if (coming) return store.setNextSetLog(widget.id, kg: kg, reps: reps);
      store.setSetLog(widget.id, at, kg: kg, reps: reps);
      // Ticket 06 (spec rule 1): DONE logs what the strip shows. A change to
      // the newest set is the coming set's too; else the coming set would
      // take the last day's set of its number (D107), not the screen's.
      if (at == logs.length - 1) store.carryToNext(widget.id, store.setLogs(widget.id)[at]);
    }
    void setKg(double v) => save(kg: (v.clamp(0, 999) * 2).round() / 2);
    void setReps(int v) => save(reps: v.clamp(0, 999));
    // The value now (a held stepper repeats from the newest value).
    SetLog now() {
      if (store.setLogs(widget.id).isEmpty) return store.nextSetLog(widget.id);
      final all = store.setLogs(widget.id);
      return at < all.length ? all[at] : const SetLog();
    }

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
            Row(
              children: [
                // Ticket 06 (D237): two weight dials in place of the kg stepper.
                // They take 3/5 of the width: two 61 dp dials and the total.
                Expanded(
                  flex: 3,
                  child: WeightDials(
                    kg: l.kg,
                    typed: l.kgTyped,
                    unit: t('log.kg'),
                    last: t('log.last', {'kg': kgText(_lastKg(store, widget.id, coming ? 0 : at))}),
                    onTurn: (d) => setKg((now().kg ?? 0) + d), // never below 0: setKg clamps
                    onType: () => _type(context, kgText(l.kg), decimal: true, unit: t('log.kg'), (s) {
                      final v = parseKg(s);
                      if (v != null) setKg(v);
                    }),
                  ),
                ),
                Expanded(
                  flex: 2, // ticket 06: 2/5 of the width (the dials take 3/5)
                  child: _Stepper(
                    id: 'reps',
                    value: '${l.reps ?? '—'}',
                    unit: t('log.reps'),
                    typed: l.repsTyped,
                    onStep: (d, hold) => setReps((now().reps ?? 0) + d * (hold ? 5 : 1)),
                    onType: () => _type(context, '${l.reps ?? ''}', decimal: false, unit: t('log.reps'), (s) {
                      final v = int.tryParse(s);
                      if (v != null) setReps(v);
                    }),
                  ),
                ),
              ],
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

/// Value unit on top, [−] [+] below it (D196). A hold on a button repeats it, by 5 (D85). The value is muted
/// while it is carried, in full ink once typed.
class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.id,
    required this.value,
    required this.unit,
    required this.typed,
    required this.onStep,
    required this.onType,
  });

  final String id, value, unit;
  final bool typed;

  /// A step of [sign] (−1 or +1); [hold]: the repeat of a hold.
  final void Function(int sign, bool hold) onStep;
  final VoidCallback onType;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    // D196: the number and unit on top, the steppers below it, so a thumb on
    // a button does not cover the number.
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Pressable(
          shift: 2, haptic: false,
          key: ValueKey('log-$id-value'),
          behavior: HitTestBehavior.opaque,
          onTap: onType,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(value, style: display(24, typed ? p.ink : p.inkSoft)),
                  const SizedBox(width: 3),
                  Text(unit, style: mono(10, typed ? p.ink : p.inkSoft)),
                ],
              ),
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _RepeatButton(id: 'log-$id-minus', label: '−', onStep: (hold) => onStep(-1, hold)),
            const SizedBox(width: 12),
            _RepeatButton(id: 'log-$id-plus', label: '+', onStep: (hold) => onStep(1, hold)),
          ],
        ),
      ],
    );
  }
}

/// A stepper button: a tap steps once; a hold repeats (onStep(true)).
class _RepeatButton extends StatefulWidget {
  const _RepeatButton({required this.id, required this.label, required this.onStep});

  final String id, label;
  final ValueChanged<bool> onStep;

  @override
  State<_RepeatButton> createState() => _RepeatButtonState();
}

class _RepeatButtonState extends State<_RepeatButton> {
  Timer? _timer;

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return GestureDetector(
      key: ValueKey(widget.id),
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onStep(false);
      },
      onLongPressStart: (_) {
        HapticFeedback.mediumImpact();
        widget.onStep(true);
        _timer = Timer.periodic(const Duration(milliseconds: 160), (_) => widget.onStep(true));
      },
      onLongPressEnd: (_) => _stop(),
      onLongPressCancel: _stop,
      // The tap box is 48 x 44 dp; the visible button stays 34 dp.
      child: SizedBox(
        width: 48,
        height: 44,
        child: Center(
          child: Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: p.sky,
              border: Border.all(color: p.ink, width: 2),
              boxShadow: [BoxShadow(color: p.ink, offset: const Offset(2, 2))],
            ),
            child: Text(widget.label, style: display(20, p.on)),
          ),
        ),
      ),
    );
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
