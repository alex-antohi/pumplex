// The 2D character: the mood board's body atlas (docs/moodboard/creator,
// 5 fat × 5 muscle steps per sex), nearest cell for the slider values,
// drawn with more or fewer pixel rows for height (D64). Skin, hair colour, hair style and facial
// hair are paper-doll layers in index colours (D191, tools/art/lifter_looks.mjs, picked on
// docs/moodboard/lifter-looks). Pixel art only scales with
// nearest-neighbour sampling (FilterQuality.none).

import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';

import '../game/content.dart';
import '../game/model.dart';
import '../game/rules.dart';
import '../pumplex.dart';
import 'area_life.dart';
import 'lifter_anim.dart';
import 'palette_atlas.dart';

/// The body atlas: 260×640 art px, 52×64 cells. Column = fat (0, 25, 50, 75,
/// 100). Rows 0-4 = male muscle 0..100, rows 5-9 = female, same order.
/// Shipped in index colours and coloured per look (palette_atlas.dart).

/// Atlas cell (column, row) for [c]'s nearest frame.
(int, int) spriteCell(Character c) => (
  spriteStops.indexOf(nearestStop(c.fat)),
  (c.female ? spriteStops.length : 0) +
      spriteStops.indexOf(nearestStop(c.muscle)),
);

/// Readable name of [c]'s frame, e.g. "female/fat0_muscle100".
String spriteFrame(Character c) =>
    '${c.female ? 'female' : 'male'}/fat${nearestStop(c.fat)}_muscle${nearestStop(c.muscle)}';

/// The outfit layer of [piece] (top, bottom or shoes) for [classId] (D203): index colours like the
/// body, same cells, coloured by the outfit's palette rows. With a [cell], only that body (D193).
ImageProvider outfitImage(String classId, String piece, {(int, int)? cell}) => PaletteAtlas.outfit(classId, piece, cell: cell);

/// The bald body in [skin]: one index atlas, coloured by the palette shader.
/// With a [cell], only that body (D193).
ImageProvider bodyImage(String skin, {(int, int)? cell}) => PaletteAtlas.body(skin, cell: cell);

/// A hair style in [hair] colour; [back]: its part behind the body.
ImageProvider hairImage(String style, String hair, {bool back = false, (int, int)? cell}) =>
    PaletteAtlas.hair('$lifterDir/hair_$style${back ? '_back' : ''}.png', hair, cell: cell);

/// A facial hair style in [hair] colour.
ImageProvider faceImage(String facial, String hair, {(int, int)? cell}) =>
    PaletteAtlas.hair('$lifterDir/face_$facial.png', hair, cell: cell);

/// One layer of the lifter: an image, the art rows it has above each cell
/// ([headroomRows] for hair and facial hair), and [single]: the image is the
/// lifter's one cell (every layer, D193), not the 5 × 10 sheet.
typedef SpriteLayer = ({ImageProvider image, int top, bool single});

/// The layers of [c], bottom to top: hair behind the body, body, outfit,
/// facial hair, hair (D191). No [classId]: no outfit. The outfit is a top, bottom and shoes
/// layer (D203). Every layer is only [c]'s own cell (D193).
List<SpriteLayer> spriteLayers(Character c, String? classId) {
  final at = spriteCell(c);
  return [
    if (hairStylesWithBack.contains(c.hairStyle))
      (image: hairImage(c.hairStyle, c.hair, back: true, cell: at), top: headroomRows, single: true),
    (image: bodyImage(c.skin, cell: at), top: 0, single: true),
    if (classId != null)
      for (final piece in outfitPieces) (image: outfitImage(classId, piece, cell: at), top: 0, single: true),
    if (c.facialHair != 'none') (image: faceImage(c.facialHair, c.beardColour, cell: at), top: headroomRows, single: true),
    (image: hairImage(c.hairStyle, c.hair, cell: at), top: headroomRows, single: true),
  ];
}

/// The images [c] needs in [classId] (only its own outfit, D193), to load before the first frame.
List<ImageProvider> spriteImages(Character c, String classId) => [for (final l in spriteLayers(c, classId)) l.image];

