// The DAY sheet (D390), from the pencil on the card's day line: on a plan day
// its name, MOVE EARLIER / LATER and REMOVE DAY; on a one-off card only SAVE
// AS PLAN DAY. And BUILD A PLAN of the empty card (D389).

import 'package:flutter/material.dart';

import '../game/exercises.dart';
import '../game/plan.dart' show dayKindOf;
import '../i18n.dart';
import '../labels.dart';
import '../pumplex.dart';
import '../store.dart';
import 'chalk.dart' show GearRack;
import 'forge.dart' show ArcadeKeyboard;

/// The most letters in a plan day name.
const maxDayNameLength = 16;

/// Opens the DAY sheet of the card shown.
Future<void> showDaySheet(BuildContext context, LogStore store) =>
    showBrutalSheet(context, (_) => DaySheet(store: store));

/// BUILD A PLAN (D389): with no gear set the GEAR rack opens first, with its
/// own BUILD A PLAN; a close without it builds nothing.
Future<void> buildPlanFromGear(BuildContext context, LogStore store) async {
  if (store.litTools.isEmpty) {
    var build = false;
    await showBrutalSheet(
      context,
      (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(14),
          child: ListenableBuilder(
            listenable: store,
            builder: (context, _) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GearRack(store: store),
                const SizedBox(height: 14),
                BrutalButton(
                  key: const ValueKey('gear-build'),
                  onTap: store.litTools.isEmpty
                      ? null
                      : () {
                          build = true;
                          Navigator.pop(sheet);
                        },
                  child: Text(t('summary.planBuildPlan'), textAlign: TextAlign.center),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (!build) return;
  }
  store.buildFreshPlan();
}

class DaySheet extends StatelessWidget {
  const DaySheet({super.key, required this.store});

  final LogStore store;

  Widget _action(String key, String label, VoidCallback? onTap, Color color) => BrutalButton(
        key: ValueKey(key),
        color: color,
        onTap: onTap,
        child: Text(label, textAlign: TextAlign.center),
      );

  /// SAVE AS PLAN DAY: the card's exercises, of the kind they make.
  void _saveAsDay(BuildContext context) {
    store.saveTodayAsDay(dayKindOf([
      for (final id in store.todayIds)
        if (exerciseCatalog.byId[id] case final m?) m,
    ]));
    Navigator.pop(context);
  }

  /// REMOVE DAY asks first.
  Future<void> _remove(BuildContext context, String id) async {
    final ok = await confirmRemove(context,
        title: t('plan.removeDay'), yes: t('today.removeYes'), keep: t('today.removeKeep'), keyPrefix: 'day-remove');
    if (!ok || !context.mounted) return;
    Navigator.pop(context);
    store.removePlanDay(id);
  }

  /// A tap on the name: the app keyboard. OK saves; an empty name goes back
  /// to DAY n.
  Future<void> _rename(BuildContext context, String id, String start) async {
    final p = Pal.of(context);
    final name = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: p.bg,
      shape: Border(top: BorderSide(color: p.ink, width: 4)),
      builder: (_) => _NameSheet(start: start),
    );
    if (name != null) store.renameDay(id, name);
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        key: const ValueKey('day-sheet'),
        padding: const EdgeInsets.all(14),
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final day = store.plan?.dayById(store.cardKey);
            final days = store.plan?.days ?? const [];
            final at = day == null ? -1 : days.indexWhere((d) => d.id == day.id);
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (day == null)
                  _action('day-save', t('day.saveAs'),
                      store.planFull || store.todayIds.isEmpty ? null : () => _saveAsDay(context), p.lime)
                else ...[
                  Semantics(
                    button: true,
                    label: t('today.edit'),
                    child: Pressable(
                      key: const ValueKey('day-name'),
                      onTap: () => _rename(context, day.id, day.name?.trim() ?? ''),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 48),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(color: p.panel, border: Border.all(color: p.ink, width: 3)),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(planDayLabel(day, store.plan).toUpperCase(),
                                  key: const ValueKey('day-name-text'), style: display(18, p.ink).copyWith(height: 1.3)),
                            ),
                            const SizedBox(width: 8),
                            PxIcon('edit', size: 22, color: p.ink),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    spacing: 10,
                    children: [
                      Expanded(
                          child: _action('day-earlier', t('today.moveEarlier'),
                              at > 0 ? () => store.moveDay(day.id, -1) : null, p.sky)),
                      Expanded(
                          child: _action('day-later', t('today.moveLater'),
                              at < days.length - 1 ? () => store.moveDay(day.id, 1) : null, p.sky)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _action('day-remove', t('day.remove'), () => _remove(context, day.id), p.pink),
                ],
                const SizedBox(height: 10),
                _action('day-done', t('chalk.done'), () => Navigator.of(context).maybePop(), p.sky),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The day name sheet: the name so far and the app keyboard. OK pops the
/// name (empty: back to the default).
class _NameSheet extends StatefulWidget {
  const _NameSheet({required this.start});

  final String start;

  @override
  State<_NameSheet> createState() => _NameSheetState();
}

class _NameSheetState extends State<_NameSheet> {
  late String _text = widget.start.length > maxDayNameLength ? widget.start.substring(0, maxDayNameLength) : widget.start;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            key: const ValueKey('day-name-field'),
            margin: const EdgeInsets.all(14),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            constraints: const BoxConstraints(minHeight: 48),
            decoration: BoxDecoration(color: p.panel, border: Border.all(color: p.ink, width: 3)),
            child: Text(_text.toUpperCase(), style: display(18, p.ink).copyWith(height: 1.3)),
          ),
          ArcadeKeyboard(
            onKey: (k) => setState(() {
              if (_text.length < maxDayNameLength) _text += k;
            }),
            onDelete: () => setState(() {
              if (_text.isNotEmpty) _text = _text.substring(0, _text.length - 1);
            }),
            onOk: () => Navigator.pop(context, _text.trim()),
          ),
        ],
      ),
    );
  }
}
