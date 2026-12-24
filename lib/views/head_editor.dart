// The head editor (D212): card S2d "Chips + spotlight" of
// docs/moodboard/head-editor/swipe.html. The lifter is big in the card. Tap
// the beard (the chin, beard or not), the skin (any bare skin) or the hair:
// the view zooms there (300 ms). Swipe left / right for the next beard (6),
// skin (8) or hair style (8); on the hair, up / down for the hair colour (12).
// Thin peeks at the edges show the neighbours. The open part is lit and the
// rest dimmed, with a tag on each other part. Three chips under the view show
// the three picks and switch parts. Every change is kept as you make it: no
// undo, no DONE (D213). One BACK, top left, steps back one level: from a part
// to the whole lifter, from the whole lifter out of the head editor. The
// phone's back does the same ([HeadEditor.back]). A tap on the empty
// background (or a pinch) also shows the whole lifter.

import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../game/content.dart';
import '../game/model.dart';
import '../game/rules.dart';
import '../i18n.dart';
import '../pumplex.dart';
import 'palette_atlas.dart';
import 'sprite.dart';

/// The three parts of the head editor. [beard] is the chin, with or without
/// a beard; [skin] is any bare skin (face, neck, arms).
enum HeadPart { beard, skin, hair }

/// The chips bar and the gap above it (the stage takes the rest of the card).
const headChipsHeight = 52.0, headGap = 8.0;

/// The neighbour peeks (dp; the owner wants the side cards to show a little): the box is this far in from the side (style,
/// beard, skin) or from the top and bottom (hair and beard colour; as tall as the sides, so the colour cards
/// above and below show and hint at the up / down swipe), less [_gap].
const _peekX = 28.0, _peekY = 28.0, _gap = 4.0;

/// How big the cards beside the open one are: smaller, further back (owner).
const _back = 0.84;

/// How tall a part's view is at least, in widths of its frame.
const _tall = 1.9;

/// A tap this close to an edge steps to that neighbour.
const _edge = 36.0;

/// The camera frames, in art px of the body cell (rows under 0 are the room
/// above it): the centre row and the width and height that must show.
/// Measured art: hair rows -3..8 (long hair and pigtails to 23), facial hair
/// 11..19. The whole view shows the lifter down to the belt.
({double row, double w, double h}) _frame(HeadPart? p) => switch (p) {
      null => (row: 17, w: 34, h: 47),
      HeadPart.beard => (row: 15.5, w: 16, h: 12.5),
      HeadPart.skin => (row: 12.5, w: 24, h: 25),
      // One zoom for every hair style (owner): 22 art px wide, the widest
      // hair (long, pigtails: 20) with 1 art px each side.
      HeadPart.hair => (row: 8.5, w: 22, h: 24),
    };

/// The middle row of the open part's art on [c] (art rows, measured from the
/// atlases' first frame), so the beard or the hair sits in the middle of the
/// view (owner, 4 Dec 2026). No beard: the chin. Other views: [_frame].
double _middle(Character c, HeadPart? p) => switch (p) {
      HeadPart.beard => const {'stubble': 12.75, 'moustache': 12.25, 'goatee': 13.75, 'full': 12.75, 'long': 15.25}[c.facialHair] ?? 15.75,
      _ => _frame(p).row,
    };

/// Each hair style's art (left, top, right, bottom; art px, measured from the
/// atlases' first frame, the back hair included).
const _hairBox = {
  'afro': (17.0, -2.0, 35.0, 8.5), 'bun': (19.0, -2.5, 33.0, 8.5), 'buzz': (20.5, 2.5, 31.5, 7.5),
  'crop': (20.5, 2.5, 31.5, 7.0), 'long': (16.0, 1.0, 36.0, 23.5), 'mohawk': (20.5, -4.0, 31.5, 7.0),
  'pigtails': (16.0, 1.0, 36.0, 24.0), 'spikes': (18.5, -3.0, 34.5, 7.0),
};

/// The hair view's top row for [c]'s hair style: 1.5 art px over the hair,
/// so the hair starts just under the top edge (owner: no empty room over the
/// hair). The zoom is the same for every style ([_frame]).
double? _hairTop(Character c) {
  final b = _hairBox[c.hairStyle];
  return b == null ? null : b.$2 - 1.5;
}

/// The row each card is lined up on, so a neighbour card is already where it
/// will be: the top of the hair frame, else the part's middle.
double _anchor(Character c, HeadPart? p) => (p == HeadPart.hair ? _hairTop(c) : null) ?? _middle(c, p);

/// The camera: the art point at the middle ([x], [y]), the log of dp per art
/// px ([lz]), the peek room ([px], [py]) and how far a part is open ([f], 0..1).
typedef _Cam = ({double x, double y, double lz, double px, double py, double f});

_Cam _lerp(_Cam a, _Cam b, double t) {
  double l(double u, double v) => u + (v - u) * t;
  return (x: l(a.x, b.x), y: l(a.y, b.y), lz: l(a.lz, b.lz), px: l(a.px, b.px), py: l(a.py, b.py), f: l(a.f, b.f));
}

String _name(HeadPart p) => p.name;

/// The ids a left / right swipe walks through on [p].
List<String> _ids(HeadPart p) => switch (p) {
      HeadPart.beard => facialHairIds,
      HeadPart.skin => skinIds,
      HeadPart.hair => hairStyleIds,
    };

String _idOf(Character c, HeadPart p) => switch (p) {
      HeadPart.beard => c.facialHair,
      HeadPart.skin => c.skin,
      HeadPart.hair => c.hairStyle,
    };

/// [c] with the look [dir] steps on (round and round): [vertical] is the
/// colour (the hair's, or the beard's: D215), else the left / right look of [p].
Character headStep(Character c, HeadPart p, int dir, {bool vertical = false}) {
  if (vertical && p == HeadPart.beard) {
    return c.copyWith(beardColour: hairIds[(hairIds.indexOf(c.beardColour) + dir) % hairIds.length]);
  }
  if (vertical) return c.copyWith(hair: hairIds[(hairIds.indexOf(c.hair) + dir) % hairIds.length]);
  final ids = _ids(p), id = ids[(ids.indexOf(_idOf(c, p)) + dir) % ids.length];
  return switch (p) {
    HeadPart.beard => c.copyWith(facialHair: id),
    HeadPart.skin => c.copyWith(skin: id),
    HeadPart.hair => c.copyWith(hairStyle: id),
  };
}

