import 'dart:async';

import 'package:gym_app/sound.dart';
import 'package:gym_app/views/area_life.dart';

/// Endless idle loops (ambient critters, breathing) never settle under
/// pumpAndSettle, so every test starts with them off. The tests of the life
/// animations (life_test.dart) switch them on.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  LifeFx.enabled = false;
  // No audio plugin in tests: sounds go nowhere (sound_test.dart records them).
  Sfx.out = _Silent();
  await testMain();
}

class _Silent implements SoundOut {
  @override
  void play(String id) {}
}
