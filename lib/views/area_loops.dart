// The always-running loops of the area scenes: layers drawn in code as pixel
// art on top of the background PNG (sky, water, lights, smoke). They step at
// 8 fps like a sprite loop, in whole art pixels with hard edges, and use the
// colours of the area's own picture. The random critters are in
// area_life.dart and play on top of these.
//
// One timer per scene, one painter in a RepaintBoundary, no rebuild of any
// other widget. Nothing runs when [LifeFx.on] is false (tests, animations
// off). Still cards (no onHit) do not use the layer.

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import 'area_life.dart';

/// One always-running loop layer of a scene. [paint] draws frame [f] (an
/// integer: the loops step at [loopFps]) in whole-pixel motion. [bounds]
/// (art px) is where the layer may draw: the painter clips to it, so water
/// lines stay on the water and clouds stay in the sky.
class SceneLoop {
  const SceneLoop(this.name, this.bounds, this.paint);

  final String name;
  final Rect bounds;
  final void Function(Pix p, int f) paint;
}

/// The loops step 8 times a second.
const loopFps = 8;

/// A [Pix] that clips every rect to [box] (whole art pixels).
class BoxPix extends Pix {
  BoxPix(super.canvas, super.s, this.box);

  final Rect box;

  /// Called with each clipped rect that is drawn (tests record it).
  void drawn(Rect r) {}

  @override
  void rect(num x, num y, num w, num h, Color c) {
    final l = max(x.floor(), box.left.floor()), t = max(y.floor(), box.top.floor());
    final r = min(x.floor() + w.floor(), box.right.floor()), b = min(y.floor() + h.floor(), box.bottom.floor());
    if (r <= l || b <= t) return;
    drawn(Rect.fromLTRB(l.toDouble(), t.toDouble(), r.toDouble(), b.toDouble()));
    super.rect(l, t, r - l, b - t, c);
  }
}

int _hash(int n) {
  var x = (n * 2654435761) & 0xFFFFFFFF;
  x ^= x >> 15;
  x = (x * 2246822519) & 0xFFFFFFFF;
  x ^= x >> 13;
  return x & 0x7FFFFFFF;
}

/// A pixel disc of radius [r] (hard edge) around (cx, cy).
void _disc(Pix p, int cx, int cy, int r, Color c) {
  for (var dy = -r; dy <= r; dy++) {
    final half = sqrt(r * r - dy * dy + r * 0.5).floor();
    p.rect(cx - half, cy + dy, 2 * half + 1, 1, c);
  }
}

const _sway = [0, 1, 1, 0, 0, -1, -1, 0];

// ---- riptide (colours from the background: foam 7fd0ec, wave 3b86c8,
// moon glitter fbf6ff, shore foam d2f6f4 / 9ae6ea, cloud rim 4b3b75)

void _tideFoam(Pix p, int f) {
  const ys = [66, 70, 74, 78, 83, 87, 91, 95, 99];
  for (var b = 0; b < ys.length; b++) {
    final y = ys[b];
    final far = y < 73; // the dim far sea
    final dir = b.isEven ? 1 : -1;
    final shift = (f ~/ (far ? 4 : 2)) * dir;
    final len = far ? 3 : 5 + (b % 3) * 2;
    final gap = far ? 22 : 30;
    for (var k = 0; k < 7; k++) {
      final x = (k * gap + b * 13 + shift) % 150;
      p.rect(x, y, len, 1, far ? const Color(0xFF4A4AA8) : const Color(0xFF3B86C8));
      if (!far) {
        p.dot(x + (f + b) % len, y, const Color(0xFF7FD0EC)); // the crest runs along the dash
        if (f % 8 < 4) p.rect(x + 1, y + 1, len - 2, 1, const Color(0xFF16206A));
      }
    }
  }
}

void _moonGlitter(Pix p, int f) {
  for (var i = 0; i < 16; i++) {
    final h = _hash(i * 977 + ((f + i) ~/ 3) * 131);
    if ((h >> 20) % 4 == 0) continue;
    final y = 64 + h % 38;
    final hw = 2 + (y - 64) ~/ 5;
    final x = 117 - hw + (h >> 8) % (2 * hw + 1);
    final c = h.isEven ? const Color(0xFFFBF6FF) : const Color(0xFFB8E8F0);
    p.dot(x, y, c);
    if ((h >> 16) % 6 == 0) p.plus(x, y, 1, c);
  }
}

