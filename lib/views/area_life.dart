// Life in the area scenes: small pixel critters that play at random times
// (every 6-20 s, never two at once), the pixel painter they share, and the
// switches the lifter animations use (sprite.dart).
//
// Pixel art only: sprites are small char maps drawn with whole-pixel rects at
// the scene's scale, no anti-alias, no blur. One ticker per scene, and it runs
// only while a critter plays. A tap on a critter makes it react; it never
// counts a set. The critter boxes sit below the big object's tap box in the
// stack, so the object always wins where they overlap.

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// The switches of all the life animations (ambient critters, breathing,
/// flex, swap jump). Tests turn them off in test/flutter_test_config.dart
/// (endless loops never settle) and on again in the tests of the animations.
class LifeFx {
  static bool enabled = true;

  /// The random source of a scene. Tests set a seeded one.
  static Random Function() random = Random.new;

  /// Min and max wait between two critters, in ms; the first wait is [firstMs].
  static (int, int) gapMs = (6000, 20000);
  static (int, int) firstMs = (3000, 8000);

  /// Tests: always play this critter (its name) instead of a random one.
  static String? force;

  /// True when the life animations may run under [context] (animations on).
  static bool on(BuildContext context) => enabled && !MediaQuery.disableAnimationsOf(context);
}

/// The lifter reacts to the scene (the shell draws one lifter, the scene
/// draws the sets): the scene bumps [flex] on every set; the shell bumps
/// [jump] when the player swaps the area. [CharacterSprite] listens.
class LifterFx {
  static final flex = ValueNotifier<int>(0);
  static final jump = ValueNotifier<int>(0);

  /// The AREA tab shows a locked card: its scene is grey, so the lifter is
  /// not drawn (D575).
  static final areaLocked = ValueNotifier<bool>(false);

  /// The move of the card in front on the workout (D225, lifterMoveOf): 'press', 'curl', 'curl-db' or null.
  /// The workout sets it; [CharacterSprite] plays it.
  static final move = ValueNotifier<String?>(null);

  /// DONE on the workout adds 1: the buddy's turn (D232). [CharacterSprite] plays the lift of the card in
  /// front once (the curl on a curl card, else the generic squat, D233), then idles. A new DONE restarts it.
  static final lift = ValueNotifier<int>(0);

  /// A tap on the Buddy adds 1 (D279): a lift that plays ends at once.
  static final rest = ValueNotifier<int>(0);
}

// ------------------------------------------------------------------ pixels

/// A small sprite: one char per pixel, '.' is empty; [palette] maps a char
/// to its colour.
class PixelSprite {
  const PixelSprite(this.rows, this.palette);

  final List<String> rows;
  final Map<String, Color> palette;

  int get width => rows.first.length;
  int get height => rows.length;
}

/// Draws whole art pixels at scale [s]. Edges are rounded to the device pixel,
/// so neighbours never leave a gap at a fractional scale.
class Pix {
  Pix(this.canvas, this.s);

  final Canvas canvas;
  final double s;
  final _paint = Paint()..isAntiAlias = false;

  double _e(int v) => (v * s).roundToDouble();

  void rect(num x, num y, num w, num h, Color c) {
    final l = x.floor(), t = y.floor();
    _paint.color = c;
    canvas.drawRect(Rect.fromLTRB(_e(l), _e(t), _e(l + w.floor()), _e(t + h.floor())), _paint);
  }

  void dot(num x, num y, Color c) => rect(x, y, 1, 1, c);

  /// A "plus" of arm length [r] around (x, y).
  void plus(num x, num y, int r, Color c) {
    rect(x - r, y, 2 * r + 1, 1, c);
    rect(x, y - r, 1, 2 * r + 1, c);
  }

  /// [sprite] with its top-left at (x, y). [flip] mirrors it. [clipBottom]
  /// skips the pixel rows at or below that y. [recolor] swaps palette chars.
  void sprite(PixelSprite m, num x, num y, {bool flip = false, double? clipBottom, Map<String, Color>? recolor}) {
    final x0 = x.floor(), y0 = y.floor();
    for (var r = 0; r < m.height; r++) {
      if (clipBottom != null && y0 + r >= clipBottom) break;
      final row = m.rows[r];
      for (var c = 0; c < row.length; c++) {
        final ch = row[c];
        if (ch == '.') continue;
        final col = recolor?[ch] ?? m.palette[ch];
        if (col == null) continue;
        dot(x0 + (flip ? row.length - 1 - c : c), y0 + r, col);
      }
    }
  }
}

double _arc(double u) => u <= 0 || u >= 1 ? 0 : 4 * u * (1 - u);
double _clamp01(double v) => v.clamp(0.0, 1.0);

// ------------------------------------------------------------------ events

