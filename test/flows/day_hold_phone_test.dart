// The hold on the day name on a real phone (owner, build 2031): Android's
// touch slop is about 8 dp, a thumb jitters, and the hold must still lift.

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  flowSetUp();

  for (final where in const ['text', 'edge-left', 'right']) {
    for (final jitter in const [0.0, 3.0, 6.0]) {
      testWidgets('phone slop 8 dp, hold on the name ($where), jitter $jitter dp: the day lifts', (t) async {
        final p = await phone(t, plan: threeDays());
        t.view.physicalSize = const Size(1080, 780 * 3);
        t.view.padding = const FakeViewPadding(top: 108, bottom: 72);
        t.view.viewPadding = const FakeViewPadding(top: 108, bottom: 72);
        t.view.gestureSettings = const ui.GestureSettings(physicalTouchSlop: 24);
        addTearDown(t.view.resetGestureSettings);
        await p.open();
        await frames(t);
        final r = t.getRect(k('day-edit'));
        final text = t.getRect(k('day-title'));
        final at = switch (where) {
          'text' => text.center,
          'edge-left' => Offset(r.left + 2, r.center.dy),
          _ => Offset(r.right - 10, r.center.dy),
        };
        final thumb = await t.startGesture(at);
        for (var i = 0; i < 12; i++) {
          await thumb.moveTo(at + Offset(i.isEven ? jitter : -jitter, i % 3 == 0 ? jitter : 0));
          await t.pump(const Duration(milliseconds: 50));
        }
        expect(k('day-rows'), findsOneWidget, reason: 'the day rows show');
        expect(k('lift-float'), findsOneWidget);
        await thumb.up();
        await frames(t);
      });
    }
  }
}
