// The DAY sheet (D390, D481), from the day name: on a plan day its name and,
// before the first set, ORDER: the plan days in order, dragged by a long press
// (D660-D664); on a
// one-off card only SAVE AS PLAN DAY. And BUILD A PLAN of the empty card (D389).

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../game/exercises.dart';
import '../game/plan.dart' show PlanDay, dayKindOf;
import '../i18n.dart';
import '../labels.dart';
import '../pumplex.dart';
import '../store.dart';
import 'chalk.dart' show GearRack;
import 'day_title.dart' show dayPageName;
import 'forge.dart' show ArcadeKeyboard;

/// The most letters in a plan day name.
const maxDayNameLength = 16;

/// Opens the DAY sheet of the card shown. [onRemoveDay] is the day delete with
/// its REMOVE THIS DAY? question (D480): the ORDER trash calls it.
Future<void> showDaySheet(BuildContext context, LogStore store, {Future<void> Function(String id)? onRemoveDay}) =>
    showBrutalSheet(context, (_) => DaySheet(store: store, onRemoveDay: onRemoveDay));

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
  const DaySheet({super.key, required this.store, this.onRemoveDay});

  final LogStore store;

  /// The day delete with its question; null: no trash on the ORDER rows.
  final Future<void> Function(String id)? onRemoveDay;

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
      child: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final day = store.plan?.dayById(store.cardKey);
          final order = day != null && !store.started;
          // One scroll view: a row held at its top or bottom edge scrolls it (D661).
          return CustomScrollView(
            key: const ValueKey('day-sheet'),
            shrinkWrap: true,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (day == null)
                        _action('day-save', t('day.saveAs'),
                            store.todayIds.isEmpty ? null : () => _saveAsDay(context), p.lime)
                      else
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
                      if (order) ...[
                        const SizedBox(height: 14),
                        Text(t('day.order'),
                            key: const ValueKey('day-order'),
                            style: display(14, p.ink.withValues(alpha: 0.7)).copyWith(letterSpacing: 2)),
                        const SizedBox(height: 6),
                      ],
                    ],
                  ),
                ),
              ),
              if (order)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  sliver: _OrderList(store: store, onRemoveDay: onRemoveDay),
                ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                sliver: SliverToBoxAdapter(
                  child: _action('day-done', t('chalk.done'), () => Navigator.of(context).maybePop(), p.sky),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The height of one ORDER row, its 4 dp gap included.
const _orderPitch = 64.0;

/// The width of the place column: the number and the TODAY tag.
const _placeWidth = 80.0;

/// ORDER (D660, D661): one row for each plan day, before the first set. The
/// place numbers and TODAY are a column of their own, so they stay while the
/// rows move (D662, D620). A long press on a row's name lifts it with the
/// held-card look; the drop sets the order. Screen readers: Move up, Move
/// down, Remove (D664).
class _OrderList extends StatelessWidget {
  const _OrderList({required this.store, required this.onRemoveDay});

  final LogStore store;
  final Future<void> Function(String id)? onRemoveDay;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final days = store.plan?.days ?? const <PlanDay>[];
    final todayAt = days.indexWhere((d) => d.id == store.nextPlanDay?.id);
    return SliverCrossAxisGroup(
      slivers: [
        SliverConstrainedCrossAxis(
          maxExtent: _placeWidth,
          sliver: SliverList.builder(
            itemCount: days.length,
            itemBuilder: (context, i) => SizedBox(
              key: ValueKey('order-place-${i + 1}'),
              height: _orderPitch,
              child: ExcludeSemantics(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 4, right: 6),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 30,
                        child: Text('${i + 1}',
                            key: ValueKey('order-number-${i + 1}'),
                            textAlign: TextAlign.center,
                            textScaler: TextScaler.noScaling,
                            style: display(16, p.ink.withValues(alpha: 0.75))),
                      ),
                      if (i == todayAt)
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Tag(t('day.today'), key: const ValueKey('order-today'), bg: p.lime, fg: p.bg, angle: 0, size: 12),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        SliverCrossAxisExpanded(
          flex: 1,
          sliver: SliverReorderableList(
            itemCount: days.length,
            itemExtent: _orderPitch,
            onReorder: (from, to) => store.moveDayTo(days[from].id, to > from ? to - 1 : to),
            proxyDecorator: (child, index, animation) => KeyedSubtree(
              key: const ValueKey('order-held'),
              // The held card's look (D518): pink 3 dp border, 1.03, the hard shadow, no tilt.
              child: Transform.scale(
                scale: 1.03,
                child: Container(
                  decoration: const BoxDecoration(boxShadow: [BoxShadow(color: Color(0xAA000000), offset: Offset(10, 14))]),
                  foregroundDecoration: BoxDecoration(border: Border.all(color: p.pink, width: 3)),
                  margin: const EdgeInsets.only(bottom: 4),
                  child: child,
                ),
              ),
            ),
            itemBuilder: (context, i) {
              final d = days[i];
              return _OrderRow(
                key: ValueKey('order-row-${d.id}'),
                index: i,
                place: i + 1,
                name: dayPageName(store, d.id).toUpperCase(),
                // The day's exercises as its cards name them, so a moved day
                // with no name of its own still shows (D665).
                moves: [for (final x in store.cardsOf(d.id)) displayName(x.exercise).toUpperCase()].join(' · '),
                movesKey: 'order-moves-${d.id}',
                today: i == todayAt,
                open: d.id == store.cardKey,
                canDrag: days.length > 1,
                onUp: i == 0 ? null : () => store.moveDayTo(d.id, i - 1),
                onDown: i == days.length - 1 ? null : () => store.moveDayTo(d.id, i + 1),
                onRemove: onRemoveDay == null
                    ? null
                    : () async {
                        await onRemoveDay!(d.id);
                        // The last day gone: no plan, nothing left to order.
                        if (store.plan == null && context.mounted) Navigator.of(context).maybePop();
                      },
                trashKey: 'order-trash-${d.id}',
                nameKey: 'order-name-${d.id}',
              );
            },
          ),
        ),
      ],
    );
  }
}

class _OrderRow extends StatelessWidget {
  const _OrderRow({
    super.key,
    required this.index,
    required this.place,
    required this.name,
    required this.moves,
    required this.movesKey,
    required this.today,
    required this.open,
    required this.canDrag,
    required this.onUp,
    required this.onDown,
    required this.onRemove,
    required this.trashKey,
    required this.nameKey,
  });

  final int index, place;
  final String name;

  /// The day's exercises in one line; empty: none.
  final String moves;
  final String movesKey;
  final bool today, open, canDrag;
  final VoidCallback? onUp, onDown, onRemove;
  final String trashKey, nameKey;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Semantics(
      container: true,
      label: ['$place', if (today) t('day.today'), name, if (moves.isNotEmpty) moves].join(', '),
      excludeSemantics: true,
      customSemanticsActions: {
        if (onUp case final up?) CustomSemanticsAction(label: t('today.moveUp')): up,
        if (onDown case final down?) CustomSemanticsAction(label: t('today.moveDown')): down,
        if (onRemove case final remove?) CustomSemanticsAction(label: t('today.removeYes')): remove,
      },
      child: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Container(
          decoration: BoxDecoration(color: p.bg, border: Border.all(color: p.ink, width: 2)),
          child: Row(
            children: [
              // Only the name lifts the row: the trash takes taps (D661).
              Expanded(
                child: ReorderableDelayedDragStartListener(
                  index: index,
                  enabled: canDrag,
                  child: Container(
                    color: p.bg,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.only(left: 10, right: 4),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              name,
                              key: ValueKey(nameKey),
                              maxLines: 1,
                              style: display(17, p.ink).copyWith(
                                letterSpacing: 1,
                                height: 1.2,
                                decoration: open ? TextDecoration.underline : null,
                                decorationColor: p.ink,
                                decorationThickness: 2,
                              ),
                            ),
                          ),
                        ),
                        if (moves.isNotEmpty)
                          MediaQuery.withClampedTextScaling(
                            maxScaleFactor: 1.3,
                            child: Text(
                              moves,
                              key: ValueKey(movesKey),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: mono(11, p.ink.withValues(alpha: 0.7)).copyWith(height: 1.2),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              if (onRemove != null)
                Pressable(
                  key: ValueKey(trashKey),
                  onTap: onRemove,
                  child: SizedBox(width: 44, height: 44, child: Center(child: PxIcon('trash', size: 22, color: p.ink))),
                ),
            ],
          ),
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
