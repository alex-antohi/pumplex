// The two weight dials (D237, D240, D241; docs/tickets/lifting-buddy/06 and
// 09): like the hands of a clock. The left dial moves 10 kg a notch, the
// right one 2.5 kg (0 / 2.5 / 5 / 7.5; past 7.5 it carries into the tens).
// The total shows big between them, LAST under it; a tap on the total opens
// the keypad (D101). A drag round a dial turns it, 30° a notch, clockwise
// more; a tap does nothing. One finger per dial, and a touch that starts in
// a dial's box is the dial's at once: it never moves the card carousel (D66).
// The hand follows the finger and snaps to the notch on release. A notch
// past 0 or the top is refused (no clamp). A haptic per notch, a stronger
// one on a carry or on LAST, a heavy one at a wall.

import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/notch.dart';
import '../i18n.dart';
import '../pumplex.dart';
import 'carousel.dart' show dialsActive;
import 'set_log.dart' show kgText;

/// The face of a dial, in dp, and the hit box round it: the face plus
/// [dialHitMargin] at each side, at the strip's whole height.
const dialSize = 76.0, dialHitMargin = 4.0;
const dialBoxWidth = dialSize + 2 * dialHitMargin;

/// The notches of one turn: 30° a notch, like the hours of a clock.
const dialNotches = 12;

/// The kg of one notch of each dial, and the top (the old 999 kg cap).
const bigDialKg = 10.0, fineDialKg = 2.5, dialTopKg = 999.0;

/// The weight after one notch of [step] kg from [kg], or null when it is
/// refused (below 0 or over the top). A value off the 2.5 kg grid (a typed
/// 61.5) first goes to the grid in the notch's way: 61.5 + 2.5 is 62.5.
double? dialStep(double kg, double step) {
  final q = kg / fineDialKg;
  final onGrid = (q - q.round()).abs() < 1e-9;
  final base = onGrid ? kg : (step > 0 ? q.floor() : q.ceil()) * fineDialKg;
  final next = base + step;
  if (next < -1e-9 || next > dialTopKg + 1e-9) return null;
  return next;
}

/// The weight dials and the total between them. [onSet] gets each new
/// total (one call per notch); [onEnd] comes when a drag ends (the owner
/// saves then). [onType] opens the keypad.
class WeightDials extends StatefulWidget {
  const WeightDials({
    super.key,
    required this.kg,
    required this.typed,
    required this.unit,
    required this.last,
    this.lastKg,
    required this.onSet,
    this.onEnd,
    required this.onType,
  });

  /// The total now (null: none yet, the dials read 0).
  final double? kg;

  /// The total was set by hand (full ink); else carried (muted, D84).
  final bool typed;

  /// The unit ("KG") and the LAST line under the total ("LAST 40").
  final String unit, last;

  /// Last time's weight: a ghost tip on each rim, and the LAST line turns
  /// lime when the total is on it.
  final double? lastKg;
  final ValueChanged<double> onSet;
  final VoidCallback? onEnd;
  final VoidCallback onType;

  @override
  State<WeightDials> createState() => _WeightDialsState();
}

class _WeightDialsState extends State<WeightDials> {
  /// The total as the notches left it: several notches can come before the
  /// next build, and each counts from the one before.
  late double _kg = widget.kg ?? 0;

  /// The change while a dial is held (the badge); null: no drag.
  double? _delta;

  /// One heavy haptic per drag at a wall.
  bool _hitWall = false;

  @override
  void didUpdateWidget(WeightDials old) {
    super.didUpdateWidget(old);
    _kg = widget.kg ?? 0;
  }

