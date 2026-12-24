// The lifter does the move of the card (D207, docs/moodboard/lifter-anim/APP-PLAN.md): the files of a
// move (assets/body/anim/<move>/, made by tools/art/lifter_press_app.mjs) and the bar the app draws at the
// hands. Only the overhead press so far.
//
// press.json: the timing (ticks of 1 / fps s, each says which arm frame 0..7 to show, a dip, a late plate)
// and, per body (row * 5 + column), where the hands are, the bar's row for each arm frame, and whether the
// bar goes behind the hair. All positions are index px of the 104 x 128 body cell (2 per art px); a
// negative row is above the cell.

import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart' show ValueListenable, listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/rules.dart' show spriteHeight;

const pressDir = 'assets/body/anim/press';

/// The arm cell of the press files (D210): 84 x 72 art px, the body cell sits 16 x 8 art px inside it (like the curl).
const pressArtWidth = 84, pressOriginX = 16, pressOriginY = 8;

/// The bar reaches this many index px past a hand (plus 1 px of ink): the collar, the plate and a little bar.
const pressBarReach = 22;

/// One tick of the rep: the arm frame, a dip (the knees give), plates one px late.
typedef PressTick = ({int frame, bool dip, bool lag});

/// Where the hands are on each arm frame: what the gear painter needs of a curl or a press body.
abstract class HandBody {
  List<int> get hx;
  List<int> get hy;
  int get hw;
}

/// What one body needs: the x of the left hand and the bar row (= the hands' row) for each of the 8 arm frames (the
/// right hand is 103 - x), the half width of the fist, whether the bar is behind the head and hair in that frame,
/// and the leftmost arm pixel.
class PressBody implements HandBody {
  const PressBody({required this.hx, required this.hy, required this.hw, required this.behind, required this.left});

  @override
  final List<int> hx, hy;
  @override
  final int hw;
  final int left;
  final List<bool> behind;

  /// How many art px the lifter steps right so the bar's left end is inside its box.
  int get step => max(0, ((pressBarReach + 1 - hx.reduce(min)) / 2).ceil());
}

/// What the sprite needs of any move: the timing and where its arm frames are (D209). Gear is drawn by the app.
abstract class MoveAnim {
  int get fps;
  List<PressTick> get ticks;

  /// The folder of the arm frames (arms_0..7.png) and the size of one arm cell in art px, with the art px
  /// the body cell sits inside it.
  String get dir;
  int get artWidth;
  int get originX;
  int get originY;

  /// Whether the frames have a second sheet (arms_back_N.png) drawn under the body: the press and the raise.
  bool get backArms;
}

class PressAnim implements MoveAnim {
  const PressAnim({required this.fps, required this.ticks, required this.bodies});

  @override
  final int fps;
  @override
  final List<PressTick> ticks;
  final List<PressBody> bodies;

  @override
  String get dir => pressDir;
  @override
  int get artWidth => pressArtWidth;
  @override
  int get originX => pressOriginX;
  @override
  int get originY => pressOriginY;
  @override
  bool get backArms => true;

  PressBody body((int, int) cell) => bodies[cell.$2 * 5 + cell.$1];

  static Future<PressAnim?>? _loaded;

  /// press.json, read once. Null when it is missing or broken: the lifter then stays standing.
  static Future<PressAnim?> load() => _loaded ??= _read();

  /// Forgets the kept file (tests).
  static void forget() => _loaded = null;

  static Future<PressAnim?> _read() async {
    try {
      final j = jsonDecode(await rootBundle.loadString('$pressDir/press.json')) as Map<String, dynamic>;
      final bodies = [
        for (final b in j['bodies'] as List)
          PressBody(
            hx: [for (final v in b['hx'] as List) v as int],
            hy: [for (final v in b['hy'] as List) v as int],
            hw: b['hw'] as int,
            behind: [for (final v in b['behind'] as List) v as bool],
            left: b['left'] as int,
          ),
      ];
      final ticks = [
        for (final t in j['ticks'] as List) (frame: t['f'] as int, dip: t['dip'] == true, lag: t['lag'] == true),
      ];
      if (bodies.length != 50 || ticks.isEmpty) return null;
      return PressAnim(fps: j['fps'] as int, ticks: ticks, bodies: bodies);
    } catch (_) {
      return null;
    }
  }
}

