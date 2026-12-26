// Every popup opens the same way: it slides up while it fades in. A heavy
// sheet (CHALK) shows its shell first and builds its content when the slide
// is done, so a slow first build cannot swallow the slide.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'flows/support.dart';

void main() {
  flowSetUp();

  testWidgets('CHALK slides in, then builds its list', (t) async {
    final p = await phone(t);
    await p.open();
    final button = find.byKey(const ValueKey('today-open-chalk'));
    await t.ensureVisible(button);
    await t.pump(const Duration(milliseconds: 100));
    await t.tap(button);
    await t.pump();
    await t.pump(const Duration(milliseconds: 60));
    expect(find.byKey(const ValueKey('chalk-results-view')), findsNothing, reason: 'sliding: the list is not built yet');
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const ValueKey('chalk-results-view')), findsOneWidget);
  });
}
