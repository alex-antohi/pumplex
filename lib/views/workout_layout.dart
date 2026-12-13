// The workout's layout maths (D75, D163, D164): where the sign strip, the
// world, the scene, the stage front, the arena, the lifter and the
// set-count badge go for a view size, and how the modifier chips flow in
// lines (D106). No widgets here.

import 'dart:math';

import 'package:flutter/widgets.dart';

import '../game/area_art.dart';
import 'area_scene.dart';
import 'dialogue_bar.dart' show dialogueBarHeight, dialogueOneRowHeight;

/// The sign strip above the scene (D163): EXIT, the hint and FINISH.
const signStripHeight = 48.0;

/// The thin band of sky above the scene when the sign strip does not fit:
/// the signs then sit over the top of the scene.
const thinSkyHeight = 8.0;

/// The stage front (D164) at the bottom of the view, over the bottom inset
/// (D238): the dialogue bar sits on it, LOG SET at the right (D276). The bar
/// reports its height (`BarSet.height`) as `front` to the functions below;
/// this is the one-row height of the workout, their default (the shell's
/// lifter and arena use it too). A shorter bar than the two rows gives the
/// difference to the world: the scene goes down, the exercise part keeps its
/// room.
const stageFrontHeight = dialogueOneRowHeight;

/// The least room the exercise part between the scene and the stage front keeps: the
/// exercise (title, history lines, tags).
const _exerciseMin = 220.0;

/// The rule the scene's scale came from before the sign strip (D75): 8 dp
/// of sky and 240 dp for the exercise part. The scale stays as it was.
const _oldSky = 8.0, _oldExerciseMin = 240.0;

/// The whole-number scale of the scene in a workout view of [area]: the
/// biggest scale for the width, smaller only when the view is too short
/// (D75). It is the same rule as before the sign strip, so the scene keeps
/// its size on every phone.
int workoutScale(Size area, [double bottomInset = 0]) {
  final byWidth = max(1, (area.width / sceneSize.width).floor());
  final world = min(sceneSize.height * byWidth + _oldSky, area.height - bottomInset - _oldExerciseMin);
  return max(1, min(area.width / sceneSize.width, world / sceneSize.height).floor());
}

/// The least view height (bottom inset taken off) that has room for the
/// sign strip, the scene at [scale], the stage front and the exercise part.
double workoutStripMinHeight(int scale, [double front = stageFrontHeight]) => signStripHeight + sceneSize.height * scale + front + _exerciseMin;

/// True when the sign strip fits in a workout view of [area]. False: the
/// sky above the scene is only [thinSkyHeight] and the signs sit over the
/// top of the scene. The stage front is always there.
bool workoutHasStrip(Size area, [double bottomInset = 0, double front = stageFrontHeight]) =>
    area.height - bottomInset >= workoutStripMinHeight(workoutScale(area, bottomInset), front);

/// Where the parts of the workout go in a view of [area], top to bottom:
/// [strip] is the 48 dp band of the signs (over the top of the scene when
/// [signsOnScene]; more sky may show between them, D276), [scene] the scene
/// at whole-number [scale], and [front]
/// the stage front at the bottom, right above the bottom inset (D238). The
/// exercise part takes the room between them, at least
/// 220 dp: on a view too short even for the thin sky, the scene goes up
/// and its top is cut off (as the world did before the strip, D75). It
/// depends on the size only, so the scene (and the lifter the shell draws
/// in it) never moves.
({Rect strip, Rect scene, int scale, Rect front, bool signsOnScene}) workoutFrame(Size area, [double bottomInset = 0, double front = stageFrontHeight]) {
  final scale = workoutScale(area, bottomInset);
  final strip = workoutHasStrip(area, bottomInset, front);
  final w = sceneSize.width * scale, h = sceneSize.height * scale;
  // The scene's place with a two-row bar, then down by what a shorter bar
  // frees.
  final tall = workoutHasStrip(area, bottomInset, dialogueBarHeight);
  final bottom = min((tall ? signStripHeight : thinSkyHeight) + h, area.height - bottomInset - _exerciseMin - dialogueBarHeight) + dialogueBarHeight - front;
  final scene = Rect.fromLTWH(area.width / 2 - w / 2, bottom - h, w, h);
  return (
    strip: Rect.fromLTWH(0, 0, area.width, signStripHeight),
    scene: scene,
    scale: scale,
    front: Rect.fromLTWH(0, area.height - bottomInset - front, area.width, front),
    signsOnScene: !strip,
  );
}