/// The source rows of the body cell for [height] (0..100), top to bottom:
/// the height model of the nearest slider stop (D64).
List<int> heightRows(int height) {
  final d = heightSteps[spriteStops.indexOf(nearestStop(height))];
  final edit = d.abs() == 4 ? heightRows4 : d.abs() == 2 ? heightRows2 : const <int>[];
  return [
    for (var y = 0; y < spriteHeight; y++)
      if (!(d < 0 && edit.contains(y))) ...[y, if (d > 0 && edit.contains(y)) y],
  ];
}

/// One atlas cell drawn at [width] × [height] (nearest-neighbour). With
/// [rows], the cell is drawn row by row from those source rows (the height
/// models, D64); [height] is then ([rows].length + [top]) pixels. [top]: the
/// atlas has that many extra rows above each cell (hair layers); they are
/// drawn first, unchanged.
class AtlasSprite extends StatelessWidget {
  const AtlasSprite({
    super.key,
    required this.frame,
    required this.cell,
    required this.width,
    required this.height,
    required this.image,
    this.rows,
    this.top = 0,
    this.single = false,
    this.veil,
    this.artWidth,
  });

  /// The cell is this many art px wide ([spriteWidth] when null): the press's arm cells are wider than the body.
  final int? artWidth;

  /// Painted over the layer's own pixels only (BlendMode.srcATop): the head
  /// editor's spotlight dims the parts not being changed (D194).
  final Color? veil;

  /// The image is one cell, not the 5 × 10 sheet ([cell] is then ignored).
  final bool single;

  final String frame;

  /// The atlas image: the body, the beard or a class outfit (same layout).
  final ImageProvider image;
  final (int, int) cell;
  final double width, height;
  final List<int>? rows;
  final int top;

