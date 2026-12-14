import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/i18n.dart';
import 'fixtures/scene.dart';
import 'fixtures/started.dart';
import 'fixtures/v4.dart';
import 'package:gym_app/game/area_art.dart';
import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/game/rules.dart' show spriteWidth;
import 'package:gym_app/main.dart';
import 'package:gym_app/pumplex.dart' show MegaText, PickChip;
import 'package:gym_app/store.dart';
import 'package:gym_app/views/workout.dart';
import 'package:gym_app/views/set_log.dart' show pipText;
import 'package:gym_app/views/workout_layout.dart';
import 'package:gym_app/views/set_rows.dart' show openRowHeight;
import 'package:gym_app/views/area_scene.dart' show workoutLifterScale;
import 'package:gym_app/views/sprite.dart' show spriteGeometry;
import 'flows/support.dart' show setReps;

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
  if (ids.isNotEmpty) startWorkout(store, ids);
  store.selectExercise(ids.first);
}

/// The workout view's box (the content area under the top bar).
Rect _view(WidgetTester t) => t.getRect(find.byType(WorkoutView));

/// [key] in the section of exercise [id] (D441).
Finder _in(String id, String key) =>
    find.descendant(of: find.byKey(ValueKey('section-$id')), matching: find.byKey(ValueKey(key)));

