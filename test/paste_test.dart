import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/paste.dart';

const _en = '''
UPPER A:
1. Bench press 4x8 @80kg
- Bent over row 4x8
OHP 3x10
Lat pulldown 3x12
Skullcrushers 3x12
DB curls 3x12

Lower A
Squat 5x5
RDL 3x8
Leg press 3x12
Leg curl 3x12
Calf raises 4x15
Plank 3x60s
''';

const _ro = '''
Ziua 1
Împins la piept cu halteră 4x8
Tracțiuni 3x8
Genuflexiuni 5x5
Îndreptări românești 3x8
Fandări 3x10
Flotări 3x15
walk the dog
Ziua 2:
- Ramat aplecat 4x8
• Presă umeri cu gantere 3x10
Flexii biceps 3x12
Abdomene 3x20
Scândură 3x45s
''';

bool _all(CatalogExercise e) => true;

void main() {
  setUpAll(() => exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync()));

  String name(String id) => exerciseCatalog.byId[id]!.name;

  test('English notes plan: 2 days, 6 matches each', () {
    final days = parsePlanText(_en, fits: _all);
    expect(days.length, 2);
    expect(days[0].title, 'UPPER A');
    expect(days[1].title, 'Lower A');
    for (final d in days) {
      expect(d.ids.length, 6, reason: '${d.title}: ${d.unmatched}');
      expect(d.unmatched, isEmpty);
      for (final id in d.ids) {
        expect(exerciseCatalog.byId[id], isNotNull);
      }
    }
    final up = days[0].ids.map(name).toList();
    expect(up[0], 'Barbell Bench Press');
    expect(up[1], contains('Row'));
    expect(up[2], contains('Shoulder Press'));
    expect(up[3], 'Lat Pulldown');
    expect(up[4], contains('Skullcrusher'));
    expect(up[5], contains('Curl'));
    final low = days[1].ids.map(name).toList();
    expect(low[0], contains('Squat'));
    expect(low[1], contains('Romanian'));
    expect(low[2], contains('Leg Press'));
    expect(low[3], contains('Leg Curl'));
    expect(low[4], contains('Calf Raise'));
    expect(low[5], contains('Plank'));
  });

  test('Romanian plan and unmatched lines', () {
    final days = parsePlanText(_ro, fits: _all);
    expect(days.length, 2);
    expect(days[0].title, 'Ziua 1');
    expect(days[1].title, 'Ziua 2');
    expect(days[0].unmatched, ['walk the dog']);
    expect(days[0].ids.length, 6);
    expect(name(days[0].ids[0]), 'Barbell Bench Press');
    expect(name(days[0].ids[1]), contains('Pull-Up'));
    expect(name(days[0].ids[3]), contains('Romanian'));
    expect(days[1].unmatched, isEmpty);
    expect(days[1].ids.length, 5);
    expect(name(days[1].ids[1]), contains('Dumbbell Shoulder Press'));
  });

  test('tool words and gear pick the variant', () {
    expect(name(matchExerciseLine('Dumbbell bench press 3x10', fits: _all)!), 'Dumbbell Bench Press');
    expect(name(matchExerciseLine('DB bench 3x10', fits: _all)!), 'Dumbbell Bench Press');
    final home = matchExerciseLine('Bench press', fits: (e) => e.equipment == 'dumbbell' || e.equipment == 'body only');
    expect(exerciseCatalog.byId[home]!.equipment, 'dumbbell');
    expect(matchExerciseLine('walk the dog', fits: _all), isNull);
    expect(matchExerciseLine('', fits: _all), isNull);
  });

  test('no headings gives one day; empty days are dropped', () {
    final days = parsePlanText('Squat 5x5\nDips 3x10\n\nPush:\n', fits: _all);
    expect(days.length, 1);
    expect(days.single.title, isNull);
    expect(days.single.ids.length, 2);
  });

  test('common names with hyphens and plurals match a sensible move', () {
    const want = {
      'Pull-ups': 'pull',
      'Pull ups': 'pull',
      'Pullups': 'pull',
      'Chin-ups': 'chin',
      'Push-ups': 'push',
      'Sit-ups': 'sit',
      'Dips': 'dip',
      'Lunges': 'lunge',
      'Hip thrusts': 'thrust',
      'Face pulls': 'face pull',
      'Lateral raises': 'lateral raise',
      'Leg extensions': 'leg extension',
      'Calf raises': 'calf raise',
      'Bulgarian split squats': 'split squat',
      'Romanian deadlifts': 'romanian deadlift',
      'Hammer curls': 'hammer curl',
      'Tricep pushdowns': 'pushdown',
      'Skull crushers': 'skull',
      'Planks': 'plank',
      'Burpees': 'burpee',
    };
    for (final e in want.entries) {
      final id = matchExerciseLine('${e.key} 3x10', fits: _all);
      expect(id, isNotNull, reason: e.key);
      final n = name(id!).toLowerCase().replaceAll('-', ' ');
      final w = e.value;
      expect(n.contains(w) || n.replaceAll(' ', '').contains(w.replaceAll(' ', '')), isTrue,
          reason: '${e.key} -> ${name(id)}');
    }
  });
}
