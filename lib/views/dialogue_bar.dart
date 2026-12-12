// The dialogue bar of the lifting buddy (D229, D230,
// docs/tickets/lifting-buddy/01): at the bottom of the screen, under the
// card (D238), always on screen. One row of smaller options: TIP, HISTORY
// (D239), NEXT MOVE, ONE MORE SET, UNDO; under it DONE – YOUR TURN, full
// width, the biggest and brightest and the lowest, in the thumb zone.

import 'package:flutter/material.dart';

import '../i18n.dart';
import '../pumplex.dart';

/// The bar's parts, in dp: the top gap (under the stage front's 3 dp edge),
/// the option row, the gap, DONE and the bottom gap.
const dialogueTopGap = 4.0, dialogueDoneHeight = 52.0, dialogueGap = 6.0, dialogueOptionHeight = 48.0, dialogueBottomGap = 4.0;

/// The whole bar, the stage front's 3 dp edge included.
const dialogueBarHeight = 3 + dialogueTopGap + dialogueDoneHeight + dialogueGap + dialogueOptionHeight + dialogueBottomGap;

/// The dialogue bar. A null callback shows its button off (dimmed, no tap).
/// DONE has no haptic of its own: the set path plays the set's feel (D94).
class DialogueBar extends StatelessWidget {
  const DialogueBar({super.key, this.onDone, this.onTip, this.onHistory, this.onNext, this.onMore, this.onUndo});

  final VoidCallback? onDone, onTip, onHistory, onNext, onMore, onUndo;

  @override
  Widget build(BuildContext context) {
    final undo = t('nav.undo');
    return Padding(
      padding: const EdgeInsets.only(top: dialogueTopGap, bottom: dialogueBottomGap),
      child: Column(
        children: [
          SizedBox(
            height: dialogueOptionHeight,
            child: Row(
              children: [
                for (final (i, (key, text, tap)) in [
                  ('dialogue-tip', t('dialogue.tip'), onTip),
                  ('dialogue-history', t('dialogue.history'), onHistory),
                  ('dialogue-next', t('dialogue.next'), onNext),
                  ('dialogue-more', t('dialogue.more'), onMore),
                  ('dialogue-undo', undo, onUndo),
                ].indexed) ...[
                  if (i > 0) const SizedBox(width: 5),
                  // UNDO has its own light haptic (the set path, D94).
                  Expanded(child: _Option(key: ValueKey(key), label: text, onTap: tap, haptic: key != 'dialogue-undo')),
                ],
              ],
            ),
          ),
          const SizedBox(height: dialogueGap),
          SizedBox(
            height: dialogueDoneHeight,
            child: _DoneButton(key: const ValueKey('dialogue-done'), label: t('dialogue.done'), onTap: onDone),
          ),
        ],
      ),
    );
  }
}

/// DONE – YOUR TURN: lime, a 3 dp ink border, a hard shadow under it.
class _DoneButton extends StatelessWidget {
  const _DoneButton({super.key, required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final on = onTap != null;
    return Semantics(
      button: true,
      enabled: on,
      label: label,
      excludeSemantics: true,
      child: Opacity(
        opacity: on ? 1 : 0.4,
        child: Pressable(
          shift: 3,
          haptic: false, // the set has its own feel
          onTap: onTap,
          child: Container(
            margin: const EdgeInsets.only(right: 3, bottom: 3),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: p.lime,
              border: Border.all(color: p.ink, width: 3),
              boxShadow: [BoxShadow(color: p.ink, offset: const Offset(3, 3))],
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label, maxLines: 1, style: display(26, buttonText(p, p.lime)).copyWith(letterSpacing: 2)),
            ),
          ),
        ),
      ),
    );
  }
}

/// A smaller option: night fill, a 3 dp chalk border, chalk text that
/// wraps to two lines and shrinks to fit.
class _Option extends StatelessWidget {
  const _Option({super.key, required this.label, this.onTap, this.haptic = true});

  final String label;
  final VoidCallback? onTap;
  final bool haptic;

  @override
  Widget build(BuildContext context) {
    final on = onTap != null;
    return Semantics(
      button: true,
      enabled: on,
      label: label,
      excludeSemantics: true,
      child: Opacity(
        opacity: on ? 1 : 0.35,
        child: Pressable(
          shift: 2,
          haptic: haptic,
          onTap: onTap,
          child: Container(
            margin: const EdgeInsets.only(right: 2, bottom: 2),
            padding: const EdgeInsets.symmetric(horizontal: 3),
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: kNight,
              border: Border.fromBorderSide(BorderSide(color: Pal.chalkWhite, width: 3)),
              boxShadow: [BoxShadow(color: Color(0xFF0C0816), offset: Offset(2, 2))],
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label, maxLines: 2, textAlign: TextAlign.center, style: display(13, Pal.chalkWhite).copyWith(letterSpacing: 0.5, height: 1.05)),
            ),
          ),
        ),
      ),
    );
  }
}
