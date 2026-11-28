import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/i18n.dart';
import 'package:gym_app/game/area_art.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/pumplex.dart' show MegaText, PickChip;
import 'package:gym_app/store.dart';
import 'package:gym_app/views/workout.dart';
import 'package:gym_app/views/workout_layout.dart';

/// The cards of the class and mode, in the Suggested order: the cards the
/// carousel keeps (D82). The old filter list (store.cards) is gone.
List<ExerciseGroup> _cards(LogStore s) => s.chalkCards(const {}); // every card, my gear first (D89)

/// A test clock the store reads. 21 Nov 2026 is a Saturday.
final _now = DateTime(2026, 11, 21, 10);

Profile _profile(String areaId) => Profile(
  character: const Character(sex: 'female', height: 80, muscle: 100, fat: 0),
  classId: 'paladin',
  difficultyId: 'sweat',
  areaId: areaId,
);

void _phone(WidgetTester t) {
  t.view.physicalSize = const Size(1080, 2340); // ~392 × 851 dp
  t.view.devicePixelRatio = 2.75;
  t.view.padding = const FakeViewPadding(top: 110, bottom: 146);
  addTearDown(t.view.reset);
}

Future<void> _frames(WidgetTester t, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// A set-up app on a phone, in [areaId], on the workout.
Future<LogStore> _openApp(WidgetTester t, {String areaId = 'gainsgard'}) async {
  _phone(t);
  SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile(areaId).toJson())});
  final prefs = await SharedPreferences.getInstance();
  final store = LogStore(prefs, clock: () => _now);
  _seedToday(store);
  await t.pumpWidget(GymApp(store: store));
  await _frames(t);
  return store;
}

/// Puts the first 40 cards in Today (the carousel shows only Today, D82)
/// and shows the first one.
void _seedToday(LogStore store) {
  final ids = _cards(store).take(40).map((g) => store.variantFor(g).id).toList();
  ids.forEach(store.addToToday);
  store.selectExercise(ids.first);
}

/// The workout view's box (the content area under the top bar).
Rect _view(WidgetTester t) => t.getRect(find.byType(WorkoutView));

/// Swipes the exercise carousel to the next card.
Future<void> _swipe(WidgetTester t) async {
  await t.fling(find.byKey(const ValueKey('exercise-card')), const Offset(-300, 0), 1000);
  await _frames(t, 10);
}

