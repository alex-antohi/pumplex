import 'dart:async';

import 'package:gym_app/sound.dart';
import 'package:gym_app/views/area_life.dart';
import 'package:gym_app/views/swipe_row.dart';

/// Endless idle loops (ambient critters, breathing) never settle under
/// pumpAndSettle, so every test starts with them off. The tests of the life
/// animations (life_test.dart) switch them on.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  LifeFx.enabled = false;
  // The open set's nudge (D512) moves rows by itself: every test starts with
  // it off. The tests of the nudge (nudge_test, swipe_row_test) switch it on.
  SwipeRow.nudges = false;
  // No audio plugin in tests: sounds go nowhere (sound_test.dart records them).
  Sfx.out = _Silent();
  await testMain();
}

class _Silent implements SoundOut {
  @override
  void play(String id) {}
}
