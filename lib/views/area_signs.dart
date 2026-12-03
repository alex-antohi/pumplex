// The EXIT and FINISH signs of the sign strip above the workout scene
// (D163). Each area has its own look, painted in code: no image assets, hard
// edges, no blur except the arcade glow. The decor (ropes, icicles) is not
// tappable and reaches at most 4 dp below the strip. An unknown area id gets
// the arcade look. The mock-up is docs/moodboard/world-buttons/index.html.

import 'dart:math';

import 'package:flutter/material.dart';

import '../i18n.dart';
import '../pumplex.dart';

/// The tap box of the EXIT sign, and the size of the FINISH sign.
const exitSignSize = Size(52, 44), finishSignSize = Size(120, 44);

/// The looks. Every other area id gets [arcade].
enum _Look { arcade, riptide, gainsgard, rustbelt, frostbite }

_Look _lookOf(String areaId) => switch (areaId) {
      'riptide' => _Look.riptide,
      'gainsgard' => _Look.gainsgard,
      'rustbelt' => _Look.rustbelt,
      'frostbite' => _Look.frostbite,
      _ => _Look.arcade,
    };

const _lime = Color(0xFFC6FF3D);
const _pink = Color(0xFFFF5FB0);

// Riptide: driftwood.
const _wood = Color(0xFF8A5A2B), _woodEdge = Color(0xFF5C3A18), _woodGrain = Color(0xFF946230);
const _woodDark = Color(0xFF2E1C0A), _cream = Color(0xFFFFF3D6), _rope = Color(0xFFD8B878);

// Gainsgard: stone plaque and cloth banner.
const _stone = Color(0xFF6F6787), _stoneEdge = Color(0xFF4A4360), _stoneLight = Color(0xFF7D759A);
const _stoneShadow = Color(0xFF2A2440), _cloth = Color(0xFFFFA033), _gold = Color(0xFFFFD65A);

// Rustbelt: hazard plate and rusty plate.
const _hazard = Color(0xFFFFD400), _hazardDark = Color(0xFF16110D), _plateDark = Color(0xFF1C1612);
const _rust = Color(0xFF7A4526), _rustPatch = Color(0xFF66371C), _rustPatch2 = Color(0xFF5E3319);
const _rustEdge = Color(0xFF3B1F0E), _rustShadow = Color(0xFF1A0D05), _rustLine = Color(0xFF4A2812);
const _rivet = Color(0xFFD9A46A), _rivetRing = Color(0xFF2A1408), _rustInk = Color(0xFFFFE2B8);

// Frostbite: ice slabs.
const _ice1 = Color(0xFFBFEEFF), _ice2 = Color(0xFF9FE0FF), _ice3 = Color(0xFFA9E6FF), _ice4 = Color(0xFF7FD4FF);

// Arcade EXIT: pink neon.
const _neonFill = Color(0xFF5A0F33), _neonInk = Color(0xFFFFD9E6);

/// The text colour of a sign of [areaId] and the fill it sits on (for the
/// 4.5:1 contrast check). [exit]: the EXIT sign, else FINISH (not loud).
({Color fg, Color bg}) signInk(String areaId, {required bool exit}) => switch ((_lookOf(areaId), exit)) {
      (_Look.arcade, true) => (fg: _neonInk, bg: _neonFill),
      (_Look.arcade, false) => (fg: _lime, bg: kNight),
      (_Look.riptide, _) => (fg: _cream, bg: _wood),
      (_Look.gainsgard, true) => (fg: Colors.white, bg: _stone),
      (_Look.gainsgard, false) => (fg: kNight, bg: _cloth),
      (_Look.rustbelt, true) => (fg: _hazard, bg: _plateDark),
      (_Look.rustbelt, false) => (fg: _rustInk, bg: _rust),
      (_Look.frostbite, _) => (fg: kNight, bg: _ice4),
    };

/// The EXIT sign: CANCEL the workout. A 52 x 44 dp tap box with the area's
/// sign in it. A screen reader says the cancel label.
class ExitSign extends StatelessWidget {
  const ExitSign({super.key, required this.areaId, required this.onTap});

