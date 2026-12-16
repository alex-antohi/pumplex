// Areas open by the Highest level, and the AREA tab (progression 04; D568,
// D570, D575). The player opens the profile and its AREA tab, and swipes.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/reward_ladder.dart';
import 'package:gym_app/views/area_life.dart';

import 'support.dart';

Profile _at({String area = 'riptide', int? highest = 1, String? kept}) => Profile(
      character: paladin.character,
      classId: 'paladin',
      difficultyId: 'sweat',
      areaId: area,
      highestLevel: highest,
      keptAreaId: kept,
    );

const _ids = ['riptide', 'gainsgard', 'rustbelt', 'arcade', 'frostbite'];

Future<Phone> areaTab(WidgetTester t, Profile profile) async {
  final p = await phone(t, profile: profile);
  await p.show();
  await openProfile(t);
  await tapKey(t, 'editor-tab-2');
  await frames(t);
  return p;
}

/// A swipe to the left on the card: the next area.
Future<void> swipeNext(WidgetTester t) async {
  await t.drag(k('area-card'), const Offset(-200, 0));
  await frames(t, 30);
}

void main() {
  flowSetUp();

  testWidgets('a new character sees Riptide open and 4 areas locked', (t) async {
    final semantics = t.ensureSemantics();
    final p = await areaTab(t, _at());
    expect(p.store.openAreaIds, {'riptide'});
    expect(k('area-locked-scene'), findsNothing);
    expect(LifterFx.areaLocked.value, isFalse);
    for (final id in _ids) {
      expect(k('area-dot-$id'), findsOneWidget, reason: id);
    }
    // Each locked dot reads its level to a screen reader.
    for (final (id, name, level) in [('gainsgard', 'Gainsgard Keep', 8), ('rustbelt', 'Rustbelt Flats', 13), ('arcade', 'Arcade Underpass', 18), ('frostbite', 'Frostbite Summit', 28)]) {
      expect(areaOpenLevel(id), level);
      expect(t.getSemantics(k('area-dot-$id')).label, contains('$name, locked, level $level'), reason: id);
    }
    semantics.dispose();
  });

  testWidgets('a swipe onto a locked card shows it grey and keeps Riptide; back shows the scene again', (t) async {
    final p = await areaTab(t, _at());
    await swipeNext(t);
    expect(k('area-locked-scene'), findsOneWidget);
    expect(find.text('LEVEL 8'), findsOneWidget);
    expect(find.text('LOCKED · LEVEL 8'), findsOneWidget);
    expect(p.store.profile!.areaId, 'riptide');
    expect(LifterFx.areaLocked.value, isTrue); // the lifter is not drawn on the grey scene
    // The colour row is not on a locked card.
    expect(k('ink-natural'), findsNothing);
    await tapKey(t, 'area-dot-riptide');
    await frames(t, 30);
    expect(k('area-locked-scene'), findsNothing);
    expect(LifterFx.areaLocked.value, isFalse);
    expect(p.store.profile!.areaId, 'riptide');
    // A restart keeps Riptide.
    await p.open();
    expect(p.store.profile!.areaId, 'riptide');
  });

  testWidgets('a tap on a locked dot shows it and picks nothing', (t) async {
    final p = await areaTab(t, _at());
    await tapKey(t, 'area-dot-frostbite');
    await frames(t, 30);
    expect(find.text('LOCKED · LEVEL 28'), findsOneWidget);
    expect(p.store.profile!.areaId, 'riptide');
  });

  testWidgets('an open area is picked by a swipe, as before', (t) async {
    final p = await areaTab(t, _at(highest: 8));
    expect(p.store.openAreaIds, {'riptide', 'gainsgard'});
    await swipeNext(t);
    expect(k('area-locked-scene'), findsNothing);
    expect(p.store.profile!.areaId, 'gainsgard');
    await swipeNext(t); // Rustbelt is locked at 8
    expect(k('area-locked-scene'), findsOneWidget);
    expect(p.store.profile!.areaId, 'gainsgard');
  });

  testWidgets('the Highest level opens areas though the level now is lower', (t) async {
    final p = await areaTab(t, _at(area: 'rustbelt', highest: 13));
    expect(p.store.openAreaIds, {'riptide', 'gainsgard', 'rustbelt'});
    expect(k('area-locked-scene'), findsNothing);
    await swipeNext(t); // Arcade is locked
    expect(k('area-locked-scene'), findsOneWidget);
    expect(p.store.profile!.areaId, 'rustbelt');
  });

  testWidgets('the kept area of an old character stays open', (t) async {
    final p = await areaTab(t, _at(area: 'arcade', highest: 3, kept: 'arcade'));
    expect(p.store.openAreaIds, {'riptide', 'arcade'});
    expect(k('area-locked-scene'), findsNothing);
    expect(p.store.profile!.areaId, 'arcade');
    await tapKey(t, 'area-dot-gainsgard');
    await frames(t, 30);
    expect(k('area-locked-scene'), findsOneWidget);
    expect(p.store.profile!.areaId, 'arcade');
  });

  testWidgets('the locked card fits 360 x 780 dp in Romanian at text scale 1.6', (t) async {
    bigRomanian(t);
    final p = await areaTab(t, _at());
    await swipeNext(t);
    expect(k('area-locked-scene'), findsOneWidget);
    expect(find.text('BLOCAT · NIVEL 8'), findsOneWidget);
    expect(find.text('NIVEL 8'), findsOneWidget);
    expect(p.store.profile!.areaId, 'riptide');
    expect(t.takeException(), isNull);
  });

  testWidgets('the locked card fits 360 x 791 dp with real insets', (t) async {
    t.view.physicalSize = const Size(1080, 2373);
    t.view.devicePixelRatio = 3;
    t.view.padding = const FakeViewPadding(top: 120, bottom: 72);
    addTearDown(t.view.reset);
    final p = await phone(t, profile: _at());
    t.view.physicalSize = const Size(1080, 2373);
    t.view.padding = const FakeViewPadding(top: 120, bottom: 72);
    await p.show();
    await openProfile(t);
    await tapKey(t, 'editor-tab-2');
    await frames(t);
    await swipeNext(t);
    expect(k('area-locked-scene'), findsOneWidget);
    expect(find.text('LOCKED · LEVEL 8'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
