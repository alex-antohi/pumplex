// The buddy's turn (lifting buddy ticket 03, D232, D233): after DONE the lifter does one lift, then idles.
// Every card but the two curl cards plays the generic lift: the front squat's poses and timing
// (docs/moodboard/animation), drawn by taking leg rows out of the lifter's own layers.

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/model.dart';
import 'package:gym_app/pumplex.dart';
import 'package:gym_app/views/area_life.dart';
import 'package:gym_app/views/lifter_anim.dart';
import 'package:gym_app/views/palette_atlas.dart';
import 'package:gym_app/views/sprite.dart';

const _char = Character(sex: 'female', height: 50, muscle: 50, fat: 50);

Widget _lifter(ValueListenable<String?>? move, {bool reduce = false}) => MaterialApp(
      theme: pumplexTheme(Brightness.dark),
      home: MediaQuery(
        data: MediaQueryData(size: const Size(400, 800), disableAnimations: reduce),
        child: Center(child: SizedBox(width: 300, height: 400, child: CharacterSprite(character: _char, classId: 'paladin', move: move))),
      ),
    );

int _rows(WidgetTester t) => t.widget<AtlasSprite>(find.byKey(const ValueKey('character-sprite'))).rows!.length;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    LifeFx.enabled = true;
    PaletteAtlas.useShader = false;
  });
  tearDown(() {
    LifeFx.enabled = false;
    PaletteAtlas.useShader = true;
  });

  test('the squat: the poses of the front squat frames, two reps in 2 to 3 s, ends standing', () {
    final ms = squatSteps.fold<int>(0, (a, s) => a + s.ms);
    expect(ms, inInclusiveRange(2000, 3000));
    expect(squatSteps.map((s) => s.drop).reduce((a, b) => a > b ? a : b), 6, reason: 'bottom: 6 art rows down');
    expect(squatSteps.where((s) => s.drop == 6).length, 2, reason: 'two reps');
  });

  test('squatRows takes out leg rows only, in every height model', () {
    for (final h in [0, 25, 50, 75, 100]) {
      final rows = heightRows(h);
      for (var d = 0; d <= 6; d++) {
        final out = squatRows(rows, d);
        expect(out.length, rows.length - d, reason: 'height $h, drop $d');
        final gone = [...rows];
        for (final r in out) {
          gone.remove(r);
        }
        expect(gone.every((r) => r >= 44 && r <= 53), isTrue, reason: 'height $h: $gone are leg rows');
        expect(out.first, rows.first, reason: 'the head stays whole');
        expect(out.sublist(out.length - 10), rows.sublist(rows.length - 10), reason: 'the feet stay whole');
      }
    }
  });

  testWidgets('DONE on a card with no move: the squat plays once, then the lifter idles; a new DONE restarts it', (t) async {
    final move = ValueNotifier<String?>(null);
    await t.pumpWidget(_lifter(move));
    final full = _rows(t);
    LifterFx.lift.value++;
    await t.pump();
    final seen = <int>{};
    for (var i = 0; i < 30; i++) {
      seen.add(_rows(t));
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(seen, containsAll([full - 2, full - 3, full - 5, full - 6]), reason: 'the squat dips');
    await t.pump(const Duration(seconds: 3));
    expect(_rows(t), full, reason: 'idle after the lift');
    // Restart: 2 s in, then DONE again: 1 s later it still squats.
    LifterFx.lift.value++;
    await t.pump(const Duration(seconds: 2));
    LifterFx.lift.value++;
    await t.pump();
    var dips = false;
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
      dips |= _rows(t) < full;
    }
    expect(dips, isTrue, reason: 'restarted');
    await t.pump(const Duration(seconds: 3));
    expect(_rows(t), full);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('LifterFx.rest ends the lift at once; the next DONE lifts again (D232, D279)', (t) async {
    final move = ValueNotifier<String?>(null);
    await t.pumpWidget(_lifter(move));
    final full = _rows(t);
    LifterFx.lift.value++;
    await t.pump(const Duration(milliseconds: 500));
    expect(_rows(t), lessThan(full), reason: 'in the dip');
    LifterFx.rest.value++;
    await t.pump();
    expect(_rows(t), full, reason: 'standing at once');
    await t.pump(const Duration(seconds: 1));
    expect(_rows(t), full, reason: 'no step of the old lift comes back');
    LifterFx.lift.value++;
    await t.pump(const Duration(milliseconds: 500));
    expect(_rows(t), lessThan(full));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('no lift outside the workout (no move listenable) and with animations off', (t) async {
    await t.pumpWidget(_lifter(null));
    final full = _rows(t);
    LifterFx.lift.value++;
    await t.pump(const Duration(milliseconds: 600));
    expect(_rows(t), full, reason: 'the tile, the profile, the setup');
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(_lifter(ValueNotifier<String?>(null), reduce: true));
    LifterFx.lift.value++;
    await t.pump(const Duration(milliseconds: 600));
    expect(_rows(t), full, reason: 'animations off');
    await t.pumpWidget(const SizedBox());
  });
}