void main() {
  _pastDaysTests();
  final langFiles = {for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()};
  setUp(() => I18n.instance.useJson(langFiles));
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync());
    // The app's fonts, not the test font (every glyph 1 em): the chip lines
    // (D106) depend on the real text widths.
    await _loadAppFonts();
  });

  group('chip lines (D106)', () {
    const label = 40.0;
    test('a group that fits joins the line; the gap between groups is wider', () {
      final lines = packChipLines(const [
        ChipGroupSize(0, [50, 50]), // 106
        ChipGroupSize(label, [60]), // 106; 106 + 14 + 106 = 226
      ], 226);
      expect(lines, [
        [const ChipSegment(0, 0, 2), const ChipSegment(1, 0, 1, label: true)],
      ]);
    });
    test('a group that does not fit starts a new line', () {
      final lines = packChipLines(const [
        ChipGroupSize(0, [50, 50]),
        ChipGroupSize(label, [60]),
      ], 225);
      expect(lines, [
        [const ChipSegment(0, 0, 2)],
        [const ChipSegment(1, 0, 1, label: true)],
      ]);
    });
    test('a group wider than a line starts a new line and wraps chip by chip, its label with its first chip', () {
      final lines = packChipLines(const [
        ChipGroupSize(0, [80]),
        ChipGroupSize(label, [100, 100, 100, 100]),
        ChipGroupSize(0, [30]),
      ], 250);
      expect(lines, [
        [const ChipSegment(0, 0, 1)],
        [const ChipSegment(1, 0, 1, label: true)], // 40 + 6 + 100 + 6 + 100 = 252 > 250
        [const ChipSegment(1, 1, 3)],
        [const ChipSegment(1, 3, 4), const ChipSegment(2, 0, 1)], // the next group joins the last line
      ]);
    });
    test('the groups and chips keep their order; a chip wider than the line gets a line of its own', () {
      final lines = packChipLines(const [
        ChipGroupSize(0, [300, 20]),
        ChipGroupSize(0, [20]),
        ChipGroupSize(0, []), // no chips: nothing
        ChipGroupSize(0, [20]),
      ], 200);
      final order = [for (final l in lines) for (final s in l) for (var i = s.from; i < s.to; i++) (s.group, i)];
      expect(order, [(0, 0), (0, 1), (1, 0), (3, 0)]);
      expect(lines.first, [const ChipSegment(0, 0, 1)]);
      expect(lines.length, 2);
    });
    test('a self-describing group has no label; the others have one', () {
      expect(chipGroupNamesItself('BANDS', ['NO BANDS', 'BANDS']), isTrue);
      expect(chipGroupNamesItself('Chains', ['no chains', 'CHAINS']), isTrue);
      expect(chipGroupNamesItself('BENZI', ['FĂRĂ BENZI', 'BENZI']), isTrue);
      expect(chipGroupNamesItself('STANCE', ['STANDARD', 'NARROW STANCE', 'WIDE STANCE']), isFalse);
      expect(chipGroupNamesItself('BAND', ['NO BANDS', 'BANDS']), isFalse, reason: 'a whole word only');
      expect(chipGroupNamesItself('GRIP', []), isFalse);
    });
    test('the chip area height: top gap, header, gaps, lines and the shadow room', () {
      expect(chipFlowHeight(4, header: 14, chip: 27), 8 + 14 + 3 + 4 * 27 + 3 * 6 + 2);
    });
  });

  for (final id in areaArt.keys) {
    testWidgets('workout layout ($id): the set-count badge sits by the marks, in the world, off the object', (t) async {
      final store = await _openApp(t, areaId: id);
      final art = areaArt[id]!;
      final first = store.variantFor(_cards(store).first).id;
      for (var i = 0; i < art.markPositions.length + 3; i++) {
        store.addSet(first);
      }
      await _frames(t, 10);
      final badge = find.byKey(const ValueKey('scene-count'));
      if (art.ledRect != null) {
        expect(badge, findsNothing); // the arcade has its own LED counter
        return;
      }
      expect(badge, findsOneWidget);
      final view = _view(t);
      final (scene0, scale) = workoutLayout(view.size, 146 / 2.75);
      final scene = scene0.shift(view.topLeft);
      final r = t.getRect(badge);
      // Fully in the screen and above the exercise part.
      expect(r.left, greaterThanOrEqualTo(view.left));
      expect(r.right, lessThanOrEqualTo(view.right));
      expect(r.top, greaterThanOrEqualTo(view.top));
      expect(r.bottom, lessThanOrEqualTo(t.getRect(find.byKey(const ValueKey('exercise-part'))).top));
      // Readable.
      expect(r.height, greaterThanOrEqualTo(16));
      // Off the object and the marks.
      final s = scale.toDouble();
      final hit = Rect.fromLTWH(
        scene.left + art.hitBox.left * s,
        scene.top + art.hitBox.top * s,
        art.hitBox.width * s,
        art.hitBox.height * s,
      );
      final marks = markBox(art, scene, scale);
      expect(r.overlaps(hit), isFalse, reason: 'covers the object');
      expect(r.overlaps(marks), isFalse, reason: 'covers the marks');
      // Near the marks: within 40 px of their box.
      final gapX = max(0.0, max(marks.left - r.right, r.left - marks.right));
      final gapY = max(0.0, max(marks.top - r.bottom, r.top - marks.bottom));
      expect(max(gapX, gapY), lessThanOrEqualTo(40));
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('workout layout: the exercise part is as tall as its content, counter at its bottom; the scene stays put', (t) async {
    final store = await _openApp(t);
    final view = _view(t);
    final inset = 146 / 2.75;
    final (scene, _) = workoutLayout(view.size, inset);
    // The lifter's place is where the scene is drawn.
    expect(workoutStage(view.size, inset).shift(view.topLeft).top, greaterThanOrEqualTo(scene.top + view.top));
    expect(scene.shift(view.topLeft).contains(workoutArena(view.size, inset).shift(view.topLeft).center), isTrue);
    final object = t.getRect(find.byKey(const ValueKey('world-object')));
    for (var i = 0; i < 8 && i < _cards(store).length; i++) {
      final part = t.getRect(find.byKey(const ValueKey('exercise-part')));
      final counter = t.getRect(find.byKey(const ValueKey('exercise-counter')));
      final star = t.getRect(find.byKey(const ValueKey('favorite-star')));
      final chalk = t.getRect(find.byKey(const ValueKey('filter-chalk')));
      // At the bottom of the view, under the scene.
      expect(part.bottom, moreOrLessEquals(view.bottom));
      expect(part.top, greaterThanOrEqualTo(scene.bottom + view.top - 0.01));
      // The dots row (the counter and "+ CHALK") at the bottom, just above
      // the navigation bar; the dots are in its middle.
      expect(view.bottom - inset - chalk.bottom, inInclusiveRange(0, 12));
      expect((counter.center.dy - chalk.center.dy).abs(), lessThan(1));
      // No tag row (D82), no dead band: the card starts right at the top.
      expect(find.byKey(const ValueKey('workout-filters')), findsNothing);
      expect(star.top - part.top, lessThan(20));
      // "+ CHALK" (D82): 48 px or more, in the dots row, clear of the
      // dots, the world, the trash and the star.
      expect(chalk.height, greaterThanOrEqualTo(48));
      expect(chalk.width, greaterThanOrEqualTo(48));
      expect(chalk.top, greaterThanOrEqualTo(part.top));
      expect(chalk.overlaps(star), isFalse);
      expect(chalk.overlaps(t.getRect(find.byKey(const ValueKey('today-remove')))), isFalse);
      expect(chalk.overlaps(t.getRect(find.byKey(const ValueKey('today-dot-0')))), isFalse);
      expect(chalk.right, lessThanOrEqualTo(view.right));
      // The scene does not move.
      expect(t.getRect(find.byKey(const ValueKey('world-object'))), object);
      await _swipe(t);
    }
    expect(t.takeException(), isNull);
  });

  /// The owner's phone, 360 x 790 dp, 40 dp inset, with [cuts] as cut-outs (dp).
  Future<double> cutPhone(WidgetTester t, List<Rect> cuts) async {
    await _openApp(t);
    t.view.physicalSize = const Size(1080, 2370);
    t.view.devicePixelRatio = 3;
    t.view.padding = const FakeViewPadding(top: 120, bottom: 144);
    t.view.displayFeatures = [
      for (final c in cuts)
        DisplayFeature(
          bounds: Rect.fromLTRB(c.left * 3, c.top * 3, c.right * 3, c.bottom * 3),
          type: DisplayFeatureType.cutout,
          state: DisplayFeatureState.unknown,
        ),
    ];
    await _frames(t, 6);
    return t.getRect(find.byType(WorkoutView)).top - 6; // the bar's height
  }

  testWidgets('top bar: a centre camera hole: the content sits in the inset, clear of the hole', (t) async {
    final bar = await cutPhone(t, [const Rect.fromLTRB(168, 0, 192, 40)]);
    const gap = Rect.fromLTRB(160, -100, 200, 200);
    final logo = t.getRect(find.byType(MegaText).first);
    final level = t.getRect(find.byKey(const ValueKey('top-level')));
    final title = find.byKey(const ValueKey('top-title'));
    for (final r in [logo, level, if (title.evaluate().isNotEmpty) t.getRect(title)]) {
      expect(r.overlaps(gap), isFalse, reason: '$r');
      expect(r.left, greaterThanOrEqualTo(0));
      expect(r.right, lessThanOrEqualTo(360));
    }
    expect(logo.top, lessThan(40)); // in the inset height
    expect(level.top, lessThan(40));
    expect(level.height, greaterThanOrEqualTo(44));
    expect(bar, greaterThanOrEqualTo(42));
    // ignore: avoid_print
    print('hole bar height: $bar dp');
    expect(t.takeException(), isNull);
  });

  for (final (name, cuts) in [
    ('a wide notch', [const Rect.fromLTRB(110, 0, 250, 40)]),
    ('no cut-out', <Rect>[]),
    ('a corner hole', [const Rect.fromLTRB(10, 0, 40, 40)]),
  ]) {
    testWidgets('top bar: $name: the content stays below the inset', (t) async {
      final bar = await cutPhone(t, cuts);
      expect(t.getRect(find.byType(MegaText).first).top, greaterThanOrEqualTo(40));
      expect(t.getRect(find.byKey(const ValueKey('top-title'))).top, greaterThanOrEqualTo(40));
      // ignore: avoid_print
      print('$name bar height: $bar dp');
      expect(t.takeException(), isNull);
    });
  }

  for (final (name, cuts) in [
    ('a centre hole', [const Rect.fromLTRB(168, 0, 192, 40)]),
    ('no cut-out', <Rect>[]),
  ]) {
    testWidgets('top bar: $name: at text scale 1.6 nothing is clipped', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearAllTestValues);
      final bar = await cutPhone(t, cuts);
      final level = t.getRect(find.byKey(const ValueKey('top-level')));
      expect(level.bottom, lessThanOrEqualTo(bar - 5 + 0.01), reason: 'inside the bar, above its 5 dp border');
      expect(level.right, lessThanOrEqualTo(360));
      final lvl = t.getRect(find.descendant(of: find.byKey(const ValueKey('top-level')), matching: find.textContaining('5').first));
      expect(lvl.bottom, lessThanOrEqualTo(level.bottom + 0.01), reason: 'the level text is not cut at the bottom');
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('edit sheet: every chip group starts on a new line; the action texts are centred', (t) async {
    final store = await _openApp(t);
    final id = store.carousel.firstWhere((e) => (exerciseCatalog.byKey[e.card.key] ?? e.card).axesFor(e.exercise).length >= 3).id;
    store.selectExercise(id);
    await _frames(t, 10);
    await t.tap(find.byKey(const ValueKey('today-edit')));
    await _frames(t, 10);
    final tops = [
      for (final e in find.byWidgetPredicate((w) => w.key is ValueKey && (w.key as ValueKey).value.toString().startsWith('mod-row-')).evaluate())
        t.getRect(find.byWidget(e.widget)).top,
    ];
    expect(tops.length, greaterThanOrEqualTo(3));
    for (var i = 1; i < tops.length; i++) {
      expect(tops[i], greaterThan(tops[i - 1] + 1), reason: 'group $i is on the line of the group before');
    }
    for (final k in ['edit-earlier', 'edit-later', 'edit-swap', 'edit-remove']) {
      final button = find.byKey(ValueKey(k));
      final text = find.descendant(of: button, matching: find.byType(Text));
      expect((t.getCenter(text).dx - t.getCenter(button).dx).abs(), lessThan(6), reason: k);
    }
    expect(t.takeException(), isNull);
  });

  test('chip lines: oneGroupPerLine puts every group on its own line', () {
    final lines = packChipLines(const [
      ChipGroupSize(0, [50]),
      ChipGroupSize(0, [50]),
      ChipGroupSize(40, [50]),
    ], 400, oneGroupPerLine: true);
    expect(lines, [
      [const ChipSegment(0, 0, 1)],
      [const ChipSegment(1, 0, 1)],
      [const ChipSegment(2, 0, 1, label: true)],
    ]);
  });

  test('last day: the decimal sign follows the language (62,5 in Romanian)', () {
    const last = (date: '2026-11-18', log: [SetLog(kg: 62.5, reps: 6), SetLog(kg: 60, reps: 8)], sets: 2, other: null);
    I18n.instance.useJson(langFiles, lang: 'ro');
    expect(lastSetsText(last), '62,5×6 · 60×8');
    I18n.instance.useJson(langFiles, lang: 'en');
    expect(lastSetsText(last), '62.5×6 · 60×8');
  });

  for (final weighted in [true, false]) {
    for (final withLast in [true, false]) {
      testWidgets('card on a 360 x 790 dp phone: ${weighted ? 'weighted' : 'bodyweight'}, ${withLast ? 'with' : 'no'} LAST row: tags under the lines, one panel height', (t) async {
        _phone360(t);
        final prefs0 = <String, Object>{'profile_v1': jsonEncode(_profile('gainsgard').toJson())};
        SharedPreferences.setMockInitialValues(prefs0);
        var store = LogStore(await SharedPreferences.getInstance(), clock: () => _now);
        final g = _cards(store).firstWhere((g) => store.isWeighted(store.variantFor(g).id) == weighted);
        final id = store.variantFor(g).id;
        if (withLast) {
          prefs0['sessions_v3'] = jsonEncode({
            '2026-11-18': {
              'classId': 'paladin', 'difficultyId': 'sweat', 'areaId': 'gainsgard', 'legacy': false,
              'exercises': [
                {'exerciseId': id, 'sets': 5, 'log': [for (var i = 0; i < 5; i++) {'kg': 62.5, 'reps': 6}]},
              ],
            },
          });
          SharedPreferences.setMockInitialValues(prefs0);
          store = LogStore(await SharedPreferences.getInstance(), clock: () => _now);
        }
        store.addToToday(id);
        store.selectExercise(id);
        await t.pumpWidget(GymApp(store: store));
        await _frames(t);
        Rect rect(String k) => t.getRect(find.byKey(ValueKey(k)));
        final info = rect('card-info');
        // The tags follow the past-day lines (or the bolts line) at once; the
        // spare room of the fixed body stays under them.
        final lines = withLast ? rect("last-time-label").bottom : rect("mod-area").top;
        expect(info.top - lines, lessThanOrEqualTo(8), reason: 'tags right under the lines');
        expect(info.bottom, lessThanOrEqualTo(rect('mod-area').bottom));
        // One panel height for every card (no jump between cards).
        expect(rect('exercise-part').top, moreOrLessEquals(371, epsilon: 4));
        expect(t.takeException(), isNull);
      });
    }
  }

  test('workout layout: the fixed chip area fits the card with the most chip rows (D79)', () {
    var most = 0;
    for (final g in exerciseCatalog.groups) {
      for (final v in g.variants) {
        most = max(most, g.axesFor(v).length);
      }
    }
    expect(most, lessThanOrEqualTo(chipAreaRows));
  });

  testWidgets('workout layout: the card stays put whatever its number of chip rows (D79)', (t) async {
    final store = await _openApp(t);
    final title = <int, Rect>{}, counter = <int, Rect>{};
    for (var i = 0; i < 40 && i < _cards(store).length; i++) {
      final e = store.carousel.firstWhere((c) => c.id == store.pickedCard, orElse: () => store.carousel.first);
      final full = exerciseCatalog.byKey[e.card.key] ?? e.card;
      final rows = full.axesFor(e.exercise).length;
      title[rows] = t.getRect(find.byKey(const ValueKey('exercise-title')));
      counter[rows] = t.getRect(find.byKey(const ValueKey('exercise-counter')));
      await _swipe(t);
    }
    expect(title.length, greaterThanOrEqualTo(3), reason: 'cards with different numbers of chip rows');
    final few = title.keys.reduce(min), many = title.keys.reduce(max);
    expect(title[many]!.top, moreOrLessEquals(title[few]!.top), reason: '$few rows vs $many rows');
    for (final r in title.keys) {
      expect(title[r]!.top, moreOrLessEquals(title[few]!.top), reason: '$r rows');
      expect(counter[r]!.top, moreOrLessEquals(counter[few]!.top), reason: '$r rows');
    }
    expect(t.takeException(), isNull);
  });

  testWidgets('workout layout: on a short screen the chip area scrolls up and down', (t) async {
    _phone(t);
    t.platformDispatcher.textScaleFactorTestValue = 1.6; // the body is higher than the room
    addTearDown(t.platformDispatcher.clearAllTestValues);
    t.view.physicalSize = const Size(1080, 1400);
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile('gainsgard').toJson())});
    final prefs = await SharedPreferences.getInstance();
    final store = LogStore(prefs, clock: () => _now);
    final g = _cards(store).reduce((a, b) {
      int rows(ExerciseGroup c) => (exerciseCatalog.byKey[c.key] ?? c).axesFor(store.variantFor(c)).length;
      return rows(b) > rows(a) ? b : a;
    });
    store.addToToday(store.variantFor(_cards(store).first).id);
    store.addToToday(store.variantFor(g).id); // only Today shows (D82)
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    final area = find.byKey(const ValueKey('mod-area'));
    expect(area, findsOneWidget);
    ScrollPosition pos() => t.state<ScrollableState>(find.descendant(of: area, matching: find.byType(Scrollable)).first).position;
    expect(pos().maxScrollExtent, greaterThan(0), reason: 'the chips do not fit this short screen');
    await t.drag(find.byKey(const ValueKey('mod-area')), const Offset(0, -200));
    await _frames(t, 10);
    expect(pos().pixels, greaterThan(0));
    expect(store.pickedCard, store.variantFor(g).id);
    expect(t.takeException(), isNull);
  });

  testWidgets('workout layout: on a 320 dp phone the chips of the cards with the most chips wrap with no overflow (D106)', (t) async {
    t.view.physicalSize = const Size(960, 2372);
    t.view.devicePixelRatio = 3;
    t.view.padding = const FakeViewPadding(top: 100);
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile('gainsgard').toJson())});
    final store = LogStore(await SharedPreferences.getInstance(), clock: () => _now);
    int chips(ExerciseGroup g) => g.axesFor(g.variants.first).fold(0, (n, a) => n + a.$2.length);
    final most = [...exerciseCatalog.groups]..sort((a, b) => chips(b) - chips(a));
    for (final g in most.take(6)) {
      store.addToToday(g.variants.first.id);
    }
    store.selectExercise(most.first.variants.first.id);
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    for (var i = 0; i < 6; i++) {
      expect(t.takeException(), isNull);
      final box = t.getRect(find.byKey(const ValueKey('mod-area')));
      for (final e in find.descendant(of: find.byKey(const ValueKey('mod-area')), matching: find.byType(PickChip)).evaluate()) {
        expect(t.getRect(find.byWidget(e.widget)).right, lessThanOrEqualTo(box.right - 14 + 0.01));
      }
      await _swipe(t);
    }
    expect(t.takeException(), isNull);
  });

  testWidgets('workout layout: a card taller than the room is cut off cleanly', (t) async {
    _phone(t);
    t.view.physicalSize = const Size(1080, 1500); // a short screen
    final store = await _openAppKeepView(t);
    for (var i = 0; i < 6 && i < _cards(store).length; i++) {
      expect(t.takeException(), isNull);
      final part = t.getRect(find.byKey(const ValueKey('exercise-part')));
      final (scene, _) = workoutLayout(_view(t).size, 146 / 2.75);
      expect(part.top, greaterThanOrEqualTo(scene.bottom + _view(t).top - 0.01));
      await _swipe(t);
    }
    expect(t.takeException(), isNull);
  });
}

