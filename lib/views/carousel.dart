// Swipe carousels: the class and area setup cards (D46, D47) and the
// workout's exercise carousel (D48). Swipe left for the next item, right for
// the one before, round and round; dots show where you are. They share one flick rule
// ([swipeStep]) and one slide ([SwipeSwitcher]).

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../pumplex.dart';

/// The flick rule of every carousel: a drag of more than 40 px, or a fling
/// faster than 300 px/s, along the carousel's axis. [distance] and
/// [velocity] are along that axis (negative: left / up). Gives 1 for the
/// next item, -1 for the one before, 0 for nothing.
int swipeStep(double distance, double velocity) {
  if (distance < -40 || velocity < -300) return 1;
  if (distance > 40 || velocity > 300) return -1;
  return 0;
}

/// [child] sliding in along [axis] when [id] changes: from the end side
/// for [dir] 1 (the next item), from the start side for -1.
class SwipeSwitcher extends StatelessWidget {
  const SwipeSwitcher({
    super.key,
    required this.axis,
    required this.id,
    required this.dir,
    required this.duration,
    required this.child,
  });

  final Axis axis;
  final String id;
  final int dir;
  final Duration duration;
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRect(
        child: AnimatedSwitcher(
          duration: duration,
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.topLeft,
            children: [...previous, ?current],
          ),
          transitionBuilder: (c, anim) {
            final d = (c.key == ValueKey(id) ? dir : -dir).toDouble();
            return SlideTransition(
              position: Tween(
                begin: axis == Axis.horizontal ? Offset(d, 0) : Offset(0, d),
                end: Offset.zero,
              ).animate(anim),
              child: c,
            );
          },
          child: KeyedSubtree(key: ValueKey(id), child: child),
        ),
      );
}

/// Swipe handling for a carousel of [count] items. Mix it into the State
/// of a view and use [swipe] around the card and [slide] for its content.
mixin SwipeCarousel<T extends StatefulWidget> on State<T> {
  /// 1: the new item comes in from the right (swipe left), -1: from the left.
  int dir = 1;
  /// Where the finger went down and where it is now (both axes).
  Offset _from = Offset.zero, _to = Offset.zero;

  int get count;
  int get index;
  void select(int i);

  /// The item [d] steps away, round and round.
  void step(int d) {
    if (count == 0) return;
    setState(() => dir = d);
    select((index + d) % count);
  }

  /// Straight to item [i] (a dot tap). Slides from the side it lies on.
  void jump(int i) {
    if (i == index) return;
    setState(() => dir = i > index ? 1 : -1);
    select(i);
  }

  /// A swipeable area around [child]. With [steps] a screen reader gets the
  /// two actions [next] and [previous] (their labels) as well.
  Widget swipe({required Key key, required Widget child, String? label, ({String next, String previous})? steps}) => _labelled(
      label,
      steps == null
          ? null
          : {
              CustomSemanticsAction(label: steps.next): () => step(1),
              CustomSemanticsAction(label: steps.previous): () => step(-1),
            },
      GestureDetector(
        key: key,
        behavior: HitTestBehavior.opaque,
        onHorizontalDragDown: (d) => _from = _to = d.globalPosition,
        onHorizontalDragUpdate: (d) => _to = d.globalPosition,
        onHorizontalDragEnd: (d) {
          // Only a sideways swipe counts: one that went mostly up or down
          // (with a little drift) does nothing (D66).
          final move = _to - _from;
          if (move.dx.abs() < move.dy.abs() * 1.5) return;
          final s = swipeStep(move.dx, d.primaryVelocity ?? 0);
          if (s != 0) step(s);
        },
        child: child,
      ));

  /// Names the swipe area for a screen reader. Its children keep their own nodes.
  static Widget _labelled(String? label, Map<CustomSemanticsAction, VoidCallback>? actions, Widget child) => label == null
      ? child
      : Semantics(container: true, explicitChildNodes: true, label: label, customSemanticsActions: actions, child: child);

  /// [child] sliding in the swipe direction when [id] changes.
  Widget slide(String id, Widget child) => SwipeSwitcher(
        axis: Axis.horizontal,
        id: id,
        dir: dir,
        // Reduced motion: the item changes at once.
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 240),
        child: child,
      );
}

/// Dots beside a carousel: where you are. Tap one to jump ([onTap] null:
/// the dots only show). Along [axis]: a row under a sideways carousel, a
/// column beside a vertical one (smaller, the lifter editor's properties).
class CarouselDots extends StatelessWidget {
  const CarouselDots({
    super.key,
    this.axis = Axis.horizontal,
    required this.prefix,
    required this.ids,
    this.names,
    required this.current,
    required this.colorOf,
    this.onTap,
    this.height = 48,
    this.lockedIds = const {},
  });

  /// Dots that show a small lock: the item is not open yet.
  final Set<String> lockedIds;

  /// The height of a sideways dot's tap box.
  final double height;

  final Axis axis;

  /// Key prefix: the dots are keyed `<prefix>-dot-<id>`.
  final String prefix;
  final List<String> ids;

  /// For screen readers (null: the dots are not announced).
  final List<String>? names;
  final String current;
  final Color Function(String id) colorOf;
  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final across = axis == Axis.horizontal;
    Widget dot(int i, String id) {
      final on = id == current;
      final locked = lockedIds.contains(id);
      final box = across
          // The box itself is [height] dp high: that is the tap area (the dot stays small).
          ? SizedBox(
              height: height,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: locked ? 20 : (on ? 26 : 12),
                    height: locked ? 20 : 12,
                    decoration: BoxDecoration(color: on && !locked ? colorOf(id) : p.panel2, border: Border.all(color: p.ink, width: 2)),
                    child: locked ? Center(child: PxIcon('lock', size: 12, color: p.ink)) : null,
                  ),
                ),
              ),
            )
          : Container(
              width: 10,
              height: on ? 22 : 10,
              margin: const EdgeInsets.only(bottom: 5),
              decoration: BoxDecoration(color: on ? colorOf(id) : p.panel2, border: Border.all(color: p.ink, width: 2)),
            );
      final shown = names == null ? box : Semantics(label: names![i], selected: on, button: onTap != null, child: box);
      return onTap == null
          ? KeyedSubtree(key: ValueKey('$prefix-dot-$id'), child: shown)
          : Pressable(
            shift: 2,
              key: ValueKey('$prefix-dot-$id'),
              behavior: HitTestBehavior.opaque,
              onTap: () => onTap!(i),
              child: shown,
            );
    }

    final dots = [for (final (i, id) in ids.indexed) dot(i, id)];
    return across ? Row(mainAxisAlignment: MainAxisAlignment.center, children: dots) : Column(children: dots);
  }
}
