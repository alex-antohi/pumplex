// The body sliders: HEIGHT (1 cm) and WEIGHT (1 kg) move freely, so a player
// can set their own (D224); MUSCLE snaps to the five stops the lifter art has,
// like the difficulty slider (D223). The first setup has no WEIGHT (D401).

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/rules.dart';
import 'package:gym_app/i18n.dart' as i18n;
import 'package:gym_app/main.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/setup.dart';
import 'package:gym_app/views/sprite.dart';
import 'fixtures/started.dart';
import 'level_door.dart';

Profile _profile(Character c) => Profile(character: c, classId: 'paladin', difficultyId: 'sweat', areaId: 'gainsgard');

Future<void> _frames(WidgetTester t, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// The real fonts: the test font is much wider than Space Mono.
Future<void> _loadFonts() async {
  Future<ByteData> font(String file) async => ByteData.sublistView(File('assets/fonts/$file').readAsBytesSync());
  await (FontLoader('Anton')..addFont(font('Anton-Regular.ttf'))).load();
  await (FontLoader('Space Mono')
        ..addFont(font('SpaceMono-Regular.ttf'))
        ..addFont(font('SpaceMono-Bold.ttf')))
      .load();
}

void _phone(WidgetTester t) {
  t.view.physicalSize = const Size(360 * 3, 1400 * 3);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
}

Future<LogStore> _store(Character? c) async {
  SharedPreferences.setMockInitialValues({if (c != null) 'profile_v1': jsonEncode(_profile(c).toJson())});
  final prefs = await SharedPreferences.getInstance();
  return LogStore(prefs, clock: () => DateTime(2026, 11, 21, 10));
}

Future<void> _openSetup(WidgetTester t) async {
  await t.pumpWidget(GymApp(store: await _store(null)));
  await _frames(t);
  expect(find.byType(SetupView), findsOneWidget);
  expect(find.byKey(const ValueKey('body-card')), findsNothing, reason: 'the setup has no card');
}

Future<void> _openEdit(WidgetTester t, Character c) async {
  final store = await _store(c);
  startWorkout(store, [for (final g in store.chalkCards(const {}).take(3)) store.variantFor(g).id]);
  await t.pumpWidget(GymApp(store: store));
  await _frames(t);
  await openProfileDoor(t);
  await _frames(t);
  expect(find.byKey(const ValueKey('body-card')), findsOneWidget);
}

Finder _slider(String id) => find.byKey(ValueKey('slider-$id'));
Character _char(WidgetTester t) => find.byType(SetupView).evaluate().isNotEmpty
    ? t.widget<SetupView>(find.byType(SetupView)).character
    : t.widget<CreateView>(find.byType(CreateView)).character;

/// Taps [id] at [frac] (0..1) of its track: the track is inset by the overlay radius (24 dp).
Future<void> _tapAt(WidgetTester t, String id, double frac) async {
  final r = t.getRect(_slider(id));
  await t.tapAt(Offset(r.left + 24 + frac * (r.width - 48), r.center.dy));
  await _frames(t, 4);
}

String _theme(WidgetTester t, String id) {
  final data = t.widget<SliderTheme>(find.ancestor(of: _slider(id), matching: find.byType(SliderTheme)).first).data;
  return data.tickMarkShape.runtimeType.toString();
}

/// The sliders of a flow: WEIGHT is in the profile BODY tab only (D401).
List<String> _ids(bool edit) => ['HEIGHT', 'WEIGHT', 'MUSCLE'];

void main() {
  final langFiles = {for (final l in i18n.I18n.languages) l: File(i18n.I18n.asset(l)).readAsStringSync()};
  setUpAll(_loadFonts);
  setUp(() => i18n.I18n.instance.useJson(langFiles));

  for (final edit in [false, true]) {
    final flow = edit ? 'profile BODY tab' : 'first setup';

    testWidgets('$flow: HEIGHT in 1 cm, ${edit ? 'WEIGHT in 1 kg, ' : 'no WEIGHT, '} MUSCLE in the 5 stops with marks; 48 dp high', (t) async {
      _phone(t);
      edit ? await _openEdit(t, const Character()) : await _openSetup(t);
      final want = {'HEIGHT': (0.0, 100.0, 50), 'WEIGHT': (50.0, 200.0, 150), 'MUSCLE': (0.0, 100.0, 4)};
      expect(_slider('WEIGHT'), findsOneWidget);
      for (final id in _ids(edit)) {
        final s = t.widget<Slider>(_slider(id));
        expect((s.min, s.max, s.divisions), want[id], reason: id);
        expect(t.getSize(_slider(id)).height, 48, reason: id);
      }
      expect(_theme(t, 'MUSCLE'), '_StopMarks');
      expect(_theme(t, 'HEIGHT'), isNot('_StopMarks'));
      expect(_theme(t, 'WEIGHT'), isNot('_StopMarks'));
    });

    testWidgets('$flow: HEIGHT${edit ? ' and WEIGHT take' : ' takes'} in-between values, MUSCLE only stops', (t) async {
      _phone(t);
      edit ? await _openEdit(t, const Character()) : await _openSetup(t);
      String text(String k) => t.widget<Text>(find.byKey(ValueKey(k))).data!;
      final heights = <int>{}, kgs = <int>{};
      for (final frac in [0.0, 0.13, 0.37, 0.52, 0.61, 0.88, 1.0]) {
        await _tapAt(t, 'HEIGHT', frac);
        await _tapAt(t, 'WEIGHT', frac);
        final c = _char(t);
        expect(c.height.isEven, isTrue, reason: 'whole cm at $frac');
        expect((c.height - frac * 100).abs(), lessThanOrEqualTo(2), reason: 'height at $frac');
        {
          expect((c.weight - (50 + frac * 150)).abs(), lessThanOrEqualTo(1.5), reason: 'kg at $frac');
          expect(c.bodyKg, c.weight);
          expect(c.fat, fatFor(c.weight));
          expect(text('value-WEIGHT'), i18n.t('body.weightValue', {'kg': c.weight}));
          kgs.add(c.weight);
        }
        expect(text('value-HEIGHT'), i18n.t('body.heightValue', {'m': i18n.decimal(heightMetres(c.height), 2)}));
        heights.add(c.height);
      }
      expect(heights.length, 7);
      expect(kgs.length, 7);
      expect(heights.difference(spriteStops.toSet()), isNotEmpty);
      for (final (frac, stop) in [(0.0, 0), (0.1, 0), (0.2, 25), (0.4, 50), (0.6, 50), (0.8, 75), (0.9, 100)]) {
        await _tapAt(t, 'MUSCLE', frac);
        expect(_char(t).muscle, stop, reason: 'MUSCLE at $frac');
      }
      expect(find.byKey(const ValueKey('value-MUSCLE')), findsNothing);
    });

    testWidgets('$flow: a MUSCLE drag ends on a stop; drags reach the ends', (t) async {
      _phone(t);
      edit ? await _openEdit(t, const Character()) : await _openSetup(t);
      await t.drag(_slider('MUSCLE'), const Offset(97, 0));
      await _frames(t, 4);
      expect(spriteStops, contains(_char(t).muscle));
      for (final id in _ids(edit)) {
        await t.drag(_slider(id), const Offset(-400, 0));
        await _frames(t, 4);
      }
      expect([_char(t).height, _char(t).weight, _char(t).muscle], [0, 50, 0]);
      for (final id in _ids(edit)) {
        await t.drag(_slider(id), const Offset(400, 0));
        await _frames(t, 4);
      }
      expect([_char(t).height, _char(t).weight, _char(t).muscle], [100, 200, 100]);
    });
  }

  test('the lifter changes at every MUSCLE step and at the nearest fat and height stop', () {
    for (final female in [false, true]) {
      final fat = [for (final s in spriteStops) spriteCell(Character(sex: female ? 'female' : 'male', fat: s))];
      final muscle = [for (final s in spriteStops) spriteCell(Character(sex: female ? 'female' : 'male', muscle: s))];
      expect(fat.toSet().length, 5);
      expect(muscle.toSet().length, 5);
    }
    expect({for (final s in spriteStops) heightRows(s).length}.length, 5);
    expect(spriteCell(const Character().copyWith(bodyKg: 83)), spriteCell(const Character(fat: 25))); // 83 kg: fat 22
  });

  test('saved values: height and fat keep in-between values, muscle takes the nearest stop, kg is kept (D224)', () {
    Character load(Map<String, Object?> j) => Character.fromJson({...const Character().toJson(), ...j});
    final c = load({'height': 61, 'fat': 37, 'muscle': 88});
    expect([c.height, c.fat, c.muscle, c.bodyKg, c.weight], [61, 37, 100, null, weightKg(37)]);
    expect(load({'muscle': 12}).muscle, 0);
    expect(load({'height': 500, 'fat': -9}).height, 100);
    final k = load({'kg': 83, 'fat': 90});
    expect([k.bodyKg, k.weight, k.fat], [83, 83, fatFor(83)]);
    expect(load({'kg': 999}).weight, 200);
    final mine = const Character(height: 62, sex: 'female').copyWith(bodyKg: 71, muscle: 25);
    expect(Character.fromJson(mine.toJson()), mine);
    expect(Character.fromJson(jsonDecode(jsonEncode(mine.toJson())) as Map<String, Object?>).toJson(), mine.toJson());
    expect(mine.copyWith(fat: 50).bodyKg, isNull); // a new fat drops the picked kg
    expect(mine.copyWith(height: 10).bodyKg, 71);
  });

  testWidgets('a saved in-between character opens as saved in the profile BODY tab', (t) async {
    _phone(t);
    SharedPreferences.setMockInitialValues({
      'profile_v1': jsonEncode({
        ..._profile(const Character()).toJson(),
        'character': {...const Character().toJson(), 'height': 60, 'kg': 77, 'muscle': 88},
      }),
    });
    final store = LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
    startWorkout(store, [for (final g in store.chalkCards(const {}).take(3)) store.variantFor(g).id]);
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    await openProfileDoor(t);
    await _frames(t);
    expect([for (final id in _ids(true)) t.widget<Slider>(_slider(id)).value], [60, 77, 100]);
    expect(t.widget<Text>(find.byKey(const ValueKey('value-WEIGHT'))).data, i18n.t('body.weightValue', {'kg': 77}));
    expect(t.widget<Text>(find.byKey(const ValueKey('value-HEIGHT'))).data, i18n.t('body.heightValue', {'m': '1.80'}));
  });
}