/// The world in a workout view of [area] (D75, D163): the whole width, from
/// the top down to the bottom of the scene; the sign strip (or the thin sky)
/// and the scene. The exercise part is under it, then the stage front at
/// the bottom (D238). The workout is no
/// card (only when minimised).
Rect workoutWorld(Size area, [double bottomInset = 0, double front = stageFrontHeight]) =>
    Rect.fromLTRB(0, 0, area.width, workoutFrame(area, bottomInset, front).scene.bottom);

/// The least height of the world under a shorter scene (D437): the lifter at
/// its 3x (192 dp), its feet on the floor, and room over its head.
const _worldLeast = 232.0;

/// The shorter scene of D437, when the part under it must be [need] high: how
/// far the whole scene goes up, so that the top of the sky is cut. Whole art
/// pixels; nothing is scaled. The floor stays: the marks keep clear of UNDO.
double workoutLift(Size area, double need, [double bottomInset = 0, double front = stageFrontHeight]) {
  final f = workoutFrame(area, bottomInset, front);
  final s = f.scale;
  final short = need - (f.front.top - f.scene.bottom), most = f.scene.bottom - _worldLeast;
  return max(0, min((short / s).ceil(), (most / s).floor())) * s.toDouble();
}

/// The scene's rect and whole-number scale in a workout view of [area]
/// ([workoutFrame]): the whole scene shows, so no mark is ever cut off (D75).
(Rect, int) workoutLayout(Size area, [double bottomInset = 0, double front = stageFrontHeight]) {
  final f = workoutFrame(area, bottomInset, front);
  return (f.scene, f.scale);
}

/// The arena only (D61): the scene cut to a square around its middle. The
/// minimised workout shows this.
Rect workoutArena(Size area, [double bottomInset = 0, double front = stageFrontHeight]) {
  final (scene, _) = workoutLayout(area, bottomInset, front);
  final side = min(scene.width, scene.height);
  return Rect.fromCenter(center: scene.center, width: side, height: side);
}

/// The lifter's place in the scene: the design's lifter position (the same
/// in every area), feet on the shadow.
Rect workoutStage(Size area, [double bottomInset = 0, double front = stageFrontHeight]) {
  final (scene, scale) = workoutLayout(area, bottomInset, front);
  return workoutLifterRect(areaArt.values.first, scene, scale);
}

/// Where the set-count badge goes (size [badge]) for a scene at [scene],
/// scale [scale], in a view whose free world is [bounds]: next to the marks'
/// box (above it first), inside [bounds], off the object to hit, the marks
/// and [avoid] (the signs over the scene and the first-workout tip). The
/// least covering spot when none is free.
Offset sceneCountPos(AreaArt art, Rect scene, int scale, Size badge, Rect bounds, {Rect avoid = Rect.zero}) {
  final s = scale.toDouble();
  final marks = markBox(art, scene, scale);
  final object = Rect.fromLTWH(
      scene.left + art.hitBox.left * s, scene.top + art.hitBox.top * s, art.hitBox.width * s, art.hitBox.height * s);
  // Marks on the object (the Gainsgard wall): go round both.
  final m = marks.overlaps(object) ? marks.expandToInclude(object) : marks;
  const gap = 6.0;
  final w = badge.width, h = badge.height;
  final above = m.top - gap - h, below = m.bottom + gap;
  final candidates = [
    Offset(m.right - w, above),
    Offset(m.center.dx - w / 2, above),
    Offset(m.left, above),
    Offset(m.right + gap, m.top),
    Offset(m.left - gap - w, m.top),
    Offset(m.right - w, below),
    Offset(m.left, below),
  ];
  double cover(Rect r, Rect o) {
    final i = r.intersect(o);
    return i.width > 0 && i.height > 0 ? i.width * i.height : 0;
  }

  var best = Offset.zero;
  var least = double.infinity;
  for (final c in candidates) {
    final x = c.dx.clamp(bounds.left, max(bounds.left, bounds.right - w)).toDouble();
    final y = c.dy.clamp(bounds.top, max(bounds.top, bounds.bottom - h)).toDouble();
    final r = Rect.fromLTWH(x, y, w, h);
    final k = cover(r, object) + cover(r, marks) + cover(r, avoid);
    if (k < least) {
      least = k;
      best = Offset(x, y);
      if (k == 0) break;
    }
  }
  return best;
}

/// The box around every mark spot of [art] for a scene at [scene], scale [scale].
Rect markBox(AreaArt art, Rect scene, int scale) {
  final s = scale.toDouble();
  var box = Rect.zero;
  for (final (i, p) in art.markPositions.indexed) {
    final size = art.markFifth != null && i % 5 == 4 ? art.markFifth!.size : art.mark.size;
    final r = Rect.fromLTWH(scene.left + p.dx * s, scene.top + p.dy * s, size.width * s, size.height * s);
    box = i == 0 ? r : box.expandToInclude(r);
  }
  return box;
}

