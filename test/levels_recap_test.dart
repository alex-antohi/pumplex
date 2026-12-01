// D96 level titles up to level 50, the level-up subtitle, and the D97 recap card.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/content.dart';
import 'fixtures/started.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/store.dart';

const _profile = Profile(
  character: Character(sex: 'female', height: 80, muscle: 100, fat: 0),
  classId: 'paladin',
  difficultyId: 'sweat',
  areaId: 'gainsgard',
);

Future<void> _frames(WidgetTester t, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  test('levelTitle: the highest entry at or under the level; isTitleLevel marks the entries', () {
    expect(levelTitleLevels, [1, 3, 6, 10, 15, 20, 25, 30, 40, 50]);
    expect(levelTitle(1), 'Fresh Spawn');
    expect(levelTitle(2), 'Fresh Spawn');
    expect(levelTitle(3), 'Sweat Rookie');
    expect(levelTitle(5), 'Sweat Rookie');
    expect(levelTitle(6), 'Rep Goblin');
    expect(levelTitle(25), 'Rack Tyrant');
    expect(levelTitle(30), 'Chalk Baron');
    expect(levelTitle(40), 'Gravity Bully');
    expect(levelTitle(49), 'Gravity Bully');
    expect(levelTitle(50), 'Mythic Meathead');
    expect(levelTitle(99), 'Mythic Meathead');
    expect([for (var l = 1; l <= 60; l++) if (isTitleLevel(l)) l], levelTitleLevels);
    // Both languages have all ten titles and the new keys.
    for (final lang in I18n.languages) {
      final m = jsonDecode(langFiles[lang]!) as Map;
      for (var i = 1; i <= 10; i++) {
        expect(m.containsKey('title.$i'), isTrue, reason: '$lang title.$i');
      }
      for (final k in ['level.newTitle', 'recap.title', 'recap.line', 'recap.crit']) {
        expect(m.containsKey(k), isTrue, reason: '$lang $k');
      }
    }
  });

  test('the level-up subtitle: a title level names the title, other levels a joke line', () {
    expect(t('level.newTitle', {'title': levelTitle(10)}), 'NEW TITLE: Pump Raider');
    expect(isTitleLevel(10), isTrue);
    expect(isTitleLevel(11), isFalse);
    expect(levelUpLines[11 % 5], t('levelup.2'));
  });

  group('recap card', () {
    var now = DateTime(2026, 11, 21, 10);

    Future<(LogStore, SharedPreferences)> pastDayStore() async {
      now = DateTime(2026, 11, 21, 10);
      SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile.toJson())});
      final prefs = await SharedPreferences.getInstance();
      final store = LogStore(prefs, clock: () => now);
      final id = store.variantFor(store.chalkCards(const {}).first).id;
      logSet(store, id);
      logSet(store, id);
      logSet(store, id);
      store.finishWorkout();
      now = DateTime(2026, 11, 23, 9); // two days later
      return (LogStore(prefs, clock: () => now), prefs);
    }

    void phone(WidgetTester t) {
      t.view.physicalSize = const Size(1080, 2340);
      t.view.devicePixelRatio = 2.75;
      addTearDown(t.view.reset);
    }

    testWidgets('shows the last day once; a tap closes it; not again on the next start', (t) async {
      phone(t);
      final (store, prefs) = await pastDayStore();
      expect(store.recapSession?.date, '2026-11-21');
      await t.pumpWidget(GymApp(store: store));
      await _frames(t);
      expect(find.byKey(const ValueKey('intro-card')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const ValueKey('intro-card')), matching: find.text('LAST TIME')), findsOneWidget);
      expect(find.textContaining('3 SETS'), findsOneWidget);
      expect(prefs.getString(LogStore.recapSeenKey), store.history.first.id); // the session id (D150)
      await t.tap(find.byKey(const ValueKey('intro-card')));
      await _frames(t);
      expect(find.byKey(const ValueKey('intro-card')), findsNothing);
      // A new start with the same phone data: no card.
      await t.pumpWidget(const SizedBox());
      final again = LogStore(prefs, clock: () => now);
      expect(again.recapSession, isNull);
      await t.pumpWidget(GymApp(store: again));
      await _frames(t);
      expect(find.byKey(const ValueKey('intro-card')), findsNothing);
    });

    testWidgets('closes by itself after 4 s', (t) async {
      phone(t);
      final (store, _) = await pastDayStore();
      await t.pumpWidget(GymApp(store: store));
      await _frames(t, 40); // 2 s
      expect(find.byKey(const ValueKey('intro-card')), findsOneWidget);
      await _frames(t, 50); // 4.5 s
      expect(find.byKey(const ValueKey('intro-card')), findsNothing);
    });

    testWidgets('no recap when today already has sets', (t) async {
      final (store, _) = await pastDayStore();
      logSet(store, store.variantFor(store.chalkCards(const {}).first).id);
      expect(store.recapSession, isNull);
    });
  });
}