  /// [n] notches of [step] kg (one pointer event): the notches taken, with
  /// at most one haptic.
  int _turn(int n, double step) {
    var taken = 0, carry = false, onLast = false;
    for (var i = 0; i < n.abs(); i++) {
      final next = dialStep(_kg, step * n.sign);
      if (next == null) break;
      if (step == fineDialKg && (next / 10).floor() != (_kg / 10).floor()) carry = true;
      _kg = next;
      onLast = widget.lastKg != null && (next - widget.lastKg!).abs() < 1e-9;
      taken += n.sign;
      widget.onSet(next);
    }
    if (taken != 0) {
      // The badge only while a finger holds a dial (not for a screen reader's step).
      if (_delta != null) setState(() => _delta = _delta! + taken * step);
      if (carry || onLast) {
        HapticFeedback.mediumImpact();
      } else if (step == bigDialKg) {
        HapticFeedback.lightImpact();
      } else {
        HapticFeedback.selectionClick();
      }
    } else if (!_hitWall) {
      _hitWall = true;
      HapticFeedback.heavyImpact();
    }
    return taken;
  }

  void _start() => setState(() {
        _delta = 0;
        _hitWall = false;
      });

  void _end() {
    setState(() => _delta = null);
    widget.onEnd?.call();
  }

  String _value(double kg, double step) => t('log.dialValue', {'kg': kgText(kg), 'step': kgText(step)});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final total = widget.kg ?? 0;
    final last = widget.lastKg;
    final onLast = last != null && widget.kg != null && (total - last).abs() < 1e-9;
    final delta = _delta;
    Widget dial(String key, double step, Color hand, String label, String semantics) {
      int notch(double kg) => step == bigDialKg ? (kg / 10).floor() : (kg / fineDialKg).round();
      final up = dialStep(total, step), down = dialStep(total, -step);
      return _Dial(
        key: ValueKey(key),
        at: notch(total) % dialNotches,
        ghost: last == null ? null : notch(last) % dialNotches,
        hand: hand,
        label: label,
        semantics: semantics,
        value: _value(total, step),
        increased: up == null ? null : _value(up, step),
        decreased: down == null ? null : _value(down, step),
        onTurn: (n) => _turn(n, step),
        onStart: _start,
        onEnd: _end,
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        dial('dial-big', bigDialKg, p.pink, '10', t('log.dialBig')),
        Expanded(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: Pressable(
                  key: const ValueKey('log-kg-value'),
                  shift: 2,
                  haptic: false,
                  onTap: widget.onType,
                  child: Container(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.fromLTRB(2, 14, 2, 0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(kgText(widget.kg), style: display(28, widget.typed ? p.ink : p.inkSoft)),
                              const SizedBox(width: 2),
                              Text(widget.unit, style: mono(10, widget.typed ? p.ink : p.inkSoft)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 2),
                        // On LAST: a lime chip (it reads in both themes).
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                          color: onLast ? p.lime : null,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(widget.last, key: const ValueKey('log-kg-last'), maxLines: 1, style: mono(10, onLast ? kNight : p.inkSoft)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // The change while a dial is held: over the total, off the thumb.
              if (delta != null && delta != 0)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      key: const ValueKey('dial-delta'),
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      color: kNight,
                      child: Text('${delta > 0 ? '+' : '−'}${kgText(delta.abs())}', style: mono(11, delta > 0 ? p.lime : p.pink)),
                    ),
                  ),
                ),
            ],
          ),
        ),
        dial('dial-fine', fineDialKg, p.lime, '2.5', t('log.dialFine')),
      ],
    );
  }
}

/// One dial in its hit box ([dialBoxWidth] wide, the strip's height): a
/// static face (ring, ticks, label, LAST's ghost tip) and a hand on top at
/// notch [at] plus the finger's fraction. [onTurn] gets the notches of each
/// pointer event and gives back the ones taken (a wall refuses).
class _Dial extends StatefulWidget {
  const _Dial({
    super.key,
    required this.at,
    this.ghost,
    required this.hand,
    required this.label,
    required this.semantics,
    required this.value,
    this.increased,
    this.decreased,
    required this.onTurn,
    required this.onStart,
    required this.onEnd,
  });

  final int at;
  final int? ghost;
  final Color hand;
  final String label, semantics, value;
  final String? increased, decreased;
  final int Function(int notches) onTurn;
  final VoidCallback onStart, onEnd;