/// What one body needs for the lateral raise (D214): the left hand's grip point (x, row) for each of the 8 arm frames (the right hand is
/// 103 - x), half the fist's width, and the leftmost arm pixel. Index px of the 104 x 128 body cell.
class RaiseBody implements HandBody {
  const RaiseBody({required this.hx, required this.hy, required this.hw, required this.left});

  @override
  final List<int> hx, hy;
  @override
  final int hw;
  final int left;

  /// How many art px the lifter steps right so the raised arm and the dumbbell head (5 px left of the hand) are inside its box.
  int get step => max(0, (max(5 - hx.reduce(min), -left) / 2).ceil());
}

/// The lateral raise (D214): arms_back_N.png under the body, arms_N.png over it, raise.json for the timing and the hands.
class RaiseAnim implements MoveAnim {
  const RaiseAnim({required this.fps, required this.ticks, required this.bodies});

  @override
  final int fps;
  @override
  final List<PressTick> ticks;
  final List<RaiseBody> bodies;

  @override
  String get dir => raiseDir;
  @override
  int get artWidth => pressArtWidth;
  @override
  int get originX => pressOriginX;
  @override
  int get originY => pressOriginY;
  @override
  bool get backArms => true;

  RaiseBody body((int, int) cell) => bodies[cell.$2 * 5 + cell.$1];

  static Future<RaiseAnim?>? _loaded;

  /// raise.json, read once. Null when it is missing or broken: the lifter then stays standing.
  static Future<RaiseAnim?> load() => _loaded ??= _read();

  /// Forgets the kept file (tests).
  static void forget() => _loaded = null;

  static Future<RaiseAnim?> _read() async {
    try {
      final j = jsonDecode(await rootBundle.loadString('$raiseDir/raise.json')) as Map<String, dynamic>;
      final bodies = [
        for (final b in j['bodies'] as List)
          RaiseBody(hx: [for (final v in b['hx'] as List) v as int], hy: [for (final v in b['hy'] as List) v as int], hw: b['hw'] as int, left: b['left'] as int),
      ];
      final ticks = [
        for (final t in j['ticks'] as List) (frame: t['f'] as int, dip: false, lag: false),
      ];
      if (bodies.length != 50 || ticks.isEmpty) return null;
      return RaiseAnim(fps: j['fps'] as int, ticks: ticks, bodies: bodies);
    } catch (_) {
      return null;
    }
  }
}

// The colours of the bar (docs/moodboard/lifter-anim/press.mjs).
const _ink = Color(0xFF0B0414), _barHi = Color(0xFFC9B8E8), _barBase = Color(0xFF8672A5), _barSh = Color(0xFF4B2A7A);
const _plateHi = Color(0xFF724EB2), _plateBase = Color(0xFF2A1148), _plateSh = Color(0xFF1F0D36), _plateRim = Color(0xFFA77BFF);

/// The bar with one plate at each end, drawn at the hands ([PressBody]) in the lifter's box: [px] dp
/// to the art px, [rows] the source rows of the body for the height (D64). The body's rows stretch
/// or shrink with the height, so a row of the cell is mapped to the screen row of the same art row.
/// [behind]: this painter draws the frames whose bar goes behind the hair, else the other frames.
class LifterBarPainter extends CustomPainter {
  LifterBarPainter({required this.px, required this.rows, required this.body, required this.anim, required this.tick, required this.behind})
      : _start = [
          for (var a = 0; a <= spriteHeight; a++) rows.indexWhere((r) => r >= a) < 0 ? rows.length : rows.indexWhere((r) => r >= a),
        ],
        super(repaint: tick);

  final double px;
  final List<int> rows;
  final PressBody body;
  final PressAnim anim;
  final ValueListenable<int> tick;
  final bool behind;
  final List<int> _start;
  final _paint = Paint()..isAntiAlias = false;

