// The lifting buddy's coach bubble (D231, spec rule 7): one speech bubble
// at the top of the world, its tail pointing down at the buddy. It shows
// the newest coach line and keeps it until the next one. It takes the
// place of the area's tap hint (the object takes no tap any more, D229).
//
// The line itself comes from buddyLine (lib/game/buddy.dart); this file
// reads the store for it and fills the text.

import 'dart:math';

import 'package:flutter/material.dart';

import '../dates.dart';
import '../game/buddy.dart';
import '../game/exercises.dart';
import '../game/model.dart' show Session, SetLog;
import '../game/plan.dart' show dayKindOf;
import '../i18n.dart';
import '../labels.dart';
import '../pumplex.dart';
import '../store.dart';
import 'set_log.dart' show kgText;

/// The bubble's height at the normal text size, and its tail.
const coachBubbleHeight = 58.0, coachTailHeight = 10.0;

/// Where the bubble goes in the world [world], its top at [top]: always
/// right of the [lifter] (the sprite leaves a margin in its rect, so it may
/// overlap it by 14 dp). The scene window leaves no sky above his head
/// (D473), and he is drawn over the world: a wider bubble would hide behind
/// him.
Rect coachBubbleRect({required Rect world, required double top, required Rect lifter}) =>
    Rect.fromLTRB(lifter.right - 14, top, world.right - 8, top + coachBubbleHeight + coachTailHeight);

/// Big fonts get up to 1.3x.
TextScaler _bubbleScaler(BuildContext context) => MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);

TextStyle _bubbleStyle() => mono(12.5, kNight).copyWith(height: 1.25);

/// The tail of [bubble]: its x on the bubble and how far its tip leans
/// sideways, down at the [lifter]'s head.
({double x, double lean}) coachTail(Rect bubble, Rect lifter) =>
    bubble.left > lifter.center.dx ? (x: 24.0, lean: -16.0) : (x: lifter.center.dx - bubble.left, lean: 0.0);

/// The coach line for [event] on the card of exercise [e].
BuddyLine? coachLineFor(LogStore store, TodayEntry e, BuddyEvent event, {bool firstWorkout = false, int tapStep = 0, int? undone}) {
  final id = e.id;
  final sets = store.setsToday(id);
  final last = store.lastDaySets(id);
  final logs = store.setLogs(id);
  final today = store.todayIds;
  // A Buddy tap reads the past workouts (D452): of this variation, else of
  // the exercise's other variations, as last time does.
  final tap = event == BuddyEvent.tap;
  final all = tap ? store.lastDaysSets(id, days: 1 << 30, sameMove: true) : null;
  final own = all?.where((d) => d.other == null).toList();
  final days = own == null || own.isEmpty ? all ?? const [] : own;
  final hist = days.firstOrNull;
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
    tapStep: tapStep,
    // The best of this variation, else of the variation last time was.
    historyLast: hist?.log,
    historyLastSets: hist?.sets ?? 0,
    best: !tap ? null : store.bestSet(id) ?? (hist?.other == null ? null : store.bestSet(hist!.other!)),
    past: [for (final d in days.take(3)) (date: dayMonth(parseDateKey(d.date)), log: d.log, sets: d.sets)],
    undone: undone,
  );
}

/// The name of the finished workout [s]: its plan day, else its kind.
String resultDayLabel(LogStore store, Session s) {
  final id = s.from?.planDayId;
  final d = id == null ? null : store.plan?.dayById(id);
  return d != null
      ? planDayLabel(d, store.plan)
      : planKindLabel(dayKindOf([for (final e in s.exercises) ?exerciseCatalog.byId[e.exerciseId]]));
}

