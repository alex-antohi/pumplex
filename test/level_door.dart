// The door to the profile (progression 05, D562): the level button opens the
// Level menu, and PROFILE in it opens the profile on LIFTER.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _frames(WidgetTester t, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// Opens the Level menu from the level button.
Future<void> openLevelMenu(WidgetTester t) async {
  await t.tap(find.byKey(const ValueKey('top-level')));
  await _frames(t);
}

/// Opens the profile on BODY: the level button, then PROFILE.
Future<void> openProfileDoor(WidgetTester t) async {
  await openLevelMenu(t);
  await t.tap(find.byKey(const ValueKey('level-menu-profile')));
  await _frames(t);
}
