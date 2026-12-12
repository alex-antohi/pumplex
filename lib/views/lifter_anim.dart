// The lifter does the move of the card (D225, docs/moodboard/lifter-anim/APP-PLAN.md): the files of a
// move (assets/body/anim/<move>/, made by tools/art/lifter_press.mjs) and the bar the app draws at the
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

/// The arm cell of the press files: 80 x 72 art px, the body cell sits [pressOriginX] x [pressOriginY]
/// art px inside it.
const pressArtWidth = 80, pressOriginX = 14, pressOriginY = 8;

/// The bar reaches this many index px past a hand (plus 1 px of ink): the collar, the plate and a little bar.
const pressBarReach = 22;

/// One tick of the rep: the arm frame, a dip (the knees give), plates one px late.
typedef PressTick = ({int frame, bool dip, bool lag});

/// What one body needs: the x of the left and right hand, the bar row and the bar-behind-the-hair flag
/// for each of the 8 arm frames, and the leftmost arm pixel.
class PressBody {
  const PressBody({required this.xl, required this.xr, required this.bar, required this.behind, required this.left});

  final int xl, xr, left;
  final List<int> bar;
  final List<bool> behind;

  /// How many art px the lifter steps right so the bar's left end is inside its box.
  int get step => max(0, ((pressBarReach + 1 - xl) / 2).ceil());
}

/// What the sprite needs of any move: the timing and where its arm frames are (D227). Gear is drawn by the app.
abstract class MoveAnim {
  int get fps;
  List<PressTick> get ticks;

  /// The folder of the arm frames (arms_0..7.png) and the size of one arm cell in art px, with the art px
  /// the body cell sits inside it.
  String get dir;
  int get artWidth;
  int get originX;
  int get originY;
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
            xl: (b['hands'] as List)[0] as int,
            xr: (b['hands'] as List)[1] as int,
            bar: [for (final v in b['bar'] as List) v as int],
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
    final by = body.bar[f], py = by + (t.lag ? 1 : 0);
    // Inclusive index px: columns x0..x1, rows y0..y1.
    void rect(int x0, int y0, int x1, int y1, Color c) {
      _paint.color = c;
      canvas.drawRect(Rect.fromLTRB((x0 * px / 2).roundToDouble(), (_y(y0) * px).roundToDouble(), ((x1 + 1) * px / 2).roundToDouble(), (_y(y1 + 1) * px).roundToDouble()), _paint);
    }

    final x0 = body.xl - pressBarReach, x1 = body.xr + pressBarReach;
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

    box(body.xl - 11, 4, 11, plate: false);
    box(body.xl - 20, 10, 42, plate: true);
    box(body.xr + 8, 4, 11, plate: false);
    box(body.xr + 11, 10, 42, plate: true);
  }

  @override
  bool shouldRepaint(LifterBarPainter old) => old.px != px || old.body != body || old.behind != behind || !listEquals(old.rows, rows);
}

// ---------- the curl (D227) ----------

const curlDir = 'assets/body/anim/curl';

/// The arm cell of the curl files: 84 x 72 art px, the body cell sits 16 x 8 art px inside it.
const curlArtWidth = 84, curlOriginX = 16, curlOriginY = 8;

/// What one body needs for the curl: the left hand's grip point (x, row) for each of the 8 arm frames (the right
/// hand is 103 - x, same row) and half the fist's width. Index px of the 104 x 128 body cell.
class CurlBody {
  const CurlBody({required this.hx, required this.hy, required this.hw});

  final List<int> hx, hy;
  final int hw;
}

class CurlAnim implements MoveAnim {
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
  LifterGearPainter({required this.px, required this.rows, required this.body, required this.anim, required this.tick, required this.dumbbells})
      : _start = [
          for (var a = 0; a <= spriteHeight; a++) rows.indexWhere((r) => r >= a) < 0 ? rows.length : rows.indexWhere((r) => r >= a),
        ],
        super(repaint: tick);

  final double px;
  final List<int> rows;
  final CurlBody body;
  final CurlAnim anim;
  final ValueListenable<int> tick;
  final bool dumbbells;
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

    if (!dumbbells) {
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
  bool shouldRepaint(LifterGearPainter old) => old.px != px || old.body != body || old.dumbbells != dumbbells || !listEquals(old.rows, rows);
}

// ---------- the generic lift (D233) ----------

/// The generic lift of v1: the front squat of docs/moodboard/animation (animation.json, front_squat). Its
/// pixels are the old bodies (before D226), so the app keeps only its poses and timing: each pose is how
/// many art rows the head drops in those frames (top 0, d1 2, d2 3, d3 5, bottom 6), drawn on the
/// lifter's own body by taking that many leg rows out of every layer (the height model, D64). Two reps
/// with the top pause between them: 2.3 s. Arms down and no bar: a bodyweight squat.
const squatSteps = <({int drop, int ms})>[
  (drop: 2, ms: 140), (drop: 3, ms: 140), (drop: 5, ms: 160), (drop: 6, ms: 260), (drop: 3, ms: 90), (drop: 2, ms: 90),
  (drop: 0, ms: 500),
  (drop: 2, ms: 140), (drop: 3, ms: 140), (drop: 5, ms: 160), (drop: 6, ms: 260), (drop: 3, ms: 90), (drop: 2, ms: 90),
];

/// The leg rows the squat takes out, in this order: the straight part of the legs between the hands and
/// the shoes (art rows 44..53 of the 52 x 64 cell), spread so no two neighbours go first.
const squatLegRows = [49, 46, 51, 44, 52, 47, 45, 53, 48, 50];

/// [rows] (a height model, [heightRows]) with [drop] leg rows taken out: the first copy of each row of
/// [squatLegRows] that is in it, until [drop] are gone.
List<int> squatRows(List<int> rows, int drop) {
  if (drop <= 0) return rows;
  final out = [...rows];
  var n = 0;
  for (final r in squatLegRows) {
    if (n == drop) break;
    final i = out.indexOf(r);
    if (i < 0) continue;
    out.removeAt(i);
    n++;
  }
  return out;
}
