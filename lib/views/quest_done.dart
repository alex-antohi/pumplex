// FINISH (D376): the SAVE / DISCARD / KEEP GOING question, and the screen
// shake of SAVE. There is no WORKOUT DONE tag (D156), no results state (D378)
// and no plan question (D387). The FINISH sign is in
// lib/views/area_signs.dart (D163).

import 'package:flutter/material.dart';

import '../i18n.dart';
import '../pumplex.dart';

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
              child: accentRoom(Text(label, textAlign: TextAlign.center), size: small ? 15 : 18),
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
