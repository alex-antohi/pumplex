// The workout's layout maths (D75): where the world, the scene, the arena,
// the lifter and the set-count badge go for a view size, and how the
// modifier chips flow in lines (D106). No widgets here.

import 'dart:math';

import 'package:flutter/widgets.dart';

import '../game/area_art.dart';
import 'area_scene.dart';

/// The least room the exercise part under the world keeps (D75): the
/// exercise (title, star, modifier rows) and the dots row.
const _exerciseMin = 240.0;

/// The scene's part of the world in a workout view of [area] (D75): the whole
/// width, from the top, just tall enough for the scene at the biggest
/// whole-number scale for the width. It depends on the size only, so the
/// scene (and the lifter the shell draws in it) never moves. The exercise
/// part is only as tall as its content, at the bottom; the world's floor
/// colour fills the space between them. The workout is no card (only when
/// minimised).
Rect workoutWorld(Size area, [double bottomInset = 0]) {
  final byWidth = max(1, (area.width / sceneSize.width).floor());
  final h = min(sceneSize.height * byWidth + 8, area.height - bottomInset - _exerciseMin);
  return Rect.fromLTWH(0, 0, area.width, h);
}

/// The scene's rect and whole-number scale in a workout view of [area]: the
/// biggest scale at which the whole scene fits in [workoutWorld], so no mark
/// is ever cut off (D75). It stands on the bottom of that rect; the area's
/// sky and floor colours fill the rest of the world.
(Rect, int) workoutLayout(Size area, [double bottomInset = 0]) {
  final world = workoutWorld(area, bottomInset);
  final scale = max(1, min(world.width / sceneSize.width, world.height / sceneSize.height).floor());
  final w = sceneSize.width * scale, h = sceneSize.height * scale;
  return (Rect.fromLTWH(world.center.dx - w / 2, world.bottom - h, w, h), scale);
}

/// The arena only (D61): the scene cut to a square around its middle. The
/// minimised workout shows this.
Rect workoutArena(Size area, [double bottomInset = 0]) {
  final (scene, _) = workoutLayout(area, bottomInset);
  final side = min(scene.width, scene.height);
  return Rect.fromCenter(center: scene.center, width: side, height: side);
}

/// The lifter's place in the scene: the design's lifter position (the same
/// in every area), feet on the shadow.
Rect workoutStage(Size area, [double bottomInset = 0]) {
  final (scene, scale) = workoutLayout(area, bottomInset);
  return sceneLifterRect(areaArt.values.first, scene, scale);
}

/// Where the set-count badge goes (size [badge]) for a scene at [scene],
/// scale [scale], in a view whose free world is [bounds]: next to the marks'
/// box (above it first), inside [bounds], off the object to hit, the marks
/// and [avoid] (the hint over the sky). The least covering spot when none is
/// free.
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