/// Loads the app's fonts (pubspec.yaml) in place of the test font.
Future<void> _loadAppFonts() async {
  Future<ByteData> font(String file) async => ByteData.sublistView(File('assets/fonts/$file').readAsBytesSync());
  await (FontLoader('Anton')..addFont(font('Anton-Regular.ttf'))).load();
  await (FontLoader('Space Mono')
        ..addFont(font('SpaceMono-Regular.ttf'))
        ..addFont(font('SpaceMono-Bold.ttf')))
      .load();
}

/// Like [_openApp] but keeps the view size already set.
Future<LogStore> _openAppKeepView(WidgetTester t) async {
  SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile('gainsgard').toJson())});
  final prefs = await SharedPreferences.getInstance();
  final store = LogStore(prefs, clock: () => _now);
  _seedToday(store);
  await t.pumpWidget(GymApp(store: store));
  await _frames(t);
  return store;
}

/// The real 360 x 790.67 dp phone: dpr 3, immersive (no bottom inset), a top
/// cut-out inset of 40 dp with a centre camera hole (the top bar is 57 dp).
void _phone360(WidgetTester t) {
  t.view.physicalSize = const Size(1080, 2372);
  t.view.devicePixelRatio = 3;
  t.view.padding = const FakeViewPadding(top: 120);
  t.view.displayFeatures = [
    const DisplayFeature(bounds: Rect.fromLTRB(504, 0, 576, 120), type: DisplayFeatureType.cutout, state: DisplayFeatureState.unknown),
  ];
  addTearDown(t.view.reset);
}

