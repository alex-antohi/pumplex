// The two weight dials (D237, docs/tickets/lifting-buddy/06): like the hands
// of a clock. The left dial moves 10 kg a notch, the right one 2.5 kg
// (0 / 2.5 / 5 / 7.5; past 7.5 it wraps into the left dial). The total
// shows big between them, LAST under it; a tap on the total opens the
// keypad (D101). Only a drag round a dial turns it (1/12 of a turn a
// notch); a tap does nothing. A touch that starts on a dial face is the
// dial's at once: it never moves the card carousel (D66).

import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../i18n.dart';
import '../pumplex.dart';
import 'set_log.dart' show kgText;

/// The size of a dial, in dp.
const dialSize = 61.0;

/// The notches of one turn of a dial: 1/12 of a turn (30°) a notch, like
/// the hours of a clock, so the hand follows the finger.
const dialNotches = 12;

/// Of a notch's angle, how far the finger must go past the last notch for
/// the next one (and back for one back): a 1/12 turn is one notch, a small
/// wobble none.
const dialNotchAt = 0.7;


/// The kg of one notch of each dial.
const bigDialKg = 10.0, fineDialKg = 2.5;

/// The weight dials and the total between them. [onTurn] gets the kg of
/// each notch (+10, −2.5); the owner adds it to the stored value, so fast
/// notches before a rebuild all count. [onType] opens the keypad.
class WeightDials extends StatelessWidget {
  const WeightDials({
    super.key,
    required this.kg,
    required this.typed,
    required this.unit,
    required this.last,
    required this.onTurn,
    required this.onType,
  });

  /// The total now (null: none yet, the dials read 0).
  final double? kg;

  /// The total was set by hand (full ink); else carried (muted, D84).
  final bool typed;

  /// The unit ("KG") and the LAST line under the total ("LAST 40").
  final String unit, last;
  final ValueChanged<double> onTurn;
  final VoidCallback onType;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final total = kg ?? 0;
    // The hands: the left one at the tens, the right one at the 2.5 kg
    // steps; 1/12 of a turn each, round and round (no wall at 150 kg). The
    // right face reads 0, 2.5, 5, 7.5 three times.
    final tens = (total / 10).floor();
    final quarters = (total / fineDialKg).round();
    return Row(
      children: [
        _Dial(
          key: const ValueKey('dial-big'),
          at: tens % dialNotches,
          hand: p.pink,
          label: '10',
          semantics: t('log.dialBig'),
          onNotch: (n) => onTurn(n * bigDialKg),
        ),
        Expanded(
          child: Pressable(
            key: const ValueKey('log-kg-value'),
            shift: 2,
            haptic: false,
            onTap: onType,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(kgText(kg), style: display(28, typed ? p.ink : p.inkSoft)),
                        const SizedBox(width: 2),
                        Text(unit, style: mono(10, typed ? p.ink : p.inkSoft)),
                      ],
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(last, key: const ValueKey('log-kg-last'), maxLines: 1, style: mono(10, p.inkSoft)),
                  ),
                ],
              ),
            ),
          ),
        ),
        _Dial(
          key: const ValueKey('dial-fine'),
          at: quarters % dialNotches,
          hand: p.lime,
          label: '2.5',
          semantics: t('log.dialFine'),
          onNotch: (n) => onTurn(n * fineDialKg),
        ),
      ],
    );
  }
}

/// One dial: a round face with [dialNotches] ticks and a hand at notch
/// [at]. A drag round it calls [onNotch] with +1 (clockwise) or −1 for
/// every 1/12 of a turn, with a haptic tick. A touch that starts on the
/// face wins the gesture at once ([_DialDrag]); a tap does nothing.
class _Dial extends StatefulWidget {
  const _Dial({
    super.key,
    required this.at,
    required this.hand,
    required this.label,
    required this.semantics,
    required this.onNotch,
  });

  final int at;
  final Color hand;
  final String label, semantics;
  final ValueChanged<int> onNotch;