void _shoreSurf(Pix p, int f) {
  const wave = [0, 0, 1, 2, 2, 1, 0, 0];
  for (var k = 0; k < 9; k++) {
    final w = wave[(f + k * 3) % 8];
    final x = k * 18 + _hash(k) % 5 + (w == 2 ? 1 : 0);
    final len = 7 + _hash(k + 40) % 6;
    p.rect(x, 102 + w, len, 1, w == 2 ? const Color(0xFFFBF6FF) : const Color(0xFF9AE6EA));
    if (w == 1) p.rect(x + 2, 104, len - 4, 1, const Color(0xFFD2F6F4));
  }
}

const _cloudPal = {'r': Color(0xFF4B3B75), 'b': Color(0xFF2C2068)};
const _cloudA = PixelSprite(['...rrrr.......', '.rrbbbbrr.rr..', 'rbbbbbbbbbrrrr', '.bbbbbbbbbbbb.'], _cloudPal);
const _cloudB = PixelSprite(['..rrr....', '.rbbbrrr.', 'rbbbbbbbr', '.bbbbbbb.'], _cloudPal);

void _driftClouds(Pix p, int f) {
  const span = 175 + 20;
  p.sprite(_cloudA, (f ~/ 3 + 30) % span - 20, 21);
  p.sprite(_cloudB, (f ~/ 5 + 70) % span - 20, 28);
  p.sprite(_cloudA, (f ~/ 3 + 130) % span - 20, 25);
}

// ---- gainsgard (torch ffa033 / ffc075 / ff622e, window stars e8ecff,
// moon beam c9b8e8)

void _torchFlame(Pix p, int f) {
  const tip = [3, 2, 4, 2, 3, 1, 2, 4];
  final i = f % 8;
  // The light on the wall pulses between three sizes.
  final r = 11 + const [0, 1, 2, 1, 0, 1, 2, 2][(f + 3) % 8];
  _disc(p, 101, 19, r + 4, const Color(0x10FFA033));
  _disc(p, 101, 19, r, const Color(0x14FF8837));
  _disc(p, 101, 19, r - 4, const Color(0x1AFFC075));
  // The flame tip leaps and sways; small tongues lick the sides.
  for (var j = 0; j < tip[i]; j++) {
    final c = j == 0
        ? const Color(0xFFFFC075)
        : j == 1
            ? const Color(0xFFFFA033)
            : const Color(0xFFFF622E);
    p.dot(101 + (j > 0 ? _sway[i] : 0), 14 - j, c);
  }
  p.dot(99, 18 + (i % 2) * 2, const Color(0xFFFFA033));
  p.dot(103, 21 - i % 2, const Color(0xFFFF8837));
}

void _windowStars(Pix p, int f) {
  for (var i = 0; i < 14; i++) {
    final h = _hash(i * 53 + 7);
    final x = 14 + h % 20, y = 39 + (h >> 8) % 23;
    final ph = (f + h % 12) % 12;
    if (ph < 3) p.dot(x, y, ph == 1 ? const Color(0xFFFFFFFF) : const Color(0xFFC9B8E8));
    if (ph == 1 && i % 3 == 0) p.plus(x, y, 1, const Color(0xFFC9B8E8));
  }
}

void _beamMotes(Pix p, int f) {
  for (var i = 0; i < 12; i++) {
    final h = _hash(i * 31 + 5);
    final period = 40 + h % 24;
    final t = (f + h % period) % period;
    final y = 70 + t * 34 ~/ period;
    final left = 12 + (y - 70) * 0.625, right = 39 + (y - 70) * 0.72;
    final x = left + ((h >> 8) % 100) / 100 * (right - left) + _sway[(f ~/ 2 + i) % 8];
    p.dot(x, y, const Color(0xFFEFE6FF).withValues(alpha: (t ~/ 2 + i) % 5 == 0 ? 0.4 : 0.85));
  }
}

// ---- rustbelt (smoke 3a2750, lamp ffe9a0 / ffa33a)

void _chimneySmoke(Pix p, int f) {
  const src = [(15, 53), (23, 66), (63, 68), (86, 74)];
  for (var s = 0; s < src.length; s++) {
    for (var k = 0; k < 4; k++) {
      final a = (f + k * 7 + s * 5) % 28;
      final x = src[s].$1 + a ~/ 3 + const [0, 1, 1, 0][(a ~/ 3) % 4];
      final size = 2 + a ~/ 9;
      p.rect(x, src[s].$2 - a, size, size, const Color(0xFF3A2750).withValues(alpha: 0.6 * (1 - a / 28)));
    }
  }
}