  /// The screen row (in art px, from the top of the body box) of the top of index row [i] of the cell.
  double _y(int i) {
    if (i < 0) return i / 2;
    if (i >= spriteHeight * 2) return rows.length + (i - spriteHeight * 2) / 2;
    final a = i ~/ 2, j = _start[a];
    return j + (i.isOdd && j < rows.length && rows[j] == a ? 0.5 : 0);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = anim.ticks[tick.value % anim.ticks.length], f = t.frame;
    if (body.behind[f] != behind) return;
    final xl = body.hx[f], xr = 103 - xl, by = body.hy[f], py = by + (t.lag ? 1 : 0);
    // Inclusive index px: columns x0..x1, rows y0..y1.
    void rect(int x0, int y0, int x1, int y1, Color c) {
      _paint.color = c;
      canvas.drawRect(Rect.fromLTRB((x0 * px / 2).roundToDouble(), (_y(y0) * px).roundToDouble(), ((x1 + 1) * px / 2).roundToDouble(), (_y(y1 + 1) * px).roundToDouble()), _paint);
    }

    final x0 = xl - pressBarReach, x1 = xr + pressBarReach;
    rect(x0 - 1, by - 2, x1 + 1, by + 3, _ink);
    rect(x0, by - 1, x1, by - 1, _barHi);
    rect(x0, by, x1, by + 1, _barBase);
    rect(x0, by + 2, x1, by + 2, _barSh);
    // A collar and a plate seen edge-on, ink round them.
    void box(int xa, int w, int h, {required bool plate}) {
      final ya = py - (h >> 1);
      rect(xa, ya, xa + w - 1, ya + h - 1, _ink);
      rect(xa + 1, ya + 1, xa + w - 2, ya + h - 2, plate ? _plateBase : _barBase);
      if (plate) {
        rect(xa + 2, ya + h - 2, xa + w - 3, ya + h - 2, _plateSh);
        rect(xa + w - 2, ya + 2, xa + w - 2, ya + h - 2, _plateSh);
        rect(xa + 1, ya + 2, xa + 1, ya + h - 2, _plateHi);
        rect(xa + 1, ya + 1, xa + w - 2, ya + 1, _plateRim);
      } else {
        rect(xa + 1, ya + 1, xa + 1, ya + h - 2, _barHi);
        rect(xa + w - 2, ya + 1, xa + w - 2, ya + h - 2, _barSh);
      }
    }

    box(xl - 11, 4, 11, plate: false);
    box(xl - 20, 10, 42, plate: true);
    box(xr + 8, 4, 11, plate: false);
    box(xr + 11, 10, 42, plate: true);
  }

  @override
  bool shouldRepaint(LifterBarPainter old) => old.px != px || old.body != body || old.behind != behind || !listEquals(old.rows, rows);
}

// ---------- the curl (D209) ----------

const curlDir = 'assets/body/anim/curl';

/// The forearm bend (degrees) of each of the 8 curl arm frames, the same on every body (moves_gear.mjs reads it from curl.json of the tool).
const curlBend = [0, 12, 37, 68, 98, 123, 141, 150];

/// The arm cell of the lateral raise files (D214): the same as the curl's.
const raiseDir = 'assets/body/anim/raise';

/// The arm cell of the curl files: 84 x 72 art px, the body cell sits 16 x 8 art px inside it.
const curlArtWidth = 84, curlOriginX = 16, curlOriginY = 8;

/// What one body needs for the curl: the left hand's grip point (x, row) for each of the 8 arm frames (the right
/// hand is 103 - x, same row) and half the fist's width. Index px of the 104 x 128 body cell.
class CurlBody implements HandBody {
  const CurlBody({required this.hx, required this.hy, required this.hw});

  @override
  final List<int> hx, hy;
  @override
  final int hw;
}

class CurlAnim implements MoveAnim {
  @override
  bool get backArms => false;

  const CurlAnim({required this.fps, required this.ticks, required this.bodies});

  @override
  final int fps;
  @override
  final List<PressTick> ticks;
  final List<CurlBody> bodies;

  @override
  String get dir => curlDir;
  @override
  int get artWidth => curlArtWidth;
  @override
  int get originX => curlOriginX;
  @override
  int get originY => curlOriginY;

  CurlBody body((int, int) cell) => bodies[cell.$2 * 5 + cell.$1];

  static Future<CurlAnim?>? _loaded;

