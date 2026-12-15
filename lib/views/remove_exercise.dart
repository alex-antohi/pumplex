// REMOVE of an exercise (D479): the store change and the one question it may
// need. The screen-reader action of a card title uses it (D484).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../i18n.dart';
import '../labels.dart';
import '../pumplex.dart';
import '../store.dart';

/// Removes exercise [e] from the card shown, with its logged sets. It asks
/// first when sets go or the plan day goes, one question for both. False:
/// the lifter kept it.
Future<bool> askRemoveExercise(BuildContext context, LogStore store, TodayEntry e) async {
  final sets = store.setsToday(e.id);
  final day = store.todayIds.length == 1 ? store.plan?.dayById(store.cardKey) : null;
  if (sets > 0 || day != null) {
    final name = day == null ? '' : planDayLabel(day, store.plan).toUpperCase();
    final ok = await confirmRemove(
      context,
      title: t('today.removeName', {'name': displayName(e.exercise).toUpperCase()}),
      detail: day == null
          ? tn('today.itsSets', sets)
          : sets > 0
              ? tn('today.itsSetsAndDay', sets, {'day': name})
              : t('today.dayToo', {'day': name}),
      yes: t('today.removeYes'),
      keep: t('today.removeKeep'),
      keyPrefix: 'today-remove',
    );
    if (!ok) return false;
  }
  HapticFeedback.mediumImpact();
  store.removeExercise(e.id);
  return true;
}
