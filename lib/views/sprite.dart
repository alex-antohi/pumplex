// The 2D character: the mood board's body atlas (docs/moodboard/creator,
// 5 fat × 5 muscle steps per sex), nearest cell for the slider values,
// drawn with more or fewer pixel rows for height (D64). Skin, hair colour, hair style and facial
// hair are paper-doll layers in index colours (D191, tools/art/lifter_looks.mjs, picked on
// docs/moodboard/lifter-looks). Pixel art only scales with
// nearest-neighbour sampling (FilterQuality.none).

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../game/content.dart';
import '../game/model.dart';
import '../game/rules.dart';
import '../pumplex.dart';
import 'area_life.dart';
import 'palette_atlas.dart';

/// The body atlas: 260×640 art px, 52×64 cells. Column = fat (0, 25, 50, 75,
/// 100). Rows 0-4 = male muscle 0..100, rows 5-9 = female, same order.
/// Shipped in index colours and coloured per look (palette_atlas.dart).

/// Nearest slider stop that has a drawn cell (0, 25, 50, 75 or 100).
int nearestStop(int v) =>
    spriteStops.reduce((a, b) => (v - a).abs() <= (v - b).abs() ? a : b);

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
  });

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
      final px = width / spriteWidth;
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
  });

  final Character character;
  final String classId;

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

  @override
  void initState() {
    super.initState();
    LifterFx.flex.addListener(_onFlex);
    LifterFx.jump.addListener(_onJump);
  }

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
      _breathTimer ??= Timer.periodic(const Duration(milliseconds: 750), (_) => _breath.value = (_breath.value + 1) % 4);
    }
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
    _breathTimer?.cancel();
    _breath.dispose();
    _flex.dispose();
    _jump.dispose();
    _bounce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final cls = classById(widget.classId);
    final color = classColor(p, cls.id);
    final layers = spriteLayers(widget.character, cls.id);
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
                animation: Listenable.merge([_bounce, _flex, _jump, _breath]),
                builder: (context, child) {
                  final rows = heightRows(widget.character.height).length;
                  final m = lifterPose(
                    bounce: _bounce.value,
                    flex: _flex.isAnimating ? _flex.value : 0,
                    jump: _jump.isAnimating ? _jump.value : 0,
                    breath: _breath.value,
                    rows: rows,
                    px: s,
                    drop: rows * s * 0.35,
                  );
                  return Transform(
                    key: const ValueKey('lifter-body'),
                    alignment: Alignment.bottomCenter,
                    transform: Matrix4.translationValues(0, m.dy, 0)..scaleByDouble(m.sx, m.sy, 1, 1),
                    child: child,
                  );
                },
                // The height model: rows added or taken out (D64). Hair
                // layers have room above the cell: each sits in a box of
                // the body's size and reaches up out of it (not clipped).
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (final l in layers)
                      SizedBox(
                        width: w,
                        height: heightRows(widget.character.height).length * s,
                        child: OverflowBox(
                          alignment: Alignment.bottomCenter,
                          minWidth: w,
                          maxWidth: w,
                          minHeight: (heightRows(widget.character.height).length + l.top) * s,
                          maxHeight: (heightRows(widget.character.height).length + l.top) * s,
                          child: AtlasSprite(
                            key: l.image is PaletteAtlas && (l.image as PaletteAtlas).asset.endsWith('/body.png')
                                ? const ValueKey('character-sprite')
                                : null,
                            image: l.image,
                            frame: spriteFrame(widget.character),
                            cell: spriteCell(widget.character),
                            width: w,
                            height: (heightRows(widget.character.height).length + l.top) * s,
                            rows: heightRows(widget.character.height),
                            top: l.top,
                            single: l.single,
                          ),
                        ),
                      ),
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