/// One critter. Times are in event ms ("phase"); a tap at phase `tap` makes
/// the phase run [tapSpeed] times as fast and lets [paint] react.
class LifeEvent {
  const LifeEvent({
    required this.name,
    required this.ms,
    required this.box,
    required this.paint,
    this.tapSpeed = 1,
    this.reactEnd,
  });

  final String name;
  final int ms;
  final double tapSpeed;

  /// The tap box (art px) at phase t, or null when there is nothing to tap.
  final Rect? Function(double t, double? tap) box;
  final void Function(Pix p, double t, double? tap, double end) paint;

  /// Where the event ends after a tap at phase [tap]; null: at [ms].
  final double Function(double tap)? reactEnd;

  double endFor(double? tap) => tap == null ? ms.toDouble() : (reactEnd?.call(tap) ?? ms.toDouble());
}

// Shared colours (night scenes: a short, dim-to-bright palette per area).
const _ink = Color(0xFF1B1020);
const _white = Color(0xFFE8ECFF);
const _gold = Color(0xFFFFD23F);
const _spark = Color(0xFFFFA033);

// ---- riptide

const _coconut = PixelSprite([
  '.kkkk.',
  'kbbllk',
  'kblbbk',
  'kbbbbk',
  'kdbbdk',
  '.kkkk.',
], {'k': _ink, 'b': Color(0xFF7A4A2A), 'l': Color(0xFFB07A44), 'd': Color(0xFF4A2A1A)});

const _crabPal = {'r': Color(0xFFE0553F), 'k': _ink, 'w': _white};
const _crabA = PixelSprite(['rr.....rr', 'r.rrrrr.r', '..rwkwr..', '..rrrrr..', '.r.r.r.r.'], _crabPal);
const _crabB = PixelSprite(['rr.....rr', 'r.rrrrr.r', '..rwkwr..', '..rrrrr..', '..r.r.r.r'], _crabPal);
const _crabUp = PixelSprite(['r.......r', 'rr.rrr.rr', '.rrwkwrr.', '..rrrrr..', '.r.r.r.r.'], _crabPal);

const _gullPal = {'w': Color(0xFFE8ECFF), 'g': Color(0xFFA9B4D8)};
const _gullUp = PixelSprite(['w.......w', 'ww.....ww', '.wwwwwww.', '...gwg...'], _gullPal);
const _gullDown = PixelSprite(['...gwg...', '.wwwwwww.', 'ww.....ww', 'w.......w'], _gullPal);

final _coconutEvent = LifeEvent(
  name: 'coconut',
  ms: 2600,
  reactEnd: (tap) => max(2600.0, max(tap, 1100) + 1100),
  box: (t, tap) {
    if (t < 500) return null;
    final p = _coconutPos(t, tap);
    return Rect.fromLTWH(p.dx, p.dy, 6, 6);
  },
  paint: (p, t, tap, end) {
    if (t < 500) {
      // The palm shakes: the nut wobbles in its crown.
      if (t > 250) p.sprite(_coconut, 156 + (t ~/ 60).isEven.toInt(), 58);
      return;
    }
    if (end - t < 300 && (t ~/ 60).isOdd) return; // blinks out
    final pos = _coconutPos(t, tap);
    p.sprite(_coconut, pos.dx, pos.dy);
  },
);

extension on bool {
  int toInt() => this ? 1 : 0;
}

/// Coconut position (top-left): hangs, falls with gravity, bounces twice,
/// rolls a little. A tap after the landing makes it hop again.
Offset _coconutPos(double t, double? tap) {
  const x0 = 156.0, y0 = 58.0, ground = 112.0, land = 1100.0;
  if (t < land) {
    final u = (t - 500) / (land - 500);
    return Offset(x0 - 2 * u, y0 + (ground - y0) * u * u);
  }
  var y = ground;
  final b = t - land;
  if (b < 400) {
    y -= 14 * _arc(b / 400);
  } else if (b < 650) {
    y -= 5 * _arc((b - 400) / 250);
  }
  var x = x0 - 2 - min(b, 1000) * 0.008;
  if (tap != null) {
    final since = t - max(tap, land);
    if (since > 0) {
      y -= since < 500 ? 20 * _arc(since / 500) : since < 800 ? 7 * _arc((since - 500) / 300) : 0;
      x -= min(since, 800) * 0.012;
    }
  }
  return Offset(x, y);
}

double _crabMoving(double t) => (t ~/ 900) * 600 + min(t % 900, 600);

