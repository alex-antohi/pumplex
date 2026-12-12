// D203: the "no value" word of the Angle axis is no longer Flat on a standing
// or floor move. The ids of the list do not change (saved logs point at them).

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/exercises.dart';

void main() {
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  /// The "no value" angle words of the variants of move [base] (made of tool [equip], or any).
  Set<String> words(String base, {String? equip}) => {
        for (final e in exerciseCatalog.all)
          if (e.base == base && (equip == null || e.mods['equip'] == equip) && e.mods['angle'] == null && e.none['angle'] != null) e.none['angle']!,
      };

  test('floor moves say Floor, standing moves say Standing, benches stay Flat', () {
    for (final b in ['Push-Up', 'Pike Push-Up', 'Inverted Row', 'Crunch', 'Sit-Up', 'Oblique Crunch', 'Reverse Crunch']) {
      expect(words(b, equip: 'Bodyweight'), {'Floor'}, reason: b);
    }
    expect(words('Fly', equip: 'Cable'), {'Standing'});
    expect(words('Chest Press', equip: 'Cable'), {'Standing'});
    expect(words('Fly', equip: 'Dumbbell'), {'Flat'});
    expect(words('Bench Press'), {'Flat'});
    expect(words('Skullcrusher'), {'Flat'});
    // The machine chest press and the machine fly keep the default (no `none`).
    expect(exerciseCatalog.byId['Machine_Bench_Press']!.none['angle'], isNot(anyOf('Floor', 'Standing')));
  });

  test('a bench on a front or lateral raise is a position, like a curl (R5)', () {
    for (final id in ['Front_Incline_Dumbbell_Raise', 'One-Arm_Incline_Lateral_Raise']) {
      final e = exerciseCatalog.byId[id]!;
      expect(e.mods['position'], 'Incline Bench', reason: id);
      expect(e.mods['angle'], isNull, reason: id);
    }
    // Front Raise and Lateral Raise have no Angle axis left.
    for (final b in ['Front Raise', 'Lateral Raise']) {
      expect([for (final e in exerciseCatalog.all) if (e.base == b && e.mods['angle'] != null) e.id], isEmpty, reason: b);
    }
    expect(words('Front Raise', equip: 'Dumbbell'), isEmpty);
    expect(exerciseCatalog.byId['Front_Dumbbell_Raise']!.none['position'], 'Standing');
  });

  test('the ids of the list did not change', () {
    // 533 exercises (the count before D203); every id still there; the three moves keep their base.
    expect(exerciseCatalog.all.length, 533);
    for (final id in [
      'Front_Incline_Dumbbell_Raise', 'One-Arm_Incline_Lateral_Raise', 'Pushups', 'Decline_Push-Up', 'Incline_Cable_Chest_Press',
      'Standing_Cable_Chest_Press', 'Cable_Chest_Press', 'Crunches', 'Sit-Up', 'Inverted_Row', 'Pike_Push-Up', 'Decline_Cable_Fly',
      'Single-Arm_Cable_Crossover', 'push-up|rings|decline', 'sit-up|bodyweight|weighted|decline',
    ]) {
      expect(exerciseCatalog.byId[id], isNotNull, reason: id);
    }
    expect(exerciseCatalog.byId['Front_Incline_Dumbbell_Raise']!.base, 'Front Raise');
    expect(exerciseCatalog.byId['One-Arm_Incline_Lateral_Raise']!.base, 'Lateral Raise');
  });
}
