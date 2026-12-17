// MINIMAL weight and reps (D84, D85). The controls of the card's open set
// row (D277): before DONE they set the coming set, on a done row picked
// they fix that set. Doing nothing is fine: the values carry over from the
// set before (muted until touched).
//
// - W1 weight and R1 reps (D463, number_inputs.dart): a tap on a number opens
//   the arcade keypad (digits only, D101); there are no step buttons (owner,
//   17 Dec 2026). Weight is sky, reps orange (D469).
// - A bodyweight move ([hasWeight] false) shows the weight greyed and off
//   (D466): the row is as high as any other.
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
import 'log_hold.dart';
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

/// Last time's set [k] (0 = the first) of [id]: set k of its last day, or
/// that day's last set when it had fewer (D237); null: none. Of this variation
/// only, as the values the inputs start with.
SetLog? lastSetOf(LogStore store, String id, int k) {
  final log = store.lastDaySets(id)?.log.where((l) => !l.isEmpty).toList() ?? const [];
  return log.isEmpty ? null : log[k.clamp(0, log.length - 1)];
}

/// The open set row of exercise [id]: [leading] (its number), the weight and
/// reps inputs. It sets the coming set (the next
/// DONE logs it, D236), or the done set [editing] (0 = the first) picked on
/// the card's set rows (D235). Empty on cardio.
class LogStrip extends StatefulWidget {
  const LogStrip({super.key, required this.store, required this.id, this.editing, this.leading, this.onLog, this.canLog, this.onDone, this.onDelete});

  final LogStore store;
  final String id;
  final int? editing;
  final Widget? leading;

  /// LOG SET on the coming set (the only way to log it), and its reps check
  /// (D468). Null: no button (a copy of the list).
  final VoidCallback? onLog;
  final bool Function()? canLog;

  /// On a done set open for edit: DONE closes it, the trash deletes it.
  final VoidCallback? onDone, onDelete;

  /// The done set the strip edits for [editing] when there are [sets] sets
  /// today; null: the coming set.
  static int? editedSet(int sets, int? editing) => editing == null || sets == 0 ? null : editing.clamp(0, sets - 1);

  @override
  State<LogStrip> createState() => _LogStripState();
}

/// The height of the inputs: the weight row and the reps row. With the title
/// over it, the open row stays on the screen. Over 88 dp: the set number and
/// the trash (D446) have 44 dp each.
const stripRowHeight = 2 * inputHeight + 3 * inputGap;

/// The width of the open row's right column.
const actionWidth = 52.0;
const _actW = actionWidth;

/// A button of the open row's right column: LOG SET, DONE, the trash. [onTap]
/// null: greyed and off.
class ActionButton extends StatelessWidget {
  const ActionButton({super.key, required this.label, required this.fill, this.onTap, this.height, this.width = _actW, this.icon, this.enabled, this.behind});

  final String label;

  /// The width: the right column's, or the whole place it is given (LOG SET
  /// in the open row, half of it).
  final double width;
  final Color fill;
  final VoidCallback? onTap;
  final double? height;
  final Widget? icon;

  /// Off or on when it is not [onTap] that says so (the LOG SET hold takes its
  /// own press); null: on when [onTap] is set.
  final bool? enabled;

  /// Drawn over the fill and under the label (the fire of the LOG SET hold).
  final Widget? behind;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final on = enabled ?? onTap != null;
    return Semantics(
      button: true,
      enabled: on,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap, // each action plays its own haptic
        child: Opacity(
          opacity: on ? 1 : 0.35,
          child: Container(
            width: width,
            height: height,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: fill, border: Border.all(color: p.ink, width: 2), boxShadow: [BoxShadow(color: p.ink, offset: const Offset(2, 2))]),
            child: _face(p),
          ),
        ),
      ),
    );
  }

  Widget _face(Pal p) {
    final face = icon ??
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          // A wide button (LOG SET at half the row) has its label on one line.
          child: width > _actW
              ? FittedBox(fit: BoxFit.scaleDown, child: Text(label, textAlign: TextAlign.center, maxLines: 1, style: display(20, p.on).copyWith(height: 1)))
              : Text(label.replaceFirst(' ', '\n'), textAlign: TextAlign.center, maxLines: 2, style: display(13, p.on).copyWith(height: 1)),
        );
    final fire = behind;
    if (fire == null) return face;
    // The fire fills the whole button, not only the label (owner, 17 Dec 2026).
    return Stack(fit: StackFit.expand, children: [ClipRect(child: fire), Center(child: face)]);
  }
}