final _crabEvent = LifeEvent(
  name: 'crab',
  ms: 4000,
  tapSpeed: 2.2,
  box: (t, tap) => Rect.fromLTWH(176 - _crabMoving(t) * 0.026, 117, 9, 5),
  paint: (p, t, tap, end) {
    final x = 176 - _crabMoving(t) * 0.026;
    final dig = ((t - (end - 450)) / 90).floor().clamp(0, 5); // digs into the sand
    final since = tap == null ? 9999.0 : t - tap;
    final claws = since < 600;
    final moving = t % 900 < 600;
    final sp = claws ? _crabUp : (moving && (t ~/ 110).isOdd ? _crabB : _crabA);
    p.sprite(sp, x, 117 + dig.toDouble() - (since < 150 ? 1 : 0), clipBottom: 122);
  },
);

final _gullEvent = LifeEvent(
  name: 'gull',
  ms: 5200,
  tapSpeed: 2.4,
  box: (t, tap) => Rect.fromLTWH(-10 + 185 * t / 5200, 24 + _gullBob(t), 9, 4),
  paint: (p, t, tap, end) {
    final x = -10 + 185 * t / 5200;
    var y = 24 + _gullBob(t);
    if (tap != null) y += (5 * _arc((t - tap) / 700)).round();
    p.sprite((t ~/ 180).isEven ? _gullUp : _gullDown, x, y);
    if (tap != null && t - tap < 500) {
      // Caw: two little marks in front of the beak.
      p.rect(x + 10, y + 1, 2, 1, _white);
      p.rect(x + 10, y + 3, 2, 1, _white);
    }
  },
);

double _gullBob(double t) => const [0, 1, 2, 1][(t ~/ 300) % 4].toDouble();

// ---- gainsgard

const _ravenPal = {'k': Color(0xFF3B3560), 'h': Color(0xFF8C84D8), 'o': Color(0xFFFFA033), 'e': Color(0xFFFFFFFF)};
const _ravenPerch = PixelSprite([
  '..kkk.....',
  '.kekkk....',
  'okkkkkk...',
  '.kkkkkhk..',
  '..kkkkkkk.',
  '...kkkkkkk',
  '....k.k...',
  '....k.k...',
], _ravenPal);
const _ravenUp = PixelSprite([
  'k...kk...k',
  'kk.kkkk.kk',
  '.kkkkkkkk.',
  '..kkekkk..',
  '..okkkkk..',
], _ravenPal);
const _ravenDown = PixelSprite([
  '...kkkk...',
  '..kkekkk..',
  '.okkkkkkk.',
  'kk.kkkk.kk',
  'k........k',
], _ravenPal);

double _ravenLeave(double? tap) => tap == null ? 3200 : max(tap, 900);

Offset _ravenPos(double t, double? tap) {
  final leave = _ravenLeave(tap);
  if (t < 900) {
    final u = t / 900;
    return Offset(70 - 48 * u, 57 - 31 * (1 - u) * (1 - u));
  }
  if (t < leave) return const Offset(22, 57);
  final u = _clamp01((t - leave) / 800);
  return Offset(22 + 80 * u, 57 - 70 * u * u);
}

final _ravenEvent = LifeEvent(
  name: 'raven',
  ms: 4000,
  reactEnd: (tap) => max(tap, 900) + 800,
  box: (t, tap) {
    if (t < 900 || t >= _ravenLeave(tap)) return null;
    return const Rect.fromLTWH(22, 57, 10, 8);
  },
  paint: (p, t, tap, end) {
    final pos = _ravenPos(t, tap);
    final leave = _ravenLeave(tap);
    if (t < 900 || t >= leave) {
      final up = (t ~/ 110).isEven;
      final h = up ? _ravenUp : _ravenDown;
      p.sprite(h, pos.dx, pos.dy + (up ? 1 : 0), flip: t >= leave);
      return;
    }
    // Perched: looks round now and then. A tap: caw marks, then it flies off.
    p.sprite(_ravenPerch, pos.dx, pos.dy, flip: (t ~/ 1300).isOdd);
    if (tap != null) {
      p.rect(pos.dx - 3, pos.dy + 1, 2, 1, _white);
      p.rect(pos.dx - 4, pos.dy + 3, 2, 1, _white);
    }
  },
);

const _spiderPal = {'g': Color(0xFF9A90B8), 'b': Color(0xFF3A3150), 'r': Color(0xFFFF5050)};
const _spider = PixelSprite(['g.g.g', '.bbb.', 'gbrbg', '.bbb.', 'g...g'], _spiderPal);

double _spiderLeave(double? tap) => tap == null ? 2700 : max(tap, 900);

double _spiderY(double t, double? tap) {
  final leave = _spiderLeave(tap);
  if (t < 900) return 6 + 24 * t / 900;
  final bob = t < leave ? ((t ~/ 400) % 2).toDouble() : 0.0;
  if (t < leave) return 30 + bob;
  return 30 - 24 * _clamp01((t - leave) / 1500);
}

