import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Opens the CHALK sheet from the Today carousel: goes to the ADD EXERCISE
/// card (the last one) and taps its button. The swipe goes round: from the
/// first Today card, one swipe right shows the last card.
Future<void> openChalkSheet(WidgetTester t) async {
  final button = find.byKey(const ValueKey('today-open-chalk'));
  Future<void> frames() async {
    for (var f = 0; f < 10; f++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  await frames();
  final first = find.byKey(const ValueKey('today-dot-0'));
  if (button.evaluate().isEmpty && first.evaluate().isNotEmpty) {
    await t.tap(first);
    await frames();
  }
  for (var i = 0; i < 30 && button.evaluate().isEmpty; i++) {
    await t.fling(find.byKey(const ValueKey('exercise-card')), const Offset(300, 0), 1000);
    await frames();
  }
  await frames();
  await t.tap(button);
  await frames();
}