  @override
  Widget build(BuildContext context) {
    final cols = single ? 1 : spriteStops.length, rows = single ? 1 : spriteStops.length * 2, cellRows = spriteHeight + top;
    final cell = single ? (0, 0) : this.cell;
    final src = this.rows == null ? null : [for (var y = 0; y < top; y++) y, for (final y in this.rows!) y + top];
    if (src != null) {
      // Runs of consecutive source rows, each cut out of the atlas.
      final px = width / (artWidth ?? spriteWidth);
      final runs = <(int, int)>[];
      for (final y in src) {
        if (runs.isNotEmpty && runs.last.$1 + runs.last.$2 == y) {
          runs.last = (runs.last.$1, runs.last.$2 + 1);
        } else {
          runs.add((y, 1));
        }
      }
      final image = Image(
        image: this.image,
        width: width * cols,
        height: cellRows * px * rows,
        fit: BoxFit.fill,
        filterQuality: FilterQuality.none,
        isAntiAlias: false,
        gaplessPlayback: true,
        color: veil,
        colorBlendMode: veil == null ? null : BlendMode.srcATop,
      );
      return SizedBox(
        width: width,
        height: src.length * px,
        child: Column(
          children: [
            for (final (from, n) in runs)
              SizedBox(
                width: width,
                height: n * px,
                child: ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.topLeft,
                    minWidth: width * cols,
                    maxWidth: width * cols,
                    minHeight: cellRows * px * rows,
                    maxHeight: cellRows * px * rows,
                    child: Transform.translate(
                      offset: Offset(-cell.$1 * width, -(cell.$2 * cellRows + from) * px),
                      child: image,
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }
    return SizedBox(
      width: width,
      height: height,
      child: ClipRect(
        child: OverflowBox(
          alignment: FractionalOffset(
            cols == 1 ? 0 : cell.$1 / (cols - 1),
            rows == 1 ? 0 : cell.$2 / (rows - 1),
          ),
          minWidth: width * cols,
          maxWidth: width * cols,
          minHeight: height * rows,
          maxHeight: height * rows,
          child: Image(
            image: image,
            width: width * cols,
            height: height * rows,
            fit: BoxFit.fill,
            filterQuality: FilterQuality.none,
            isAntiAlias: false,
            gaplessPlayback: true,
            color: veil,
            colorBlendMode: veil == null ? null : BlendMode.srcATop,
          ),
        ),
      ),
    );
  }
}

/// Where [CharacterSprite] draws in a box of [size]: the whole-number pixel
/// scale, the pedestal height and the sprite rect for [height].
({double scale, double pedestal, Rect sprite}) spriteGeometry(Size size, int height, {bool pedestal = true, double? pixelScale}) {
  final ped = pedestal ? max(10.0, size.height * 0.1) : 0.0;
  final room = size.height - ped * 0.55;
  // Whole-number scale so every sprite pixel stays square.
  final s = pixelScale ?? max(1, min(size.width / spriteWidth, room / (spriteHeight * maxHeightScale)).floor()).toDouble();
  // Taller models have more pixel rows, not bigger pixels (D64).
  final w = spriteWidth * s, hh = heightRows(height).length * s;
  return (scale: s, pedestal: ped, sprite: Rect.fromLTWH((size.width - w) / 2, size.height - ped * 0.45 - hh, w, hh));
}

/// The head inside a sprite rect: cell rows 1-14 (hair to chin; the
/// shoulders start at row 16), columns 16-35.
Rect headRect(Rect sprite) {
  final px = sprite.width / spriteWidth;
  return Rect.fromLTWH(sprite.left + 16 * px, sprite.top + px, 20 * px, 14 * px);
}

/// Accent colour of a class (pedestal and highlights).
Color classColor(Pal p, String id) => switch (id) {
  'scrapper' => p.orange,
  'bruiser' => p.sky,
  'paladin' => p.lime,
  _ => p.violet,
};

/// The character on a pedestal in the class colour, sized to fill its box.
/// Bounces once when the frame or the class changes.
class CharacterSprite extends StatefulWidget {
  const CharacterSprite({
    super.key,
    required this.character,
    required this.classId,
    this.pedestal = true,
    this.pixelScale,
    this.move,
  });

  final Character character;
  final String classId;

  /// The move of the card in front (D207, [LifterFx.move]): while it is 'press' the lifter does the
  /// overhead press. Null: the lifter never does a move (the tile, the profile, the setup).
  final ValueListenable<String?>? move;

  /// False in an area scene: the scene has its own ground shadow.
  final bool pedestal;

  /// Forces the pixel scale (an area scene draws at a fractional scale and
  /// the lifter must match it). Null: the biggest whole number that fits.
  final double? pixelScale;

  @override
  State<CharacterSprite> createState() => _CharacterSpriteState();
}

class _CharacterSpriteState extends State<CharacterSprite>
    with TickerProviderStateMixin {
  late final _bounce = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  );

  /// The flex on a new set (350 ms) and the area-swap jump (500 ms).
  late final _flex = AnimationController(vsync: this, duration: const Duration(milliseconds: 350));
  late final _jump = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));

  /// The breath: step 0..3 of a 3 s loop (rest, rest, up, up). A Timer, not a
  /// ticker: no frames are scheduled between the steps.
  final _breath = ValueNotifier<int>(0);
  Timer? _breathTimer;
  bool _still = false;

  // The move (D207): the files are loaded before the first frame shows (_pressing); a missing or broken
  // file, or animations off, leave the lifter standing. [_tick] is the tick of the rep, 10 per second.
  final _tick = ValueNotifier<int>(0);
  Timer? _tickTimer;
  MoveAnim? _anim;
  bool _pressing = false, _loading = false, _gaveUp = false;
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    LifterFx.flex.addListener(_onFlex);
    LifterFx.jump.addListener(_onJump);
    widget.move?.addListener(_syncPress);
  }

  bool get _wantsPress {
    final v = widget.move?.value;
    return !_still && v != null && (v.startsWith('press') || v.startsWith('curl') || v == 'raise');
  }

  /// The kind of move a card value stands for: 'curl', 'curl-db' and 'curl-hammer', 'press' and 'press-db' are the same arm frames with other gear (D209).
  String? get _kind {
    final v = widget.move?.value;
    return v == null ? null : (v.startsWith('curl') ? 'curl' : v.startsWith('press') ? 'press' : v);
  }

  String? _playingKind;

  /// Starts or stops the press to match the card.
  void _syncPress() {
    if (!mounted) return;
    if (_wantsPress) {
      if (_pressing && _playingKind != _kind) {
        _endPress();
        _beginPress();
      } else if (_pressing) {
        setState(() {}); // the same move on another card: only the gear differs
      } else if (!_loading && !_gaveUp) {
        _beginPress();
      }
    } else {
      _gaveUp = false;
      if (_pressing || _loading) _endPress();
    }
  }

  Future<void> _beginPress() async {
    final gen = ++_gen;
    _loading = true;
    final kind = _kind;
    final MoveAnim? anim = kind == 'curl' ? await CurlAnim.load() : kind == 'raise' ? await RaiseAnim.load() : await PressAnim.load();
    if (anim == null || !mounted || gen != _gen || !_wantsPress) {
      if (gen == _gen) {
        _loading = false;
        _gaveUp = true;
      }
      return;
    }
    final c = widget.character;
    var failed = false;
    await Future.wait([
      for (final p in [_pressBody(c, anim), for (var i = 0; i < 8; i++) _pressArms(c, i, anim), if (anim.backArms) for (var i = 0; i < 8; i++) _pressArms(c, i, anim, back: true)]) precacheImage(p, context, onError: (Object e, StackTrace? st) => failed = true),
    ]);
    if (failed || !mounted || gen != _gen || !_wantsPress) {
      if (gen == _gen) {
        _loading = false;
        _gaveUp = failed;
      }
      return;
    }
    _breathTimer?.cancel();
    _breathTimer = null;
    _breath.value = 0;
    _tick.value = 0;
    _tickTimer = Timer.periodic(Duration(milliseconds: 1000 ~/ anim.fps), (_) => _tick.value = (_tick.value + 1) % anim.ticks.length);
    setState(() {
      _anim = anim;
      _playingKind = kind;
      _pressing = true;
      _loading = false;
    });
  }

  void _endPress({bool notify = true}) {
    _gen++;
    _loading = false;
    _tickTimer?.cancel();
    _tickTimer = null;
    _tick.value = 0;
    if (_pressing) {
      _pressing = false;
      if (notify) setState(() {});
    }
    _startBreath();
  }

  void _startBreath() {
    if (!_still && !_pressing) _breathTimer ??= Timer.periodic(const Duration(milliseconds: 750), (_) => _breath.value = (_breath.value + 1) % 4);
  }

  /// The body while a move plays (D209, D210): the app's body.png with the rest arms taken off (the curl's arms_off.png: the press's is the same file).
  ImageProvider _pressBody(Character c, MoveAnim anim) =>
      PaletteAtlas.body(c.skin, cell: spriteCell(c), delta: '$curlDir/arms_off.png');
  /// [back]: the press's shoulder and upper arm, drawn under the body (arms_back_N.png).
  ImageProvider _pressArms(Character c, int frame, MoveAnim anim, {bool back = false}) => PaletteAtlas('${anim.dir}/arms_${back ? 'back_' : ''}$frame.png', skin: c.skin, cell: spriteCell(c));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = !LifeFx.on(context);
    if (_still) {
      _breathTimer?.cancel();
      _breathTimer = null;
      _breath.value = 0;
      _flex.value = 0;
      _jump.value = 0;
    } else {
      _startBreath();
    }
    _syncPress();
  }

