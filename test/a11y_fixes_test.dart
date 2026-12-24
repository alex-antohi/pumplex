// The accessibility audit of 24 Dec 2026: what a screen reader gets on the
// profile tabs, the head editor, the body sliders, the set rows and the
// keypad; text at twice the size is not cut; the logo stands still when the
// phone removes animations; the quiet marks have enough contrast.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/pumplex.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/set_log.dart';
import 'package:gym_app/views/set_rows.dart';
import 'fixtures/started.dart';
import 'level_door.dart';

const _profile = Profile(
  character: Character(sex: 'female', height: 80, muscle: 100, fat: 0),
  classId: 'paladin',
  difficultyId: 'sweat',
  areaId: 'gainsgard',
);

Finder _k(String key) => find.byKey(ValueKey(key));

Future<void> _frames(WidgetTester t, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

void _phone(WidgetTester t, [double scale = 1]) {
  t.view.physicalSize = const Size(1080, 2372);
  t.view.devicePixelRatio = 3;
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
}

Future<LogStore> _store({bool setUp = true}) async {
  SharedPreferences.setMockInitialValues({if (setUp) 'profile_v1': jsonEncode(_profile.toJson())});
  return LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
}

SemanticsData _data(WidgetTester t, Finder f) => t.getSemantics(f).getSemanticsData();

/// The names of the custom actions of the node at [f].
Map<String, int> _actions(WidgetTester t, Finder f) =>
    {for (final id in _data(t, f).customSemanticsActionIds ?? const <int>[]) CustomSemanticsAction.getAction(id)!.label!: id};

void main() {
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  testWidgets('profile: a screen reader can tap the tabs and an open area colour', (t) async {
    final h = t.ensureSemantics();
    _phone(t);
    await t.pumpWidget(GymApp(store: await _store()));
    await _frames(t);
    await openProfileDoor(t);
    await _frames(t);
    for (var i = 0; i < 3; i++) {
      expect(_data(t, _k('editor-tab-$i')).hasAction(SemanticsAction.tap), isTrue, reason: 'tab $i');
    }
    t.semantics.tap(find.semantics.byLabel('AREA').first);
    await _frames(t, 30);
    expect(_data(t, _k('editor-tab-1')).flagsCollection.isSelected, isTrue);
    expect(_data(t, _k('ink-natural')).hasAction(SemanticsAction.tap), isTrue);
    expect(_data(t, _k('ink-sky')).hasAction(SemanticsAction.tap), isFalse, reason: 'locked');
    // The logo is one text for a screen reader, not three.
    expect(find.bySemanticsLabel('PUMPLEX'), findsOneWidget);
    h.dispose();
  });

  testWidgets('setup: the sliders say their name and value; the head editor has actions for the swipes', (t) async {
    final h = t.ensureSemantics();
    _phone(t);
    await t.pumpWidget(GymApp(store: await _store(setUp: false)));
    await _frames(t);
    final weight = _data(t, _k('slider-WEIGHT')), height = _data(t, _k('slider-HEIGHT'));
    expect((weight.label, weight.value), ('WEIGHT', '125 kg'));
    expect((height.label, height.value), ('HEIGHT', '1.75 m'));
    expect(_data(t, _k('slider-MUSCLE')).label, 'MUSCLE');

    await t.tap(_k('creator-head'));
    await _frames(t, 30);
    t.semantics.tap(find.semantics.byLabel('HAIR').last);
    await _frames(t, 20);
    final chip = _k('head-chip-hair');
    final before = _data(t, chip).value;
    expect(_actions(t, chip).keys, containsAll(['Next style', 'Previous style', 'Next colour', 'Previous colour']));
    Future<void> act(String name) async {
      final node = t.getSemantics(chip);
      node.owner!.performAction(node.id, SemanticsAction.customAction, _actions(t, chip)[name]);
      await _frames(t, 12);
    }

    await act('Next style');
    final style = _data(t, chip).value;
    expect(style, isNot(before));
    await act('Next colour');
    expect(_data(t, chip).value, isNot(style));
    await act('Previous colour');
    await act('Previous style');
    expect(_data(t, chip).value, before);
    // The skin has one swipe: its colour.
    t.semantics.tap(find.semantics.byLabel('SKIN').last);
    await _frames(t, 20);
    expect(_actions(t, _k('head-chip-skin')).keys, unorderedEquals(['Next colour', 'Previous colour']));
    h.dispose();
  });

  testWidgets('a set row: its boxes and check are named, no "—" is said', (t) async {
    final h = t.ensureSemantics();
    final store = await _store();
    final id = exerciseCatalog.all.firstWhere((e) => e.equipment == 'barbell' && e.category != 'cardio').id;
    addCard(store, id);
    Future<void> pump() => t.pumpWidget(MaterialApp(
          theme: pumplexTheme(),
          home: Scaffold(body: SetLadder(key: UniqueKey(), rows: setRowsOf(store, id), onBox: (_, _) {}, onCheck: (_) {}, onRow: (_) {})),
        ));
    await pump();
    expect(t.getSemantics(_k('set-row-0')).label, 'Set 1, no weight, 8 reps, not logged');
    expect(_data(t, _k('set-kg-0')).value, 'no weight');
    store.setNextSetLog(id, kg: 60, reps: 8);
    await pump();
    expect(t.getSemantics(_k('set-row-0')).label, 'Set 1, 60 kg, 8 reps, not logged');
    final kg = _data(t, _k('set-kg-0')), reps = _data(t, _k('set-reps-0'));
    expect((kg.label, kg.value), ('Weight', '60 kg'));
    expect((reps.label, reps.value), ('Reps', '8 reps'));
    expect(kg.hasAction(SemanticsAction.tap), isTrue);
    expect(t.getSemantics(_k('set-check-0')).label, 'Log set 1');
    // Every stop with a tap has a name.
    void walk(SemanticsNode n) {
      final d = n.getSemanticsData();
      if (d.hasAction(SemanticsAction.tap)) expect(d.label, isNotEmpty);
      n.visitChildren((c) {
        walk(c);
        return true;
      });
    }

    walk(t.getSemantics(_k('set-row-0')));
    h.dispose();
  });

  testWidgets('the keypad: its keys are buttons, the number is read after a key; nothing is cut at 2x', (t) async {
    final h = t.ensureSemantics();
    _phone(t, 2);
    I18n.instance.useJson(langFiles, lang: 'ro');
    await t.pumpWidget(MaterialApp(
      theme: pumplexTheme(),
      home: const Scaffold(body: Align(alignment: Alignment.bottomCenter, child: ArcadeKeypad(start: '60', decimal: true, unit: 'KG'))),
    ));
    final value = find.semantics.byLabel('60 kg');
    expect(value, findsOne);
    expect(value.evaluate().single.getSemanticsData().flagsCollection.isLiveRegion, isTrue);
    expect(_data(t, _k('pad-7')).flagsCollection.isButton, isTrue);
    expect(_data(t, _k('pad-del')).label, 'Șterge');
    await t.tap(_k('pad-7'));
    await t.pump();
    expect(find.semantics.byLabel('7 kg'), findsOne);
    await t.tap(_k('pad-del'));
    await t.pump();
    expect(find.semantics.byLabel('gol kg'), findsOne);
    // The drawn word is inside its key.
    final key = t.getRect(_k('pad-del')), word = t.getRect(find.text('ȘTERGE'));
    expect(key.contains(word.topLeft) && key.contains(word.bottomRight - const Offset(0.1, 0.1)), isTrue, reason: '$word in $key');
    expect(t.getRect(_k('pad-unit')).bottom, lessThanOrEqualTo(t.getRect(_k('pad-1')).top));
    h.dispose();
  });

  testWidgets('Romanian, font x2: the head editor chips do not overflow', (t) async {
    I18n.instance.useJson(langFiles, lang: 'ro');
    _phone(t, 2);
    await t.pumpWidget(GymApp(store: await _store(setUp: false)));
    await _frames(t);
    await t.tap(_k('creator-head'));
    await _frames(t, 30);
    await t.tap(_k('head-chip-hair'));
    await _frames(t, 20);
    expect(t.takeException(), isNull);
  });

  testWidgets('the logo stands still when the phone removes animations', (t) async {
    Widget app(bool still) => MaterialApp(
          theme: pumplexTheme(),
          home: MediaQuery(data: MediaQueryData(disableAnimations: still), child: const MegaText('PUMPLEX')),
        );
    await t.pumpWidget(app(false));
    await t.pump(const Duration(seconds: 1));
    expect(t.binding.hasScheduledFrame, isTrue);
    await t.pumpWidget(app(true));
    await t.pumpAndSettle();
    expect(t.binding.hasScheduledFrame, isFalse);
    await t.pumpWidget(app(false));
    await t.pump(const Duration(seconds: 1));
    expect(t.binding.hasScheduledFrame, isTrue, reason: 'it slides again');
  });

  test('contrast: the unlogged check 3:1, a placeholder 4.5:1', () {
    const p = Pal.dark;
    expect(contrastRatio(Color.alphaBlend(p.inkFaint, p.panel), p.panel), greaterThanOrEqualTo(3));
    expect(contrastRatio(Color.alphaBlend(p.chalkFaint, kNight), kNight), greaterThanOrEqualTo(4.5));
  });
}
