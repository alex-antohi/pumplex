// The drag of every bottom sheet (D694): one handler for `showBrutalSheet`.
//
// Cause of the late start and the jump: Flutter's sheet drag moves the
// route's animation value, which the route shows through a curve (a sharp
// ease-out), so the first part of a drag hardly moved the sheet and the rest
// came at once. A list inside the sheet also took the drag. Here the sheet
// is moved by pixels, the same as the finger: the touch slop is paid back
// over a few frames (no jump), and a pull down on a list that sits at its top
// moves the sheet too. Let go past half the height, or with a fling, and the
// route closes from where the finger left the sheet; else it springs back.

import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'i18n.dart';
import 'pumplex.dart' show PxIcon;

/// Wraps the content of a sheet that `showModalBottomSheet` shows with
/// `enableDrag` off.
/// Height of the top strip that holds the close arrow.
const double kSheetStripHeight = 40;

class SheetDrag extends StatefulWidget {
  const SheetDrag({super.key, required this.color, required this.ink, required this.child});

  /// The sheet's page colour and the ink of its top line: they move with it.
  final Color color, ink;

  final Widget child;

  @override
  State<SheetDrag> createState() => _SheetDragState();
}

class _SheetDragState extends State<SheetDrag> with SingleTickerProviderStateMixin {
  static const _fling = 700.0;

  /// How far down the finger took the sheet, in dp.
  double _dy = 0;

  /// The slop that the finger already moved, still to show.
  double _owed = 0;
  bool _first = true, _closing = false;

  /// A pull on an inner list moves the sheet.
  bool _listPull = false;

  late final AnimationController _back;

  @override
  void initState() {
    super.initState();
    _back = AnimationController(vsync: this, duration: const Duration(milliseconds: 180));
  }

  @override
  void dispose() {
    _back.dispose();
    super.dispose();
  }

  double get _height => math.max(1.0, (context.findRenderObject() as RenderBox?)?.size.height ?? 1.0);

  void _move(double dy) {
    if (_closing) return;
    _back.stop();
    setState(() => _dy = math.max(0, _dy + dy));
  }

  void _end(double velocity) {
    if (_closing || !mounted) return;
    if (velocity > _fling || _dy > _height / 2) {
      _closing = true;
      // The route slides the sheet on from here.
      Navigator.of(context).pop();
    } else if (_dy > 0) {
      final from = _dy;
      _back
        ..removeListener(_spring)
        ..reset()
        ..addListener(_spring);
      _from = from;
      _back.forward();
    }
  }

  double _from = 0;

  /// The arrow: closes with no result, as a swipe down does.
  void _close() {
    if (_closing || !mounted) return;
    _closing = true;
    Navigator.of(context).pop();
  }

  void _spring() => setState(() => _dy = _from * (1 - Curves.easeOutCubic.transform(_back.value)));

  void _onStart(DragStartDetails d) {
    _first = true;
    _owed = 0;
  }

  void _onUpdate(DragUpdateDetails d) {
    var dy = d.primaryDelta ?? 0;
    if (_first) {
      // The first delta holds the slop: it is owed, and paid back below.
      _first = false;
      _owed = math.max(0, dy);
      dy = dy > 0 ? 0 : dy;
    }
    _follow(dy);
  }

  /// Moves the sheet by the finger's [dy], and pays back a part of the slop
  /// still owed with each move: no lag at the start, and no jump.
  void _follow(double dy) {
    if (dy > 0 && _owed > 0) {
      final extra = math.min(_owed, math.max(8.0, _owed / 2));
      _owed -= extra;
      dy += extra;
    }
    _move(dy);
  }

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical || n.depth != 0) return false;
    if (n is OverscrollNotification && n.dragDetails != null && n.overscroll < 0) {
      // A list at its top, pulled down: the sheet goes down.
      if (!_listPull) {
        // The list ate the touch slop before it reported: owe it to the sheet.
        _listPull = true;
        _owed = kTouchSlop;
      }
      _follow(-n.overscroll);
      return true;
    }
    if (n is ScrollUpdateNotification && _listPull && n.dragDetails != null) {
      final delta = n.scrollDelta ?? 0;
      if (delta > 0 && _dy > 0) {
        // The finger goes back up: the sheet comes back before the list moves.
        _move(-delta);
        // Put the list back at its top without ending the user drag (jumpTo
        // ends it: the end handler below then closed or sprang the sheet).
        Scrollable.maybeOf(n.context!)?.position.correctBy(-delta);
        return true;
      }
    }
    if (n is ScrollEndNotification && _listPull) {
      _listPull = false;
      _end(n.dragDetails?.velocity.pixelsPerSecond.dy ?? 0);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: RawGestureDetector(
          behavior: HitTestBehavior.translucent,
          gestures: {
            VerticalDragGestureRecognizer: GestureRecognizerFactoryWithHandlers<VerticalDragGestureRecognizer>(
              () => VerticalDragGestureRecognizer(),
              (r) => r
                ..dragStartBehavior = DragStartBehavior.down
                ..onStart = _onStart
                ..onUpdate = _onUpdate
                ..onEnd = ((d) => _end(d.velocity.pixelsPerSecond.dy))
                ..onCancel = (() => _end(0)),
            ),
          },
          child: Transform.translate(
            offset: Offset(0, _dy),
            child: DecoratedBox(
              decoration: BoxDecoration(color: widget.color),
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(border: Border(top: BorderSide(color: widget.ink, width: 4))),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // The top strip: a drag handle too. Content starts under it.
                    SizedBox(
                      height: kSheetStripHeight,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Semantics(
                          button: true,
                          label: t('a11y.closeSheet'),
                          excludeSemantics: true,
                          onTap: _close,
                          child: GestureDetector(
                            key: const ValueKey('sheet-close'),
                            behavior: HitTestBehavior.opaque,
                            onTap: _close,
                            child: SizedBox(
                              width: 48,
                              height: kSheetStripHeight,
                              child: Center(child: PxIcon('down', size: 20, color: widget.ink)),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Flexible(child: widget.child),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
