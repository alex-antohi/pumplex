import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/i18n.dart';
import 'package:gym_app/game/content.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/sprite.dart';
import 'level_door.dart';

const _profile = Profile(
  character: Character(sex: 'female', height: 80, muscle: 100, fat: 0),
  classId: 'paladin',
  difficultyId: 'sweat',
  areaId: 'gainsgard',
);

Future<LogStore> _store({bool setUp = false}) async {
  SharedPreferences.setMockInitialValues({
    if (setUp) 'profile_v1': jsonEncode(_profile.toJson()),
  });
  final prefs = await SharedPreferences.getInstance();
  return LogStore(prefs, clock: () => DateTime(2026, 11, 21, 10));
}

void _phone(WidgetTester t) {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 2.75;
  t.view.padding = const FakeViewPadding(top: 110, bottom: 146);
  addTearDown(t.view.reset);
}

Future<void> _frames(WidgetTester t, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// The class screen: the class card with the lifter inside takes the room (no
/// difficulty card), the dots under the card.
void _checkClassScreen(WidgetTester t, {String key = 'class-card'}) {
  expect(find.byKey(const ValueKey('difficulty-card')), findsNothing);
  expect(find.byKey(const ValueKey('slider-DIFFICULTY')), findsNothing);
  final card = t.getRect(find.byKey(ValueKey(key)));
  final dot = t.getRect(find.byKey(const ValueKey('class-dot-paladin')));
  expect(dot.top, greaterThanOrEqualTo(card.bottom));
  // The lifter the shell draws stands inside the card.
  final lifters = t.widgetList(find.byType(CharacterSprite)).map((w) => t.getRect(find.byWidget(w)));
  expect(lifters.any((r) => card.inflate(1).contains(r.topLeft) && card.inflate(1).contains(r.bottomRight)), isTrue,
      reason: '$lifters in $card');
  // Name and equipment only.
  final cls = classById('paladin');
  expect(find.text(cls.equipment.toUpperCase()), findsOneWidget);
  final texts = find.descendant(of: find.byKey(ValueKey(key)), matching: find.byType(Text));
  final shown = {for (final w in t.widgetList<Text>(texts)) w.data};
  if (key == 'class-card') {
    expect(shown, {cls.name.toUpperCase(), cls.equipment.toUpperCase()});
  } else {
    // The setup screen's swipe area also holds the sex buttons' and EDIT FACE's texts.
    expect(shown, containsAll({cls.name.toUpperCase(), cls.equipment.toUpperCase()}));
  }
}

void main() {
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() {
    exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync());
  });

  testWidgets('first setup: the class swipe on the lifter, the name and gear under it, then the dots', (t) async {
    _phone(t);
    final store = await _store();
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    await t.tap(find.byKey(const ValueKey('need-plan-yes'))); await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.byKey(const ValueKey('class-dot-paladin')));
    await _frames(t, 10);
    _checkClassScreen(t, key: 'class-swipe');
    expect(find.byKey(const ValueKey('class-card')), findsNothing, reason: 'no class card on the setup screen');
    // The lifter swipes to the next class.
    await t.fling(find.byKey(const ValueKey('class-swipe')), const Offset(-300, 0), 1000);
    await _frames(t, 10);
    expect(find.text(classById('cablemancer').name.toUpperCase()), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('first setup: the two arrows beside the class name give the next and the previous class, round and round', (t) async {
    _phone(t);
    final store = await _store();
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    final first = gameClasses.first, last = gameClasses.last;
    expect(find.text(first.name.toUpperCase()), findsOneWidget);
    // The arrows are 48 dp tap areas at the two ends of the name, and do not cover it.
    final prev = t.getRect(find.byKey(const ValueKey('class-prev'))), next = t.getRect(find.byKey(const ValueKey('class-next')));
    final name = t.getRect(find.text(first.name.toUpperCase()));
    expect(prev.size, const Size(48, 48));
    expect(next.size, const Size(48, 48));
    expect(prev.right, lessThanOrEqualTo(name.left));
    expect(next.left, greaterThanOrEqualTo(name.right));
    await t.tap(find.byKey(const ValueKey('class-next')));
    await _frames(t, 10);
    expect(find.text(gameClasses[1].name.toUpperCase()), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('class-prev')));
    await _frames(t, 10);
    expect(find.text(first.name.toUpperCase()), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('class-prev')));
    await _frames(t, 10);
    expect(find.text(last.name.toUpperCase()), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('profile: the LIFTER tab is the setup screen without its buttons, under the tabs', (t) async {
    _phone(t);
    final store = await _store(setUp: true);
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    await openProfileDoor(t);
    await _frames(t, 20);
    // LIFTER is the first tab and the one shown: the class swipe, no card.
    expect(find.byKey(const ValueKey('editor-tab-3')), findsNothing, reason: 'three tabs');
    expect(t.getSize(find.byKey(const ValueKey('editor-tab-0'))).height, greaterThanOrEqualTo(48));
    expect(find.byKey(const ValueKey('class-card')), findsNothing);
    expect(find.byKey(const ValueKey('body-card')), findsNothing);
    expect(find.byKey(const ValueKey('need-plan-yes')), findsNothing);
    expect(find.text(I18n.instance.t('nav.go')), findsNothing);
    expect(find.byKey(const ValueKey('setup-language')), findsNothing);
    _checkClassScreen(t, key: 'class-swipe');
    // A page dot's tap box is at least 48 dp high... in the sheet it is the setup's dot row.
    expect(find.byKey(const ValueKey('class-dot-paladin')), findsOneWidget);
    // The class swipe saves at once.
    await t.fling(find.byKey(const ValueKey('class-swipe')), const Offset(-300, 0), 1000);
    await _frames(t, 10);
    expect(store.profile!.classId, isNot('paladin'));
    await t.tap(find.byKey(const ValueKey('editor-tab-1')));
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('area-dot-riptide')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('lifter editor: DONE closes the head panel', (t) async {
    _phone(t);
    final store = await _store(setUp: true);
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    await openProfileDoor(t);
    await _frames(t, 20);
    await t.tap(find.byKey(const ValueKey('creator-head')));
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('head-back')), findsOneWidget);
    expect(find.byKey(const ValueKey('head-outline')), findsNothing);
    await t.tap(find.byKey(const ValueKey('head-back')));
    await _frames(t, 20);
    expect(find.byKey(const ValueKey('head-back')), findsNothing);
    expect(find.byKey(const ValueKey('head-outline')), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