final _spiderEvent = LifeEvent(
  name: 'spider',
  ms: 4200,
  tapSpeed: 3,
  reactEnd: (tap) => max(tap, 900) + 1500,
  box: (t, tap) => Rect.fromLTWH(149, _spiderY(t, tap), 5, 5),
  paint: (p, t, tap, end) {
    final y = _spiderY(t, tap);
    p.rect(151, 5, 1, y - 5, const Color(0xFF8F89B0)); // the thread
    p.sprite(_spider, 149, y);
  },
);

void _ember(Pix p, double t, double x, double y, double dx, double life) {
  if (t < 0 || t >= life) return;
  final u = t / life;
  final c = u < 0.4 ? _gold : u < 0.75 ? _spark : const Color(0xFFD9503A);
  p.dot(x + dx * u + (sin(t / 130 + dx) > 0 ? 1 : 0), y - 18 * u, c);
}

final _emberEvent = LifeEvent(
  name: 'embers',
  ms: 2600,
  reactEnd: (tap) => max(2600.0, tap + 800),
  box: (t, tap) => const Rect.fromLTWH(94, 8, 14, 26),
  paint: (p, t, tap, end) {
    for (var i = 0; i < 7; i++) {
      _ember(p, t - i * 280, 101, 16, ((i * 5) % 7 - 3).toDouble(), 900);
    }
    if (tap != null) {
      // A flare: a ring of sparks flies out of the flame.
      for (var i = 0; i < 10; i++) {
        final a = i * pi / 5, u = _clamp01((t - tap) / 700);
        if (t < tap || u >= 1) continue;
        final c = u < 0.5 ? _gold : _spark;
        p.dot(101 + cos(a) * 12 * u, 20 + sin(a) * 12 * u - 6 * u, c);
      }
      if (t - tap < 250) p.rect(99, 11, 5, 4, _gold);
    }
  },
);

// ---- rustbelt

const _ratPal = {'k': Color(0xFF9A8FA8), 'p': Color(0xFFE08A9A), 't': Color(0xFFB87B8A)};
const _ratA = PixelSprite(['..kk......', '.kkkkkk...', 'pkkkkkkkt.', '.kkkkkkk.t', '..k..k.k..'], _ratPal);
const _ratB = PixelSprite(['..kk......', '.kkkkkk...', 'pkkkkkkkt.', '.kkkkkkk.t', '...k.k..k.'], _ratPal);
const _hole = PixelSprite(['.rrrrr.', 'kkkkkkk', 'kkkkkkk', '.kkkkk.'], {'k': Color(0xFF0B060F), 'r': Color(0xFF5A5060)});

Offset _ratPos(double t) {
  if (t < 300) return const Offset(143, 108);
  if (t < 700) {
    final u = (t - 300) / 400;
    return Offset(143 - 6 * u, 108 + 10 * u - 8 * _arc(u));
  }
  return Offset(137 - 0.036 * (t - 700), 118);
}

final _ratEvent = LifeEvent(
  name: 'rat',
  ms: 5000,
  tapSpeed: 2.2,
  box: (t, tap) {
    if (t < 300) return null;
    final p = _ratPos(t);
    return Rect.fromLTWH(p.dx, p.dy, 10, 5);
  },
  paint: (p, t, tap, end) {
    if (t > 200 && t < end - 100) p.sprite(_hole, 140, 107);
    if (t < 300) return;
    final pos = _ratPos(t);
    p.sprite((t ~/ 90).isEven || t < 700 ? _ratA : _ratB, pos.dx, pos.dy);
    if (tap != null && t - tap < 700) {
      // Squeak: a "!" over the rat.
      p.rect(pos.dx + 2, pos.dy - 7, 1, 4, _gold);
      p.dot(pos.dx + 2, pos.dy - 2, _gold);
    }
  },
);

void _sparkBurst(Pix p, double tt, double cx, double cy, double k) {
  if (tt < 0) return;
  if (tt < 100) {
    p.dot(cx, cy, _white);
  } else if (tt < 220) {
    p.plus(cx, cy, 1, _gold);
  } else if (tt < 340) {
    p.plus(cx, cy, (2 * k).round(), const Color(0xFFFFF2A0));
  }
  const vx = [-18.0, -9.0, 6.0, 14.0, 22.0, -26.0, 30.0];
  const vy = [-30.0, -20.0, -35.0, -15.0, -25.0, -12.0, -18.0];
  for (var i = 0; i < (5 * k).round().clamp(5, 7); i++) {
    if (tt < 100 || tt > 900) continue;
    final s = tt / 1000;
    p.dot(cx + vx[i] * s, cy + vy[i] * s + 70 * s * s, i.isEven ? _gold : _spark);
  }
}