/// The result lines of the saved workout [s] (D378).
/// "Last time" is the workout before of the same plan day, or the one LAST
/// TIME repeated; a one-off workout has none. [from]: what the workout was
/// started from, before SAVE AS A PLAN DAY made it a new day's.
List<BuddyLine> resultLinesFor(LogStore store, Session s) {
  final before = [for (final x in store.history) if (x.id != s.id) x];
  final start = s.from;
  final day = start?.planDayId;
  final last = day != null
      ? before.where((x) => x.from?.planDayId == day && x.totalSets > 0).firstOrNull
      : before.where((x) => x.id == start?.sessionId).firstOrNull;
  final next = store.nextPlanDay;
  return resultLines(
    day: resultDayLabel(store, s).toUpperCase(),
    sets: s.totalSets,
    lastSets: last?.totalSets,
    moves: [
      for (final e in s.exercises)
        if (exerciseCatalog.byId[e.exerciseId] case final m?)
          (
            name: displayName(m),
            bodyweight: !store.isLoadedMove(m.id) && m.equipment == 'body only' && !m.id.toLowerCase().contains('weighted'),
            log: e.log.take(e.sets).toList(),
            before: [
              for (final x in before)
                for (final o in x.exercises)
                  if (o.exerciseId == e.exerciseId) ...o.log.take(o.sets),
            ],
          ),
    ],
    xp: store.xpOfSession(s),
    next: next == null ? null : planDayLabel(next, store.plan).toUpperCase(),
  );
}

/// The text of [line] in the current language: kilos with the language's
/// decimal mark, reps as "8 reps", the FINISH sign's word.
String coachText(BuddyLine line) => t(line.key, {
      'finish': t('questDone.button'),
      if (line.args['kg'] case final double kg) 'kilos': tn('buddy.kilos', kg == 1 ? 1 : 2),
      for (final MapEntry(:key, :value) in line.args.entries)
        key: switch (value) {
          final BuddyLine l => coachText(l),
          final List<BuddyLine> lines => lines.map(coachText).join('\n'),
          final double kg => kgText(kg),
          final List<SetLog> sets => _setsText(sets),
          final int n when key == 'count' => tn('sets', n).toLowerCase(),
          final int n when key == 'reps' => tn('buddy.reps', n),
          final int n when key == 'moves' => tn('buddy.hub.moves', n).toLowerCase(),
          final int n when key == 'times' => tn('buddy.hub.times', n),
          final int n when key == 'days' => tn('buddy.hub.days', n),
          _ => value,
        },
    });

/// Last time's sets with their units: the sets in a row at one weight make one
/// part ("62.5 kg × 6, 5"). Sets with no reps give the weight and their count,
/// bodyweight sets their reps.
String _setsText(List<SetLog> sets) {
  double? kgOf(SetLog l) => l.kg == 0 ? null : l.kg;
  final parts = <List<SetLog>>[];
  for (final l in sets) {
    final p = parts.lastOrNull?.first;
    if (p != null && kgOf(p) == kgOf(l) && (p.reps == null) == (l.reps == null)) {
      parts.last.add(l);
    } else {
      parts.add([l]);
    }
  }
  String part(List<SetLog> p) {
    final kg = kgOf(p.first), count = tn('sets', p.length).toLowerCase();
    if (p.first.reps == null) return kg == null ? count : t('buddy.history.kgSets', {'kg': kgText(kg), 'count': count});
    if (kg == null) return p.map((l) => tn('buddy.reps', l.reps!)).join(', ');
    return t('buddy.history.kgReps', {'kg': kgText(kg), 'reps': p.map((l) => l.reps).join(', ')});
  }

  return parts.map(part).join('; ');
}

/// The bubble with [text], [width] wide, its [tail] at x from its left
/// edge, the tip leaning sideways. A new [run] pops it a little (not with
/// reduced motion).
class CoachBubble extends StatelessWidget {
  const CoachBubble({super.key, required this.text, required this.width, required this.tail, this.run = 0, this.oneEach = false, this.headY, this.maxHeight, this.announce = true});

  /// A screen reader says the line when it shows. False for the new-area line:
  /// the LEVEL burst has said it (D567).
  final bool announce;

  final String text;
  final double width;
  final ({double x, double lean}) tail;
  final int run;

  /// The text is a list (HISTORY, D452, D495): one entry each. A wide entry
  /// wraps at the full size; the text follows the system font scale.
  final bool oneEach;

  /// Where the Buddy's chin is, as y from the top of the bubble. A bubble
  /// taller than a line or two has its tail on the left edge, level with the
  /// chin, not at the floor (D495).
  final double? headY;

