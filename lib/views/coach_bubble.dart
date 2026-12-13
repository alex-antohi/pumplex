// The lifting buddy's coach bubble (D231, spec rule 7): one speech bubble
// at the top of the world, its tail pointing down at the buddy. It shows
// the newest coach line and keeps it until the next one. It takes the
// place of the area's tap hint (the object takes no tap any more, D229).
//
// The line itself comes from buddyLine (lib/game/buddy.dart); this file
// reads the store for it and fills the text.

import 'dart:math';

import 'package:flutter/material.dart';

import '../game/buddy.dart';
import '../i18n.dart';
import '../pumplex.dart';
import '../store.dart';
import '../game/model.dart' show SetLog;
import 'set_log.dart' show kgText, pipText;

/// The bubble's height at the normal text size, and its tail.
const coachBubbleHeight = 58.0, coachTailHeight = 10.0;

/// The least width of the bubble beside the buddy; with less room it
/// spans the world over him.
const coachSideMin = 170.0;

/// Where the bubble goes in the world [world], its top at [top]: right of
/// the [lifter] (the sprite leaves a margin in its rect, so it may overlap
/// it by 14 dp), else across the world.
Rect coachBubbleRect({required Rect world, required double top, required Rect lifter}) {
  const h = coachBubbleHeight + coachTailHeight;
  final left = lifter.right - 14, right = world.right - 8;
  if (right - left >= coachSideMin) return Rect.fromLTRB(left, top, right, top + h);
  final w = min(340.0, world.width - 20);
  return Rect.fromLTWH(world.center.dx - w / 2, top, w, h);
}

/// The tail of [bubble]: its x on the bubble and how far its tip leans
/// sideways, down at the [lifter]'s head.
({double x, double lean}) coachTail(Rect bubble, Rect lifter) =>
    bubble.left > lifter.center.dx ? (x: 24.0, lean: -16.0) : (x: lifter.center.dx - bubble.left, lean: 0.0);

/// The coach line for [event] on the card of exercise [e].
BuddyLine? coachLineFor(LogStore store, TodayEntry e, BuddyEvent event, {bool firstWorkout = false, int tipStep = 0, int historyStep = 0}) {
  final id = e.id;
  final sets = store.setsToday(id);
  final last = store.lastDaySets(id);
  final logs = store.setLogs(id);
  final today = store.todayIds;
  final hist = event == BuddyEvent.history ? store.lastDaySets(id, sameMove: true) : null;
  return buddyLine(
    event,
    name: displayName(e.exercise),
    sets: sets,
    next: store.nextSetLog(id),
    done: logs.isEmpty ? null : logs.last,
    lastTime: last?.other == null ? (last?.log ?? const []) : const [],
    loaded: store.isLoadedMove(id),
    lastCard: today.isNotEmpty && today.last == id,
    target: buddyTarget(last?.sets),
    firstWorkout: firstWorkout,
    pattern: e.exercise.pattern ?? e.card.pattern,
    tipStep: tipStep,
    // HISTORY (D239): the data the card's LAST TIME / BEST box had (D159):
    // last time with this move; the best of this variation, else of the
    // variation last time was.
    historyLast: hist?.log,
    historyLastSets: hist?.sets ?? 0,
    best: event != BuddyEvent.history ? null : store.bestSet(id) ?? (hist?.other == null ? null : store.bestSet(hist!.other!)),
    historyStep: historyStep,
  );
}

/// The text of [line] in the current language: kilos with the language's
/// decimal mark, reps as "8 reps", the FINISH sign's word.
String coachText(BuddyLine line) => t(line.key, {
      'finish': t('questDone.button'),
      for (final MapEntry(:key, :value) in line.args.entries)
        key: switch (value) {
          final BuddyLine l => coachText(l),
          final double kg => kgText(kg),
          final List<SetLog> sets => sets.map((l) => pipText(l).replaceAll('.', t('num.decimal'))).join(', '),
          final int n when key == 'count' => tn('sets', n).toLowerCase(),
          final int n when key == 'reps' => tn('buddy.reps', n),
          final int n when key == 'moves' => tn('buddy.hub.moves', n).toLowerCase(),
          final int n when key == 'times' => tn('buddy.hub.times', n),
          final int n when key == 'days' => tn('buddy.hub.days', n),
          _ => value,
        },
    });

/// The bubble with [text], [width] wide, its [tail] at x from its left
/// edge, the tip leaning sideways. A new [run] pops it a little (not with
/// reduced motion).
class CoachBubble extends StatelessWidget {
  const CoachBubble({super.key, required this.text, required this.width, required this.tail, this.run = 0, this.maxLines = 3});

  final String text;
  final double width;
  final ({double x, double lean}) tail;
  final int run;

  /// HOME's facts are longer than a set plan: they get more lines.
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.of(context).disableAnimations;
    final ink = kNight, chalk = Pal.chalkWhite;
    // Big fonts get up to 1.3x; the bubble then grows, it does not cut.
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
    final box = Container(
      key: const ValueKey('coach-bubble'),
      width: width,
      constraints: const BoxConstraints(minHeight: coachBubbleHeight),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: chalk,
        border: Border.all(color: ink, width: 3),
        boxShadow: [BoxShadow(color: ink, offset: const Offset(4, 4))],
      ),
      child: Text(
        text,
        key: const ValueKey('coach-line'),
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        textScaler: scaler,
        style: mono(12.5, ink).copyWith(height: 1.25),
      ),
    );
    final bubble = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        box,
        // The tail overlaps the border by 3 dp, so the line runs into it.
        Transform.translate(
          offset: const Offset(0, -3),
          child: CustomPaint(
            size: Size(width, coachTailHeight),
            painter: _Tail(x: tail.x.clamp(18.0, max(18.0, width - 18)), lean: tail.lean, fill: chalk, ink: ink),
          ),
        ),
      ],
    );
    return Semantics(
      liveRegion: true,
      label: text,
      excludeSemantics: true,
      child: still
          ? bubble
          : TweenAnimationBuilder<double>(
              key: ValueKey('coach-pop-$run'),
              tween: Tween(begin: 0.94, end: 1),
              duration: const Duration(milliseconds: 180),
              builder: (_, s, child) => Transform.scale(scale: s, alignment: Alignment.bottomLeft, child: child),
              child: bubble,
            ),
    );
  }
}

/// The bubble's tail: a chalk triangle from [x] down to a tip [lean] dp
/// sideways, ink on its two slanted sides.
class _Tail extends CustomPainter {
  _Tail({required this.x, required this.lean, required this.fill, required this.ink});

  final double x, lean;
  final Color fill, ink;

  @override
  void paint(Canvas canvas, Size size) {
    const half = 9.0;
    final tip = Offset(x + lean, size.height);
    final path = Path()
      ..moveTo(x - half, 0)
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(x + half, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = fill);
    final line = Paint()
      ..color = ink
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.square;
    canvas.drawLine(Offset(x - half, 0), tip, line);
    canvas.drawLine(Offset(x + half, 0), tip, line);
  }

  @override
  bool shouldRepaint(_Tail old) => old.x != x || old.lean != lean || old.fill != fill || old.ink != ink;
}
