// The LEVEL burst (D411): a level-up shows over the world and needs no tap.
// It takes no touches, so LOG SET and the card stay live under it. It waits
// for the burst of the set that brought the level (D431), then goes by itself.

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../pumplex.dart';
import 'area_scene.dart' show burstOutline;

/// How long the LEVEL burst shows.
const levelBurstHold = Duration(seconds: 3);

class LevelBurst extends StatefulWidget {
  const LevelBurst({
    super.key,
    required this.title,
    required this.lines,
    required this.delay,
    required this.onShow,
    required this.onDone,
  });

  /// LEVEL n.
  final String title;

  /// What opened (NEW TITLE, NEW MARK COLOUR), else one level-up line.
  final List<String> lines;

  /// The set burst's own time: this burst comes after it.
  final Duration delay;
  final VoidCallback onShow, onDone;

  @override
  State<LevelBurst> createState() => _LevelBurstState();
}

class _LevelBurstState extends State<LevelBurst> {
  late Timer _timer;
  bool _on = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.delay, () {
      widget.onShow();
      setState(() => _on = true);
      _timer = Timer(levelBurstHold, widget.onDone);
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_on) return const SizedBox.shrink();
    Widget line(String text, double size, Color color) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          // One line; shrinks to fit a narrow screen.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(text, maxLines: 1, softWrap: false, style: display(size, color).copyWith(shadows: burstOutline(3))),
          ),
        );
    final still = MediaQuery.disableAnimationsOf(context);
    return IgnorePointer(
      child: Semantics(
        liveRegion: true,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: still ? Duration.zero : const Duration(milliseconds: 300),
          // A slam in 4 hard steps, like the pixel art.
          builder: (_, v, child) => Transform.scale(scale: 1.6 - 0.6 * min(4, (v * 4).floor()) / 4, child: child),
          child: Column(
            key: const ValueKey('level-burst'),
            mainAxisSize: MainAxisSize.min,
            children: [
              line(widget.title, 40, Pal.of(context).pink),
              for (final l in widget.lines) line(l.toUpperCase(), 17, Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}