  /// curl.json, read once. Null when it is missing or broken: the lifter then stays standing.
  static Future<CurlAnim?> load() => _loaded ??= _read();

  /// Forgets the kept file (tests).
  static void forget() => _loaded = null;

  static Future<CurlAnim?> _read() async {
    try {
      final j = jsonDecode(await rootBundle.loadString('$curlDir/curl.json')) as Map<String, dynamic>;
      final bodies = [
        for (final b in j['bodies'] as List)
          CurlBody(hx: [for (final v in b['hx'] as List) v as int], hy: [for (final v in b['hy'] as List) v as int], hw: b['hw'] as int),
      ];
      final ticks = [for (final t in j['ticks'] as List) (frame: t['f'] as int, dip: false, lag: false)];
      if (bodies.length != 50 || ticks.isEmpty) return null;
      return CurlAnim(fps: j['fps'] as int, ticks: ticks, bodies: bodies);
    } catch (_) {
      return null;
    }
  }
}

/// The gear of the curl, drawn at the hands OVER the arms (the fists hold the bar: it is not drawn in the fist
/// columns): a short barbell, or two dumbbells (a head each side of each fist). Same colours and shapes as
/// docs/moodboard/lifter-anim/moves_gear.mjs.
class LifterGearPainter extends CustomPainter {
  LifterGearPainter({required this.px, required this.rows, required this.body, required this.anim, required this.tick, required this.dumbbells, this.hammer = false, this.endOn = false})
      : _start = [
          for (var a = 0; a <= spriteHeight; a++) rows.indexWhere((r) => r >= a) < 0 ? rows.length : rows.indexWhere((r) => r >= a),
        ],
        super(repaint: tick);

  final double px;
  final List<int> rows;
  final HandBody body;
  final MoveAnim anim;
  final ValueListenable<int> tick;
  final bool dumbbells;

  /// The hammer curl's dumbbell (D213): held upright in each fist, one head above and one below; shorter heads while the forearm bends
  /// (45 to 90 degrees), one end-on head over the fist from 90 degrees up ([curlBend] of the frame). Like drawHammer (G2) of moves_gear.mjs.
  final bool hammer;

  /// The lateral raise's dumbbells (D214): one end-on 10 x 10 head over each fist, the same on every frame (like the hammer's top frames).
  final bool endOn;
  final List<int> _start;
  final _paint = Paint()..isAntiAlias = false;