/// Opens exercise [id] in the list and scrolls its section to the top.
Future<void> _showExercise(WidgetTester t, LogStore store, String id) async {
  store.selectExercise(id);
  await _frames(t, 10);
  await Scrollable.ensureVisible(t.element(find.byKey(ValueKey('section-$id'))));
  await _frames(t, 4);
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
      // The scene counts the open exercise's sets (D461): keep its row open.
      for (var i = 0; i < art.markPositions.length + 3; i++) {
        store.addPlannedSet(first);
      }
      for (var i = 0; i < art.markPositions.length + 3; i++) {
        logSet(store, first);
      }
      await _frames(t, 10);
      final badge = find.byKey(const ValueKey('scene-count'));
      if (art.ledRect != null) {
        expect(badge, findsNothing); // the arcade has its own LED counter
        return;
      }
      expect(badge, findsOneWidget);
      final view = _view(t);
      final (_, scale) = workoutLayout(view.size, 146 / 2.75);
      final scene = sceneShown(view.size, 146 / 2.75).shift(view.topLeft);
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

  testWidgets('workout layout: the list fills the exercise part down to the stage front; the scene stays put', (t) async {
    final store = await _openApp(t);
    final view = _view(t);
    final inset = 146 / 2.75;
    final (scene, _) = workoutLayout(view.size, inset);
    // The lifter's place is where the scene is drawn.
    expect(workoutStage(view.size, inset).shift(view.topLeft).top, greaterThanOrEqualTo(scene.top + view.top));
    expect(scene.shift(view.topLeft).contains(workoutArena(view.size, inset).shift(view.topLeft).center), isTrue);
    final object = t.getRect(find.byKey(const ValueKey('world-object')));
    final front = workoutFrame(view.size, inset).front.shift(view.topLeft);
    final ids = [for (final e in store.carousel) e.id];
    for (var i = 0; i < 8 && i < ids.length; i++) {
      await _showExercise(t, store, ids[i]);
      final part = t.getRect(find.byKey(const ValueKey('exercise-part')));
      final list = t.getRect(find.byKey(const ValueKey('exercise-list')));
      final rows = t.getRect(_in(ids[i], 'set-rows'));
      final title = t.getRect(_in(ids[i], 'exercise-title'));
      final edit = t.getRect(_in(ids[i], 'today-edit'));
      // Between the scene and the stage front, which is at the bottom of the view (D238).
      expect(part.top, moreOrLessEquals(sceneShown(view.size, inset).bottom + view.top));
      expect(part.bottom, moreOrLessEquals(front.top));
      expect(front.bottom, moreOrLessEquals(view.bottom - inset));
      // No dots (D277): the list reaches down to the stage front.
      expect(find.byKey(const ValueKey('exercise-counter')), findsNothing);
      expect(front.top - list.bottom, inInclusiveRange(0, 12));
      // No tag row (D82), no dead band: the section starts right at the top.
      expect(find.byKey(const ValueKey('workout-filters')), findsNothing);
      expect(title.top - part.top, inInclusiveRange(0, 20));
      // The pencil is on the title row, at its right end (D191); no star (D190); no trash (D165).
      expect(edit.right, lessThanOrEqualTo(view.right));
      expect(edit.left, greaterThanOrEqualTo(title.right - 0.01));
      expect(edit.bottom, lessThanOrEqualTo(front.top));
      expect(find.byKey(const ValueKey('favorite-star')), findsNothing);
      expect(find.byKey(const ValueKey('today-remove')), findsNothing);
      expect(rows.right, lessThanOrEqualTo(view.right));
      // The scene does not move.
      expect(t.getRect(find.byKey(const ValueKey('world-object'))), object);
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
    await t.ensureVisible(_in(id, 'today-edit'));
    await t.pump();
    await t.tap(_in(id, 'today-edit'));
    await _frames(t, 10);
    final tops = [
      for (final e in find.byWidgetPredicate((w) => w.key is ValueKey && (w.key as ValueKey).value.toString().startsWith('mod-row-')).evaluate())
        t.getRect(find.byWidget(e.widget)).top,
    ];
    expect(tops.length, greaterThanOrEqualTo(3));
    for (var i = 1; i < tops.length; i++) {
      expect(tops[i], greaterThan(tops[i - 1] + 1), reason: 'group $i is on the line of the group before');
    }
    for (final k in ['edit-earlier', 'edit-later', 'edit-done', 'edit-remove']) {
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

  test('set summary: the decimal sign follows the language; a 0 kg set shows the reps only', () {
    const a = SetLog(kg: 62.5, reps: 6), b = SetLog(kg: 0, reps: 12);
    I18n.instance.useJson(langFiles, lang: 'ro');
    expect(pipText(a), '62,5×6');
    I18n.instance.useJson(langFiles, lang: 'en');
    expect(pipText(a), '62.5×6');
    expect(pipText(b), '×12');
    expect(pipText(const SetLog(kg: 0)), '×—');
  });

  // D220: the lifter is half as big again as the scene's own pixels; the body
  // card's lifter grows too, as far as the card and its sliders still fit.
  test('workout lifter: whole-number scale, half as big again, feet on the shadow, inside the scene', () {
    expect([for (final s in [1, 2, 3, 4]) workoutLifterScale(s)], [2, 3, 4, 6]);
    for (final size in const [Size(360, 690), Size(411, 770)]) {
      final (scene, scale) = workoutLayout(size);
      final stage = workoutStage(size);
      expect(stage.width, 52.0 * workoutLifterScale(scale));
      expect(stage.left, scene.left + 2 * scale);
      expect(stage.bottom, closeTo(scene.top + (areaArt.values.first.lifterPos.dy + 64) * scale, 0.01));
      expect(stage.top, greaterThanOrEqualTo(scene.top));
    }
  });

  test('body card lifter: the widest body fits between the sex and language buttons (D220), setup and edit', () {
    for (final (w, h) in const [(360.0, 682.0), (411.0, 792.0)]) {
      for (final buttons in const [true, false]) {
        for (final ts in const [1.0, 1.3]) {
          final old = Rect.fromLTWH(20, buttons ? 16 : 12, w - 42, h * (buttons ? 0.40 : 0.35));
          final now = stageRect(Scene.create, Size(w, h), bottomInset: 16, buttons: buttons, textScale: ts);
          final before = spriteGeometry(old.size, 100).scale, after = spriteGeometry(now.size, 100).scale;
          final why = '$w x $h, ${buttons ? 'setup' : 'edit'}, text $ts';
          expect(after, greaterThanOrEqualTo(before), reason: why);
          // The columns: 16 + 10 dp in and 64 dp wide on the left, 22 + 10 dp in and 60 dp on the right.
          expect(spriteWidth * after, lessThanOrEqualTo(w - 90 - 92), reason: why);
        }
      }
    }
  });

  for (final weighted in [true, false]) {
    for (final withLast in [true, false]) {
      testWidgets('card on a 360 x 790 dp phone: ${weighted ? 'loaded' : 'unloaded'}, ${withLast ? 'with' : 'no'} past day: no history box (D239), no tags (D189), one panel height', (t) async {
        _phone360(t);
        final prefs0 = <String, Object>{'profile_v1': jsonEncode(_profile('gainsgard').toJson())};
        SharedPreferences.setMockInitialValues(prefs0);
        var store = LogStore(await SharedPreferences.getInstance(), clock: () => _now);
        final g = _cards(store).firstWhere((g) => store.isLoadedMove(store.variantFor(g).id) == weighted);
        final id = store.variantFor(g).id;
        if (withLast) {
          prefs0['sessions_v4'] = v4(jsonEncode({
            '2026-11-18': {
              'exercises': [
                {'exerciseId': id, 'sets': 5, 'log': [for (var i = 0; i < 5; i++) {'kg': 62.5, 'reps': 6}]},
              ],
            },
          }));
          SharedPreferences.setMockInitialValues(prefs0);
          store = LogStore(await SharedPreferences.getInstance(), clock: () => _now);
          expect(store.history, isNotEmpty);
        }
        addCard(store, id);
        store.selectExercise(id);
        await t.pumpWidget(GymApp(store: store));
        await _frames(t);
        Rect rect(String k) => t.getRect(find.byKey(ValueKey(k)));
        // No history box with or without a past day (D239); no tags (D189).
        expect(find.byKey(const ValueKey('last-best')), findsNothing);
        expect(find.byKey(const ValueKey('last-time-label')), findsNothing);
        expect(find.byKey(const ValueKey('card-info')), findsNothing);
        // One panel height for every card (no jump between cards): the
        // card starts under the 63 dp top bar, the 48 dp sign strip, the 300 dp
        // scene and the 54 dp the one-row bar gave to the world (D276), and
        // ends at the 63 dp stage front with the bar at the bottom of the view
        // (D163, D164, D238). The scene keeps one height (D440).
        final view = t.getRect(find.byType(WorkoutView));
        final inset = MediaQuery.paddingOf(t.element(find.byKey(const ValueKey('exercise-part')))).bottom;
        expect(rect('exercise-part').top, moreOrLessEquals(sceneShown(view.size, inset).bottom + view.top, epsilon: 4));
        expect(rect('exercise-part').bottom, lessThanOrEqualTo(rect('dialogue-done').top));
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

  testWidgets('workout layout: a section looks the same whatever its number of chip rows (D79)', (t) async {
    final store = await _openApp(t);
    final title = <int, Rect>{}, ladder = <int, Rect>{};
    // The open section (the first one) is taller: the others are compared.
    for (final e in store.carousel.skip(1)) {
      final full = exerciseCatalog.byKey[e.card.key] ?? e.card;
      final rows = full.axesFor(e.exercise).length;
      final at = t.getTopLeft(find.byKey(ValueKey('section-${e.id}')));
      title[rows] = t.getRect(_in(e.id, 'exercise-title')).shift(-at);
      ladder[rows] = t.getRect(_in(e.id, 'set-rows')).shift(-at);
    }
    expect(title.length, greaterThanOrEqualTo(3), reason: 'cards with different numbers of chip rows');
    final few = title.keys.reduce(min), many = title.keys.reduce(max);
    expect(title[many]!.top, moreOrLessEquals(title[few]!.top), reason: '$few rows vs $many rows');
    for (final r in title.keys) {
      expect(title[r]!.top, moreOrLessEquals(title[few]!.top), reason: '$r rows');
      expect(ladder[r]!.top, moreOrLessEquals(ladder[few]!.top), reason: '$r rows');
    }
    expect(t.takeException(), isNull);
  });

  testWidgets('workout layout: on a short screen the list has no overflow and no tags (D189)', (t) async {
    _phone(t);
    t.platformDispatcher.textScaleFactorTestValue = 1.6; // the body is higher than the room
    addTearDown(t.platformDispatcher.clearAllTestValues);
    t.view.physicalSize = const Size(1080, 1850); // D196: the log strip is 44 dp higher, so 1400 left no room
    SharedPreferences.setMockInitialValues({'profile_v1': jsonEncode(_profile('gainsgard').toJson())});
    final prefs = await SharedPreferences.getInstance();
    final store = LogStore(prefs, clock: () => _now);
    final g = _cards(store).reduce((a, b) {
      int rows(ExerciseGroup c) => (exerciseCatalog.byKey[c.key] ?? c).axesFor(store.variantFor(c)).length;
      return rows(b) > rows(a) ? b : a;
    });
    addCard(store, store.variantFor(_cards(store).first).id);
    addCard(store, store.variantFor(g).id); // only Today shows (D82)
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    final id = store.variantFor(g).id;
    expect(_in(id, 'mod-area'), findsOneWidget);
    expect(find.byKey(const ValueKey('card-info')), findsNothing);
    expect(_in(id, 'today-edit'), findsOneWidget);
    expect(store.pickedCard, id);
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
      addCard(store, g.variants.first.id);
    }
    store.selectExercise(most.first.variants.first.id);
    await t.pumpWidget(GymApp(store: store));
    await _frames(t);
    for (final x in store.carousel) {
      await _showExercise(t, store, x.id);
      expect(t.takeException(), isNull);
      final box = t.getRect(_in(x.id, 'mod-area'));
      expect(box.right, lessThanOrEqualTo(320));
      for (final e in find.descendant(of: _in(x.id, 'mod-area'), matching: find.byType(PickChip)).evaluate()) {
        expect(t.getRect(find.byWidget(e.widget)).right, lessThanOrEqualTo(box.right - 14 + 0.01));
      }
    }
    expect(t.takeException(), isNull);
  });

  testWidgets('workout layout: a list taller than the room is cut off cleanly', (t) async {
    _phone(t);
    t.view.physicalSize = const Size(1080, 1500); // a short screen
    final store = await _openAppKeepView(t);
    final ids = [for (final e in store.carousel) e.id];
    for (var i = 0; i < 6 && i < ids.length; i++) {
      await _showExercise(t, store, ids[i]);
      expect(t.takeException(), isNull);
      final part = t.getRect(find.byKey(const ValueKey('exercise-part')));
      final (scene, _) = workoutLayout(_view(t).size, 146 / 2.75);
      expect(part.top, greaterThanOrEqualTo(scene.bottom + _view(t).top - 0.01));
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
/// Checks that the open row's controls show on the card before the first set,
/// then logs it. Returns the body height in the workout and the gap between the
/// card and the stage front, before and after the set.
Future<(double, double)> _pastDaysCard(WidgetTester t, int days, {int? otherSets}) async {
  _phone360(t);
  final prefs0 = <String, Object>{'profile_v1': jsonEncode(_profile('gainsgard').toJson())};
  SharedPreferences.setMockInitialValues(prefs0);
  var store = LogStore(await SharedPreferences.getInstance(), clock: () => _now);
  final g = _cards(store).firstWhere((g) => store.isWeighted(store.variantFor(g).id) && g.variants.length > 1);
  final id = store.variantFor(g).id;
  final past = otherSets == null ? id : g.variants.firstWhere((v) => v.id != id).id;
  final n = otherSets ?? 3;
  prefs0['sessions_v4'] = v4(jsonEncode({
    for (var i = 0; i < days; i++)
      '2026-11-${18 - i}': {
        'exercises': [
          {'exerciseId': past, 'sets': n, 'log': [for (var k = 0; k < n; k++) {'kg': 102 - k, 'reps': 4 + k}]},
        ],
      },
  }));
  SharedPreferences.setMockInitialValues(prefs0);
  store = LogStore(await SharedPreferences.getInstance(), clock: () => _now);
  expect(store.history.length, days);
  addCard(store, id);
  store.selectExercise(id);
  await t.pumpWidget(GymApp(store: store));
  await _frames(t);
  final part = find.byKey(const ValueKey('exercise-part'));
  double band() {
    final box = t.getRect(find.byType(WorkoutView));
    final inset = MediaQuery.paddingOf(t.element(part)).bottom;
    return box.top + workoutFrame(box.size, inset).front.top - t.getRect(part).bottom;
  }

  // Before the first set the days end the list (D375): the whole open row is
  // still in view.
  final ladder = t.getRect(find.byKey(const ValueKey('mod-area')));
  expect(ladder.height, greaterThanOrEqualTo(openRowHeight));
  expect(t.getRect(find.byKey(const ValueKey('log-strip'))).bottom, lessThanOrEqualTo(ladder.bottom + 0.01));
  expect(ladder.bottom, lessThanOrEqualTo(t.getRect(find.byKey(ValueKey('section-$id'))).bottom + 0.01));
  final list = t.getRect(find.byKey(const ValueKey('exercise-list')));
  final open = t.getRect(find.byKey(const ValueKey('open-set')));
  expect(open.top, greaterThanOrEqualTo(list.top - 0.01));
  expect(open.bottom, lessThanOrEqualTo(list.bottom + 0.01));
  final before = band();
  expect(t.takeException(), isNull);
  await setReps(t);
  await t.tap(find.byKey(const ValueKey('dialogue-done')));
  await _frames(t, 100);
  expect(find.byKey(const ValueKey('day-dot-new')), findsNothing);
  expect(t.takeException(), isNull);
  expect(band(), before);
  return (t.getSize(find.byKey(const ValueKey('mod-area'))).height, before);
}

void _pastDaysTests() {
  testWidgets('card on the 360 x 790 dp phone: no gap to the stage front, no history box (D239), one body height for 1 and 5 past days', (t) async {
    final (h0, band0) = await _pastDaysCard(t, 0);
    final (h1, band1) = await _pastDaysCard(t, 1);
    final (h5, band5) = await _pastDaysCard(t, 5);
    expect([band0, band1, band5], [0, 0, 0]);
    // The scene keeps one height (D440), with day rows or without.
    expect(h0, h1);
    expect(h5, h1, reason: 'one body height whatever the number of days');
    expect(find.byKey(const ValueKey('last-best')), findsNothing);
    expect(find.byKey(const ValueKey('last-time-label')), findsNothing);
    expect(find.byKey(const ValueKey('card-info')), findsNothing); // D189
    // The past days show in the coach bubble on a Buddy tap (D452).
    for (var i = 0; i < 10 && find.textContaining(RegExp(r'102\skg\s×\s4')).evaluate().isEmpty; i++) {
      await t.tap(find.byKey(const ValueKey('workout-character')));
      await _frames(t, 6);
    }
    expect(find.textContaining(RegExp(r'102\skg\s×\s4')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

}