void _smogDrift(Pix p, int f) {
  // y, length, frames per px, start
  const rows = [(20, 26, 3, 40), (25, 18, 2, 90), (29, 30, 4, 10)];
  for (final (y, len, slow, start) in rows) {
    final x = (f ~/ slow + start) % (175 + len) - len;
    p.rect(x, y, len, 1, const Color(0x66402060));
    p.rect(x + 4, y + 1, len - 9, 1, const Color(0x33402060));
  }
}

void _billboardLamps(Pix p, int f) {
  const lamps = [(123, 0), (154, 5)]; // glass centre x, flicker start
  const flicker = [1, 1, 1, 0, 1, 1, 1, 1, 1, 0, 0, 1, 1, 1, 1, 1];
  for (final (cx, start) in lamps) {
    final lit = flicker[(f + start) % flicker.length] == 1;
    if (lit) {
      _disc(p, cx, 27, 5, const Color(0x18FFA33A));
      _disc(p, cx, 27, 3, const Color(0x20FFE9A0));
      p.rect(cx - 2, 25, 5, 2, const Color(0xFFFFE9A0));
    } else {
      p.rect(cx - 2, 25, 5, 2, const Color(0xFF8A5A3A));
    }
  }
}

// ---- arcade (neon pink ff5fb0, cyan 3fd2ff, yellow fff2a0, screens)

final _marquee = <(int, int)>[
  for (var x = 35; x <= 88; x++) (x, 30),
  for (var y = 31; y <= 44; y++) (88, y),
  for (var x = 88; x >= 35; x--) (x, 45),
  for (var y = 44; y >= 31; y--) (35, y),
];

void _signMarquee(Pix p, int f) {
  for (var i = 0; i < _marquee.length; i += 3) {
    final (x, y) = _marquee[i];
    final lit = (i ~/ 3 + f) % 4;
    p.dot(
      x,
      y,
      lit == 0
          ? const Color(0xFFFFF2A0)
          : lit == 1
              ? ((i ~/ 3).isEven ? const Color(0xFFFF5FB0) : const Color(0xFF3FD2FF))
              : const Color(0xFF5A3A78),
    );
  }
}

const _screens = [
  (Rect.fromLTWH(65, 97, 8, 11), Color(0xFFFF5FB0)),
  (Rect.fromLTWH(79, 98, 8, 6), Color(0xFF7CFF8A)),
  (Rect.fromLTWH(94, 98, 7, 10), Color(0xFF3FD2FF)),
];

void _cabinetScreens(Pix p, int f) {
  for (var i = 0; i < _screens.length; i++) {
    final (r, c) = _screens[i];
    final w = r.width.toInt(), h = r.height.toInt();
    p.rect(r.left, r.top + (f + i * 3) % h, r.width, 1, c.withValues(alpha: 0.45)); // scan row
    p.dot(r.left + (f ~/ 2 + i * 2) % w, r.top + (f ~/ 3 + i * 5) % h, const Color(0xFFFFFFFF)); // the game pixel
    if ((f + i * 5) % 24 < 2) p.rect(r.left, r.top, r.width, r.height, c.withValues(alpha: 0.22)); // flash
  }
}

void _scanRoll(Pix p, int f) {
  final y = 19 + (f * 2) % 95;
  p.rect(0, y, 175, 1, const Color(0x22FFFFFF));
  p.rect(0, y + 1, 175, 2, const Color(0x12FFFFFF));
}

// ---- frostbite (snow eaf0ff / b9c8f0, aurora purple / teal / olive)

void _snowfall(Pix p, int f) {
  for (var i = 0; i < 56; i++) {
    final h = _hash(i * 17 + 3);
    final near = i % 3 == 0;
    final y = (h >> 9) % 114 + (near ? f : f ~/ 2);
    final x = h % 175 + (near ? f ~/ 4 : f ~/ 8) + _sway[(f ~/ 3 + i) % 8];
    final size = i % 7 == 0 ? 2 : 1;
    p.rect(x % 175, y % 114, size, size, near ? const Color(0xFFEAF0FF) : const Color(0xFFB9C8F0));
  }
}

void _auroraShimmer(Pix p, int f) {
  const bands = [(26.0, Color(0xFFB08CFF)), (32.0, Color(0xFF5FD8F0)), (38.0, Color(0xFFC8D850))];
  for (var b = 0; b < bands.length; b++) {
    final (base, c) = bands[b];
    for (var k = 0; k < 6; k++) {
      final x = (k * 30 + b * 9 + (f ~/ 2) * (b.isEven ? 1 : -1)) % 180;
      final y = base - x * 0.05 + _sway[(x ~/ 7 + f ~/ 4) % 8];
      final len = 10 + ((f + k) ~/ 4 % 2) * 4;
      p.rect(x, y, len, 1, c.withValues(alpha: 0.45));
      p.rect(x + 2, y + 1, len - 4, 1, c.withValues(alpha: 0.2));
    }
  }
}