Color _skinColour(String id) => Color(skinLooks.firstWhere((l) => l.id == id).swatch);
Color _hairColour(String id) => Color(hairLooks.firstWhere((l) => l.id == id).swatch);

String _beardName(String id) => id == 'none' ? t('head.noBeard') : t('look.facial.$id');

/// Which part each pixel of a lifter is, for the taps (the art at index
/// resolution: 2 × 2 per art px, the height model's rows). Read from the
/// uncoloured cells, so one map serves every colour of a shape.
class HeadParts {
  HeadParts._(this._own, this._h);

  static const _w = spriteWidth * 2;
  static const _body = 1, _skin = 2, _outfit = 3, _hair = 4, _beard = 5;

  final Uint8List _own;
  final int _h;

  static final _loads = <String, Future<HeadParts>>{};
  static final _ready = <String, HeadParts>{};

  static String _key(Character c, String? classId) =>
      '${spriteFrame(c)}|${nearestStop(c.height)}|${c.hairStyle}|${c.facialHair}|$classId';

  /// The map of [c] if it is loaded (else null: [load] it).
  static HeadParts? ready(Character c, String? classId) => _ready[_key(c, classId)];

  /// Loads the map of [c] once; the last 8 are kept.
  static Future<HeadParts> load(Character c, String? classId) {
    final key = _key(c, classId);
    final f = _loads.remove(key) ??
        _build(c, classId).then((m) {
          if (_loads.containsKey(key)) _ready[key] = m;
          return m;
        });
    _loads[key] = f;
    while (_loads.length > 8) {
      _ready.remove(_loads.keys.first);
      _loads.remove(_loads.keys.first);
    }
    return f;
  }

  static Future<HeadParts> _build(Character c, String? classId) async {
    final at = spriteCell(c), rows = heightRows(c.height);
    final h = 2 * (headroomRows + rows.length);
    final own = Uint8List(_w * h);
    // Layers bottom to top, as spriteLayers draws them.
    Future<void> layer(String asset, int top, int Function(Uint8List px, int i) code) async {
      final (px, w) = await PaletteAtlas.cellPixels(asset, at);
      final ih = px.length ~/ (4 * w);
      for (var y = 0; y < h; y++) {
        final d = y ~/ 2 - headroomRows;
        final iy = ((d < 0 ? d : rows[d]) + top) * 2 + y % 2;
        if (iy < 0 || iy >= ih) continue;
        for (var x = 0; x < min(w, _w); x++) {
          final i = (iy * w + x) * 4;
          if (px[i + 3] < 128) continue;
          own[y * _w + x] = code(px, i);
        }
      }
    }

    String asset(ImageProvider p) => (p as PaletteAtlas).asset;
    if (hairStylesWithBack.contains(c.hairStyle)) {
      await layer(asset(hairImage(c.hairStyle, c.hair, back: true)), headroomRows, (_, _) => _hair);
    }
    // Index colours: red is the group (1 = skin).
    await layer('$lifterDir/body.png', 0, (px, i) => px[i] == 1 ? _skin : _body);
    if (classId != null) {
      for (final piece in outfitPieces) {
        await layer(asset(outfitImage(classId, piece)), 0, (_, _) => _outfit);
      }
    }
    if (c.facialHair != 'none') await layer(asset(faceImage(c.facialHair, c.hair)), headroomRows, (_, _) => _beard);
    await layer(asset(hairImage(c.hairStyle, c.hair)), headroomRows, (_, _) => _hair);
    return HeadParts._(own, h);
  }

  /// The chin counts as the beard, beard or not (unless hair covers it).
  static bool _chin(double col, double row) => (col - 25.75).abs() <= 6.5 && row >= 11 && row <= 20.5;

  HeadPart? _kind(int x, int y) {
    if (x < 0 || y < 0 || x >= _w || y >= _h) return null;
    final o = _own[y * _w + x];
    if (o == _beard) return HeadPart.beard;
    if (o != _hair && _chin(x / 2, y / 2 - headroomRows)) return HeadPart.beard;
    return o == _hair ? HeadPart.hair : o == _skin ? HeadPart.skin : null;
  }

  /// The part at art point ([col], [row]); a fat finger: up to 1.5 art px round it.
  HeadPart? at(double col, double row) {
    final x0 = (col * 2).floor(), y0 = ((row + headroomRows) * 2).floor();
    for (var r = 0; r <= 3; r++) {
      for (var dy = -r; dy <= r; dy++) {
        for (var dx = -r; dx <= r; dx++) {
          if (max(dx.abs(), dy.abs()) != r) continue;
          final k = _kind(x0 + dx, y0 + dy);
          if (k != null) return k;
        }
      }
    }
    return null;
  }

  /// Where each part's ring and tag go (art px): the middle of the hair, the
  /// chin, and the cheek (the skin pixel nearest a point under the eye).
  late final Map<HeadPart, Offset> spots = () {
    var n = 0, sx = 0.0, sy = 0.0;
    Offset? cheek;
    var best = double.infinity;
    const tx = 45.0, ty = 2 * (10.5 + headroomRows);
    for (var y = 0; y < _h; y++) {
      for (var x = 0; x < _w; x++) {
        final o = _own[y * _w + x];
        if (o == _hair) {
          // Only the hair on top of the head: long hair and pigtails hang down
          // the sides, and their middle is the face (owner, 4 Dec 2026).
          if (y / 2 - headroomRows >= 6) continue;
          n++;
          sx += x;
          sy += y;
        } else if ((o == _skin || o == _beard) && !_chin(x / 2, y / 2 - headroomRows) && y / 2 - headroomRows <= 20) {
          // A beard counts as skin here, so the SKIN tag stays put whatever the beard (D218).
          final d = (x - tx) * (x - tx) + (y - ty) * (y - ty);
          if (d < best) {
            best = d;
            cheek = Offset((x + 0.5) / 2, (y + 0.5) / 2 - headroomRows);
          }
        }
      }
    }
    return {
      HeadPart.hair: n == 0 ? guessSpots[HeadPart.hair]! : Offset((sx / n + 0.5) / 2, (sy / n + 0.5) / 2 - headroomRows),
      HeadPart.beard: guessSpots[HeadPart.beard]!,
      HeadPart.skin: cheek ?? guessSpots[HeadPart.skin]!,
    };
  }();

