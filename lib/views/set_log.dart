// MINIMAL weight and reps (D84, D85). The controls of the card's open set
// row (D277): before DONE they set the coming set, on a done row picked
// they fix that set. Doing nothing is fine: the values carry over from the
// set before (muted until touched).
//
// - W1 weight and R1 reps (D463, number_inputs.dart): the number with LAST
//   under it, step buttons with hold to repeat; a tap on a number opens the
//   arcade keypad (digits only, D101).
// - A bodyweight move has only the reps ([hasWeight]).
// Log only: weight and reps never change XP.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/exercises.dart';
import '../game/model.dart';
import '../i18n.dart';
import '../pumplex.dart';
import '../store.dart';
import 'area_life.dart' show LifeFx;
import 'number_inputs.dart';

/// Weight as text, with the language's decimal sign: 24, 22.5 (22,5 in
/// Romanian); null: —.
String kgText(double? kg) => kg == null ? '—' : (kg == kg.roundToDouble() ? '${kg.toInt()}' : decimal(kg, 1));

/// A weight typed on the [ArcadeKeypad] (either decimal sign); null: none.
double? parseKg(String s) => double.tryParse(s.replaceAll(',', '.'));

/// One set in the trail: 22×10, —×8.
String pipText(SetLog l) => l.kg == 0 ? '×${l.reps ?? '—'}' : '${kgText(l.kg)}×${l.reps ?? '—'}';

/// Whether exercise [id] has a weight on its card: every weighted move but a
/// bodyweight one (D277). A Weighted variation, and a move done with a weight
/// today or last time, keep theirs.
bool hasWeight(LogStore store, String id) {
  if (!store.isWeighted(id)) return false;
  if (store.isLoadedMove(id) || exerciseCatalog.byId[id]?.equipment != 'body only') return true;
  if (id.toLowerCase().contains('weighted')) return true;
  return [...store.setLogs(id), ...?store.lastDaySets(id)?.log].any((l) => (l.kg ?? 0) > 0);
}

/// Last time's set [k] (0 = the first) of the move of [id]: set k of its
/// last day, or that day's last set when it had fewer (D237); null: none.
SetLog? lastSetOf(LogStore store, String id, int k) {
  final log = store.lastDaySets(id, sameMove: true)?.log.where((l) => !l.isEmpty).toList() ?? const [];
  return log.isEmpty ? null : log[k.clamp(0, log.length - 1)];
}

/// The open set row of exercise [id]: [leading] (its number), the weight and
/// reps inputs, and [footer] under them. It sets the coming set (the next
/// DONE logs it, D236), or the done set [editing] (0 = the first) picked on
/// the card's set rows (D235). Empty on cardio.
class LogStrip extends StatefulWidget {
  const LogStrip({super.key, required this.store, required this.id, this.editing, this.leading, this.footer});

  final LogStore store;
  final String id;
  final int? editing;
  final Widget? leading;

  /// The history line (D277), under the controls, inside the frame.
  final Widget? footer;

  /// The done set the strip edits for [editing] when there are [sets] sets
  /// today; null: the coming set.
  static int? editedSet(int sets, int? editing) => editing == null || sets == 0 ? null : editing.clamp(0, sets - 1);

  @override
  State<LogStrip> createState() => _LogStripState();
}

/// The height of the inputs of a weighted move, without the history line:
/// the weight row and the reps row. With the title over it, the open row
/// stays on the screen.
const stripRowHeight = 2 * inputHeight + 3 * inputGap;

/// The least height of the row: the set number over the trash (D446), 44 dp
/// each, also with the reps alone.
const _leadingHeight = 2 * 44.0;

class _LogStripState extends State<LogStrip> {
  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final id = widget.id;
    final p = Pal.of(context);
    if (!store.isWeighted(id)) return const SizedBox.shrink();
    // The coming set (D85, D236), else the done set picked on the rows.
    final picked = LogStrip.editedSet(store.setLogs(id).length, widget.editing);
    final at = picked ?? store.setLogs(id).length;
    // Read from the store on each press: a held button steps many times.
    SetLog now() {
      final logs = store.setLogs(id);
      return picked == null || picked >= logs.length ? store.nextSetLog(id) : logs[picked];
    }

