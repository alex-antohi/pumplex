// An area scene from the design team's PNG layers (docs/moodboard/areas,
// data in lib/game/area_art.dart): background, floor, shadow, the marks
// that count the sets, the object to hit, effect frames and the burst.
// Pixel art: whole-number scale only, nearest-neighbour, hard-stepped motion.
//
// The lifter is not drawn here: the shell draws the one character on top,
// at [sceneLifterRect].

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/area_art.dart';
import '../pumplex.dart';
import 'area_life.dart';
import 'area_loops.dart';

/// The colour of every mark in the first round (D75): one colour for all.
const markFirst = Color(0xFFC6FF3D);

/// Mark colours once every mark spot is used (D74): the marks start again
/// at the first spot, one colour per lap, so the new sets stand out.
const markLaps = [
  Color(0xFF3FD2FF),
  Color(0xFFFFA033),
  Color(0xFFA77BFF),
  Color(0xFFFF5FB0),
];

/// The colour of each ink (D110); natural is the area's own look (null).
const inkColors = <String, Color?>{
  'natural': null,
  'sky': Color(0xFF3FD2FF),
  'orange': Color(0xFFFFA033),
  'violet': Color(0xFFA77BFF),
  'pink': Color(0xFFFF5FB0),
};

/// The colour of a mark in lap [lap]. With an [ink], lap 0 has the ink,
/// lap 1 the first-round colour, and the later laps use [markLaps] without
/// the ink colour. With no ink: as before (D74, D75).
Color markColor(int lap, Color? ink) {
  if (ink == null) return lap == 0 ? markFirst : markLaps[(lap - 1) % markLaps.length];
  if (lap == 0) return ink;
  if (lap == 1) return markFirst;
  final rest = [for (final c in markLaps) if (c != ink) c];
  return rest[(lap - 2) % rest.length];
}

/// The grey of the burst text of a set with no XP (past the cap, D95).
const burstMutedInk = Color(0xFFB9B4C7);

/// How long the burst text shows after a hit, in ms: the burst picture's
/// frames and 700 ms more, inside the 1400 ms of the hit animation.
int burstTextMs(AreaArt a) => min(1300, a.burst.fold<int>(0, (t, f) => t + f.ms) + 700);

/// A hard dark outline for the burst text at scene scale [s]: 8 shadows
/// with no blur. One Text widget, so the text reads on any background.
List<Shadow> burstOutline(double s) {
  final d = max(1.5, s * 0.8);
  return [
    for (final (dx, dy) in const [(-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, -1), (-1, 1), (1, 1)])
      Shadow(color: kNight, offset: Offset(dx * d, dy * d)),
  ];
}

/// The lap of the set shown at mark spot [i] with [count] sets and [spots]
/// spots: 0 for the first round, 1 once the marks start again, and so on.
int markLap(int i, int count, int spots) => count <= i ? 0 : (count - 1 - i) ~/ spots;

/// Where the shell draws the lifter for a scene at [scene] (scale [scale]):
/// a body cell at 1 art px = [scale] px, feet on the shadow. The box is a
/// bit taller than the cell so the height slider (×1.14) still fits.
Rect sceneLifterRect(AreaArt art, Rect scene, num scale) {
  final w = 52.0 * scale, h = 64.0 * scale;
  final feet = scene.top + (art.lifterPos.dy + 64) * scale;
  return Rect.fromLTWH(scene.left + art.lifterPos.dx * scale, feet - h * 1.15, w, h * 1.15);
}

/// The set tap zone in art px (docs/tickets/set-logging/01): the object's
/// hit box plus [pad] on each side, inside the scene, and never left of the
/// lifter's right edge (a tap on the lifter opens the profile, D59).
Rect hitZone(AreaArt a, {double pad = 12}) {
  final r = a.hitBox.inflate(pad);
  final left = max(r.left, a.lifterPos.dx + 52);
  return Rect.fromLTRB(
    max(0.0, min(left, a.hitBox.left)),
    max(0.0, r.top),
    min(sceneSize.width, r.right),
    min(sceneSize.height, r.bottom),
  );
}

/// The feel of a set (docs/tickets/set-logging/03).
enum SetHaptic { heavy, medium, selection }

/// Heavy for a critical set (D94) and the first set of a session, medium for
/// a normal set, a selection click for a set past the cap (0 XP).
SetHaptic setHaptic({required bool critical, required bool first, required bool capped}) => capped
    ? SetHaptic.selection
    : critical || first
        ? SetHaptic.heavy
        : SetHaptic.medium;