  /// Before the map is loaded: the head's usual places.
  static const guessSpots = {
    HeadPart.hair: Offset(26, 2),
    HeadPart.skin: Offset(22.5, 10.5),
    HeadPart.beard: Offset(25.75, 16),
  };

  /// Before the map is loaded: the part by the head's usual shape.
  static HeadPart? guess(double col, double row) {
    if (_chin(col, row)) return HeadPart.beard;
    if ((col - 26).abs() <= 11 && row >= -4 && row < 4) return HeadPart.hair;
    if ((col - 26).abs() <= 9 && row >= 4 && row < 11) return HeadPart.skin;
    return null;
  }
}

/// Claims every pointer that starts on the stage at once, so the editor's
/// vertical carousel does not take an up / down swipe; the state reads the
/// raw events (tap, swipe with its own direction lock, pinch).
class _StageGestures extends OneSequenceGestureRecognizer {
  _StageGestures({super.debugOwner});

  void Function(PointerEvent e)? onPointer;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }

  @override
  void handleEvent(PointerEvent event) {
    onPointer?.call(event);
    if (event is PointerUpEvent || event is PointerCancelEvent) stopTrackingPointer(event.pointer);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {}

  @override
  String get debugDescription => 'head stage';
}

/// One finger on the stage: where it started, the direction it locked to
/// (null: not yet; [Axis] or 'none'), and its last speed (dp per ms).
class _Finger {
  _Finger(this.id, this.start, this.time) : last = start, lastTime = time;

  final int id;
  final Offset start;
  final Duration time;
  Offset last;
  Duration lastTime;
  Object? axis;
  double v = 0;
}

/// The head editor: the stage (the lifter you touch), the chips and, when
/// [onDone] is set, DONE. Every change goes to [onCharacter] at once (live).
class HeadEditor extends StatefulWidget {
  const HeadEditor({super.key, required this.character, required this.onCharacter, this.classId, required this.onBack, this.from});

  /// Where the body card's lifter is (global): the editor opens by zooming in
  /// from there and BACK zooms out to it before [onBack] (D219).
  final Rect? Function()? from;

  /// How far the editor is in (0: the body card's lifter, 1: the whole view):
  /// the body card's frame grows with it. Set only from animation frames.
  static final entered = ValueNotifier<double>(0);

  final Character character;
  final ValueChanged<Character> onCharacter;

  /// The lifter's class: it wears the outfit.
  final String? classId;

  /// BACK (or the phone's back) in the whole view: leave the head editor.
  final VoidCallback onBack;

  static bool Function()? _zoomBack;

  /// The phone's back while the head editor is open: true if it closed an open
  /// part (the whole lifter shows); false if the shell should close the editor.
  static bool back() => _zoomBack?.call() ?? false;

  @override
  State<HeadEditor> createState() => _HeadEditorState();
}

class _HeadEditorState extends State<HeadEditor> with TickerProviderStateMixin {
  HeadPart? _part;

  late final _zoom = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
  late final _slide = AnimationController(vsync: this)..addListener(_onSlide)..addStatusListener(_onSlideEnd);

  /// The camera when the zoom started, and the one drawn last.
  _Cam? _from, _cam;
  Size _size = Size.zero;

  /// The drag (or slide) offset of the strip of boxes.
  double _dx = 0, _dy = 0;
  ({Axis axis, double from, double to, int dir})? _sliding;

  _Finger? _finger;
  final _down = <int, Offset>{};
  double? _pinch0;

  HeadParts? _parts;

  /// Where each ring's label sits in the whole view: a tap there opens its part
  /// (the HAIR label is above the hair, over empty background).
  final _labelAt = <HeadPart, Rect>{};

  /// Where the tags of the other parts are, for taps: they lie under the
  /// stage's touch layer, so a swipe that starts on a tag still swipes.
  final _tagAt = <HeadPart, Rect>{};

