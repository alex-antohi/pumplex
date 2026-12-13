// The dialogue bar of the lifting buddy (D229, D230,
// docs/tickets/lifting-buddy/01): at the bottom of the screen, under the
// card (D238), always on screen. It draws the button set of the screen
// state (D273, D276): small options, and one big button or none. HOME
// ([BarSet.home]): NEW WORKOUT, EDIT PLAN, HISTORY over START WORKOUT;
// NEW WORKOUT turns it into PLAN DAY, JUST TODAY over a quiet BACK. After
// FINISH ([BarSet.results]): SEE SESSION over BACK HOME. Today's
// set ([BarSet.workout]) is one row of small options: HISTORY (D239),
// NEXT MOVE, ONE MORE SET, UNDO; under it DONE – YOUR TURN, full width, the
// biggest and brightest and the lowest, in the thumb zone. TIP is a tap on
// the Buddy, not a button (D279).

import 'package:flutter/material.dart';

import '../i18n.dart';
import '../pumplex.dart';

/// The bar's parts, in dp: the top gap (under the stage front's 3 dp edge),
/// the small row, the gap, the big button and the bottom gap.
const dialogueTopGap = 4.0, dialogueDoneHeight = 52.0, dialogueGap = 6.0, dialogueOptionHeight = 48.0, dialogueBottomGap = 4.0;

/// The height of a two-row bar, the stage front's 3 dp edge included.
const dialogueBarHeight = 3 + dialogueTopGap + dialogueDoneHeight + dialogueGap + dialogueOptionHeight + dialogueBottomGap;

/// One button of the bar: its widget [key], its shown [label] and its
/// action. A null [onTap] shows it off (dimmed, no tap). [haptic] is false
/// when the action has a feel of its own. [quiet]: a big button that is not
/// lime (BACK), in the small buttons' colours.
class BarButton {
  const BarButton({required this.key, required this.label, this.onTap, this.haptic = true, this.quiet = false});

  final String key, label;
  final VoidCallback? onTap;
  final bool haptic, quiet;
}

/// The buttons of the bar in one screen state: the [small] ones and the
/// [big] one (or none). Two rows, the big one under the small ones; with
/// [oneRow] (or with only one kind) one row, the big one wide at the right.
class BarSet {
  const BarSet({this.small = const [], this.big, this.oneRow = false});

  /// The set of HOME (D273). START WORKOUT has no haptic here: the start
  /// has its own.
  BarSet.home({VoidCallback? onStart, VoidCallback? onNew, VoidCallback? onEdit, VoidCallback? onHistory})
      : this(
          small: [
            BarButton(key: 'dialogue-new', label: t('dialogue.new'), onTap: onNew),
            BarButton(key: 'dialogue-edit', label: t('today.quest.editPlan'), onTap: onEdit),
            BarButton(key: 'dialogue-history', label: t('dialogue.history'), onTap: onHistory),
          ],
          big: BarButton(key: 'dialogue-start', label: t('today.quest.accept'), onTap: onStart, haptic: false),
        );

  /// NEW WORKOUT was tapped on HOME (D273): a new plan day, or just today.
  BarSet.newWorkout({VoidCallback? onPlanDay, VoidCallback? onJustToday, VoidCallback? onBack})
      : this(
          small: [
            BarButton(key: 'dialogue-plan-day', label: t('dialogue.planDay'), onTap: onPlanDay),
            BarButton(key: 'dialogue-just-today', label: t('buddy.hub.justToday'), onTap: onJustToday),
          ],
          big: BarButton(key: 'dialogue-back', label: t('nav.back'), onTap: onBack, quiet: true),
        );

  /// The set of the results state after FINISH (D281).
  BarSet.results({VoidCallback? onHome, VoidCallback? onSee})
      : this(
          small: [BarButton(key: 'dialogue-see-session', label: t('dialogue.seeSession'), onTap: onSee)],
          big: BarButton(key: 'dialogue-back-home', label: t('dialogue.backHome'), onTap: onHome),
        );