/// Plays [h] on the phone.
void playSetHaptic(SetHaptic h) => switch (h) {
      SetHaptic.heavy => HapticFeedback.heavyImpact(),
      SetHaptic.medium => HapticFeedback.mediumImpact(),
      SetHaptic.selection => HapticFeedback.selectionClick(),
    };

/// How long the −1 SET sign of an undo shows (docs/tickets/set-logging/04).
const undoTextMs = 800;

/// The lifter's pixel scale in the workout's scene at whole-number [scale]
/// (D220): half as big again (2 -> 3, 3 -> 4, 4 -> 6), at least one more.
/// A whole number, so every lifter pixel stays square; the scene keeps its
/// own scale.
int workoutLifterScale(int scale) => scale + max(1, scale ~/ 2);

/// Where the shell draws the lifter in the workout's scene (D220): a body
/// cell at 1 art px = [workoutLifterScale] px, the same feet on the shadow
/// and the same box rule as [sceneLifterRect], the cell starting 2 art px in:
/// the minimised tile crops the scene to a square, so the arm must stay inside it.
Rect workoutLifterRect(AreaArt art, Rect scene, int scale) {
  final l = workoutLifterScale(scale).toDouble();
  final w = 52.0 * l, h = 64.0 * l;
  final feet = scene.top + (art.lifterPos.dy + 64) * scale;
  return Rect.fromLTWH(scene.left + 2 * scale, feet - h * 1.15, w, h * 1.15);
}

class AreaScene extends StatefulWidget {
  const AreaScene({
    super.key,
    required this.art,
    required this.scale,
    this.count = 0,
    this.hitRun = 0,
    this.undoRun = 0,
    this.undoText,
    this.burstText,
    this.burstMuted = false,
    this.burstColor,
    this.onHit,
    this.onUndo,
    this.hitLabel = '',
    this.ink,
    this.loops = false,
  });

  final AreaArt art;
  final num scale;

  /// Sets of the active exercise: how many marks stay in the world.
  final int count;

  /// Goes up by one on every set: plays the hit, the effect and the burst.
  final int hitRun;

  /// Goes up by one on every undo: shows [undoText] for [undoTextMs].
  final int undoRun;

  /// "−1 SET", shown grey where the burst shows, after an undo.
  final String? undoText;

  /// "+1 SET", "CRUSHED!" or the 5th-mark stamp, written on the burst.
  final String? burstText;

  /// A set with no XP (past the cap): the burst picture and text are grey.
  final bool burstMuted;

  /// The colour of the burst text; null = white. A critical set and the
  /// first set of the day have their own colour (D94, D95).
  final Color? burstColor;

  /// Null = a still picture (setup cards).
  final VoidCallback? onHit, onUndo;
  final String hitLabel;

  /// The mark colour of the first lap (D110); null: the area's own look.
  final Color? ink;

  /// Draw the always-running loops on a still card (no critters, no taps).
  final bool loops;

  @override
  State<AreaScene> createState() => _AreaSceneState();
}

class _AreaSceneState extends State<AreaScene> with TickerProviderStateMixin {
  static const _length = 1400; // ms, longer than every hit animation
  late final _t = AnimationController(vsync: this, duration: const Duration(milliseconds: _length));
  bool _played = false;

  /// The −1 SET sign of an undo: on while this runs.
  late final _u = AnimationController(vsync: this, duration: const Duration(milliseconds: undoTextMs));

  /// A finger is down on the object: it sinks 1 art px (ticket 02).
  bool _down = false;