final _sparkEvent = LifeEvent(
  name: 'spark',
  ms: 1400,
  reactEnd: (tap) => max(1400.0, tap + 1000),
  box: (t, tap) => const Rect.fromLTWH(56, 26, 14, 14),
  paint: (p, t, tap, end) {
    _sparkBurst(p, t, 62, 33, 1);
    if (tap != null) _sparkBurst(p, t - tap, 62, 33, 1.5);
  },
);

// ---- arcade

const _ghostPal = {'g': Color(0xFF3FD2FF), 'w': Color(0xFFFFFFFF), 'b': Color(0xFF3A3CFF)};
const _ghostA = PixelSprite(
    ['..gggg..', '.gggggg.', 'gwwggwwg', 'gbwggbwg', 'gggggggg', 'gggggggg', 'gggggggg', 'g.gg.gg.'], _ghostPal);
const _ghostB = PixelSprite(
    ['..gggg..', '.gggggg.', 'gwwggwwg', 'gbwggbwg', 'gggggggg', 'gggggggg', 'gggggggg', '.gg.gg.g'], _ghostPal);

double _ghostX(double t) => 182 - 200 * t / 7000;
double _ghostY(double t) => 70 + const [0, 1, 2, 1][(t ~/ 260) % 4].toDouble();

final _ghostEvent = LifeEvent(
  name: 'ghost',
  ms: 7000,
  tapSpeed: 2.4,
  box: (t, tap) => Rect.fromLTWH(_ghostX(t), _ghostY(t), 8, 8),
  paint: (p, t, tap, end) {
    final scared = tap != null && t - tap < 2500;
    final flash = scared && (t ~/ 140).isOdd;
    p.sprite(
      (t ~/ 200).isEven ? _ghostA : _ghostB,
      _ghostX(t),
      _ghostY(t),
      // Scared: blue body, white face; it flashes white now and then.
      recolor: scared ? {'g': flash ? _white : const Color(0xFF3A3CFF), 'b': const Color(0xFFFF8A8A), 'w': flash ? const Color(0xFF3A3CFF) : _white} : null,
    );
  },
);

Offset _coinPos(double t, double? tap) {
  final u = _clamp01(t / 1000);
  var y = 96 - 36 * _arc(u);
  if (tap != null && t > tap && t < 1000) y -= 8 * _arc((t - tap) / 600);
  return Offset(67, y);
}

final _coinEvent = LifeEvent(
  name: 'coin',
  ms: 1700,
  reactEnd: (tap) => max(1700.0, tap + 700),
  box: (t, tap) {
    if (t >= 1000) return null;
    final p = _coinPos(t, tap);
    return Rect.fromLTWH(p.dx, p.dy, 5, 5);
  },
  paint: (p, t, tap, end) {
    if (t < 1000) {
      final pos = _coinPos(t, tap);
      final w = const [5, 3, 1, 3][(t ~/ 90) % 4];
      final x = pos.dx + (5 - w) ~/ 2;
      p.rect(x, pos.dy + 1, w, 3, _gold);
      p.rect(x + (w > 2 ? 1 : 0), pos.dy, max(1, w - 2), 5, _gold);
      if (w > 1) p.dot(x, pos.dy + 3, const Color(0xFFB8860B));
    } else if (t < 1400) {
      // Landed in the slot: a small shine.
      p.plus(69, 98, (t - 1000) < 200 ? 1 : 2, const Color(0xFFFFF2A0));
    }
    if (tap != null && t - tap < 400) {
      // Ding: sparkles around the coin.
      final pos = _coinPos(t, tap);
      p.dot(pos.dx - 3, pos.dy + 1, _white);
      p.dot(pos.dx + 8, pos.dy + 3, _white);
      p.dot(pos.dx + 2, pos.dy - 3, _gold);
    }
  },
);

const _signRect = Rect.fromLTWH(36, 31, 52, 14);

bool _signDark(double t) {
  const off = [(150, 230), (330, 380), (450, 640), (700, 760), (820, 900), (1000, 1050)];
  return off.any((r) => t >= r.$1 && t < r.$2);
}

final _signEvent = LifeEvent(
  name: 'sign',
  ms: 1600,
  reactEnd: (tap) => max(1600.0, tap + 900),
  box: (t, tap) => _signRect,
  paint: (p, t, tap, end) {
    if (_signDark(t) || (tap != null && _signDark((t - tap) * 1.3))) {
      p.rect(_signRect.left, _signRect.top, _signRect.width, _signRect.height, const Color(0xCC12081F));
    }
  },
);

// ---- frostbite