  /// The set of the workout. With no exercise card every callback is null.
  /// DONE and UNDO have no haptic here: the set path plays the set's feel
  /// (D94).
  BarSet.workout({VoidCallback? onDone, VoidCallback? onHistory, VoidCallback? onNext, VoidCallback? onMore, VoidCallback? onUndo})
      : this(
          small: [
            BarButton(key: 'dialogue-history', label: t('dialogue.history'), onTap: onHistory),
            BarButton(key: 'dialogue-next', label: t('dialogue.next'), onTap: onNext),
            BarButton(key: 'dialogue-more', label: t('dialogue.more'), onTap: onMore),
            BarButton(key: 'dialogue-undo', label: t('nav.undo'), onTap: onUndo, haptic: false),
          ],
          big: BarButton(key: 'dialogue-done', label: t('dialogue.done'), onTap: onDone, haptic: false),
        );

  final List<BarButton> small;
  final BarButton? big;
  final bool oneRow;

  bool get _twoRows => !oneRow && big != null && small.isNotEmpty;

  /// The whole bar, the stage front's 3 dp edge included: what the workout
  /// layout keeps free at the bottom.
  double get height => _twoRows
      ? dialogueBarHeight
      : 3 + dialogueTopGap + (big != null ? dialogueDoneHeight : dialogueOptionHeight) + dialogueBottomGap;
}

/// The dialogue bar with the buttons of [set].
class DialogueBar extends StatelessWidget {
  const DialogueBar({super.key, required this.set});

  final BarSet set;

  @override
  Widget build(BuildContext context) {
    final options = [
      for (final (i, b) in set.small.indexed) ...[
        if (i > 0) const SizedBox(width: 5),
        Expanded(child: _Option(key: ValueKey(b.key), label: b.label, onTap: b.onTap, haptic: b.haptic)),
      ],
    ];
    final big = switch (set.big) {
      final b? => _BigButton(key: ValueKey(b.key), label: b.label, onTap: b.onTap, haptic: b.haptic, quiet: b.quiet),
      null => null,
    };
    Widget row(double height, List<Widget> children) =>
        SizedBox(height: height, child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: children));
    return Padding(
      padding: const EdgeInsets.only(top: dialogueTopGap, bottom: dialogueBottomGap),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (set._twoRows) ...[
            row(dialogueOptionHeight, options),
            const SizedBox(height: dialogueGap),
            SizedBox(height: dialogueDoneHeight, width: double.infinity, child: big),
          ] else if (big != null)
            row(dialogueDoneHeight, [
              ...options,
              if (options.isNotEmpty) const SizedBox(width: 5),
              Expanded(flex: 2 * (set.small.isEmpty ? 1 : set.small.length), child: big),
            ])
          else
            row(dialogueOptionHeight, options),
        ],
      ),
    );
  }
}

/// The big button (DONE – YOUR TURN, START WORKOUT): lime, a 3 dp ink
/// border, a hard shadow under it. [quiet] (BACK): night fill, chalk border
/// and text, as the small options.
class _BigButton extends StatelessWidget {
  const _BigButton({super.key, required this.label, this.onTap, this.haptic = true, this.quiet = false});

  final String label;
  final VoidCallback? onTap;
  final bool haptic, quiet;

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
          haptic: haptic,
          onTap: onTap,
          child: Container(
            margin: const EdgeInsets.only(right: 3, bottom: 3),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: quiet ? kNight : p.lime,
              border: Border.all(color: quiet ? Pal.chalkWhite : p.ink, width: 3),
              boxShadow: [BoxShadow(color: quiet ? const Color(0xFF0C0816) : p.ink, offset: const Offset(3, 3))],
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label, maxLines: 1, style: display(26, quiet ? Pal.chalkWhite : buttonText(p, p.lime)).copyWith(letterSpacing: 2)),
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
