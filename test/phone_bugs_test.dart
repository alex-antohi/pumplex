// The four phone bugs of the simplify build (BUGS-phone.md, 3 to 6): the
// coach tip is cut, the header overflows at big text, the HISTORY fact has
// no unit, the loot lies behind UNDO.

import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/area_art.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/pumplex.dart';
import 'package:gym_app/views/area_scene.dart' show AreaScene;
import 'package:gym_app/views/coach_bubble.dart';

import 'flows/support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  flowSetUp();

  group('bug 3: the whole coach line shows', () {
    for (final (lang, scale) in [('en', 1.0), ('en', 1.6), ('ro', 1.0), ('ro', 1.6)]) {
      testWidgets('$lang at text $scale: each TIP, not cut, inside the scene', (t) async {
        if (lang == 'ro') bigRomanian(t);
        t.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final p = await phone(t);
        p.store.openCard('free');
        p.store.addToToday(bench);
        await p.show();
        await logSet(t);
        for (var i = 0; i < 6; i++) {
          await tapKey(t, 'workout-character');
          final line = t.renderObject<RenderParagraph>(k('coach-line'));
          expect(line.didExceedMaxLines, isFalse, reason: bubble(t));
          final box = t.getRect(k('coach-bubble'));
          expect(box.bottom, lessThanOrEqualTo(t.getRect(find.byType(AreaScene)).bottom), reason: bubble(t));
          expect(box.right, lessThanOrEqualTo(360));
        }
        expect(t.takeException(), isNull);
      });
    }
  });

  testWidgets('bug 4: at text 1.6 beside a centre camera hole the header arrow and the level bar show', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final p = await phone(t);
    // The OPPO: 360 x 791 dp, a 40 dp top inset with a centre hole.
    t.view.physicalSize = const Size(1080, 2372);
    t.view.padding = const FakeViewPadding(top: 120);
    t.view.displayFeatures = [
      const DisplayFeature(bounds: Rect.fromLTRB(504, 0, 576, 120), type: DisplayFeatureType.cutout, state: DisplayFeatureState.unknown),
    ];
    // A level with a long XP text.
    for (var i = 0; i < 12; i++) {
      pastWorkout(p, {squat: 10, bench: 10});
    }
    await p.show();
    final arrow = find.descendant(of: k('top-level'), matching: find.byWidgetPredicate((w) => w is PxIcon && w.id == 'next'));
    expect(t.getRect(arrow).right, lessThanOrEqualTo(360));
    expect(t.getRect(k('level-bar')).width, greaterThanOrEqualTo(60));
    expect(t.takeException(), isNull);
  });

  group('bug 5: the HISTORY line has a unit', () {
    String say(List<SetLog> sets) => coachText((key: 'buddy.history.last', args: {'sets': sets}));
    test('kilos with reps, one per weight', () {
      expect(say(const [SetLog(kg: 60, reps: 8), SetLog(kg: 62.5, reps: 6), SetLog(kg: 62.5, reps: 5)]), 'Last time: 60 kg × 8; 62.5 kg × 6, 5.');
    });
    test('sets with no reps: the kilos and the set count', () {
      expect(say(const [SetLog(kg: 62.5)]), 'Last time: 62.5 kg, 1 set.');
      expect(say(const [SetLog(kg: 62.5), SetLog(kg: 62.5), SetLog(kg: 62.5)]), 'Last time: 62.5 kg, 3 sets.');
      expect(say(const [SetLog(kg: 62.5, reps: 8), SetLog(kg: 62.5)]), 'Last time: 62.5 kg × 8; 62.5 kg, 1 set.');
    });
    test('bodyweight and empty sets', () {
      expect(say(const [SetLog(reps: 8), SetLog(kg: 0, reps: 6)]), 'Last time: 8 reps, 6 reps.');
      expect(say(const [SetLog(kg: 62.5, reps: 8), SetLog()]), 'Last time: 62.5 kg × 8; 1 set.');
    });
    testWidgets('Romanian decimal mark', (t) async {
      bigRomanian(t);
      expect(say(const [SetLog(kg: 62.5), SetLog(kg: 62.5)]), 'Data trecută: 62,5 kg, 2 serii.');
    });
  });

  group('bug 6: the loot is not behind UNDO', () {
    for (final area in areaArt.keys) {
      testWidgets('$area: after 13 sets no loot mark lies under the UNDO plate', (t) async {
        final p = await phone(
          t,
          profile: Profile(character: paladin.character, classId: 'paladin', difficultyId: 'sweat', areaId: area),
        );
        p.store.openCard('free');
        p.store.addToToday(bench);
        for (var i = 0; i < 13; i++) {
          p.store.addSet(bench);
        }
        await p.show();
        final art = areaArt[area]!;
        final scene = t.getRect(find.byType(AreaScene));
        final s = t.widget<AreaScene>(find.byType(AreaScene)).scale.toDouble();
        // The plate's face is 32 dp in a 44 dp target.
        final undo = t.getRect(k('undo-plate'));
        final face = Rect.fromLTRB(undo.left, undo.top + 6, undo.right, undo.bottom - 6);
        for (final (i, pos) in art.markPositions.indexed) {
          final size = art.markFifth != null && i % 5 == 4 ? art.markFifth!.size : art.mark.size;
          final r = Rect.fromLTWH(scene.left + pos.dx * s, scene.top + pos.dy * s, size.width * s, size.height * s);
          expect(r.overlaps(face), isFalse, reason: 'mark $i $r, UNDO $face');
        }
      });
    }
  });
}
