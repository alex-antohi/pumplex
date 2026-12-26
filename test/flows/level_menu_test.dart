// The level button, the Level menu and the profile doors (progression 05;
// D560-D565, D569, D574, D575, D578).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/model.dart';

import 'support.dart';

Profile _at({String area = 'riptide', int? highest = 1}) => Profile(
      character: paladin.character,
      classId: 'paladin',
      difficultyId: 'sweat',
      areaId: area,
      highestLevel: highest,
    );

Future<Phone> home(WidgetTester t, {int? highest = 1, String area = 'riptide'}) async {
  final p = await phone(t, profile: _at(highest: highest, area: area));
  await p.show();
  return p;
}

String _text(WidgetTester t, String key) => t.widget<Text>(k(key)).data!;

void main() {
  flowSetUp();

  testWidgets('the level button shows LVL n, the title and the XP bar; a tap opens only the Level menu', (t) async {
    final p = await home(t);
    expect(_text(t, 'level-button-lvl'), 'LVL 1');
    expect(_text(t, 'level-button-title'), 'FRESH SPAWN');
    expect(k('level-bar'), findsOneWidget);
    expect(t.getRect(k('top-level')).height, greaterThanOrEqualTo(44));
    await tapKey(t, 'top-level');
    expect(k('level-menu'), findsOneWidget);
    expect(k('body-card'), findsNothing); // the profile is not open
    expect(p.store.profile!.areaId, 'riptide');
  });

  testWidgets('the screen reader reads level, title, XP and that it opens the level menu', (t) async {
    final semantics = t.ensureSemantics();
    await home(t);
    expect(t.getSemantics(k('top-level')).label, 'Level 1, FRESH SPAWN, 0 of 25 XP. Opens the level menu.');
    semantics.dispose();
  });

  testWidgets('the ladder marks open, next and locked rows; no NEXT box (owner, 26 Dec 2026)', (t) async {
    final semantics = t.ensureSemantics();
    await home(t, highest: 5);
    await tapKey(t, 'top-level');
    expect(k('level-next'), findsNothing);
    expect(find.text('REP GOBLIN · SKY'), findsOneWidget);
    expect(t.getSemantics(k('ladder-row-6')).label, startsWith('NEXT, '));
    expect(t.getSemantics(k('ladder-row-8')).label, isNot(contains('NEXT')));
    semantics.dispose();
    // Rows: 1, 3 open; 6 next; 8 locked.
    for (final level in [1, 3, 6, 8]) {
      expect(k('ladder-row-$level'), findsOneWidget, reason: '$level');
    }
    expect(find.descendant(of: k('ladder-row-1'), matching: find.byKey(const ValueKey('ladder-area-riptide'))), findsOneWidget);
    expect(k('ladder-area-gainsgard'), findsNothing); // locked: no AREA button
    // Items have no art yet: no rows for 23, 33, 37 and 45.
    for (final level in [23, 33, 37, 45]) {
      await t.dragUntilVisible(k('ladder-row-50'), k('level-menu'), const Offset(0, -200));
      expect(k('ladder-row-$level'), findsNothing, reason: '$level');
    }
  });

  testWidgets('at the top of the ladder no row is next', (t) async {
    await home(t, highest: 50);
    await tapKey(t, 'top-level');
    expect(find.bySemanticsLabel(RegExp('^NEXT, ')), findsNothing);
    expect(_text(t, 'level-menu-title'), 'MYTHIC MEATHEAD');
  });

  testWidgets('the head shows the level now and the title of the Highest level; the rows follow the Highest level', (t) async {
    await home(t, highest: 13);
    expect(_text(t, 'level-button-lvl'), 'LVL 1');
    expect(_text(t, 'level-button-title'), 'PUMP RAIDER'); // level 10 title
    await tapKey(t, 'top-level');
    expect(_text(t, 'level-menu-lvl'), 'LVL 1');
    expect(_text(t, 'level-menu-title'), 'PUMP RAIDER');
    expect(find.text('0 / 25 XP'), findsOneWidget);
    expect(k('ladder-area-rustbelt'), findsOneWidget);
    expect(k('ladder-area-arcade'), findsNothing);
  });

  testWidgets('PROFILE opens the profile on LIFTER', (t) async {
    await home(t);
    await tapKey(t, 'top-level');
    await tapKey(t, 'level-menu-profile');
    await frames(t);
    expect(k('level-menu'), findsNothing);
    expect(k('lifter-edit-0'), findsOneWidget);
  });

  testWidgets('AREA picks that area and opens the profile on the AREA tab, on it', (t) async {
    final p = await home(t, highest: 13);
    await tapKey(t, 'top-level');
    await tapOn(t, k('ladder-area-gainsgard'));
    await frames(t, 30);
    expect(k('level-menu'), findsNothing);
    expect(k('area-card'), findsOneWidget);
    expect(p.store.profile!.areaId, 'gainsgard');
    expect(k('area-locked-scene'), findsNothing);
    await p.open(); // a restart keeps the pick
    expect(p.store.profile!.areaId, 'gainsgard');
  });

  testWidgets('a tap on a locked row does nothing', (t) async {
    final p = await home(t, highest: 5);
    await tapKey(t, 'top-level');
    await t.tap(k('ladder-row-8'));
    await frames(t);
    expect(k('level-menu'), findsOneWidget);
    expect(p.store.profile!.areaId, 'riptide');
  });

  testWidgets('the phone back closes the Level menu and opens nothing', (t) async {
    await home(t);
    await tapKey(t, 'top-level');
    await phoneBack(t);
    await frames(t);
    expect(k('level-menu'), findsNothing);
    expect(k('body-card'), findsNothing);
    expect(k('top-level'), findsOneWidget);
  });

  testWidgets('a tap outside closes the Level menu', (t) async {
    await home(t);
    await tapKey(t, 'top-level');
    await t.tapAt(const Offset(180, 60));
    await frames(t);
    expect(k('level-menu'), findsNothing);
  });

  testWidgets('the profile is a sheet over Home, with its arrow and no BACK', (t) async {
    await home(t);
    await openProfile(t);
    expect(k('profile'), findsOneWidget);
    expect(k('sheet-close'), findsOneWidget);
    expect(find.text('BACK'), findsNothing);
    expect(k('top-level'), findsOneWidget); // Home stays under the sheet
  });

  testWidgets('the Level menu and the button fit 360 x 780 dp in Romanian at text scale 1.6', (t) async {
    bigRomanian(t);
    await home(t, highest: 13);
    expect(t.takeException(), isNull);
    expect(t.getRect(k('top-level')).right, lessThanOrEqualTo(360));
    await tapKey(t, 'top-level');
    expect(k('level-menu-profile'), findsOneWidget);
    expect(t.takeException(), isNull);
    expect(t.getRect(k('level-menu')).top, greaterThanOrEqualTo(0));
    await tapOn(t, k('ladder-area-rustbelt'));
    await frames(t, 30);
    expect(k('area-card'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('the button and the menu fit 360 x 791 dp with real insets', (t) async {
    t.view.physicalSize = const Size(1080, 2373);
    t.view.devicePixelRatio = 3;
    t.view.padding = const FakeViewPadding(top: 120, bottom: 72);
    addTearDown(t.view.reset);
    await home(t, highest: 20);
    expect(t.takeException(), isNull);
    expect(t.getRect(k('top-level')).height, greaterThanOrEqualTo(44));
    await tapKey(t, 'top-level');
    expect(k('level-menu'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