  @override
  State<_Dial> createState() => _DialState();
}

class _DialState extends State<_Dial> {
  static const _centre = Offset(dialSize / 2, dialSize / 2);

  /// The angle turned since the drag began (radians, clockwise > 0), and
  /// the notches sent for it.
  double _turned = 0;
  int _sent = 0;

  /// The finger's last angle round the centre; null near the centre, where
  /// the angle jumps.
  double? _last;

  double? _angle(Offset local) {
    final r = local - _centre;
    return r.distance < dialSize * 0.12 ? null : atan2(r.dy, r.dx);
  }

  void _start(Offset local) {
    _turned = 0;
    _sent = 0;
    _last = _angle(local);
  }

  void _move(Offset local) {
    final a = _angle(local);
    final last = _last;
    _last = a;
    if (a == null || last == null) return;
    // The change, wrapped to (−π, π]: past 9 o'clock atan2 jumps from π to −π.
    var d = a - last;
    if (d > pi) d -= 2 * pi;
    if (d <= -pi) d += 2 * pi;
    _turned += d;
    final notches = _turned / (2 * pi / dialNotches);
    while (notches - _sent >= dialNotchAt) {
      _notch(1);
    }
    while (notches - _sent <= -dialNotchAt) {
      _notch(-1);
    }
  }

  void _notch(int s) {
    _sent += s;
    HapticFeedback.selectionClick();
    widget.onNotch(s);
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Semantics(
      label: widget.semantics,
      onIncrease: () => widget.onNotch(1),
      onDecrease: () => widget.onNotch(-1),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RawGestureDetector(
            behavior: HitTestBehavior.opaque,
            gestures: {
              _DialDrag: GestureRecognizerFactoryWithHandlers<_DialDrag>(
                () => _DialDrag(),
                (r) => r
                  ..onStart = ((d) => _start(d.localPosition))
                  ..onUpdate = ((d) => _move(d.localPosition)),
              ),
            },
            child: CustomPaint(
              size: const Size.square(dialSize),
              painter: _DialPainter(at: widget.at, ink: p.ink, face: Colors.white, hand: widget.hand),
            ),
          ),
          Text(widget.label, style: mono(9, p.inkSoft)),
        ],
      ),
    );
  }
}

/// A pan that wins the gesture arena on the pointer down when the touch is
/// on the round face: the card's sideways swipe (D66) and any scroll lose
/// at once. A touch in the box's corners, off the face, is a normal pan.
class _DialDrag extends PanGestureRecognizer {
  _DialDrag() : super(supportedDevices: null) {
    dragStartBehavior = DragStartBehavior.down;
  }

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    final r = event.localPosition - const Offset(dialSize / 2, dialSize / 2);
    if (r.distance <= dialSize / 2) resolvePointer(event.pointer, GestureDisposition.accepted);
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter({required this.at, required this.ink, required this.face, required this.hand});

  final int at;
  final Color ink, face, hand;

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
      ..strokeWidth = 2;
    for (var i = 0; i < dialNotches; i++) {
      final a = i * 2 * pi / dialNotches;
      final d = Offset(sin(a), -cos(a));
      // Every third tick (12, 3, 6, 9 o'clock) is longer.
      canvas.drawLine(c + d * (r - (i % 3 == 0 ? 10 : 7)), c + d * (r - 3), tick);
    }
    // The hand: a thick line to a square tip in the dial's colour.
    final a = at * 2 * pi / dialNotches;
    final d = Offset(sin(a), -cos(a));
    final tip = c + d * (r - 11);
    canvas.drawLine(c, tip, Paint()
      ..color = ink
      ..strokeWidth = 4);
    final box = Rect.fromCenter(center: tip, width: 11, height: 11);
    canvas.drawRect(box, Paint()..color = hand);
    canvas.drawRect(box, Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);
    canvas.drawCircle(c, 4, Paint()..color = ink);
  }

  @override
  bool shouldRepaint(_DialPainter old) => old.at != at || old.ink != ink || old.hand != hand || old.face != face;
}
