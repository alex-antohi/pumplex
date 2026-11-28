import 'dart:async';

import 'package:gym_app/views/area_life.dart';

/// Endless idle loops (ambient critters, breathing) never settle under
/// pumpAndSettle, so every test starts with them off. The tests of the life
/// animations (life_test.dart) switch them on.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  LifeFx.enabled = false;
  await testMain();
}