  @override
  State<_Dial> createState() => _DialState();
}

class _DialState extends State<_Dial> with SingleTickerProviderStateMixin {
  NotchAccumulator? _acc;

  /// The hand's place past [_Dial.at], in notches: the finger between two
  /// notches; it snaps back to 0 on release. It repaints only the hand.
  final _frac = ValueNotifier<double>(0);
  late final _snap = AnimationController(vsync: this, duration: const Duration(milliseconds: 70));
  double _snapFrom = 0;

  @override
  void initState() {
    super.initState();
    _snap.addListener(() => _frac.value = _snapFrom * (1 - _snap.value));
  }

  @override
  void dispose() {
    if (_acc != null) dialsActive.value--;
    _snap.dispose();
    _frac.dispose();
    super.dispose();
  }

  void _down(Offset local, Size box) {
    _snap.stop();
    _acc = NotchAccumulator(box.center(Offset.zero))..start(local);
    _frac.value = 0;
    dialsActive.value++;
    widget.onStart();
  }

  void _move(Offset local) {
    final acc = _acc;
    if (acc == null) return;
    final n = acc.update(local);
    if (n != 0) {
      final taken = widget.onTurn(n);
      if (taken != n) acc.refuse(n - taken);
    }
    _frac.value = acc.position - acc.sent;
  }