void _starTwinkle(Pix p, int f) {
  for (var i = 0; i < 12; i++) {
    final h = _hash(i * 41 + 11);
    final x = 4 + h % 150, y = 2 + (h >> 8) % 17;
    final ph = (f + h % 16) % 16;
    if (ph == 0) p.dot(x, y, const Color(0xFFFFFFFF));
    if (ph == 1) p.plus(x, y, 1, const Color(0xFFFFFFFF));
    if (ph == 2 || ph == 3) p.dot(x, y, const Color(0xFF3FD2FF));
  }
}

/// The always-running loop layers of each area (2 or more), back to front.
const sceneLoops = <String, List<SceneLoop>>{
  'riptide': [
    SceneLoop('clouds', Rect.fromLTRB(0, 19, 175, 33), _driftClouds),
    SceneLoop('foam', Rect.fromLTRB(0, 65, 148, 102), _tideFoam),
    SceneLoop('glitter', Rect.fromLTRB(106, 63, 129, 102), _moonGlitter),
    SceneLoop('surf', Rect.fromLTRB(0, 101, 156, 108), _shoreSurf),
  ],
  'gainsgard': [
    SceneLoop('torch', Rect.fromLTRB(86, 4, 117, 34), _torchFlame),
    SceneLoop('window-stars', Rect.fromLTRB(13, 38, 35, 62), _windowStars),
    SceneLoop('beam-motes', Rect.fromLTRB(8, 70, 66, 106), _beamMotes),
  ],
  'rustbelt': [
    SceneLoop('smog', Rect.fromLTRB(0, 18, 175, 32), _smogDrift),
    SceneLoop('smoke', Rect.fromLTRB(0, 28, 92, 76), _chimneySmoke),
    SceneLoop('lamps', Rect.fromLTRB(116, 20, 162, 34), _billboardLamps),
  ],
  'arcade': [
    SceneLoop('scan-roll', Rect.fromLTRB(0, 19, 175, 114), _scanRoll),
    SceneLoop('marquee', Rect.fromLTRB(34, 29, 90, 47), _signMarquee),
    SceneLoop('screens', Rect.fromLTRB(63, 96, 102, 110), _cabinetScreens),
  ],
  'frostbite': [
    SceneLoop('stars', Rect.fromLTRB(0, 0, 160, 20), _starTwinkle),
    SceneLoop('aurora', Rect.fromLTRB(0, 18, 150, 46), _auroraShimmer),
    SceneLoop('snow', Rect.fromLTRB(0, 0, 175, 114), _snowfall),
  ],
};

/// The loop layers of one area scene. Put it in the scene's stack right
/// after the floor and shadow (behind the critters, the marks and the
/// object; the shell draws the lifter on top). Draws nothing when
/// [LifeFx.on] is false.
class SceneLoopsLayer extends StatefulWidget {
  const SceneLoopsLayer({super.key, required this.areaId, required this.scale});

  final String areaId;
  final double scale;

  @override
  State<SceneLoopsLayer> createState() => _SceneLoopsLayerState();
}

class _SceneLoopsLayerState extends State<SceneLoopsLayer> {
  final _frame = ValueNotifier<int>(0);
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (LifeFx.on(context)) {
      _timer ??= Timer.periodic(Duration(milliseconds: 1000 ~/ loopFps), (_) => _frame.value++);
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final layers = sceneLoops[widget.areaId];
    if (_timer == null || layers == null) return const SizedBox.shrink();
    return Positioned.fill(
      child: IgnorePointer(
        child: RepaintBoundary(
          child: CustomPaint(
            key: ValueKey('scene-loops-${widget.areaId}'),
            painter: SceneLoopPainter(layers, _frame, widget.scale),
          ),
        ),
      ),
    );
  }
}

/// Paints every layer of an area at the current frame of [frame].
class SceneLoopPainter extends CustomPainter {
  SceneLoopPainter(this.layers, this.frame, this.s) : super(repaint: frame);

  final List<SceneLoop> layers;
  final ValueNotifier<int> frame;
  final double s;

  @override
  void paint(Canvas canvas, Size size) {
    for (final l in layers) {
      l.paint(BoxPix(canvas, s, l.bounds), frame.value);
    }
  }

  @override
  bool shouldRepaint(SceneLoopPainter old) => old.s != s || old.layers != layers;
}