  @override
  void initState() {
    super.initState();
    HeadEditor._zoomBack = _backHook;
    _loadParts();
    if (widget.from == null) {
      _enter.value = 1;
    } else {
      _waiting = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _measure();
        setState(() => _waiting = false);
        _enter.forward(from: 0);
      });
    }
  }

  /// Opening and leaving (D219): 0 is the body card's lifter, 1 the whole view.
  late final _enter = AnimationController(vsync: this, duration: const Duration(milliseconds: 320))
    ..addListener(() => HeadEditor.entered.value = _e)
    ..addStatusListener((s) {
      if (s == AnimationStatus.dismissed && _leaving) widget.onBack();
    });
  double get _e => Curves.easeInOutCubic.transform(_enter.value);
  bool _waiting = false, _leaving = false;

  /// The body card's lifter in the stage's own coordinates.
  Rect? _fromRect;
  final _stageKey = GlobalKey();

  void _measure() {
    final box = _stageKey.currentContext?.findRenderObject() as RenderBox?, r = widget.from?.call();
    _fromRect = box == null || r == null || !box.hasSize ? null : Rect.fromPoints(box.globalToLocal(r.topLeft), box.globalToLocal(r.bottomRight));
  }

  /// The camera that shows the lifter at [r] (stage coordinates).
  _Cam _camAt(Rect r, Size s) {
    final z = r.width / spriteWidth;
    return (x: (s.width / 2 - r.left) / z, y: (s.height / 2 - r.top) / z, lz: log(z), px: 0, py: 0, f: 0);
  }

  /// BACK in the whole view: zoom out to the body card's lifter, then leave.
  void _leave() {
    if (_leaving) return;
    if (widget.from == null) return widget.onBack();
    _measure();
    if (_fromRect == null) return widget.onBack();
    _leaving = true;
    _enter.reverse();
  }


  @override
  void didUpdateWidget(HeadEditor old) {
    super.didUpdateWidget(old);
    // The shell has the swiped look now (or another one): show its own.
    if (_pending != null && (widget.character == _pending || widget.character != old.character)) _pending = null;
    _loadParts();
    _preload();
  }

  /// The look a finished swipe picked, shown until the shell hands it back,
  /// so the old look never flashes in between (D218).
  Character? _pending;
  Character get _shown => _pending ?? widget.character;

  /// Loads the cards two steps away, so the peeks that slide in after a
  /// swipe are ready and do not pop in (D218).
  void _preload() {
    final part = _part;
    if (part == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final c = _shown;
      final looks = [
        for (final d in const [-2, -1, 1, 2]) headStep(c, part, d),
        if (_hasY)
          for (final d in const [-2, -1, 1, 2]) headStep(c, part, d, vertical: true),
      ];
      for (final look in looks) {
        for (final l in spriteLayers(look, widget.classId)) {
          precacheImage(l.image, context, onError: (_, _) {});
        }
      }
      // The neighbours' part maps too: their tags ride in on their cards.
      for (final d in const [-1, 1, 2, -2]) {
        final look = headStep(c, part, d);
        if (HeadParts.ready(look, widget.classId) != null) continue;
        HeadParts.load(look, widget.classId).then((_) {
          if (mounted) setState(() {});
        }, onError: (Object _) {});
      }
    });
  }

  void _loadParts() {
    final c = _shown, cls = widget.classId;
    // The last map stays until the new one is in: no tag jumps to a guess.
    final ready = HeadParts.ready(c, cls);
    if (ready != null) {
      _parts = ready;
      return;
    }
    HeadParts.load(c, cls).then((m) {
      if (mounted && HeadParts.ready(_shown, widget.classId) == m) setState(() => _parts = m);
    }, onError: (Object _) {});
  }

  @override
  void dispose() {
    if (HeadEditor._zoomBack == _backHook) HeadEditor._zoomBack = null;
    // Ready for the next opening, which starts from the body card (not during a build).
    WidgetsBinding.instance.addPostFrameCallback((_) => HeadEditor.entered.value = 0);
    _enter.dispose();
    _zoom.dispose();
    _slide.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------ the camera

  _Cam _target(HeadPart? part, Size s, double dpr) {
    final f = _frame(part), top = part == HeadPart.hair ? _hairTop(_shown) : null;
    // The beard keeps its colour peeks' room with no beard too, so the view does not jump.
    final px = part == null ? 0.0 : _peekX, py = part == HeadPart.hair || part == HeadPart.beard ? _peekY : 0.0;
    // Every view is at least [_tall] times as tall as its frame is wide: a short card (the
    // profile's) zooms out to keep it, a tall one (setup's) keeps the width's zoom (owner, 4 Dec 2026).
    final z = min(min((s.width - 2 * px) / f.w, (s.height - 2 * py) / f.h), (s.height - 2 * py) / (f.w * _tall));
    // A whole, even number of screen pixels per art px: every index pixel
    // (half an art px) is whole screen pixels, so the art stays crisp.
    final dev = max(2, (z * dpr / 2).floor() * 2);
    // The hair view puts the hair's top just under the top edge; the rest centre their part.
    // The whole view keeps the head near the top: a tall card shows more legs, not more sky.
    final half = (s.height - 2 * py) / (dev / dpr) / 2;
    final y = top != null ? top + half : part == null ? max(_frame(null).row, -7 + half) : _middle(_shown, part);
    return (x: spriteWidth / 2, y: y, lz: log(dev / dpr), px: px, py: py, f: part == null ? 0 : 1);
  }

  bool get _hasX => _part != null;
  /// Up / down is the colour: the hair's, and the beard's when there is a beard (D215).
  bool get _hasY => _part == HeadPart.hair || (_part == HeadPart.beard && _shown.facialHair != 'none');

  // ------------------------------------------------------------- actions

  void _open(HeadPart part) {
    if (_sliding != null) {
      _slide.stop();
      _sliding = null;
      _dx = _dy = 0;
    }
    _from = _cam;
    setState(() => _part = part);
    _zoom.forward(from: 0);
    _preload();
  }

  /// The phone's back: an open part closes (true); else the shell closes the editor.
  bool _backHook() {
    if (_part == null) {
      if (widget.from == null) return false;
      _leave(); // the zoom out, then [HeadEditor.onBack]
      return true;
    }
    _close();
    return true;
  }

  /// The whole lifter again; the change is kept.
  void _close() {
    if (_part == null) return;
    _slide.stop();
    _sliding = null;
    _dx = _dy = 0;
    _from = _cam;
    setState(() => _part = null);
    _zoom.forward(from: 0);
  }

  /// Slides to the next ([dir] 1) or last (-1) look along [axis].
  void _step(Axis axis, int dir) {
    if (_part == null || _sliding != null) return;
    if (axis == Axis.vertical ? !_hasY : !_hasX) return;
    final c = _cam!;
    final size = axis == Axis.horizontal ? _size.width - 2 * c.px + _gap : _size.height - 2 * c.py + _gap;
    _run(axis, -dir * size, dir, 190);
  }

  void _snapBack(Axis axis) => _run(axis, 0, 0, 150);

  void _run(Axis axis, double to, int dir, int ms) {
    _sliding = (axis: axis, from: axis == Axis.horizontal ? _dx : _dy, to: to, dir: dir);
    _slide.duration = Duration(milliseconds: ms);
    _slide.forward(from: 0);
  }

  void _onSlide() {
    final s = _sliding;
    if (s == null) return;
    final v = s.from + (s.to - s.from) * Curves.easeOutCubic.transform(_slide.value);
    setState(() => s.axis == Axis.horizontal ? _dx = v : _dy = v);
  }

  void _onSlideEnd(AnimationStatus status) {
    final s = _sliding;
    if (status != AnimationStatus.completed || s == null) return;
    _sliding = null;
    final part = _part;
    final next = s.dir != 0 && part != null ? headStep(_shown, part, s.dir, vertical: s.axis == Axis.vertical) : null;
    // The new look takes the centre in the same frame the slide ends.
    setState(() {
      _dx = _dy = 0;
      if (next != null) _pending = next;
    });
    if (next != null) {
      _loadParts();
      widget.onCharacter(next);
    }
  }

  // -------------------------------------------------------------- touch

  void _onPointer(PointerEvent e) {
    if (e is PointerDownEvent) {
      _down[e.pointer] = e.localPosition;
      if (_down.length == 2) {
        // Two fingers: a pinch, not a swipe.
        final f = _finger;
        _finger = null;
        if (f?.axis is Axis) _snapBack(f!.axis as Axis);
        _pinch0 = (_down.values.first - _down.values.last).distance;
      }
      if (_down.length > 1 || _sliding != null) return;
      _finger = _Finger(e.pointer, e.localPosition, e.timeStamp);
    } else if (e is PointerMoveEvent) {
      if (!_down.containsKey(e.pointer)) return;
      _down[e.pointer] = e.localPosition;
      final p0 = _pinch0;
      if (p0 != null) {
        // A pinch in shows the whole lifter and keeps the change.
        if (_down.length == 2 && (_down.values.first - _down.values.last).distance < p0 * 0.8) {
          _pinch0 = double.infinity;
          _close();
        }
        return;
      }
      _move(e);
    } else if (e is PointerUpEvent || e is PointerCancelEvent) {
      _down.remove(e.pointer);
      if (_pinch0 != null) {
        if (_down.isEmpty) _pinch0 = null;
        return;
      }
      if (_finger?.id == e.pointer) _end(e, cancel: e is PointerCancelEvent);
    }
  }

  void _move(PointerEvent e) {
    final f = _finger, c = _cam;
    if (f == null || f.id != e.pointer || c == null) return;
    final d = e.localPosition - f.start;
    final ax = d.dx.abs(), ay = d.dy.abs();
    // A slanted drag picks nothing until it is clearly one way (1.6 times, or 30 dp).
    final slant = _hasX && _hasY && max(ax, ay) < 1.6 * min(ax, ay) && d.distance < 30;
    if (f.axis == null && d.distance > 8 && !slant) {
      f.axis = ax >= ay
          ? (_hasX ? Axis.horizontal : _hasY ? Axis.vertical : 'none')
          : (_hasY ? Axis.vertical : _hasX ? Axis.horizontal : 'none');
    }
    final ms = max(1, (e.timeStamp - f.lastTime).inMilliseconds);
    if (f.axis == Axis.horizontal) {
      final m = _size.width - 2 * c.px + _gap;
      setState(() => _dx = d.dx.clamp(-m, m));
      f.v = (e.localPosition.dx - f.last.dx) / ms;
    } else if (f.axis == Axis.vertical) {
      final m = _size.height - 2 * c.py + _gap;
      setState(() => _dy = d.dy.clamp(-m, m));
      f.v = (e.localPosition.dy - f.last.dy) / ms;
    }
    f.last = e.localPosition;
    f.lastTime = e.timeStamp;
  }

  void _end(PointerEvent e, {required bool cancel}) {
    final f = _finger!, c = _cam;
    _finger = null;
    final axis = f.axis;
    if (axis == null) {
      // A drag that never picked a way is not a tap.
      if (!cancel && (e.localPosition - f.start).distance <= 8) _tap(e.localPosition);
      return;
    }
    if (axis is! Axis || c == null) return;
    final d = axis == Axis.horizontal ? _dx : _dy;
    final size = axis == Axis.horizontal ? _size.width - 2 * c.px : _size.height - 2 * c.py;
    final flick = f.v.abs() > 0.45 && f.v.sign == d.sign && d.abs() > 12;
    if (!cancel && (d.abs() > size * 0.22 || flick)) {
      _step(axis, d < 0 ? 1 : -1);
    } else {
      _snapBack(axis);
    }
  }

  void _tap(Offset at) {
    final c = _cam;
    if (c == null) return;
    if (_part == null && c.f < 0.05) {
      for (final e in _labelAt.entries) {
        if (e.value.contains(at)) return _open(e.key);
      }
    }
    if (_part != null) {
      for (final e in _tagAt.entries) {
        if (e.value.contains(at)) return _open(e.key);
      }
      // A tap near an edge steps to the neighbour peeking there.
      final ex = max(c.px, _edge), ey = max(c.py, _edge);
      if (_hasX && at.dx < ex) return _step(Axis.horizontal, -1);
      if (_hasX && at.dx > _size.width - ex) return _step(Axis.horizontal, 1);
      if (_hasY && at.dy < ey && at.dx > 84) return _step(Axis.vertical, -1);
      if (_hasY && at.dy > _size.height - ey) return _step(Axis.vertical, 1);
    }
    final z = exp(c.lz);
    final col = c.x + (at.dx - _size.width / 2) / z, row = c.y + (at.dy - _size.height / 2) / z;
    final part = _parts != null ? _parts!.at(col, row) : HeadParts.guess(col, row);
    if (part == null) return _close();
    _open(part);
  }

  // --------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: LayoutBuilder(builder: (context, box) => KeyedSubtree(key: _stageKey, child: _stage(context, p, box.biggest)))),
        const SizedBox(height: headGap),
        // The chips come in as the zoom ends, and go first when it zooms out (D219).
        AnimatedBuilder(
          animation: _enter,
          builder: (context, child) => Opacity(opacity: ((_e - 0.55) / 0.45).clamp(0.0, 1.0), child: child),
          child: LayoutBuilder(builder: (context, box) => _chips(p, box.maxWidth)),
        ),
      ],
    );
  }

  Widget _stage(BuildContext context, Pal p, Size size) => AnimatedBuilder(
        animation: Listenable.merge([_zoom, _enter]),
        builder: (context, _) {
          final dpr = MediaQuery.devicePixelRatioOf(context);
          _size = size;
          final to = _target(_part, size, dpr);
          final from = _from;
          var cam = from == null || !_zoom.isAnimating ? to : _lerp(from, to, Curves.easeInOutCubic.transform(_zoom.value));
          // Opening and leaving: from the body card's lifter to the whole view (D219).
          final r = _fromRect;
          if (r != null && _enter.value < 1) cam = _lerp(_camAt(r, size), cam, _e);
          _cam = cam;
          // The first frame, before the body card's lifter is measured: nothing yet.
          if (_waiting) return const SizedBox.expand();
          return _scene(context, p, size, cam, dpr);
        },
      );

  Widget _scene(BuildContext context, Pal p, Size size, _Cam cam, double dpr) {
    final z = exp(cam.lz), px = cam.px, py = cam.py;
    final w = size.width - 2 * px, h = size.height - 2 * py;
    final pX = (_dx / (w + _gap)).clamp(-1.0, 1.0), pY = (_dy / (h + _gap)).clamp(-1.0, 1.0);
    final c = _shown, part = _part;
    _tagAt.clear(); // the tags below fill it again
    double snap(double v) => (v * dpr).roundToDouble() / dpr;
    // Each card is centred on its own open part: a neighbour with another
    // beard or hair style sits where it will be once it is the open card.
    double shift(Character look) => part == null ? 0 : (_anchor(c, part) - _anchor(look, part)) * z * cam.f;

    // One look in a box at (left, top): its middle shows in a thin peek and
    // slides to the centre as the finger drags it in.
    Widget box(String slot, Character look, double left, double top, double ox, double oy, double s, Alignment al) => Positioned(
          key: ValueKey('head-box-$slot'),
          left: left,
          top: top,
          width: w,
          height: h,
          child: Transform.scale(
            scale: s,
            alignment: al,
            child: ClipRect(
            child: ColoredBox(
              // The view's colour comes in with the zoom: it starts as the body card (D219).
              color: Color.lerp(p.panel, p.panel2, _e)!,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  _lifter(look, z, Offset(snap(w / 2 - cam.x * z + ox), snap(h / 2 - cam.y * z + oy + shift(look)))),
                  // The peeks are the real neighbour cards, not dimmed and not
                  // colour bars (owner, 4 Dec 2026).
                  if (slot == 'c' && cam.f > 0.01)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Opacity(
                          opacity: (cam.f * (1 - max(pX.abs(), pY.abs()))).clamp(0.0, 1.0),
                          child: DecoratedBox(decoration: BoxDecoration(border: Border.all(color: p.pink, width: 3))),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          ),
        );

    // The cards are a grid: across the styles, down the colours. Every card a
    // swipe brings in is drawn in its place before the swipe (the ones two
    // steps away, and the next card's own colour peeks), so nothing pops in
    // when the swipe ends (D218).
    // The cards beside the open one are smaller, further back; one grows to
    // full size as a swipe brings it in (owner, 4 Dec 2026).
    final boxes = <Widget>[];
    final cards = <({String slot, Character look, Offset at, double ox, double oy, double s, Alignment al, double q})>[];
    void card(String slot, Character look, int i, int j, double ox, double oy, double qx, double qy) {
      final q = max(qx.abs(), qy.abs()), s = 1 - (1 - _back) * q, al = Alignment(-qx, -qy); // slides with q: a sign would flip in the swipe's last frame
      final at = Offset(px + i * (w + _gap), py + j * (h + _gap));
      boxes.add(box(slot, look, at.dx, at.dy, ox, oy, s, al));
      cards.add((slot: slot, look: look, at: at, ox: ox, oy: oy, s: s, al: al, q: q));
    }
    if (part != null) {
      final hx = px > 0.5, hy = py > 0.5;
      bool colours(Character look) => part == HeadPart.hair || (part == HeadPart.beard && look.facialHair != 'none');
      // Every card is rigid: its art moves with it, at the finger's speed. (A
      // peek used to keep its middle in the thin strip, so the art crept toward
      // the centre at half speed and caught up when let go: a jump. Owner.)
      void cell(int i, int j, Character look) {
        final qx = (i + pX).clamp(-1.0, 1.0), qy = (j + pY).clamp(-1.0, 1.0);
        final slot = i == 0 && j == 0 ? 'c' : '$i,$j';
        card(slot, look, i, j, 0, 0, qx, qy);
      }
      final across = {for (final i in hx ? const [-2, -1, 1, 2] : const <int>[]) i: headStep(c, part, i)};
      for (final MapEntry(key: i, value: look) in across.entries) {
        cell(i, 0, look);
        // Both sides slide with an up / down swipe, even a neighbour with no
        // beard (its colour changes too, unseen): left acts like right (owner).
        if (hy && i.abs() == 1 && (colours(c) || colours(look))) {
          for (final j in const [-1, 1]) {
            cell(i, j, headStep(look, part, j, vertical: true));
          }
        }
      }
      if (hy && colours(c)) {
        for (final j in const [-2, -1, 1, 2]) {
          cell(0, j, headStep(c, part, j, vertical: true));
        }
      }
    }
    card('c', c, 0, 0, 0, 0, pX, pY);

    final spots = _parts?.spots ?? HeadParts.guessSpots;
    Offset onStage(Offset art) => Offset(size.width / 2 + (art.dx - cam.x) * z, size.height / 2 + (art.dy - cam.y) * z);
    final names = {HeadPart.beard: t('head.beard'), HeadPart.skin: t('head.skin'), HeadPart.hair: t('head.hair')};
    // Each card carries its own tags: they slide, shrink and fade with it,
    // so none jumps or pops in when a swipe ends (D218).
    List<Widget> tags(HeadPart open) {
      final out = <Widget>[];
      for (final k in cards) {
        final o = (cam.f * (1 - k.q)).clamp(0.0, 1.0);
        if (o < 0.01) continue;
        final sp = HeadParts.ready(k.look, widget.classId)?.spots ?? (k.slot == 'c' ? _parts?.spots : null) ?? HeadParts.guessSpots;
        final a = Offset((k.al.x + 1) / 2 * w, (k.al.y + 1) / 2 * h), o0 = k.at + Offset(_dx, _dy);
        Offset place(Offset local) => o0 + a + (local - a) * k.s;
        // Placed as on the open card, then moved with this card (its peek offset and size).
        final rest = Rect.fromLTWH(px, py, w, h);
        // Clipped to the card like its art: a peek's tag never shows on the next card.
        final now = Rect.fromPoints(place(Offset.zero), place(Offset(w, h)));
        Offset move(Offset at) => place(at - rest.topLeft + Offset(k.ox, k.oy)) - now.topLeft;
        out.add(Positioned.fromRect(
          rect: now,
          child: ClipRect(
            child: Stack(clipBehavior: Clip.none, children: [
              for (final part in HeadPart.values)
                if (part != open)
                  _tag(p, part, names[part]!, rest.topLeft + Offset(w / 2 + (sp[part]!.dx - cam.x) * z, h / 2 + (sp[part]!.dy - cam.y) * z + shift(k.look)),
                      rest, move, now.topLeft, o, k.slot == 'c' && k.q < 0.05 && cam.f > 0.9, k.slot),
            ]),
          ),
        ));
      }
      return out;
    }

    return ClipRect(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: ColoredBox(color: p.bg)),
          Positioned.fill(
            child: Transform.translate(
              offset: Offset(_dx, _dy),
              child: Stack(clipBehavior: Clip.none, children: boxes),
            ),
          ),
          // The rings: always on in the whole view.
          if (part == null && cam.f < 0.05)
            for (final k in HeadPart.values) ..._ring(p, k, names[k]!, onStage(spots[k]!), ((_e - 0.55) / 0.45).clamp(0.0, 1.0)),
          // Tags on the other parts; at the edge with an arrow when out of view. Under the touch layer:
          // a tap on one is read by [_tap] from [_tagAt].
          // One layer: the number of tags changes mid-swipe, and the touch layer below must keep its place.
          if (part != null) Positioned.fill(child: Stack(clipBehavior: Clip.none, children: tags(part))),
          // The lifter you touch.
          Positioned.fill(
            // Keyed: a rebuild that moves it would drop the finger mid-swipe.
            key: const ValueKey('head-touch'),
            child: RawGestureDetector(
              key: const ValueKey('head-stage'),
              behavior: HitTestBehavior.opaque,
              gestures: {
                _StageGestures: GestureRecognizerFactoryWithHandlers<_StageGestures>(
                  () => _StageGestures(debugOwner: this),
                  (g) => g.onPointer = _onPointer,
                ),
              },
            ),
          ),
          Positioned(
            left: 6,
            top: 6,
            width: 76,
            height: 44,
            // Always there: a part -> the whole lifter -> out of the head editor (D213).
            // It fades in at the end of the opening zoom (D219).
            child: Opacity(
              opacity: ((_e - 0.6) / 0.4).clamp(0.0, 1.0),
              child: BrutalButton(
                key: const ValueKey('head-back'),
                small: true,
                color: p.sky,
                onTap: () => part != null ? _close() : _leave(),
                child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Text(t('nav.back'), maxLines: 1))),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(child: Opacity(opacity: _e, child: DecoratedBox(decoration: BoxDecoration(border: Border.all(color: p.ink, width: 2))))),
          ),
        ],
      ),
    );
  }

  /// [look] with art point (0, 0) (the body cell's top left) at [origin], at
  /// [z] dp per art px. Every part in full colour: no spotlight (D218).
  Widget _lifter(Character look, double z, Offset origin) {
    final rows = heightRows(look.height);
    final w = spriteWidth * z, h = (rows.length + headroomRows) * z;
    return Positioned(
      left: origin.dx,
      top: origin.dy - headroomRows * z,
      width: w,
      height: h,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final l in spriteLayers(look, widget.classId))
            Positioned(
              left: 0,
              bottom: 0,
              child: AtlasSprite(
                image: l.image,
                frame: spriteFrame(look),
                cell: spriteCell(look),
                width: w,
                height: (rows.length + l.top) * z,
                rows: rows,
                top: l.top,
                single: l.single,
              ),
            ),
        ],
      ),
    );
  }

  /// The whole view's tag for part [k]: the label right on the part (no
  /// circle, D218). A tap on it opens the part ([_tap] reads [_labelAt]).
  List<Widget> _ring(Pal p, HeadPart k, String label, Offset at, double opacity) {
    _labelAt[k] = Rect.fromCenter(center: at, width: 88, height: 36);
    return [
      Positioned(
        left: at.dx - 60,
        width: 120,
        top: at.dy - 14,
        child: IgnorePointer(child: Opacity(opacity: opacity, child: Center(child: KeyedSubtree(key: ValueKey('head-ring-${_name(k)}'), child: _label(p, label, p.lime, p.on))))),
      ),
    ];
  }

  Widget _label(Pal p, String text, Color fill, Color ink, {Color? border}) => Container(
        padding: const EdgeInsets.fromLTRB(5, 1, 5, 2),
        decoration: BoxDecoration(color: fill, border: Border.all(color: border ?? p.on, width: 2)),
        child: Text(text, maxLines: 1, style: display(11, ink).copyWith(letterSpacing: 1)),
      );

  /// The tag of part [k] at [at], where it is when its card is the open one
  /// ([card]): kept inside it, with an arrow when the part is out of view.
  /// [move] then takes it to where the card is now, so a tag never changes
  /// mid-swipe. Only the open card's tags ([on]) take taps.
  /// [move] gives a place inside the card's own clip, which starts at [origin] on the stage.
  Widget _tag(Pal p, HeadPart k, String label, Offset at, Rect card, Offset Function(Offset) move, Offset origin, double opacity, bool on, String slot) {
    var x = at.dx, y = at.dy;
    var arrow = '';
    final x0 = card.left + 40, x1 = card.right - 40, y0 = card.top + 26, y1 = card.bottom - 44;
    if (y < y0) {
      y = y0;
      arrow = '▲ ';
    } else if (y > y1) {
      y = y1;
      arrow = '▼ ';
    }
    if (x < x0) {
      x = x0;
      if (arrow.isEmpty) arrow = '◀ ';
    } else if (x > x1) {
      x = x1;
      if (arrow.isEmpty) arrow = '▶ ';
    }
    if (y < 60 && x < 124) y = 60; // clear of BACK
    final to = move(Offset(x, y));
    x = to.dx;
    y = to.dy;
    if (on) {
      _tagAt[k] = Rect.fromCenter(center: Offset(x, y) + origin, width: 96, height: 44);
    } else if (slot == 'c') {
      _tagAt.remove(k);
    }
    return Positioned(
      left: x - 60,
      top: y - 22,
      width: 120,
      height: 44,
      child: IgnorePointer(
        ignoring: !on,
        child: Opacity(
          opacity: opacity,
          child: Center(
            child: Semantics(
              label: label,
              button: true,
              excludeSemantics: true,
              onTap: () => _open(k),
              child: Pressable(
                key: ValueKey(slot == 'c' ? 'head-tag-${_name(k)}' : 'head-tag-${_name(k)}-$slot'),
                shift: 2,
                onTap: () => _open(k),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                  child: Center(widthFactor: 1, child: _label(p, '$arrow$label', p.on, p.lime, border: p.lime)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------------------- chips

  /// BEARD · SKIN · HAIR. The open one is pink and wide and shows only the
  /// pick; the others are narrow. In the whole view each shows its pick.
  Widget _chips(Pal p, double width) {
    const gap = 6.0;
    final open = _part, c = _shown, room = width - 2 * gap - 3;
    Widget label(String s, bool on) =>
        Text(s, maxLines: 1, style: mono(9, on ? p.on : p.accentText(p.pink)).copyWith(height: 1, letterSpacing: 1));
    Widget value(String s, bool on) => Text(s,
        maxLines: 1, softWrap: false, style: display(on ? 14 : 13, on ? p.on : p.accentText(p.lime)).copyWith(height: 1.1, letterSpacing: 1));
    Widget square(Color col, {bool big = false}) => Container(
          width: big ? 24 : 10,
          height: big ? 12 : 10,
          margin: EdgeInsets.only(right: big ? 0 : 4),
          decoration: BoxDecoration(color: col, border: Border.all(color: p.on, width: big ? 2 : 1)),
        );
    Widget line(List<Widget> kids) => FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, children: kids));
    final names = {HeadPart.beard: t('head.beard'), HeadPart.skin: t('head.skin'), HeadPart.hair: t('head.hair')};
    List<Widget> content(HeadPart k) {
      final on = open == k;
      final swatch = switch (k) {
        HeadPart.beard => c.facialHair == 'none' ? null : _hairColour(c.beardColour),
        HeadPart.skin => _skinColour(c.skin),
        HeadPart.hair => _hairColour(c.hair),
      };
      final pick = switch (k) {
        HeadPart.beard => _beardName(c.facialHair),
        HeadPart.skin => t('look.skin.${c.skin}'),
        HeadPart.hair => t('look.style.${c.hairStyle}'),
      };
      if (open == null) return [label(names[k]!, false), line([if (swatch != null) square(swatch), value(pick, false)])];
      if (!on) {
        return [
          label(names[k]!, false),
          if (swatch != null)
            square(swatch, big: true)
          else
            line([value('${facialHairIds.indexOf(c.facialHair) + 1}/${facialHairIds.length}', false)]),
        ];
      }
      // The owner: the open chip shows only the pick (no label, count or dots).
      if (k == HeadPart.hair) return [line([value(pick, true)]), line([square(swatch!), value(t('look.hair.${c.hair}'), true)])];
      if (k == HeadPart.beard && swatch != null) {
        return [line([value(pick, true)]), line([square(swatch), value(t('look.hair.${c.beardColour}'), true)])];
      }
      return [line([if (swatch != null) square(swatch), value(pick, true)])];
    }

    // What a screen reader says for a chip: the pick, and its colour.
    String said(HeadPart k) => switch (k) {
          HeadPart.beard => c.facialHair == 'none' ? _beardName('none') : '${_beardName(c.facialHair)}, ${t('look.hair.${c.beardColour}')}',
          HeadPart.skin => t('look.skin.${c.skin}'),
          HeadPart.hair => '${t('look.style.${c.hairStyle}')}, ${t('look.hair.${c.hair}')}',
        };
    // The swipes on the stage, as actions of the open chip.
    final actions = {
      CustomSemanticsAction(label: t(open == HeadPart.skin ? 'a11y.nextColour' : 'a11y.nextStyle')): () => _step(Axis.horizontal, 1),
      CustomSemanticsAction(label: t(open == HeadPart.skin ? 'a11y.prevColour' : 'a11y.prevStyle')): () => _step(Axis.horizontal, -1),
      if (_hasY) CustomSemanticsAction(label: t('a11y.nextColour')): () => _step(Axis.vertical, 1),
      if (_hasY) CustomSemanticsAction(label: t('a11y.prevColour')): () => _step(Axis.vertical, -1),
    };
    // The chips have a fixed height: their text grows to 1.3 times at most.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: SizedBox(
        height: headChipsHeight,
        child: Row(
          children: [
            for (final k in HeadPart.values) ...[
              if (k != HeadPart.beard) const SizedBox(width: gap),
              Semantics(
                container: true,
                label: names[k],
                value: said(k),
                selected: open == k,
                button: true,
                excludeSemantics: true,
                // The open part's new look is read out after each step.
                liveRegion: open == k,
                onTap: open == k ? null : () => _open(k),
                customSemanticsActions: open == k ? actions : null,
                child: Pressable(
                  key: ValueKey('head-chip-${_name(k)}'),
                  shift: 2,
                  onTap: () {
                    if (_part != k) _open(k);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOut,
                    width: (open == null ? room / 3 : open == k ? room * 3 / 5 : room / 5).floorToDouble(),
                    height: headChipsHeight,
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    decoration: BoxDecoration(
                      color: open == k ? p.pink : p.panel2,
                      border: Border.all(color: p.ink, width: 2),
                      boxShadow: [BoxShadow(color: open == k ? p.ink : p.on, offset: const Offset(3, 3))],
                    ),
                    child: ClipRect(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 3,
                        children: content(k),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        ),
    );
  }
}