  void _onFlex() {
    if (!_still && mounted) _flex.forward(from: 0);
  }

  void _onJump() {
    if (!_still && mounted) _jump.forward(from: 0);
  }

  @override
  void didUpdateWidget(CharacterSprite old) {
    super.didUpdateWidget(old);
    if (old.move != widget.move) {
      old.move?.removeListener(_syncPress);
      widget.move?.addListener(_syncPress);
    }
    // Another body or skin needs its own press files: load them again.
    if (spriteCell(old.character) != spriteCell(widget.character) || old.character.skin != widget.character.skin) {
      _gaveUp = false;
      if (_pressing || _loading) _endPress(notify: false);
    }
    _syncPress();
    if (spriteFrame(old.character) != spriteFrame(widget.character) ||
        nearestStop(old.character.height) != nearestStop(widget.character.height) ||
        old.classId != widget.classId) {
      _bounce.forward(from: 0);
    }
  }

  @override
  void dispose() {
    LifterFx.flex.removeListener(_onFlex);
    LifterFx.jump.removeListener(_onJump);
    widget.move?.removeListener(_syncPress);
    _gen++;
    _tickTimer?.cancel();
    _tick.dispose();
    _breathTimer?.cancel();
    _breath.dispose();
    _flex.dispose();
    _jump.dispose();
    _bounce.dispose();
    super.dispose();
  }

