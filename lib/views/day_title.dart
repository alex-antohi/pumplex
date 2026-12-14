// The day title area of the Home (D448, D449): the day's sign with its name
// and progress, the TODAY tag and the dots of the day pages.

import 'package:flutter/material.dart';

import '../game/exercises.dart';
import '../game/plan.dart' show dayKindOf;
import '../i18n.dart';
import '../labels.dart';
import '../pumplex.dart';
import '../store.dart';
import 'area_signs.dart';
import 'carousel.dart';

/// The name of day page [key].
String dayPageName(LogStore store, String key) {
  final d = store.plan?.dayById(key);
  if (d != null) return planDayLabel(d, store.plan);
  return t(switch (key) {
    LogStore.lastKey => 'today.quest.last',
    LogStore.newKey => 'dialogue.new',
    _ => 'today.quest.noPlan',
  });
}

/// The name of the open day, in capitals: the plan day's, else the kind of
/// a running one-off, else the page's name.
String openDayName(LogStore store) {
  final key = store.cardKey;
  final d = store.plan?.dayById(key);
  final name = d == null && store.started
      ? planKindLabel(dayKindOf([
          for (final id in store.todayIds)
            if (exerciseCatalog.byId[id] case final m?) m,
        ]))
      : dayPageName(store, key);
  return name.toUpperCase();
}

/// The open day's progress: the exercises with a set, of all, with a check
/// mark when all have one ("2/5"). Null: no exercise.
String? openDayProgress(LogStore store) {
  final ids = store.todayIds;
  if (ids.isEmpty) return null;
  final done = ids.where((id) => store.setsToday(id) > 0).length;
  return '$done/${ids.length}${done == ids.length ? ' ✓' : ''}';
}

/// The day's sign (D449): its name and progress; a tap ([onTap], null: off)
/// opens the DAY sheet. TODAY stands by it on today's day before the first set.
class DayTitle extends StatelessWidget {
  const DayTitle({super.key, required this.store, required this.areaId, required this.onTap});

  final LogStore store;
  final String areaId;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          if (!store.started && store.cardKey == store.nextPlanDay?.id) ...[
            Tag(t('buddy.hub.today'), key: const ValueKey('day-today'), bg: Pal.of(context).pink, fg: Pal.of(context).on, size: 13, angle: -2),
            const SizedBox(width: 6),
          ],
          DaySign(
            key: const ValueKey('day-edit'),
            areaId: areaId,
            name: openDayName(store),
            progress: openDayProgress(store),
            loud: store.allTodayCardsHaveSets,
            onTap: onTap,
          ),
        ],
      );
}

/// The day pages' dots, under the sign (D448): a tap on dot i gives [onTap] i.
class DayDots extends StatelessWidget {
  const DayDots({super.key, required this.store, required this.onTap});

  final LogStore store;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final pages = store.dayPages;
    return CarouselDots(
      prefix: 'day',
      height: 32,
      ids: pages,
      names: [for (final id in pages) dayPageName(store, id)],
      current: store.cardKey,
      colorOf: (_) => Pal.of(context).pink,
      onTap: onTap,
    );
  }
}