/// Opens a weighted card with [days] past days on the 360 phone; [otherSets]
/// puts the past days on another variation of the move, with that many sets.
/// Returns the body height and the floor band between the scene and the card.
Future<(double, double)> _pastDaysCard(WidgetTester t, int days, {int? otherSets}) async {
  _phone360(t);
  final prefs0 = <String, Object>{'profile_v1': jsonEncode(_profile('gainsgard').toJson())};
  SharedPreferences.setMockInitialValues(prefs0);
  var store = LogStore(await SharedPreferences.getInstance(), clock: () => _now);
  final g = _cards(store).firstWhere((g) => store.isWeighted(store.variantFor(g).id) && g.variants.length > 1);
  final id = store.variantFor(g).id;
  final past = otherSets == null ? id : g.variants.firstWhere((v) => v.id != id).id;
  final n = otherSets ?? 3;
  prefs0['sessions_v3'] = jsonEncode({
    for (var i = 0; i < days; i++)
      '2026-11-${18 - i}': {
        'classId': 'paladin', 'difficultyId': 'sweat', 'areaId': 'gainsgard', 'legacy': false,
        'exercises': [
          {'exerciseId': past, 'sets': n, 'log': [for (var k = 0; k < n; k++) {'kg': 102 - k, 'reps': 4 + k}]},
        ],
      },
  });
  SharedPreferences.setMockInitialValues(prefs0);
  store = LogStore(await SharedPreferences.getInstance(), clock: () => _now);
  store.addToToday(id);
  store.selectExercise(id);
  await t.pumpWidget(GymApp(store: store));
  await _frames(t);
  final part = find.byKey(const ValueKey('exercise-part'));
  final box = t.getRect(find.ancestor(of: part, matching: find.byType(LayoutBuilder)).first);
  final inset = MediaQuery.paddingOf(t.element(part)).bottom;
  final world = workoutWorld(box.size, inset);
  expect(t.takeException(), isNull);
  return (t.getSize(find.byKey(const ValueKey('mod-area'))).height, t.getRect(part).top - box.top - world.bottom);
}

