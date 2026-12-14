// The day's sign of the sign strip above the workout scene (D163, D449): the
// day name and its progress. Each area has its own look, painted in code: no image assets, hard
// edges, no blur except the arcade glow. The decor (ropes, icicles) is not
// tappable and reaches at most 4 dp below the strip. An unknown area id gets
// the arcade look. The mock-up is docs/moodboard/world-buttons/index.html.

import 'dart:math';

import 'package:flutter/material.dart';

import '../i18n.dart';
import '../pumplex.dart';

/// The size of the day's sign.
const daySignSize = Size(120, 44);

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

// Riptide: driftwood.
const _wood = Color(0xFF8A5A2B), _woodEdge = Color(0xFF5C3A18), _woodGrain = Color(0xFF946230);
const _woodDark = Color(0xFF2E1C0A), _cream = Color(0xFFFFF3D6), _rope = Color(0xFFD8B878);

// Gainsgard: cloth banner.
const _cloth = Color(0xFFFFA033), _gold = Color(0xFFFFD65A);

// Rustbelt: rusty plate.
const _rust = Color(0xFF7A4526), _rustPatch = Color(0xFF66371C), _rustPatch2 = Color(0xFF5E3319);
const _rustEdge = Color(0xFF3B1F0E), _rustShadow = Color(0xFF1A0D05), _rustLine = Color(0xFF4A2812);
const _rivet = Color(0xFFD9A46A), _rivetRing = Color(0xFF2A1408), _rustInk = Color(0xFFFFE2B8);

// Frostbite: ice slabs.
const _ice1 = Color(0xFFBFEEFF), _ice3 = Color(0xFFA9E6FF), _ice4 = Color(0xFF7FD4FF);

/// The text colour of the day's sign of [areaId] (not loud) and the fill it
/// sits on (for the 4.5:1 contrast check).
({Color fg, Color bg}) signInk(String areaId) => switch (_lookOf(areaId)) {
      _Look.arcade => (fg: _lime, bg: kNight),
      _Look.riptide => (fg: _cream, bg: _wood),
      _Look.gainsgard => (fg: kNight, bg: _cloth),
      _Look.rustbelt => (fg: _rustInk, bg: _rust),
      _Look.frostbite => (fg: kNight, bg: _ice4),
    };

/// The day's sign (D449): one button with two lines, the [name] of the day and
/// its [progress] ("2/5"). [loud] (every exercise has a set): lime with dark
/// text. With no [onTap] it takes no tap.
class DaySign extends StatelessWidget {
  const DaySign({super.key, required this.areaId, required this.name, this.progress, required this.loud, this.onTap});

  final String areaId, name;
  final String? progress;
  final bool loud;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final look = _lookOf(areaId);
    final s = _SignSpec.of(look);
    final ink = loud ? kNight : signInk(areaId).fg;
    final glow = look == _Look.arcade && !loud ? [Shadow(color: _lime.withValues(alpha: 0.7), blurRadius: 6)] : null;
    Widget line(double height, double size, Key key, String text) => SizedBox(
          height: height,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(text, key: key, maxLines: 1, style: display(size, ink).copyWith(shadows: glow)),
            ),
          ),
        );
    final face = CustomPaint(
      painter: _SignPainter(look, loud, s),
      child: Padding(
        padding: EdgeInsets.fromLTRB(s.padX, s.padTop, s.padX, s.padBottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            line(s.dayH, 13, const ValueKey('day-title'), name),
            const SizedBox(height: _SignSpec.divider),
            line(s.finH, 14, const ValueKey('day-progress'), progress ?? ''),
          ],
        ),
      ),
    );
    return Semantics(
      container: true,
      button: onTap != null,
      label: [name, ?progress, if (onTap != null) t('day.edit')].join(', '),
      excludeSemantics: true,
      onTap: onTap,
      child: Pressable(
        shift: 2,
        haptic: false, // the DAY sheet's open has its own
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox.fromSize(
          size: daySignSize,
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

/// The measures of a sign look: where its face starts in the 44 dp
/// box ([top]), the text padding, the two line heights and the tilt.
class _SignSpec {
  const _SignSpec({required this.top, required this.padTop, required this.padBottom, this.padX = 6, this.dayH = 15, this.finH = 17, this.angle = 0});

  final double top, padTop, padBottom, padX, dayH, finH, angle;

  /// The line between the two rows.
  static const divider = 2.0;

  /// The face's height.
  double get height => padTop + dayH + divider + finH + padBottom;

  static _SignSpec of(_Look look) => switch (look) {
        // 2 dp border, a dotted inner border, the glow.
        _Look.arcade => const _SignSpec(top: 1, padTop: 4, padBottom: 4, padX: 7),
        // Lower, for the ropes; tilted.
        _Look.riptide => const _SignSpec(top: 6, padTop: 2, padBottom: 2, padX: 10, angle: -2.5 * pi / 180),
        // A rod on top, the swallowtail at the bottom.
        _Look.gainsgard => const _SignSpec(top: 0, padTop: 4, padBottom: 6, dayH: 14, finH: 16),
        _Look.rustbelt => const _SignSpec(top: 1, padTop: 3, padBottom: 3, padX: 10),
        // A 4 dp snow cap; the icicles hang under the face.
        _Look.frostbite => const _SignSpec(top: 0, padTop: 4, padBottom: 2),
      };
}

/// Paints the face of a sign: fill, border, decor and the line
/// between the two rows. [loud]: the rows turn lime.
class _SignPainter extends CustomPainter {
  _SignPainter(this.look, this.loud, this.spec);

  final _Look look;
  final bool loud;
  final _SignSpec spec;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    final w = size.width, h = size.height;
    final divY = spec.padTop + spec.dayH;
    Paint fill(Color c) => Paint()..color = c;
    void line(Color c) => canvas.drawRect(Rect.fromLTWH(0, divY, w, _SignSpec.divider), fill(c));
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
        final finTop = divY + _SignSpec.divider;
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
  bool shouldRepaint(_SignPainter old) => old.look != look || old.loud != loud;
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