class _LogStripState extends State<LogStrip> {
  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final id = widget.id;
    final p = Pal.of(context);
    if (!store.isWeighted(id)) return const SizedBox.shrink();
    // The coming set (D85, D236), else the done set picked on the rows.
    final picked = LogStrip.editedSet(store.setLogs(id).length, widget.editing);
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
    // A bodyweight move: the weight shows, greyed and off (D466).
    final weight = hasWeight(store, id);

    // Weight and reps are typed on the keypad only: a tap on the number.
    final inputs = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Opacity(
          opacity: weight ? 1 : 0.35,
          child: NumberValue(
            key: const ValueKey('log-kg-value'),
            numberKey: const ValueKey('log-kg-number'),
            value: weight ? kgText(l.kg) : '—',
            unit: t('log.kg'),
            typed: l.kgTyped,
            fill: p.sky,
            onTap: !weight
                ? null
                : () => _type(context, kgText(now().kg), decimal: true, unit: t('log.kg'), (s) {
                    final v = parseKg(s);
                    if (v != null) typed(kg: typedKg(v));
                  }),
          ),
        ),
        const SizedBox(height: inputGap),
        NumberValue(
          key: const ValueKey('log-reps-value'),
          numberKey: const ValueKey('log-reps-number'),
          value: l.reps == null ? '—' : '${l.reps}',
          unit: repsUnit(l.reps),
          typed: l.repsTyped,
          fill: p.orange,
          onTap: () => _type(context, '${now().reps ?? ''}', decimal: false, unit: t('log.reps'), (s) {
            final v = int.tryParse(s);
            if (v != null) typed(reps: v.clamp(1, topReps));
          }),
        ),
      ],
    );
    return Container(
      key: const ValueKey('log-strip'),
      decoration: BoxDecoration(color: p.panel, border: Border.all(color: p.pink, width: 3)),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ?widget.leading,
            Expanded(
              child: Padding(padding: const EdgeInsets.fromLTRB(inputGap, inputGap, inputGap, inputGap), child: inputs),
            ),
            // LOG SET takes half the row, the weight and reps the other half
            // (owner, 17 Dec 2026); DONE and the trash keep their column.
            if (picked == null && widget.onLog != null)
              Expanded(child: Padding(padding: const EdgeInsets.fromLTRB(0, inputGap, inputGap, inputGap), child: _actions(context, picked)))
            else
              Padding(padding: const EdgeInsets.fromLTRB(0, inputGap, inputGap, inputGap), child: _actions(context, picked)),
          ],
        ),
      ),
    );
  }

  /// The right end of the open row: LOG SET on the coming set; DONE and the
  /// trash on a done set open for edit.
  Widget _actions(BuildContext context, int? picked) {
    final p = Pal.of(context);
    final log = widget.onLog;
    if (picked == null) {
      if (log == null) return const SizedBox(width: _actW);
      final can = widget.canLog?.call() ?? true;
      return HoldLogButton(key: const ValueKey('log-set'), width: double.infinity, onLog: can ? log : null);
    }
    final done = widget.onDone, del = widget.onDelete;
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ActionButton(key: const ValueKey('set-done'), label: t('swipe.done'), fill: p.sky, height: inputHeight, onTap: done),
        const SizedBox(height: inputGap),
        ActionButton(
          key: const ValueKey('set-delete'),
          label: t('a11y.removeSet'),
          fill: p.pink,
          height: inputHeight,
          icon: PxIcon('trash', size: 22, color: p.on),
          onTap: del,
        ),
      ],
    );
  }

  Future<void> _type(
    BuildContext context,
    String start,
    ValueChanged<String> done, {
    required bool decimal,
    required String unit,
  }) async {
    final s = await showBrutalSheet<String>(
      context,
      (_) => ArcadeKeypad(start: start == '—' ? '' : start, decimal: decimal, unit: unit),
      color: kNight,
      scrollControlled: false,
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
