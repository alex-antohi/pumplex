// COMPLETE QUEST: the button in the dots row, the "done" tag, and the
// KEEP CHANGES / SAVE AS A PLAN DAY sheet after the card.

import 'package:flutter/material.dart';

import '../game/exercises.dart';
import '../game/plan.dart';
import '../i18n.dart';
import '../labels.dart';
import '../pumplex.dart';
import '../store.dart';

/// The joke lines of the QUEST COMPLETE card.
const questDoneJokes = ['questDone.joke.1', 'questDone.joke.2', 'questDone.joke.3', 'questDone.joke.4', 'questDone.joke.5'];

/// Quiet (ink outline) while some Today card has 0 sets; [loud] (lime, a
/// slow pulse) when every card has a set. [done]: a tag, not a button.
class QuestDoneButton extends StatefulWidget {
  const QuestDoneButton({super.key, required this.done, required this.loud, required this.onTap});

  final bool done, loud;
  final VoidCallback onTap;

  @override
  State<QuestDoneButton> createState() => _QuestDoneButtonState();
}

class _QuestDoneButtonState extends State<QuestDoneButton> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  void _sync() {
    final run = widget.loud && !widget.done && !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (run && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (!run && _pulse.isAnimating) {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(QuestDoneButton old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    if (widget.done) {
      return FittedBox(
        fit: BoxFit.scaleDown,
        child: Tag(t('questDone.tag'), key: const ValueKey('quest-done-tag'), bg: kNight, fg: p.lime, size: 13, angle: 0),
      );
    }
    final fill = widget.loud ? p.lime : Colors.transparent;
    final fg = widget.loud ? buttonText(p, p.lime) : p.ink;
    return Semantics(
      button: true,
      child: GestureDetector(
        key: const ValueKey('complete-quest'),
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: SizedBox(
          height: 48, // the tap target (>= 44 dp) is the whole row height
          child: Padding(
            // A few dp above the bottom edge; the tap area stays the row.
            padding: const EdgeInsets.only(bottom: 6),
            child: Center(
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (context, child) => Transform.scale(scale: 1 + 0.06 * _pulse.value, child: child),
              child: Container(
                constraints: const BoxConstraints(minHeight: 34),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: fill, border: Border.all(color: widget.loud ? kNight : p.ink, width: 2)),
                alignment: Alignment.center,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(t('questDone.button'), maxLines: 1, style: display(14, fg).copyWith(letterSpacing: 1)),
                ),
              ),
            ),
            ),
          ),
        ),
      ),
    );
  }
}

/// After the card: KEEP CHANGES (quest day changed), SAVE AS A PLAN DAY (no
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