const _penguinPal = {'k': Color(0xFF1A1830), 'w': Color(0xFFE8ECFF), 'o': Color(0xFFFFA033), 'e': Color(0xFFFFFFFF)};
const _penguinSlide = PixelSprite(['..kkkk....', 'okekkkkkkk', '.wwwwwwwkk', '..wwwwww..'], _penguinPal);
const _penguinStand = PixelSprite(
    ['..kkk..', '.kekek.', '..ooo..', '.kwwwk.', 'kkwwwkk', 'kkwwwkk', '.kwwwk.', '..kkk..', '.o...o.'], _penguinPal);

double _slope(double x) => 112 - (x - 55) * 0.72;

Offset _penguinPos(double t, double? tap) {
  var hop = 0.0;
  if (tap != null && t > tap && t - tap < 350) hop = 6 * sin(pi * (t - tap) / 350);
  if (t < 1500) {
    final u = pow(t / 1500, 1.3).toDouble();
    final x = 150 - 92 * u;
    return Offset(x, _slope(x + 5) - 3 - hop);
  }
  if (t < 1900) {
    final u = (t - 1500) / 400;
    return Offset(58 - 6 * u, 108 - hop);
  }
  return Offset(53, 104 - hop - (t ~/ 500).isOdd.toInt());
}

final _penguinEvent = LifeEvent(
  name: 'penguin',
  ms: 3300,
  tapSpeed: 1.8,
  box: (t, tap) {
    final p = _penguinPos(t, tap);
    return t < 1900 ? Rect.fromLTWH(p.dx, p.dy, 10, 4) : Rect.fromLTWH(p.dx, p.dy, 7, 9);
  },
  paint: (p, t, tap, end) {
    if (end - t < 300 && (t ~/ 60).isOdd) return;
    final pos = _penguinPos(t, tap);
    p.sprite(t < 1900 ? _penguinSlide : _penguinStand, pos.dx, pos.dy);
  },
);

const _snow = Color(0xFFEAF0FF);

double _clumpY(double t) => 78 + 33 * pow(_clamp01((t - 300) / 800), 2).toDouble();

final _clumpEvent = LifeEvent(
  name: 'clump',
  ms: 1500,
  reactEnd: (tap) => tap < 1100 ? max(tap, 300) + 800 : 1500,
  box: (t, tap) {
    if (t < 300 || t >= 1100 || tap != null) return null;
    return Rect.fromLTWH(128, _clumpY(t), 4, 3);
  },
  paint: (p, t, tap, end) {
    if (tap != null && tap < 1100) {
      // Burst in the air: flakes drift down slowly.
      final y0 = _clumpY(max(tap, 300)), s = (t - tap) / 1000;
      if (s < 0) return;
      for (var i = 0; i < 7; i++) {
        p.dot(130 + (i - 3) * 4 * s * 1.4, y0 + 10 * s + (i.isEven ? 5 : 8) * s * s * 3, i.isOdd ? _snow : const Color(0xFFB9C8F0));
      }
      return;
    }
    if (t < 300) {
      // The pine tip shivers.
      if ((t ~/ 70).isEven) p.rect(128, 76, 3, 1, _snow);
    } else if (t < 1100) {
      p.rect(128, _clumpY(t), 4, 3, _snow);
      p.dot(127 + (t ~/ 100) % 2, _clumpY(t) - 2, _snow);
    } else {
      final k = ((t - 1100) / 100).floor();
      for (var i = 0; i < 6; i++) {
        final side = i.isEven ? -1 : 1;
        p.dot(130 + side * (2 + k * (1 + i ~/ 2)), 111 - (k > 2 ? 0 : k) - i ~/ 3, _snow);
      }
    }
  },
);

Offset _starPos(double t) {
  final u = _clamp01(t / 600);
  return Offset(170 - 85 * u, 4 + 32 * u);
}

final _starEvent = LifeEvent(
  name: 'star',
  ms: 700,
  reactEnd: (tap) => min(700.0, tap + 450),
  box: (t, tap) {
    if (t >= 650) return null;
    final p = _starPos(t);
    return Rect.fromLTWH(p.dx - 3, p.dy - 3, 6, 6);
  },
  paint: (p, t, tap, end) {
    if (tap != null) {
      // Twinkle: the star splits into crosses.
      final pos = _starPos(tap), s = (t - tap) / 450;
      if (s < 0) return;
      for (var i = 0; i < 4; i++) {
        final a = i * pi / 2 + pi / 4;
        p.plus(pos.dx + cos(a) * 8 * s, pos.dy + sin(a) * 8 * s, s < 0.5 ? 1 : 0, i.isEven ? _white : const Color(0xFF3FD2FF));
      }
      return;
    }
    const trail = [_white, Color(0xFFBFE9FF), Color(0xFF3FD2FF), Color(0xFF3FD2FF), Color(0xFF6A63D6), Color(0xFF6A63D6), Color(0xFF3B3470)];
    for (var i = trail.length - 1; i >= 0; i--) {
      final pos = _starPos(t - i * 22);
      if (t - i * 22 < 0 || t > 650) continue;
      p.dot(pos.dx, pos.dy, trail[i]);
    }
  },
);