  void _up() {
    if (_acc == null) return;
    _acc = null;
    dialsActive.value--;
    if (MediaQuery.of(context).disableAnimations) {
      _frac.value = 0;
    } else {
      _snapFrom = _frac.value;
      _snap.forward(from: 0);
    }
    widget.onEnd();
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return Semantics(
      slider: true,
      label: widget.semantics,
      value: widget.value,
      increasedValue: widget.increased,
      decreasedValue: widget.decreased,
      onIncrease: widget.increased == null ? null : () => widget.onTurn(1),
      onDecrease: widget.decreased == null ? null : () => widget.onTurn(-1),
      child: SizedBox(
        width: dialBoxWidth,
        child: LayoutBuilder(
          builder: (context, box) => RawGestureDetector(
            behavior: HitTestBehavior.opaque,
            gestures: {
              DialRecognizer: GestureRecognizerFactoryWithHandlers<DialRecognizer>(
                () => DialRecognizer(debugOwner: this),
                (r) => r
                  ..onDown = ((at) => _down(at, box.biggest))
                  ..onMove = _move
                  ..onEnd = _up,
              ),
            },
            child: Stack(
              alignment: Alignment.center,
              children: [
                RepaintBoundary(
                  child: CustomPaint(
                    size: const Size.square(dialSize),
                    painter: DialFacePainter(ink: p.on, face: p.chalk, label: widget.label, ghost: widget.ghost, ghostColor: widget.hand, dpr: dpr),
                  ),
                ),
                RepaintBoundary(
                  child: CustomPaint(
                    size: const Size.square(dialSize),
                    painter: _HandPainter(at: widget.at, frac: _frac, ink: p.on, hand: widget.hand),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The dial's touch: ONE finger, won on the pointer down (eager), so the
/// card's swipe and any scroll lose at once. Every finger that lands in the
/// box is claimed; only the first one turns the dial, the others are
/// ignored until it lifts.
class DialRecognizer extends OneSequenceGestureRecognizer {
  DialRecognizer({super.debugOwner});

  ValueChanged<Offset>? onDown, onMove;
  VoidCallback? onEnd;

  /// The finger that turns the dial; null: none.
  int? _finger;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    startTrackingPointer(event.pointer, event.transform);
    resolvePointer(event.pointer, GestureDisposition.accepted);
    if (_finger != null) return; // a second finger: claimed, not counted
    _finger = event.pointer;
    onDown?.call(event.localPosition);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event.pointer == _finger) {
      if (event is PointerMoveEvent) onMove?.call(event.localPosition);
      if (event is PointerUpEvent || event is PointerCancelEvent) _release();
    }
    if (event is PointerUpEvent || event is PointerCancelEvent) stopTrackingPointer(event.pointer);
  }

  void _release() {
    if (_finger == null) return;
    _finger = null;
    onEnd?.call();
  }

  @override
  void rejectGesture(int pointer) {
    if (pointer == _finger) _release();
    stopTrackingPointer(pointer);
  }

  @override
  void didStopTrackingLastPointer(int pointer) => _release();

  @override
  String get debugDescription => 'weight dial';
}

/// A coordinate on the device pixel grid of [dpr]: crisp tick ends.
double _snapPx(double v, double dpr) => (v * dpr).roundToDouble() / dpr;

/// The ticks of a dial face of [size] at [dpr]: from, to (butt caps); every
/// third (12, 3, 6, 9 o'clock) is longer. The ends sit on the pixel grid.
List<(Offset, Offset)> dialTicks(Size size, double dpr) {
  final c = size.center(Offset.zero);
  final r = size.width / 2 - 2;
  return [
    for (var i = 0; i < dialNotches; i++)
      () {
        final a = i * 2 * pi / dialNotches;
        final d = Offset(sin(a), -cos(a));
        Offset px(Offset o) => Offset(_snapPx(o.dx, dpr), _snapPx(o.dy, dpr));
        return (px(c + d * (r - (i % 3 == 0 ? 12 : 8))), px(c + d * (r - 4)));
      }(),
  ];
}

/// The still part of a dial: the face, the ring, the ticks, the label
/// under the hub, and a hollow ghost tip at LAST's notch.
class DialFacePainter extends CustomPainter {
  DialFacePainter({required this.ink, required this.face, required this.label, this.ghost, required this.ghostColor, required this.dpr});

  final Color ink, face, ghostColor;
  final String label;
  final int? ghost;
  final double dpr;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 2;
    canvas.drawCircle(c, r, Paint()..color = face);
    canvas.drawCircle(c, r, Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3);
    final tick = Paint()
      ..color = ink
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.butt;
    for (final (a, b) in dialTicks(size, dpr)) {
      canvas.drawLine(a, b, tick);
    }
    final g = ghost;
    if (g != null) {
      final a = g * 2 * pi / dialNotches;
      final box = Rect.fromCenter(center: c + Offset(sin(a), -cos(a)) * (r - 13), width: 11, height: 11);
      canvas.drawRect(box.deflate(1), Paint()
        ..color = ghostColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
    }
    final tp = TextPainter(text: TextSpan(text: label, style: mono(9, ink.withValues(alpha: 0.7)).copyWith(height: 1)), textDirection: TextDirection.ltr)..layout();
    tp.paint(canvas, c + Offset(-tp.width / 2, r * 0.42));
  }

  @override
  bool shouldRepaint(DialFacePainter old) =>
      old.ink != ink || old.face != face || old.label != label || old.ghost != ghost || old.ghostColor != ghostColor || old.dpr != dpr;
}

/// The hand: a thick line to a square tip in the dial's colour, at notch
/// [at] plus [frac] (the finger between notches). Repaints on [frac] alone.
class _HandPainter extends CustomPainter {
  _HandPainter({required this.at, required this.frac, required this.ink, required this.hand}) : super(repaint: frac);

  final int at;
  final ValueNotifier<double> frac;
  final Color ink, hand;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 2;
    final a = (at + frac.value) * 2 * pi / dialNotches;
    final d = Offset(sin(a), -cos(a));
    final tip = c + d * (r - 13);
    canvas.drawLine(c, tip, Paint()
      ..color = ink
      ..strokeWidth = 4);
    final box = Rect.fromCenter(center: tip, width: 12, height: 12);
    canvas.drawRect(box, Paint()..color = hand);
    canvas.drawRect(box, Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);
    canvas.drawCircle(c, 4.5, Paint()..color = ink);
  }

  @override
  bool shouldRepaint(_HandPainter old) => old.at != at || old.ink != ink || old.hand != hand || old.frac != frac;
}
