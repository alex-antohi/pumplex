// Readable text (UI audit, 28 Nov 2026): accent text in the light theme has
// a contrast of at least 4.5:1, the selected trail pip is night ink on its
// lime fill, and the difficulty card shows its whole line in Romanian, also
// with large system fonts.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/content.dart';
import 'fixtures/started.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/pumplex.dart';
import 'package:gym_app/store.dart';
import 'package:gym_app/views/set_log.dart';
import 'package:gym_app/views/setup.dart';
import 'package:gym_app/views/sprite.dart';

const _profile = Profile(
  character: Character(sex: 'female', height: 80, muscle: 100, fat: 0),
  classId: 'paladin',
  difficultyId: 'sweat',
  areaId: 'gainsgard',
);

/// The real fonts: the test font is much wider than Space Mono.
Future<void> _loadFonts() async {
  Future<ByteData> font(String file) async => ByteData.sublistView(File('assets/fonts/$file').readAsBytesSync());
  await (FontLoader('Anton')..addFont(font('Anton-Regular.ttf'))).load();
  await (FontLoader('Space Mono')
        ..addFont(font('SpaceMono-Regular.ttf'))
        ..addFont(font('SpaceMono-Bold.ttf')))
      .load();
}

Future<void> _frames(WidgetTester t, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// The owner's phone (360 x 790 dp) at font [scale].
void _phone(WidgetTester t, double scale) {
  t.view.physicalSize = const Size(1080, 2372);
  t.view.devicePixelRatio = 3;
  t.view.padding = const FakeViewPadding(top: 100);
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(() {
    t.view.reset();
    t.platformDispatcher.clearTextScaleFactorTestValue();
  });
}

Future<LogStore> _store({bool setUp = false}) async {
  SharedPreferences.setMockInitialValues({if (setUp) 'profile_v1': jsonEncode(_profile.toJson())});
  return LogStore(await SharedPreferences.getInstance(), clock: () => DateTime(2026, 11, 21, 10));
}

/// Every difficulty: the whole line shows (no ellipsis, at most 3 lines),
/// the card ends above the class card, nothing overflows.
Future<void> _checkAllDifficulties(WidgetTester t) async {
  for (var i = 0; i < difficulties.length; i++) {
    t.widget<Slider>(find.byKey(const ValueKey('slider-DIFFICULTY'))).onChanged!(i.toDouble());
    await _frames(t, 6);
    final line = t.renderObject<RenderParagraph>(
        find.descendant(of: find.byKey(const ValueKey('difficulty-line')), matching: find.byType(RichText)));
    expect(line.text.toPlainText(), difficulties[i].line);
    expect(line.didExceedMaxLines, isFalse, reason: difficulties[i].id);
    expect(line.size.height, greaterThanOrEqualTo(line.getMaxIntrinsicHeight(line.size.width) - 0.5),
        reason: '${difficulties[i].id}: the line is not clipped');
    final card = t.getRect(find.byKey(const ValueKey('difficulty-card')));
    expect(card.bottom, lessThanOrEqualTo(t.getRect(find.byKey(const ValueKey('class-card'))).top));
    expect(t.takeException(), isNull, reason: difficulties[i].id);
  }
}

void main() {
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  setUpAll(() async {
    exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync());
    await _loadFonts();
  });

  test('accent text: at least 4.5:1 on the light panels; the accent itself in the dark theme', () {
    const l = Pal.light, d = Pal.dark;
    final light = <Color>[
      l.pink, l.lime, l.orange, l.violet, l.sky, l.muted,
      for (final c in gameClasses) classColor(l, c.id),
      for (final a in areas) Color(a.accent),
    ];
    for (final c in light) {
      final text = l.accentText(c);
      for (final s in [l.panel, l.panel2, l.bg]) {
        expect(contrastRatio(text, s), greaterThanOrEqualTo(4.5), reason: '$c on $s');
      }
      // The same hue (a darker shade, not another colour).
      final (h0, h1) = (HSLColor.fromColor(c), HSLColor.fromColor(text));
      if (h0.saturation > 0.05) expect((h0.hue - h1.hue).abs(), lessThan(1), reason: '$c');
      expect(l.accentText(c), text, reason: 'deterministic');
    }
    // Lime on white was 1.2:1.
    expect(contrastRatio(l.lime, l.panel), lessThan(1.5));
    final dark = <Color>[
      d.pink, d.lime, d.orange, d.violet, d.sky, d.muted,
      for (final c in gameClasses) classColor(d, c.id),
      for (final a in areas) Color(a.accent),
    ];
    for (final c in dark) {
      expect(d.accentText(c), c);
    }
    expect(l.isLight, isTrue);
    expect(d.isLight, isFalse);
  });

  testWidgets('trail: the selected pip is night ink on lime (it was near-white in the dark theme)', (t) async {
    final store = await _store(setUp: true);
    final id = exerciseCatalog.all.firstWhere((e) => e.equipment == 'barbell' && e.category != 'cardio').id;
    addCard(store, id);
    store.setNextSetLog(id, kg: 60, reps: 8);
    for (var i = 0; i < 3; i++) {
      logSet(store, id);
    }
    store.setSetLog(id, 1, kg: 62.5, reps: 6);
    for (final theme in [Brightness.dark, Brightness.light]) {
      await t.pumpWidget(MaterialApp(theme: pumplexTheme(theme), home: Scaffold(body: LogStrip(store: store, id: id))));
      await t.pump(const Duration(seconds: 1)); // the theme change animates
      final p = theme == Brightness.dark ? Pal.dark : Pal.light;
      Color pipText(int i) => t.widget<Text>(find.byKey(ValueKey('log-pip-text-$i'))).style!.color!;
      // The newest set is selected; its values are carried (not typed): the
      // softer night ink, still readable on lime.
      expect(pipText(2), p.onSoft, reason: '$theme');
      expect(contrastRatio(Color.alphaBlend(p.onSoft, p.lime), p.lime), greaterThanOrEqualTo(4.5));
      // Set 2 was typed: night ink.
      await t.tap(find.byKey(const ValueKey('log-pip-1')));
      await t.pump();
      expect(pipText(1), p.on, reason: '$theme');
      expect(pipText(2), p.inkSoft, reason: '$theme: not selected, on the panel');
      await t.tap(find.byKey(const ValueKey('log-pip-2')));
      await t.pump();
    }
  });

  testWidgets('Romanian: the weight strip and the trail use the decimal comma; the keypad takes it', (t) async {
    I18n.instance.useJson(langFiles, lang: 'ro');
    _phone(t, 1);
    final store = await _store(setUp: true);
    final id = exerciseCatalog.all.firstWhere((e) => e.equipment == 'barbell' && e.category != 'cardio').id;
    addCard(store, id);
    store.setNextSetLog(id, kg: 62.5, reps: 6);
    logSet(store, id);
    await t.pumpWidget(MaterialApp(theme: pumplexTheme(Brightness.dark), home: Scaffold(body: LogStrip(store: store, id: id))));
    await t.pump();
    expect(find.text('62,5'), findsOneWidget);
    expect(find.text('1 · 62,5×6'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('log-kg-value')));
    await _frames(t, 10);
    expect(t.widget<Text>(find.byKey(const ValueKey('pad-value'))).data, '62,5');
    expect(find.descendant(of: find.byKey(const ValueKey('pad-point')), matching: find.text(',')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('pad-7')));
    await t.tap(find.byKey(const ValueKey('pad-0')));
    await t.tap(find.byKey(const ValueKey('pad-point')));
    await t.tap(find.byKey(const ValueKey('pad-5')));
    await t.pump();
    expect(t.widget<Text>(find.byKey(const ValueKey('pad-value'))).data, '70,5_');
    await t.tap(find.byKey(const ValueKey('pad-ok')));
    await _frames(t, 10);
    expect(store.setLogs(id).single.kg, 70.5);
    expect(parseKg('22.5'), 22.5);
    expect(parseKg('22,5'), 22.5);
  });

  for (final scale in [1.0, 1.3]) {
    testWidgets('Romanian, font x$scale: the difficulty card shows its whole line (first setup)', (t) async {
      I18n.instance.useJson(langFiles, lang: 'ro');
      _phone(t, scale);
      await t.pumpWidget(GymApp(store: await _store()));
      await _frames(t);
      await t.tap(find.text(I18n.instance.t('nav.nextClass')));
      await _frames(t, 30);
      await _checkAllDifficulties(t);
      expect(find.byType(DifficultyCard), findsOneWidget);
    });

    testWidgets('Romanian, font x$scale: the difficulty card shows its whole line (lifter editor)', (t) async {
      I18n.instance.useJson(langFiles, lang: 'ro');
      _phone(t, scale);
      await t.pumpWidget(GymApp(store: await _store(setUp: true)));
      await _frames(t);
      await t.tap(find.byKey(const ValueKey('workout-character')));
      await _frames(t, 20);
      await t.tap(find.byKey(const ValueKey('editor-tab-1')));
      await _frames(t, 20);
      await _checkAllDifficulties(t);
    });
  }
}
