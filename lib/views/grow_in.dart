// A card that comes in (D693, D674): it grows from 95% with a fade in 200 ms,
// once, when it is built. With reduced motion it is there at once.

import 'package:flutter/material.dart';

class GrowIn extends StatefulWidget {
  const GrowIn({super.key, required this.child});

  final Widget child;

  static const duration = Duration(milliseconds: 200);

  @override
  State<GrowIn> createState() => _GrowInState();
}

class _GrowInState extends State<GrowIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: GrowIn.duration);
  late final Animation<double> _v = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _v,
        child: widget.child,
        builder: (context, child) => Opacity(
          opacity: _v.value,
          child: Transform.scale(scale: 0.95 + 0.05 * _v.value, alignment: Alignment.topCenter, child: child),
        ),
      );
}
