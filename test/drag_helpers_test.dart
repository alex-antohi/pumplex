// The long press, move and release of the flow tests (test/flows/support.dart),
// on a plain widget: the Home has nothing to lift yet.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'flows/support.dart';

void main() {
  testWidgets('a long press lifts, the move goes in steps, the release drops there', (t) async {
    final seen = <String>[];
    var moves = 0;
    Offset? at;
    await t.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: Align(
        alignment: Alignment.topLeft,
        child: GestureDetector(
          key: const ValueKey('box'),
          onLongPressStart: (_) => seen.add('lift'),
          onLongPressMoveUpdate: (d) {
            moves++;
            at = d.globalPosition;
          },
          onLongPressEnd: (_) => seen.add('drop'),
          child: const SizedBox(width: 100, height: 100, child: ColoredBox(color: Color(0xFF000000))),
        ),
      ),
    ));
    await longPressDrag(t, k('box'), const Offset(200, 300));
    expect(seen, ['lift', 'drop']);
    expect(moves, 10);
    expect(at, const Offset(200, 300));
  });
}