  /// The most height the bubble may have, tail included. A HISTORY list that
  /// needs more has its longest entries cut to fewer lines, each ending in
  /// "…" (D495). The text keeps its size.
  final double? maxHeight;


  /// The lines each entry shows (all of them, or fewer to fit [maxHeight])
  /// and the height of the bubble body.
  ({List<int> lines, double body}) _fit(TextScaler scaler, TextStyle style) {
    final lines = <int>[];
    var rowHeight = 0.0;
    for (final s in oneEach ? text.split('\n') : [text]) {
      final p = TextPainter(text: TextSpan(text: s, style: style), textDirection: TextDirection.ltr, textScaler: scaler)
        ..layout(maxWidth: max(0.0, width - 26));
      final n = max(1, p.computeLineMetrics().length);
      lines.add(n);
      rowHeight = p.height / n;
      p.dispose();
    }
    final room = maxHeight;
    if (oneEach && room != null && rowHeight > 0) {
      // A line of text at least for each entry; the longest give lines up first.
      final budget = max(lines.length, ((room - coachTailHeight - 18) / rowHeight).floor());
      while (lines.fold(0, (a, b) => a + b) > budget) {
        final longest = lines.indexOf(lines.reduce(max));
        lines[longest]--;
      }
    }
    return (lines: lines, body: max(coachBubbleHeight, lines.fold(0, (a, b) => a + b) * rowHeight + 18));
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.of(context).disableAnimations;
    final ink = kNight, chalk = Pal.chalkWhite;
    // The bubble grows with the line, it does not cut.
    final scaler = oneEach ? MediaQuery.textScalerOf(context) : _bubbleScaler(context);
    final style = _bubbleStyle();
    final fit = _fit(scaler, style);
    Widget line(String s, {Key? key, int? cap}) => Text(s, key: key, textScaler: scaler, style: style, maxLines: cap, overflow: cap == null ? null : TextOverflow.ellipsis);
    final words = !oneEach
        ? line(text, key: const ValueKey('coach-line'))
        : Column(
            key: const ValueKey('coach-line'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [for (final (i, s) in text.split('\n').indexed) line(s, cap: fit.lines[i])],
          );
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
      child: words,
    );
    // The tail points down at the Buddy's head from the bottom of the bubble.
    // A taller bubble would have its tip far below the head: its tail is on
    // the left edge then, level with the head (D495).
    final bodyHeight = fit.body;
    final headY = this.headY;
    final side = headY != null && bodyHeight > coachBubbleHeight + 16;
    final bubble = Stack(
      clipBehavior: Clip.none,
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            box,
            if (!side)
              // The tail overlaps the border by 3 dp, so the line runs into it.
              Transform.translate(
                offset: const Offset(0, -3),
                child: CustomPaint(
                  key: const ValueKey('coach-tail'),
                  size: Size(width, coachTailHeight),
                  painter: _Tail(x: tail.x.clamp(18.0, max(18.0, width - 18)), lean: tail.lean, fill: chalk, ink: ink),
                ),
              ),
          ],
        ),
        if (side)
          Positioned(
            left: -7,
            top: headY.clamp(14.0, max(14.0, bodyHeight - 14)) - 9,
            child: CustomPaint(key: const ValueKey('coach-tail-side'), size: const Size(10, 18), painter: _SideTail(fill: chalk, ink: ink)),
          ),
      ],
    );
    return Semantics(
      liveRegion: announce,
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

/// The tail on the left edge of a tall bubble: a chalk triangle pointing left,
/// ink on its two slanted sides.
class _SideTail extends CustomPainter {
  _SideTail({required this.fill, required this.ink});

  final Color fill, ink;

  @override
  void paint(Canvas canvas, Size size) {
    final tip = Offset(0, size.height / 2);
    final path = Path()
      ..moveTo(size.width, 0)
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = fill);
    final line = Paint()
      ..color = ink
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.square;
    canvas.drawLine(Offset(size.width, 0), tip, line);
    canvas.drawLine(Offset(size.width, size.height), tip, line);
  }

  @override
  bool shouldRepaint(_SideTail old) => old.fill != fill || old.ink != ink;
}