  /// The screen row (in art px, from the top of the body box) of the top of index row [i] of the cell.
  double _y(int i) {
    if (i < 0) return i / 2;
    if (i >= spriteHeight * 2) return rows.length + (i - spriteHeight * 2) / 2;
    final a = i ~/ 2, j = _start[a];
    return j + (i.isOdd && j < rows.length && rows[j] == a ? 0.5 : 0);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final f = anim.ticks[tick.value % anim.ticks.length].frame;
    final xl = body.hx[f], xr = 103 - xl, by = body.hy[f], hw = body.hw;
    // Inclusive index px: columns x0..x1, rows y0..y1.
    void rect(int x0, int y0, int x1, int y1, Color c) {
      if (x1 < x0 || y1 < y0) return;
      _paint.color = c;
      canvas.drawRect(Rect.fromLTRB((x0 * px / 2).roundToDouble(), (_y(y0) * px).roundToDouble(), ((x1 + 1) * px / 2).roundToDouble(), (_y(y1 + 1) * px).roundToDouble()), _paint);
    }

    // Columns xa..xb without the two fists.
    void runs(int xa, int xb, void Function(int, int) draw) {
      var s = xa;
      for (final (a, b) in [(xl - hw, xl + hw), (xr - hw, xr + hw)]) {
        if (a > s) draw(s, min(a - 1, xb));
        s = max(s, b + 1);
      }
      if (s <= xb) draw(s, xb);
    }

    if (hammer || endOn) {
      final bend = hammer ? curlBend[f] : 999, end = bend >= 90, short = bend >= 45 && !end;
      void head(int x0, int y0, int w, int h) {
        rect(x0, y0, x0 + w - 1, y0 + h - 1, _ink);
        rect(x0 + 1, y0 + 1, x0 + w - 2, y0 + h - 2, _plateBase);
        rect(x0 + 1, y0 + h - 2, x0 + w - 2, y0 + h - 2, _plateSh);
        rect(x0 + w - 2, y0 + 2, x0 + w - 2, y0 + h - 2, _plateSh);
        rect(x0 + 1, y0 + 2, x0 + 1, y0 + h - 2, _plateHi);
        rect(x0 + 1, y0 + 1, x0 + w - 2, y0 + 1, _plateRim);
      }

      for (final x in [xl, xr]) {
        if (end) {
          for (var v = 0; v < 10; v++) {
            for (var u = 0; u < 10; u++) {
              final cu = min(u, 9 - u), cv = min(v, 9 - v);
              if ((u < 2 || u > 7) && (v < 2 || v > 7) && cu + cv < 2) continue;
              final ed = u == 0 || u == 9 || v == 0 || v == 9;
              rect(x - 5 + u, by - 5 + v, x - 5 + u, by - 5 + v, ed ? _ink : v == 1 ? _plateRim : u == 1 ? _plateHi : u == 8 || v == 8 ? _plateSh : _plateBase);
            }
          }
        } else {
          const fy = 4;
          final h = short ? 4 : 6, gap = short ? 0 : 1;
          if (!short) {
            for (final y in [by - fy - 1, by + fy + 1]) {
              rect(x - 2, y, x - 2, y, _ink);
              rect(x - 1, y, x + 1, y, _barBase);
              rect(x + 2, y, x + 2, y, _ink);
            }
          }
          head(x - 5, by - fy - 1 - gap - h, 10, h);
          head(x - 5, by + fy + 1 + gap, 10, h);
        }
      }
    } else if (!dumbbells) {
      final x0 = xl - pressBarReach, x1 = xr + pressBarReach;
      runs(x0 - 1, x1 + 1, (a, b) => rect(a, by - 2, b, by + 3, _ink));
      runs(x0, x1, (a, b) {
        rect(a, by - 1, b, by - 1, _barHi);
        rect(a, by, b, by + 1, _barBase);
        rect(a, by + 2, b, by + 2, _barSh);
      });
      void box(int xa, int w, int h, {required bool plate}) {
        final ya = by - (h >> 1);
        rect(xa, ya, xa + w - 1, ya + h - 1, _ink);
        rect(xa + 1, ya + 1, xa + w - 2, ya + h - 2, plate ? _plateBase : _barBase);
        if (plate) {
          rect(xa + 2, ya + h - 2, xa + w - 3, ya + h - 2, _plateSh);
          rect(xa + w - 2, ya + 2, xa + w - 2, ya + h - 2, _plateSh);
          rect(xa + 1, ya + 2, xa + 1, ya + h - 2, _plateHi);
          rect(xa + 1, ya + 1, xa + w - 2, ya + 1, _plateRim);
        } else {
          rect(xa + 1, ya + 1, xa + 1, ya + h - 2, _barHi);
          rect(xa + w - 2, ya + 1, xa + w - 2, ya + h - 2, _barSh);
        }
      }

      box(xl - 11, 4, 11, plate: false);
      box(xl - 20, 10, 42, plate: true);
      box(xr + 8, 4, 11, plate: false);
      box(xr + 11, 10, 42, plate: true);
    } else {
      // A head 6 x 10 px each side of a fist, centred on the grip row.
      for (final x in [xl, xr]) {
        for (final xa in [x - hw - 6, x + hw + 1]) {
          rect(xa, by - 5, xa + 5, by + 4, _ink);
          rect(xa + 1, by - 4, xa + 4, by + 3, _plateBase);
          rect(xa + 1, by - 3, xa + 1, by + 3, _plateHi);
          rect(xa + 4, by - 3, xa + 4, by + 3, _plateSh);
          rect(xa + 1, by + 3, xa + 4, by + 3, _plateSh);
          rect(xa + 1, by - 4, xa + 4, by - 4, _plateRim);
        }
      }
    }
  }

  @override
  bool shouldRepaint(LifterGearPainter old) => old.px != px || old.body != body || old.dumbbells != dumbbells || old.hammer != hammer || old.endOn != endOn || !listEquals(old.rows, rows);
}