  @override
  void didUpdateWidget(AreaScene old) {
    super.didUpdateWidget(old);
    if (widget.hitRun != old.hitRun && LifeFx.on(context)) {
      // The lifter flexes on every new set (the shell draws it: sprite.dart).
      WidgetsBinding.instance.addPostFrameCallback((_) => LifterFx.flex.value++);
    }
    if (widget.hitRun != old.hitRun && widget.count > old.count) {
      _played = true;
      if (MediaQuery.disableAnimationsOf(context)) {
        _t.value = 1;
      } else {
        _t.forward(from: 0);
      }
    } else if (widget.count < old.count) {
      // Taking a set back has no effect animation, only the −1 SET sign.
      _played = false;
      _t.value = 1;
    }
    if (widget.undoRun != old.undoRun) {
      _u.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _t.dispose();
    _u.dispose();
    super.dispose();
  }

  Widget _img(String file, Offset pos, Size size, {Color? tint}) {
    final s = widget.scale.toDouble();
    return Positioned(
      left: pos.dx * s,
      top: pos.dy * s,
      width: size.width * s,
      height: size.height * s,
      child: Image.asset(
        file,
        fit: BoxFit.fill,
        filterQuality: FilterQuality.none,
        isAntiAlias: false,
        gaplessPlayback: true,
        color: tint,
        colorBlendMode: tint == null ? null : BlendMode.modulate,
        excludeFromSemantics: true,
      ),
    );
  }

  /// Frame of [frames] at [ms] after the hit, or null once it is over.
  /// [holdLast] keeps the last frame that many ms longer.
  ArtFrame? _frameAt(List<ArtFrame> frames, double ms, {int holdLast = 0}) {
    var t = 0;
    for (final f in frames) {
      t += f.ms;
      if (ms < t) return f;
    }
    return frames.isNotEmpty && ms < t + holdLast ? frames.last : null;
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.art;
    final s = widget.scale.toDouble();
    return AnimatedBuilder(
      animation: Listenable.merge([_t, _u]),
      builder: (context, _) {
        final ms = _played ? _t.value * _length : double.infinity;
        // Object frame: play the sequence once, then rest on the last frame.
        var frame = a.objectSequence.last.$1;
        var seqEnd = 0;
        for (final (name, d) in a.objectSequence) {
          if (d == 0) break;
          if (ms < seqEnd + d) {
            frame = name;
            break;
          }
          seqEnd += d;
        }
        // Rustbelt roll-in / Frostbite reform, right after the hit frames.
        var objDx = 0.0, objRot = 0.0, objScale = 1.0;
        final after = ms - seqEnd;
        if (after >= 0 && after < 450 && a.rollIn) {
          final k = (after / 90).floor().clamp(0, 5) / 5; // 5 hard steps
          objDx = 75 * (1 - k);
          objRot = pi / 2 * (1 - k);
        }
        if (after >= 0 && after < 400 && a.reform) {
          objScale = ((after / 100).floor() + 1).clamp(1, 4) / 4; // 4 hard steps
        }
        // Shake the whole stack: 320 ms, 6 hard steps.
        final shakeStep = ms < 320 ? (ms / (320 / 6)).floor() : -1;
        final shake = shakeStep < 0 ? 0.0 : (shakeStep.isEven ? 2.0 : -2.0) * s;

        // Every spot holds the newest set that landed on it (D74).
        final spots = a.markPositions.length;
        final n = min(widget.count, spots);
        final newest = _played && ms < 220 && widget.count > 0 ? (widget.count - 1) % spots : -1;
        final marks = <Widget>[
          for (var i = 0; i < n; i++) _mark(i, newest == i ? ms : null, markLap(i, widget.count, spots)),
        ];
        final fifth = widget.count > 0 && widget.count % 5 == 0;
        final fx = _frameAt(fifth && a.fx5.isNotEmpty ? a.fx5 : a.fx, ms);
        final burst = _frameAt(a.burst, ms, holdLast: 300);
        // The text outlives the picture (enough time to read the XP), and
        // rises 1 art pixel per 100 ms, 6 steps at most.
        final textOn = ms < burstTextMs(a);
        final textRise = textOn ? min(6, ms ~/ 100) : 0;
        final object = Transform.translate(
          key: const ValueKey('world-object-sprite'),
          offset: Offset(objDx * s, _down ? s : 0),
          child: Transform.rotate(
            angle: objRot,
            child: Transform.scale(
              alignment: Alignment.bottomCenter,
              scale: objScale,
              child: Image.asset(
                a.objectFrames[frame]!,
                width: a.objectSize.width * s,
                height: a.objectSize.height * s,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.none,
                isAntiAlias: false,
                gaplessPlayback: true,
                excludeFromSemantics: true,
              ),
            ),
          ),
        );
        return SizedBox(
          width: sceneSize.width * s,
          height: sceneSize.height * s,
          child: ClipRect(
            child: Transform.translate(
              offset: Offset(shake, 0),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  _img(a.background, Offset.zero, sceneSize),
                  _img(a.floor, a.floorPos, Size(sceneSize.width, sceneSize.height - a.floorPos.dy)),
                  _img(a.shadow, a.shadowPos, Size(46, 5)),
                  // Loops and critters: only on a live scene, never on a still picture.
                  if (widget.onHit != null || widget.loops) SceneLoopsLayer(key: ValueKey('loops-layer-${a.id}'), areaId: a.id, scale: s),
                  if (widget.onHit != null) AmbientLayer(key: ValueKey('life-layer-${a.id}'), areaId: a.id, scale: s),
                  if (!a.marksOverObject) ...marks,
                  Positioned(left: a.objectPos.dx * s, top: a.objectPos.dy * s, child: object),
                  if (a.ledRect != null)
                    Positioned.fromRect(
                      rect: Rect.fromLTWH(a.ledRect!.left * s, a.ledRect!.top * s, a.ledRect!.width * s, a.ledRect!.height * s),
                      child: FittedBox(
                        child: Text(
                          widget.count.clamp(0, 99).toString().padLeft(2, '0'),
                          key: const ValueKey('scene-led'),
                          style: mono(14, const Color(0xFFC6FF3D)),
                        ),
                      ),
                    ),
                  if (a.marksOverObject) ...marks,
                  if (fx != null) _img(fx.file, Offset.zero, sceneSize),
                  if (burst != null)
                    _img(burst.file, a.burstPos, const Size(50, 50), tint: widget.burstMuted ? const Color(0xFF8A8A8A) : null),
                  // The burst text (D95): light letters with a dark outline,
                  // so it reads on the burst picture and on a dark scene. It
                  // stays a little longer than the picture, rises in hard
                  // steps, and never leaves the scene at the sides.
                  if (textOn && widget.burstText != null)
                    Positioned(
                      left: (a.burstPos.dx - 15).clamp(0.0, sceneSize.width - 80) * s,
                      top: (a.burstPos.dy - textRise) * s,
                      width: 80 * s,
                      height: 50 * s,
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            widget.burstText!,
                            key: const ValueKey('burst-text'),
                            textAlign: TextAlign.center,
                            style: display(9 * s, widget.burstMuted ? burstMutedInk : widget.burstColor ?? Colors.white)
                                .copyWith(shadows: burstOutline(s)),
                          ),
                        ),
                      ),
                    ),
                  // The undo sign: −1 SET, grey, where the burst shows; no picture.
                  if (_u.isAnimating && widget.undoText != null)
                    Positioned(
                      left: (a.burstPos.dx - 15).clamp(0.0, sceneSize.width - 80) * s,
                      top: a.burstPos.dy * s,
                      width: 80 * s,
                      height: 50 * s,
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            widget.undoText!,
                            key: const ValueKey('undo-text'),
                            textAlign: TextAlign.center,
                            style: display(9 * s, burstMutedInk).copyWith(shadows: burstOutline(s)),
                          ),
                        ),
                      ),
                    ),
                  // The object: tap = one working set, hold = take one back.
                  if (widget.onHit != null) _hitArea(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _mark(int i, double? popMs, int lap) {
    final a = widget.art;
    final p = a.markPositions[i];
    final isFifth = a.markFifth != null && i % 5 == 4;
    final sprite = isFifth ? a.markFifth! : a.mark;
    // The first round: one colour (D75); each later lap: a new colour (D74).
    final color = markColor(lap, widget.ink);
    Widget m = Stack(
      children: [
        _img(sprite.file, Offset.zero, sprite.size, tint: a.tintMarks || lap > 0 || widget.ink != null ? color : null),
        if (a.markTint != null && !isFifth) _img(a.markTint!.file, Offset.zero, a.markTint!.size, tint: color),
      ],
    );
    if (popMs != null) {
      // Pop in: scale 2.2 to 1, rotate -14° to 0, 4 hard steps over 220 ms.
      final k = ((popMs / 55).floor() + 1).clamp(1, 4) / 4;
      m = Transform.rotate(
        angle: -14 * pi / 180 * (1 - k),
        child: Transform.scale(scale: 2.2 - 1.2 * k, child: m),
      );
    }
    final s = widget.scale.toDouble();
    return Positioned(
      left: p.dx * s,
      top: p.dy * s,
      width: sprite.size.width * s,
      height: sprite.size.height * s,
      child: m,
    );
  }

  Widget _hitArea() {
    final s = widget.scale.toDouble();
    // The zone round the object (ticket 01), at least 48 px (D100 asks for 44).
    final r = hitZone(widget.art);
    final w = max(48.0, r.width * s), h = max(48.0, r.height * s);
    return Positioned(
      left: r.center.dx * s - w / 2,
      top: r.center.dy * s - h / 2,
      width: w,
      height: h,
      child: Semantics(
        button: true,
        label: widget.hitLabel,
        // The Listener answers at once on the finger down (the tap
        // recognizer waits for the hold to lose first).
        child: Listener(
          onPointerDown: (_) => setState(() => _down = true),
          onPointerUp: (_) => setState(() => _down = false),
          onPointerCancel: (_) => setState(() => _down = false),
          child: GestureDetector(
            key: const ValueKey('world-object'),
            behavior: HitTestBehavior.opaque,
            onTap: widget.onHit,
            onLongPress: widget.onUndo,
          ),
        ),
      ),
    );
  }
}