/// The critters of each area (2 or 3), by area id.
final lifeEvents = <String, List<LifeEvent>>{
  'riptide': [_coconutEvent, _crabEvent, _gullEvent],
  'gainsgard': [_ravenEvent, _spiderEvent, _emberEvent],
  'rustbelt': [_ratEvent, _sparkEvent],
  'arcade': [_ghostEvent, _coinEvent, _signEvent],
  'frostbite': [_penguinEvent, _clumpEvent, _starEvent],
};

// ------------------------------------------------------------------ widget

/// The critters of one area scene. Put it in the scene's stack after the
/// floor and the shadow (below the marks and the object), as a fill. Plays
/// nothing when [LifeFx.on] is false.
class AmbientLayer extends StatefulWidget {
  const AmbientLayer({super.key, required this.areaId, required this.scale});

  final String areaId;
  final double scale;

  @override
  State<AmbientLayer> createState() => _AmbientLayerState();
}

class _AmbientLayerState extends State<AmbientLayer> with SingleTickerProviderStateMixin {
  Ticker? _tickerMade; // made on the first critter: a dispose must not create it
  Ticker get _ticker => _tickerMade ??= createTicker(_onTick);
  late final Random _rng = LifeFx.random();
  final _tick = ValueNotifier<int>(0);
  Timer? _timer;
  LifeEvent? _cur;
  double _phase = 0;
  double? _tap;
  Duration _last = Duration.zero;
  String? _lastName;
  bool _first = true;

  List<LifeEvent> get _events => lifeEvents[widget.areaId] ?? const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (LifeFx.on(context) && _events.isNotEmpty) {
      if (_cur == null && _timer == null) _schedule();
    } else {
      _stop();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _tickerMade?.dispose();
    _tick.dispose();
    super.dispose();
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    if (_tickerMade?.isActive ?? false) _tickerMade!.stop();
    _cur = null;
  }

  void _schedule() {
    final (lo, hi) = _first ? LifeFx.firstMs : LifeFx.gapMs;
    _first = false;
    final wait = lo + (hi > lo ? _rng.nextInt(hi - lo + 1) : 0);
    _timer = Timer(Duration(milliseconds: wait), _start);
  }

  void _start() {
    _timer = null;
    if (!mounted) return;
    final list = _events;
    LifeEvent? pick;
    if (LifeFx.force != null) {
      for (final e in list) {
        if (e.name == LifeFx.force) pick = e;
      }
    }
    if (pick == null) {
      final others = [for (final e in list) if (e.name != _lastName || list.length < 2) e];
      pick = others[_rng.nextInt(others.length)];
    }
    _lastName = pick.name;
    _cur = pick;
    _phase = 0;
    _tap = null;
    _last = Duration.zero;
    _ticker.start();
    _tick.value++;
  }

  void _onTick(Duration elapsed) {
    final e = _cur;
    if (e == null) return;
    final dt = (elapsed - _last).inMicroseconds / 1000;
    _last = elapsed;
    _phase += dt * (_tap == null ? 1 : e.tapSpeed);
    if (_phase >= e.endFor(_tap)) {
      _cur = null;
      _ticker.stop();
      _schedule();
    }
    _tick.value++;
  }

  void _onTap() {
    if (_cur == null || _tap != null) return;
    _tap = _phase;
    _tick.value++;
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.scale;
    return Positioned.fill(
      child: ValueListenableBuilder<int>(
        valueListenable: _tick,
        builder: (context, _, _) {
          final e = _cur;
          if (e == null) return const SizedBox.shrink();
          final box = e.box(_phase, _tap);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: CustomPaint(painter: _LifePainter(e, _phase, _tap, s)),
                  ),
                ),
              ),
              if (box != null) _hit(e, box, s),
            ],
          );
        },
      ),
    );
  }

  /// The critter's own tap box: at least 36 px, so a finger can find it.
  Widget _hit(LifeEvent e, Rect box, double s) {
    final c = box.center * s;
    final w = max(36.0, box.width * s), h = max(36.0, box.height * s);
    return Positioned.fromRect(
      rect: Rect.fromCenter(center: c, width: w, height: h),
      child: GestureDetector(
        key: ValueKey('life-${widget.areaId}-${e.name}'),
        behavior: HitTestBehavior.opaque,
        onTap: _onTap,
      ),
    );
  }
}

class _LifePainter extends CustomPainter {
  _LifePainter(this.e, this.phase, this.tap, this.s);