void _pastDaysTests() {
  testWidgets('card on the 360 x 790 dp phone: no floor band, one body height for 0, 1 and 5 past days', (t) async {
    final (h0, band0) = await _pastDaysCard(t, 0);
    final (h1, band1) = await _pastDaysCard(t, 1);
    final (h5, band5) = await _pastDaysCard(t, 5);
    expect([band0, band1, band5], [0, 0, 0]);
    expect(h1, h0);
    expect(h5, h0, reason: 'one body height whatever the number of days');
    expect(find.byKey(const ValueKey('last-time-label')), findsOneWidget);
    expect(find.text('18 NOV'), findsOneWidget);
    final lines = [for (var i = 1; i < 5; i++) find.byKey(ValueKey('past-day-$i')).evaluate().length].fold(1, (a, b) => a + b);
    expect(lines, inInclusiveRange(2, 5));
    // The sets start at one x on every line; the bolts end the tag row.
    final xs = {for (final e in find.textContaining('102×4').evaluate()) t.getTopLeft(find.byWidget(e.widget)).dx};
    expect(xs.length, 1);
    final body = t.getRect(find.byKey(const ValueKey('mod-area')));
    final info = t.getRect(find.byKey(const ValueKey('card-info')));
    expect(info.bottom, lessThanOrEqualTo(body.bottom));
    final bolts = t.getRect(find.byKey(const ValueKey('mastery-row')));
    expect(bolts.bottom, lessThanOrEqualTo(info.bottom));
    expect(bolts.top, greaterThanOrEqualTo(info.top));
    final last = t.getRect(find.byKey(ValueKey('past-day-${lines - 1}')));
    expect(info.top, greaterThanOrEqualTo(last.bottom));
  });

  testWidgets('a past day of another variation with 4 sets shows all its sets whole on 360 dp', (t) async {
    await _pastDaysCard(t, 2, otherSets: 4);
    final sets = find.byKey(const ValueKey('last-time-sets'));
    expect(find.text('102×4 · 101×5 · 100×6 · 99×7'), findsWidgets);
    final line = t.getRect(find.byKey(const ValueKey('mod-area')));
    expect(t.getRect(sets).right, lessThanOrEqualTo(line.right));
    expect(t.getSize(sets).height, lessThan(26));
  });
}
