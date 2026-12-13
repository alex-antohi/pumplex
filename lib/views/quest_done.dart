// FINISH (D376): the SAVE / DISCARD / KEEP GOING question, then on SAVE the
// KEEP CHANGES / SAVE AS A PLAN DAY sheet and the screen shake. There is no
// WORKOUT DONE tag (D156) and no results state (D378). The FINISH sign is in
// lib/views/area_signs.dart (D163).

import 'package:flutter/material.dart';

import '../game/exercises.dart';
import '../game/plan.dart';
import '../i18n.dart';
import '../labels.dart';
import '../pumplex.dart';
import '../store.dart';

enum FinishChoice { save, discard }

/// FINISH (D376): SAVE, DISCARD (the [sets] and their XP go) or KEEP GOING
/// (also a tap outside: null).
Future<FinishChoice?> askFinish(BuildContext context, {required int sets}) => askDialog<FinishChoice>(
      context,
      title: t('questDone.finishTitle'),
      detail: tn('sets', sets),
      keyPrefix: 'finish',
      actions: (context) {
        final p = Pal.of(context);
        Widget action(String key, String label, FinishChoice? choice, Color color, {bool small = true}) => BrutalButton(
              key: ValueKey(key),
              small: small,
              color: color,
              onTap: () => Navigator.pop(context, choice),
              child: Text(label, textAlign: TextAlign.center),
            );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            action('finish-save', t('nav.save'), FinishChoice.save, p.lime, small: false),
            action('finish-discard', t('questDone.discard'), FinishChoice.discard, p.pink),
            action('finish-keep', t('questDone.keepGoing'), null, p.sky),
          ],
        );
      },
    );

/// After SAVE: KEEP CHANGES (quest day changed), SAVE AS A PLAN DAY (no
/// quest), or nothing (today is the plan day as it is).
Future<void> showQuestDoneSheet(BuildContext context, LogStore store) async {
  final q = store.questToday;
  if (q != null && !store.todayDiffersFromQuest) return;
  final kind = dayKindOf([for (final id in store.todayIds) ?exerciseCatalog.byId[id]]);
  var full = false;
  await showBrutalSheet(
    context,
    (sheet) => StatefulBuilder(
      builder: (context, setState) {
        final p = Pal.of(context);
        Widget action(String key, String label, VoidCallback onTap, Color color) => BrutalButton(
              key: ValueKey(key),
              color: color,
              onTap: onTap,
              child: Text(label, textAlign: TextAlign.center),
            );
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(q != null ? t('questDone.keepTitle') : t('questDone.saveTitle'), style: display(22, p.ink)),
                const SizedBox(height: 6),
                Text(q != null ? planDayLabel(q, store.plan) : planKindLabel(kind), style: display(16, p.accentText(p.lime))),
                const SizedBox(height: 14),
                if (full)
                  Text(t('questDone.full'), key: const ValueKey('quest-plan-full'), style: display(16, p.accentText(p.orange)))
                else if (q != null)
                  action('quest-keep', t('questDone.keep'), () {
                    store.keepTodayInQuest();
                    Navigator.pop(sheet);
                  }, p.lime)
                else
                  action('quest-save', t('questDone.save', {'kind': planKindLabel(kind)}), () {
                    if (store.saveTodayAsDay(kind) == null) {
                      setState(() => full = true);
                    } else {
                      Navigator.pop(sheet);
                    }
                  }, p.lime),
                const SizedBox(height: 10),
                action('quest-nope', t('questDone.nope'), () => Navigator.pop(sheet), p.sky),
              ],
            ),
          ),
        );
      },
    ),
  );
}

/// A short screen shake (~300 ms) each time [run] changes; none when the
/// phone asks for no animations.
class QuestShake extends StatefulWidget {
  const QuestShake({super.key, required this.run, required this.child});

  final int run;
  final Widget child;

  @override
  State<QuestShake> createState() => _QuestShakeState();
}

class _QuestShakeState extends State<QuestShake> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));

  @override
  void didUpdateWidget(QuestShake old) {
    super.didUpdateWidget(old);
    if (widget.run != old.run && !(MediaQuery.maybeDisableAnimationsOf(context) ?? false)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final v = _c.value;
          final dx = v == 0 || v >= 1 ? 0.0 : 6 * (1 - v) * ((v * 10).floor().isEven ? 1 : -1);
          return Transform.translate(offset: Offset(dx, 0), child: child);
        },
        child: widget.child,
      );
}