  final String areaId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = _lookOf(areaId);
    final ink = signInk(areaId, exit: true).fg;
    final angle = look == _Look.riptide ? 3 * pi / 180 : 0.0;
    return Semantics(
      button: true,
      label: t('questDone.cancel'),
      excludeSemantics: true,
      child: Pressable(
        shift: 2,
        onTap: onTap,
        child: SizedBox.fromSize(
          size: exitSignSize,
          child: Center(
            child: Transform.rotate(
              angle: angle,
              child: CustomPaint(
                painter: _ExitPainter(look),
                child: SizedBox(
                  width: 46,
                  height: look == _Look.frostbite ? 24 : 22,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(5, look == _Look.frostbite ? 5 : 3, 5, 3),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        t('workout.exit'),
                        maxLines: 1,
                        style: display(12, ink).copyWith(
                          letterSpacing: 1.5,
                          shadows: look == _Look.gainsgard ? const [Shadow(color: Color(0xFF3A3350), offset: Offset(0, 1))] : null,
                        ),
                      ),
                    ),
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

/// The FINISH sign: one button with two lines, the [day] line ("PUSH DAY
/// 2/5") and FINISH with the bell. [loud] (every card has a set): lime with
/// dark text, and the bell swings (no motion with reduced motion).
class FinishSign extends StatefulWidget {
  const FinishSign({super.key, required this.areaId, required this.day, required this.loud, required this.onTap});

  final String areaId, day;
  final bool loud;
  final VoidCallback onTap;

  @override
  State<FinishSign> createState() => _FinishSignState();
}

class _FinishSignState extends State<FinishSign> with SingleTickerProviderStateMixin {
  late final AnimationController _swing = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));

  void _sync() {
    final run = widget.loud && !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (run && !_swing.isAnimating) {
      _swing.repeat(reverse: true);
    } else if (!run && _swing.isAnimating) {
      _swing.stop();
      _swing.value = 0.5; // hangs straight
    } else if (!run) {
      _swing.value = 0.5;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(FinishSign old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void dispose() {
    _swing.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = _lookOf(widget.areaId);
    final s = _FinishSpec.of(look);
    final loud = widget.loud;
    final ink = loud ? kNight : signInk(widget.areaId, exit: false).fg;
    final glow = look == _Look.arcade && !loud ? [Shadow(color: _lime.withValues(alpha: 0.7), blurRadius: 6)] : null;
    final bell = AnimatedBuilder(
      animation: _swing,
      builder: (context, child) => Transform.rotate(
        angle: (Curves.easeInOut.transform(_swing.value) * 28 - 14) * pi / 180,
        alignment: Alignment.topCenter,
        child: child,
      ),
      child: PxIcon('bell', size: 14, color: ink),
    );
    final face = CustomPaint(
      painter: _FinishPainter(look, loud, s),
      child: Padding(
        padding: EdgeInsets.fromLTRB(s.padX, s.padTop, s.padX, s.padBottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              key: const ValueKey('today-day-bar'),
              height: s.dayH,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(widget.day, key: const ValueKey('today-day-bar-text'), maxLines: 1, style: display(13, ink).copyWith(shadows: glow)),
                ),
              ),
            ),
            const SizedBox(height: _FinishSpec.divider),
            SizedBox(
              height: s.finH,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      bell,
                      const SizedBox(width: 5),
                      Text(t('questDone.button'), maxLines: 1, style: display(14, ink).copyWith(letterSpacing: 1, shadows: glow)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return Semantics(
      button: true,
      label: '${t('questDone.button')}, ${widget.day}',
      excludeSemantics: true,
      child: Pressable(
        shift: 2,
        onTap: widget.onTap,
        child: SizedBox.fromSize(
          size: finishSignSize,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Riptide: the plank hangs on two short ropes from the strip's top.
              if (look == _Look.riptide)
                for (final x in const [16.0, 120 - 16.0 - 3])
                  Positioned(left: x, top: -2, width: 3, height: s.top + 4, child: const ColoredBox(color: _rope)),
              Positioned(
                left: 0,
                right: 0,
                top: s.top,
                height: s.height,
                child: Transform.rotate(angle: s.angle, child: face),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The measures of a FINISH sign look: where its face starts in the 44 dp
/// box ([top]), the text padding, the two line heights and the tilt.
class _FinishSpec {
  const _FinishSpec({required this.top, required this.padTop, required this.padBottom, this.padX = 6, this.dayH = 15, this.finH = 17, this.angle = 0});

  final double top, padTop, padBottom, padX, dayH, finH, angle;

  /// The line between the day line and the FINISH line.
  static const divider = 2.0;

  /// The face's height.
  double get height => padTop + dayH + divider + finH + padBottom;

  static _FinishSpec of(_Look look) => switch (look) {
        // 2 dp border, a dotted inner border, the glow.
        _Look.arcade => const _FinishSpec(top: 1, padTop: 4, padBottom: 4, padX: 7),
        // Lower, for the ropes; tilted.
        _Look.riptide => const _FinishSpec(top: 6, padTop: 2, padBottom: 2, padX: 10, angle: -2.5 * pi / 180),
        // A rod on top, the swallowtail at the bottom.
        _Look.gainsgard => const _FinishSpec(top: 0, padTop: 4, padBottom: 6, dayH: 14, finH: 16),
        _Look.rustbelt => const _FinishSpec(top: 1, padTop: 3, padBottom: 3, padX: 10),
        // A 4 dp snow cap; the icicles hang under the face.
        _Look.frostbite => const _FinishSpec(top: 0, padTop: 4, padBottom: 2),
      };
}

/// Paints the face of a FINISH sign: fill, border, decor and the line
/// between the two rows. [loud]: the rows turn lime.
class _FinishPainter extends CustomPainter {
  _FinishPainter(this.look, this.loud, this.spec);

  final _Look look;
  final bool loud;
  final _FinishSpec spec;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    final w = size.width, h = size.height;
    final divY = spec.padTop + spec.dayH;
    Paint fill(Color c) => Paint()..color = c;
    void line(Color c) => canvas.drawRect(Rect.fromLTWH(0, divY, w, _FinishSpec.divider), fill(c));
    void border(Rect r, Color c, [double width = 2]) => canvas.drawRect(
        r.deflate(width / 2),
        Paint()
          ..color = c
          ..style = PaintingStyle.stroke
          ..strokeWidth = width);
    switch (look) {
      case _Look.arcade:
        canvas.drawRect(r, fill(_lime.withValues(alpha: 0.55))..maskFilter = const MaskFilter.blur(BlurStyle.outer, 5));
        canvas.drawRect(r.shift(const Offset(2, 2)), fill(Colors.black));
        canvas.drawRect(r, fill(loud ? _lime : kNight));
        border(r, _lime);
        _dots(canvas, r.deflate(3), loud ? kNight : _lime);
        line(loud ? kNight : _lime);
      case _Look.riptide:
        canvas.drawRect(r.shift(const Offset(2, 2)), fill(_woodDark));
        canvas.drawRect(r, fill(loud ? _lime : _wood));
        if (!loud) canvas.drawRect(Rect.fromLTWH(0, h * 0.82, w, 2), fill(_woodGrain));
        border(r, _woodEdge);
        for (final x in [5.0, w - 5]) {
          canvas.drawCircle(Offset(x, h / 2), 2, fill(_woodDark));
        }
        line(_woodEdge);
      case _Look.gainsgard:
        const rod = 3.0;
        final cloth = Path()
          ..moveTo(0, rod)
          ..lineTo(w, rod)
          ..lineTo(w, h)
          ..lineTo(w / 2, h - 6)
          ..lineTo(0, h)
          ..close();
        canvas.drawPath(cloth, fill(loud ? _lime : _cloth));
        canvas.drawPath(
            cloth,
            Paint()
              ..color = _gold
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2);
        canvas.drawRect(Rect.fromLTWH(-5, 0, w + 10, rod), fill(kNight));
        canvas.drawRect(Rect.fromLTWH(-5, 1, w + 10, 1), fill(const Color(0xFF4A3A6A)));
        line(_gold);
      case _Look.rustbelt:
        canvas.drawRect(r.shift(const Offset(2, 2)), fill(_rustShadow));
        canvas.drawRect(r, fill(loud ? _lime : _rust));
        if (!loud) {
          canvas.drawRect(Rect.fromLTWH(w * 0.14 - 13, h * 0.78 - 3, 26, 7), fill(_rustPatch));
          canvas.drawRect(Rect.fromLTWH(w * 0.78 - 10, h * 0.24 - 4, 20, 9), fill(_rustPatch));
          canvas.drawRect(Rect.fromLTWH(w * 0.48 - 6, h * 0.55 - 3, 12, 6), fill(_rustPatch2));
        }
        border(r, _rustEdge);
        for (final c in [Offset(5, 5), Offset(w - 5, 5), Offset(5, h - 5), Offset(w - 5, h - 5)]) {
          canvas.drawCircle(c, 2.5, fill(_rivetRing));
          canvas.drawCircle(c, 1.2, fill(_rivet));
        }
        line(_rustLine);
      case _Look.frostbite:
        canvas.drawRect(r.shift(const Offset(2, 2)), fill(kNight));
        final finTop = divY + _FinishSpec.divider;
        canvas.drawRect(Rect.fromLTRB(0, 0, w, divY), fill(loud ? _lime : _ice1));
        canvas.drawRect(Rect.fromLTRB(0, finTop, w, (finTop + h) / 2), fill(loud ? _lime : _ice3));
        canvas.drawRect(Rect.fromLTRB(0, (finTop + h) / 2, w, h), fill(loud ? _lime : _ice4));
        border(r, kNight);
        canvas.drawRect(Rect.fromLTWH(0, 0, w, 4), fill(Colors.white));
        line(kNight);
        _icicles(canvas, Rect.fromLTWH(6, h, w - 12, 5), const [0, 0.09, 0.18, 0.45, 0.52, 0.59, 0.80, 0.88, 0.96], const [0, 1, 0, 0, 0.8, 0, 0, 1, 0]);
    }
  }

  @override
  bool shouldRepaint(_FinishPainter old) => old.look != look || old.loud != loud;
}

/// Paints the face of an EXIT sign.
class _ExitPainter extends CustomPainter {
  _ExitPainter(this.look);

  final _Look look;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    final w = size.width, h = size.height;
    Paint fill(Color c) => Paint()..color = c;
    void border(Color c, [double width = 2]) => canvas.drawRect(
        r.deflate(width / 2),
        Paint()
          ..color = c
          ..style = PaintingStyle.stroke
          ..strokeWidth = width);
    switch (look) {
      case _Look.arcade:
        canvas.drawRect(r, fill(_pink.withValues(alpha: 0.6))..maskFilter = const MaskFilter.blur(BlurStyle.outer, 4));
        canvas.drawRect(r, fill(_neonFill));
        border(_pink);
      case _Look.riptide:
        canvas.drawRect(r.shift(const Offset(2, 2)), fill(_woodDark));
        canvas.drawRect(r, fill(_wood));
        canvas.drawRect(Rect.fromLTWH(0, h * 0.75, w, 2), fill(_woodGrain));
        border(_woodEdge);
        for (final x in [3.5, w - 3.5]) {
          canvas.drawCircle(Offset(x, h / 2), 1.5, fill(_woodDark));
        }
      case _Look.gainsgard:
        canvas.drawRect(r.shift(const Offset(2, 2)), fill(_stoneShadow));
        canvas.drawRect(r, fill(_stone));
        canvas.drawRect(Rect.fromLTWH(0, h - 3, w, 3), fill(_stoneEdge));
        canvas.drawRect(Rect.fromLTWH(0, 0, 3, h), fill(_stoneLight));
        border(_stoneEdge);
      case _Look.rustbelt:
        canvas.drawRect(r.shift(const Offset(2, 2)), fill(Colors.black));
        canvas.drawRect(r, fill(_hazardDark));
        // The stripes, only in the 3 dp border ring.
        canvas.save();
        canvas.clipPath(Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(r)
          ..addRect(r.deflate(3)));
        final stripe = Paint()
          ..color = _hazard
          ..strokeWidth = 4 / sqrt2
          ..style = PaintingStyle.stroke;
        for (var x = -h; x < w + h; x += 8) {
          canvas.drawLine(Offset(x, h), Offset(x + h, 0), stripe);
        }
        canvas.restore();
        canvas.drawRect(r.deflate(3), fill(_plateDark));
      case _Look.frostbite:
        canvas.drawRect(r.shift(const Offset(2, 2)), fill(kNight));
        canvas.drawRect(Rect.fromLTRB(0, 0, w, h * 0.45), fill(_ice1));
        canvas.drawRect(Rect.fromLTRB(0, h * 0.45, w, h * 0.75), fill(_ice2));
        canvas.drawRect(Rect.fromLTRB(0, h * 0.75, w, h), fill(_ice4));
        border(kNight);
        canvas.drawRect(Rect.fromLTWH(0, 0, w, 4), fill(Colors.white));
        _icicles(canvas, Rect.fromLTWH(4, h, w - 8, 6), const [0, 0.15, 0.30, 0.55, 0.70, 0.85], const [0, 1, 0, 0, 0.7, 0]);
    }
  }

  @override
  bool shouldRepaint(_ExitPainter old) => old.look != look;
}

/// The arcade's dotted "bulb" border: 2 x 2 dp dots every 4 dp round [r].
void _dots(Canvas canvas, Rect r, Color c) {
  final p = Paint()..color = c;
  for (var x = r.left; x <= r.right - 2; x += 4) {
    canvas.drawRect(Rect.fromLTWH(x, r.top, 2, 2), p);
    canvas.drawRect(Rect.fromLTWH(x, r.bottom - 2, 2, 2), p);
  }
  for (var y = r.top + 4; y <= r.bottom - 6; y += 4) {
    canvas.drawRect(Rect.fromLTWH(r.left, y, 2, 2), p);
    canvas.drawRect(Rect.fromLTWH(r.right - 2, y, 2, 2), p);
  }
}

/// Icicles in [box]: a zig-zag through the points ([xs] across, [ys] down,
/// both as parts of the box).
void _icicles(Canvas canvas, Rect box, List<double> xs, List<double> ys) {
  final path = Path()..moveTo(box.left + xs.first * box.width, box.top + ys.first * box.height);
  for (var i = 1; i < xs.length; i++) {
    path.lineTo(box.left + xs[i] * box.width, box.top + ys[i] * box.height);
  }
  path.close();
  canvas.drawPath(path, Paint()..color = _ice1);
}