// ---------------------------------------------------------------------------
// The modifier chips (D106): the groups flow in lines, with no sideways
// scroll. Pure maths on widths; the card measures the texts.

/// The gap between two chips, and between an inline label and its first chip.
const chipGap = 6.0;

/// The gap between two groups on one line: wider than [chipGap].
const chipGroupGap = 14.0;

/// The gaps of the chip area, top to bottom: above the header line, between
/// the header line and the first chip line, between two chip lines, and
/// under the last line (room for the selected chip's shadow).
const chipTopGap = 8.0, chipHeaderGap = 3.0, chipLineGap = 6.0, chipBottomGap = 2.0;

/// One modifier group, measured: the width of its inline label (0: no
/// label) and the width of each chip, in order.
class ChipGroupSize {
  const ChipGroupSize(this.label, this.chips);

  final double label;
  final List<double> chips;

  /// The whole group on one line: the label, the chips, the gaps.
  double get width {
    final parts = [if (label > 0) label, ...chips];
    return parts.fold(0.0, (s, w) => s + w) + chipGap * max(0, parts.length - 1);
  }
}

/// The part of group [group] on one line: its label (when [label]) and its
/// chips [from] to [to] (not included).
@immutable
class ChipSegment {
  const ChipSegment(this.group, this.from, this.to, {this.label = false});

  final int group, from, to;
  final bool label;

  @override
  bool operator ==(Object other) =>
      other is ChipSegment && other.group == group && other.from == from && other.to == to && other.label == label;

  @override
  int get hashCode => Object.hash(group, from, to, label);

  @override
  String toString() => 'ChipSegment($group, $from, $to${label ? ', label' : ''})';
}

/// With [oneGroupPerLine] every group starts a new line.
/// Packs [groups] in lines [width] wide (D106), in their order. A group goes
/// on the current line when all of it fits in the room left (after a
/// [chipGroupGap]); else it starts a new line. A group wider than a full
/// line starts a new line and wraps chip by chip; its label stays with its
/// first chip. A chip wider than the line gets a line of its own.
List<List<ChipSegment>> packChipLines(List<ChipGroupSize> groups, double width, {bool oneGroupPerLine = false}) {
  final lines = <List<ChipSegment>>[];
  var line = <ChipSegment>[];
  var used = 0.0;
  void newLine() {
    if (line.isNotEmpty) lines.add(line);
    line = [];
    used = 0;
  }

  for (final (gi, g) in groups.indexed) {
    if (g.chips.isEmpty) continue;
    final whole = g.width;
    final hasLabel = g.label > 0;
    if (!oneGroupPerLine && line.isNotEmpty && used + chipGroupGap + whole <= width) {
      line.add(ChipSegment(gi, 0, g.chips.length, label: hasLabel));
      used += chipGroupGap + whole;
      continue;
    }
    newLine();
    if (whole <= width) {
      line.add(ChipSegment(gi, 0, g.chips.length, label: hasLabel));
      used = whole;
      continue;
    }
    // Wider than a line: chip by chip.
    var from = 0;
    var w = (hasLabel ? g.label + chipGap : 0) + g.chips[0];
    for (var i = 1; i < g.chips.length; i++) {
      if (w + chipGap + g.chips[i] <= width) {
        w += chipGap + g.chips[i];
      } else {
        line.add(ChipSegment(gi, from, i, label: hasLabel && from == 0));
        newLine();
        from = i;
        w = g.chips[i];
      }
    }
    line.add(ChipSegment(gi, from, g.chips.length, label: hasLabel && from == 0));
    used = w;
  }
  newLine();
  return lines;
}

/// The height the chip area needs for [lines] chip lines under a header
/// line [header] high, chips [chip] high (D106).
double chipFlowHeight(int lines, {required double header, required double chip}) =>
    chipTopGap + header + chipHeaderGap + lines * chip + max(0, lines - 1) * chipLineGap + chipBottomGap;

/// A self-describing group (D106) shows no inline label: every chip text
/// holds the group's [name] as a whole word, without case (BANDS: NO BANDS,
/// BANDS). [chips] are the shown texts.
bool chipGroupNamesItself(String name, List<String> chips) {
  final word = RegExp('(^|[^\\p{L}\\p{N}])${RegExp.escape(name.toUpperCase())}(\$|[^\\p{L}\\p{N}])', unicode: true);
  return chips.isNotEmpty && chips.every((c) => word.hasMatch(c.toUpperCase()));
}