  bool _isBody(SpriteLayer l) => l.image is PaletteAtlas && (l.image as PaletteAtlas).asset.endsWith('/body.png');

  /// One layer in a box of the body's size; hair reaches up out of it (not clipped). The body layer
  /// keeps its key whether it is body.png or the body with the arms taken off.
  Widget _layer(SpriteLayer l, ImageProvider image, double w, double s) {
    final rows = heightRows(widget.character.height);
    return SizedBox(
      width: w,
      height: rows.length * s,
      child: OverflowBox(
        alignment: Alignment.bottomCenter,
        minWidth: w,
        maxWidth: w,
        minHeight: (rows.length + l.top) * s,
        maxHeight: (rows.length + l.top) * s,
        child: AtlasSprite(
          key: _isBody(l) ? const ValueKey('character-sprite') : null,
          image: image,
          frame: spriteFrame(widget.character),
          cell: spriteCell(widget.character),
          width: w,
          height: (rows.length + l.top) * s,
          rows: rows,
          top: l.top,
          single: l.single,
        ),
      ),
    );
  }

  /// The press's bar at the hands, in front of the hair or (at the lockout) behind it.
  Widget _bar(PressAnim anim, PressBody body, double s, double w, {required bool behind}) {
    final rows = heightRows(widget.character.height);
    return Positioned(
      left: 0,
      top: 0,
      width: w,
      height: rows.length * s,
      child: IgnorePointer(
        child: CustomPaint(painter: LifterBarPainter(px: s, rows: rows, body: body, anim: anim, tick: _tick, behind: behind)),
      ),
    );
  }

  /// The curl's gear at the hands, over the arms (D209): a barbell, or two dumbbells on the dumbbell card.
  Widget _gear(MoveAnim anim, HandBody body, double s, double w, {required Key key}) {
    final rows = heightRows(widget.character.height);
    return Positioned(
      left: 0,
      top: 0,
      width: w,
      height: rows.length * s,
      child: IgnorePointer(
        child: CustomPaint(
          key: key,
          painter: LifterGearPainter(px: s, rows: rows, body: body, anim: anim, tick: _tick, dumbbells: widget.move?.value == 'curl-db' || widget.move?.value == 'press-db', hammer: widget.move?.value == 'curl-hammer', endOn: widget.move?.value == 'raise'),
        ),
      ),
    );
  }

