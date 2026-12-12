// The two weight dials (D237, docs/tickets/lifting-buddy/06): like the hands
// of a clock. The left dial moves 10 kg a notch, the right one 2.5 kg
// (0 / 2.5 / 5 / 7.5; past 7.5 it wraps into the left dial). The total
// shows big between them, LAST under it; a tap on the total opens the
// keypad (D101). Only a drag turns a dial: a tap does nothing.

import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../i18n.dart';
import '../pumplex.dart';
import 'set_log.dart' show kgText;

/// The size of a dial, in dp.
const dialSize = 61.0;

/// How far a finger goes up or down on a dial for one notch, in dp.
const dialNotchArc = 18.0;

/// The notches of the left dial (its face: 0 to 150 kg) and the right one.
const bigDialNotches = 16, fineDialNotches = 4;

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
    // The hands: the left one at the tens (round and round, no wall at
    // 150 kg), the right one at the rest (0, 2.5, 5, 7.5).
    final tens = (total / 10).floor();
    final rest = ((total - tens * 10) / fineDialKg).round() % fineDialNotches;
    return Row(
      children: [
        _Dial(
          key: const ValueKey('dial-big'),
          notches: bigDialNotches,
          at: tens % bigDialNotches,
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
          notches: fineDialNotches,
          at: rest,
          hand: p.lime,
          label: '2.5',
          semantics: t('log.dialFine'),
          onNotch: (n) => onTurn(n * fineDialKg),
        ),
      ],
    );
  }
}

/// One dial: a round face with [notches] ticks and a hand at notch [at].
/// A drag up on it calls [onNotch] with +1 (the hand turns clockwise), a
/// drag down with −1, for every [dialNotchArc] dp, with a haptic tick. Only
/// up and down: a sideways swipe stays the card swipe (D66). A tap does nothing.
class _Dial extends StatefulWidget {
  const _Dial({
    super.key,
    required this.notches,
    required this.at,
    required this.hand,
    required this.label,
    required this.semantics,
    required this.onNotch,
  });

  final int notches, at;
  final Color hand;
  final String label, semantics;
  final ValueChanged<int> onNotch;

  @override
  State<_Dial> createState() => _DialState();
}

class _DialState extends State<_Dial> {
  /// The distance moved up (minus down) and not yet a notch.
  double _arc = 0;

  void _move(double up) {
    _arc += up;
    while (_arc.abs() >= dialNotchArc) {
      final s = _arc.sign.toInt();
      _arc -= s * dialNotchArc;
      HapticFeedback.selectionClick();
      widget.onNotch(s);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Semantics(
      label: widget.semantics,
      onIncrease: () => widget.onNotch(1),
      onDecrease: () => widget.onNotch(-1),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        dragStartBehavior: DragStartBehavior.down,
        onVerticalDragStart: (_) => _arc = 0,
        onVerticalDragUpdate: (d) => _move(-(d.primaryDelta ?? 0)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomPaint(
              size: const Size.square(dialSize),
              painter: _DialPainter(notches: widget.notches, at: widget.at, ink: p.ink, face: Colors.white, hand: widget.hand),
            ),
            Text(widget.label, style: mono(9, p.inkSoft)),
          ],
        ),
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter({required this.notches, required this.at, required this.ink, required this.face, required this.hand});

  final int notches, at;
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
    for (var i = 0; i < notches; i++) {
      final a = i * 2 * pi / notches;
      final d = Offset(sin(a), -cos(a));
      canvas.drawLine(c + d * (r - 7), c + d * (r - 3), tick);
    }
    // The hand: a thick line to a square tip in the dial's colour.
    final a = at * 2 * pi / notches;
    final d = Offset(sin(a), -cos(a));
    final tip = c + d * (r - 9);
    canvas.drawLine(c, tip, Paint()
      ..color = ink
      ..strokeWidth = 4);
    final box = Rect.fromCenter(center: tip, width: 9, height: 9);
    canvas.drawRect(box, Paint()..color = hand);
    canvas.drawRect(box, Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);
    canvas.drawCircle(c, 3.5, Paint()..color = ink);
  }

  @override
  bool shouldRepaint(_DialPainter old) => old.at != at || old.notches != notches || old.ink != ink || old.hand != hand || old.face != face;
}