  final LifeEvent e;
  final double phase, s;
  final double? tap;

  @override
  void paint(Canvas canvas, Size size) => e.paint(Pix(canvas, s), phase, tap, e.endFor(tap));

  @override
  bool shouldRepaint(_LifePainter old) => true;
}

// ------------------------------------------------------------ lifter parts

/// Impact lines and the landing dust, drawn around the lifter by sprite.dart.
/// [flex] and [jump] are 0..1 (the controller values, or null when idle).
class LifterFxPainter extends CustomPainter {
  LifterFxPainter({required this.px, required this.flex, required this.jump, required Listenable repaint})
      : super(repaint: repaint);

  /// One art pixel in dp.
  final double px;
  final Animation<double> flex, jump;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Pix(canvas, px);
    final cx = size.width / px / 2; // art px
    final f = flex.value;
    if (flex.isAnimating && f > 0.1 && f < 0.7) {
      // Pump: short impact lines at both shoulders, they step outwards.
      final step = ((f - 0.1) / 0.2).floor();
      final top = size.height / px * 0.18;
      for (final side in const [-1, 1]) {
        for (var i = 0; i < 3; i++) {
          final x = cx + side * (17 + step * 2) - (side < 0 ? 2 : 0);
          p.rect(x, top + i * 5, 3, 1, i == 1 ? const Color(0xFFFFF2A0) : const Color(0xFFFFFFFF));
        }
      }
    }
    final j = jump.value;
    if (jump.isAnimating && j >= 0.78) {
      // Dust: two puffs run out from the feet, 3 hard steps.
      final k = ((j - 0.78) / 0.07).floor().clamp(0, 3);
      final y = size.height / px;
      final c = Color(0xFFD7D2E6).withValues(alpha: 1 - k * 0.22);
      for (final side in const [-1, 1]) {
        final x = cx + side * (6 + k * 5);
        final r = max(1, 3 - k ~/ 2);
        p.rect(x - r / 2, y - r - k, r, r, c);
        p.rect(x - r / 2 + side * 3, y - 2, max(1, r - 1), max(1, r - 1), c);
      }
    }
  }

  @override
  bool shouldRepaint(LifterFxPainter old) => old.px != px;
}

/// The lifter's body transform: scale about the feet plus a lift ([dy] < 0 is
/// up). Everything steps in whole pixels or hard phases.
///  - [bounce] 0..1: the old bounce on a look change.
///  - [breath] 0..3: steps 2 and 3 add one art pixel of height ([rows] tall).
///  - [flex] 0..1 (350 ms): squash, pump, settle.
///  - [jump] 0..1 (500 ms): squat, short hop ([drop] dp up), fall back,
///    landing squash. [px] is one art pixel in dp.
///  - [dip]: the press's dip, half an art pixel shorter (D225).
({double sx, double sy, double dy}) lifterPose({
  required double bounce,
  required double flex,
  required double jump,
  required int breath,
  required int rows,
  required double px,
  required double drop,
  bool dip = false,
}) {
  var sx = 1 + 0.08 * sin(bounce * pi);
  var sy = 1 - 0.06 * sin(bounce * pi);
  var dy = 0.0;
  if (breath >= 2) sy *= 1 + 1 / max(1, rows);
  if (dip) sy *= 1 - 0.5 / max(1, rows);
  if (flex > 0) {
    final (fx, fy) = flex < 0.14
        ? (1.06, 0.94) // squash
        : flex < 0.40
            ? (1.08, 1.07) // pump: chest out
            : flex < 0.65
                ? (1.03, 1.03)
                : flex < 0.85
                    ? (0.99, 1.01)
                    : (1.0, 1.0);
    sx *= fx;
    sy *= fy;
    if (flex >= 0.14 && flex < 0.40) dy = -px;
  }
  if (jump > 0) {
    final (jx, jy, jd) = _jumpPose(jump, drop);
    sx *= jx;
    sy *= jy;
    dy = jd;
  }
  if (px > 0) dy = (dy / px).roundToDouble() * px;
  return (sx: sx, sy: sy, dy: dy);
}

(double, double, double) _jumpPose(double v, double drop) {
  if (v < 0.17) return (1.1, 0.86, 0); // anticipation squat
  if (v < 0.45) {
    final u = (v - 0.17) / 0.28; // hop up, slows at the top
    return (0.94, 1.1, -drop * (1 - (1 - u) * (1 - u)));
  }
  if (v < 0.78) {
    final u = (v - 0.45) / 0.33; // fall back, speeds up
    return (0.96, 1.06, -drop * (1 - u * u));
  }
  if (v < 0.86) return (1.14, 0.86, 0); // landing squash
  if (v < 0.93) return (1.05, 0.96, 0);
  return (1, 1, 0);
}