  /// Both arms of the move at the current tick, in register with the body cell.
  Widget _arms(MoveAnim anim, double s, {bool back = false}) {
    final rows = heightRows(widget.character.height);
    final aw = anim.artWidth * s, ah = (rows.length + anim.originY) * s;
    return Positioned(
      left: -anim.originX * s,
      bottom: 0,
      width: aw,
      height: rows.length * s,
      child: IgnorePointer(
        child: OverflowBox(
          alignment: Alignment.bottomCenter,
          minWidth: aw,
          maxWidth: aw,
          minHeight: ah,
          maxHeight: ah,
          child: ValueListenableBuilder<int>(
            valueListenable: _tick,
            builder: (context, i, _) => AtlasSprite(
              key: ValueKey(back ? 'lifter-press-arms-back' : 'lifter-press-arms'),
              image: _pressArms(widget.character, anim.ticks[i % anim.ticks.length].frame, anim, back: back),
              frame: spriteFrame(widget.character),
              cell: spriteCell(widget.character),
              width: aw,
              height: ah,
              rows: rows,
              top: anim.originY,
              single: true,
              artWidth: anim.artWidth,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final cls = classById(widget.classId);
    final color = classColor(p, cls.id);
    final layers = spriteLayers(widget.character, cls.id);
    final anim = _pressing ? _anim : null; // D207: the press plays
    final at = spriteCell(widget.character), pressBody = anim is PressAnim ? anim.body(at) : null, db = widget.move?.value == 'press-db', raiseBody = anim is RaiseAnim ? anim.body(at) : null;
    return LayoutBuilder(
      builder: (context, box) {
        final g = spriteGeometry(box.biggest, widget.character.height, pedestal: widget.pedestal, pixelScale: widget.pixelScale);
        final pedestal = g.pedestal, s = g.scale;
        final w = spriteWidth * s;
        return Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            // Pedestal.
            if (widget.pedestal)
              Positioned(
                bottom: 0,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: w * 1.25,
                  height: pedestal,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.all(
                      Radius.elliptical(w, pedestal),
                    ),
                    border: Border.all(color: p.ink, width: max(2, s / 2)),
                  ),
                ),
              ),
            Positioned(
              bottom: pedestal * 0.45,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
              AnimatedBuilder(
                animation: Listenable.merge([_bounce, _flex, _jump, _breath, _tick]),
                builder: (context, child) {
                  final rows = heightRows(widget.character.height).length;
                  final m = lifterPose(
                    bounce: _bounce.value,
                    flex: _flex.isAnimating ? _flex.value : 0,
                    jump: _jump.isAnimating ? _jump.value : 0,
                    breath: anim == null ? _breath.value : 0,
                    rows: rows,
                    px: s,
                    drop: rows * s * 0.35,
                    dip: anim != null && anim.ticks[_tick.value % anim.ticks.length].dip,
                  );
                  return Transform(
                    key: const ValueKey('lifter-body'),
                    alignment: Alignment.bottomCenter,
                    transform: Matrix4.translationValues((pressBody?.step ?? raiseBody?.step ?? 0) * s, m.dy, 0)..scaleByDouble(m.sx, m.sy, 1, 1),
                    child: child,
                  );
                },
                // The height model: rows added or taken out (D64). Hair
                // layers have room above the cell: each sits in a box of
                // the body's size and reaches up out of it (not clipped).
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // The press (D210), back to front: the bar behind the head, hair-back, the shoulders and upper arms, the body,
                    // outfit, beard, hair, the bar, the forearms and hands. The curl: the layers, the arms, the gear.
                    if (anim is PressAnim && !db) _bar(anim, pressBody!, s, w, behind: true),
                    for (final l in layers) ...[
                      if (anim != null && anim.backArms && _isBody(l)) _arms(anim, s, back: true),
                      _layer(l, anim != null && _isBody(l) ? _pressBody(widget.character, anim) : l.image, w, s),
                    ],
                    if (anim is PressAnim && !db) _bar(anim, pressBody!, s, w, behind: false),
                    // Press with dumbbells (D212): over the hair, under the forearms and hands.
                    if (anim is PressAnim && db) _gear(anim, pressBody!, s, w, key: const ValueKey('lifter-press-gear')),
                    if (anim != null) _arms(anim, s),
                    if (anim is CurlAnim) _gear(anim, anim.body(at), s, w, key: const ValueKey('lifter-curl-gear')),
                    // The lateral raise (D214): the dumbbell heads over the fists.
                    if (anim is RaiseAnim) _gear(anim, raiseBody!, s, w, key: const ValueKey('lifter-raise-gear')),
                  ],
                ),
              ),
              // Impact lines and landing dust: not squashed with the body.
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: LifterFxPainter(
                      px: s,
                      flex: _flex,
                      jump: _jump,
                      repaint: Listenable.merge([_flex, _jump]),
                    ),
                  ),
                ),
              ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Plain tally marks: groups of four strokes and a fifth across.
class TallyMarks extends StatelessWidget {
  const TallyMarks({super.key, required this.count, this.height = 34});

  final int count;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return CustomPaint(
      size: Size(_width(count, height), height),
      painter: _Tally(count, p.ink),
    );
  }

  static double _width(int n, double h) {
    final groups = (n / 5).ceil();
    return groups == 0 ? 0 : groups * h * 0.9 + (groups - 1) * h * 0.3;
  }
}

class _Tally extends CustomPainter {
  _Tally(this.n, this.color);

  final int n;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final paint = Paint()
      ..color = color
      ..strokeWidth = max(2.5, h * 0.11)
      ..strokeCap = StrokeCap.square;
    final gw = h * 0.9, gap = h * 0.3, step = gw / 4.4;
    for (var i = 0; i < n; i++) {
      final g = i ~/ 5, k = i % 5;
      final x0 = g * (gw + gap);
      if (k < 4) {
        final x = x0 + step * (k + 0.6);
        canvas.drawLine(Offset(x, h * 0.08), Offset(x, h * 0.92), paint);
      } else {
        canvas.drawLine(Offset(x0, h * 0.8), Offset(x0 + gw, h * 0.2), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_Tally old) => old.n != n || old.color != color;
}
