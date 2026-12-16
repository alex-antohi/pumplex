// CHALK slides up from the bottom (D524); with reduced motion it opens at once.

import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  flowSetUp();

  testWidgets('a tap on TAP FOR NEW EXERCISE slides CHALK up from the bottom (D524)', (t) async {
    final p = await phone(t, plan: threeDays());
    await p.open();
    await t.ensureVisible(k('today-open-chalk'));
    await t.tap(k('today-open-chalk'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 60));
    final screen = t.view.physicalSize.height / t.view.devicePixelRatio;
    // The sheet slides in as an empty shell; CHALK fills it when the slide ends.
    final early = t.getTopLeft(k('sheet-shell')).dy;
    expect(early, greaterThan(screen * 0.5), reason: 'mid-slide: still low on the screen');
    await t.pump(const Duration(milliseconds: 100));
    final later = t.getTopLeft(k('sheet-shell')).dy;
    expect(later, lessThan(early), reason: 'it keeps rising');
    await frames(t);
    final end = t.getTopLeft(k('chalk-sheet')).dy;
    expect(end, closeTo(screen * (1 - 0.82), 40));
    expect(end, lessThan(later));
  });

  testWidgets('with reduced motion CHALK is in place at once (D524)', (t) async {
    final p = await phone(t, plan: threeDays());
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await p.open();
    await t.ensureVisible(k('today-open-chalk'));
    await t.tap(k('today-open-chalk'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 20));
    final screen = t.view.physicalSize.height / t.view.devicePixelRatio;
    expect(t.getTopLeft(k('chalk-sheet')).dy, closeTo(screen * (1 - 0.82), 40));
  });
}