    // A done set is saved when the finger lifts.
    void save({double? kg, int? reps}) => picked == null
        ? store.setNextSetLog(id, kg: kg, reps: reps)
        : store.setSetLog(id, picked, kg: kg, reps: reps, persist: false);
    final end = picked == null ? null : store.saveOpenSession;
    void typed({double? kg, int? reps}) {
      save(kg: kg, reps: reps);
      end?.call();
    }

    final l = now();
    final last = lastSetOf(store, id, at);

    Widget kgButton(String key, double step) => SizedBox(
          width: stepWidth,
          child: StepButton(
            key: ValueKey(key),
            label: '${step > 0 ? '+' : '−'}${kgText(step.abs())}',
            semantics: '${step > 0 ? '+' : '−'}${kgText(step.abs())} ${t('log.kg')}',
            size: 16,
            onStep: () {
              final next = stepKg(now().kg ?? 0, step);
              if (next != null) save(kg: next);
              return next != null;
            },
            onEnd: end,
          ),
        );
    Widget repsButton(String key, int step) => SizedBox(
          width: 2 * stepWidth + inputGap,
          child: StepButton(
            key: ValueKey(key),
            label: step > 0 ? '+' : '−',
            semantics: t(step > 0 ? 'log.repsUp' : 'log.repsDown'),
            size: 26,
            onStep: () {
              // With no value yet, a press starts from last time, else 8.
              final next = (now().reps ?? last?.reps ?? 8) + step;
              if (next < 1 || next > 999) return false;
              save(reps: next);
              return true;
            },
            onEnd: end,
          ),
        );

    final weight = hasWeight(store, id);
    const gap = SizedBox(width: inputGap);
    // Each number between its buttons: less on the left, more on the right.
    final inputs = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (weight) ...[
          Row(
            children: [
              kgButton('kg-down-big', -10),
              gap,
              kgButton('kg-down', -gridStepKg),
              gap,
              Expanded(
                child: NumberValue(
                  key: const ValueKey('log-kg-value'),
                  numberKey: const ValueKey('log-kg-number'),
                  lastKey: const ValueKey('log-kg-last'),
                  value: kgText(l.kg),
                  unit: t('log.kg'),
                  last: t('log.last', {'kg': kgText(last?.kg)}),
                  typed: l.kgTyped,
                  onTap: () => _type(context, kgText(now().kg), decimal: true, unit: t('log.kg'), (s) {
                    final v = parseKg(s);
                    // Left as it was: an old weight off the grid stays.
                    if (v != null) typed(kg: v == now().kg ? v : gridKg(v));
                  }),
                ),
              ),
              gap,
              kgButton('kg-up', gridStepKg),
              gap,
              kgButton('kg-up-big', 10),
            ],
          ),
          const SizedBox(height: inputGap),
        ],
        Row(
          children: [
            repsButton('reps-down', -1),
            gap,
            Expanded(
              child: NumberValue(
                key: const ValueKey('log-reps-value'),
                numberKey: const ValueKey('log-reps-number'),
                lastKey: const ValueKey('log-reps-last'),
                value: l.reps == null ? '—' : '${l.reps}',
                unit: t('log.reps'),
                last: t('log.last', {'kg': last?.reps == null ? '—' : '${last!.reps}'}),
                typed: l.repsTyped,
                onTap: () => _type(context, '${now().reps ?? ''}', decimal: false, unit: t('log.reps'), (s) {
                  final v = int.tryParse(s);
                  if (v != null) typed(reps: v.clamp(0, 999));
                }),
              ),
            ),
            gap,
            repsButton('reps-up', 1),
          ],
        ),
      ],
    );
    return Container(
      key: const ValueKey('log-strip'),
      decoration: BoxDecoration(color: p.panel, border: Border.all(color: p.pink, width: 3)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          IntrinsicHeight(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _leadingHeight),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ?widget.leading,
                  Expanded(
                    child: Padding(padding: const EdgeInsets.fromLTRB(0, inputGap, inputGap, inputGap), child: inputs),
                  ),
                ],
              ),
            ),
          ),
          ?widget.footer,
        ],
      ),
    );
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
