// DELETE CHARACTER (D139): the store wipes everything but the language.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/game/exercises.dart';
import 'package:gym_app/game/model.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/store.dart';

void main() {
  setUpAll(() {
    exerciseCatalog = ExerciseCatalog.parse(File(ExerciseCatalog.asset).readAsStringSync());
    I18n.instance.useJson({for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()});
  });

  test('deleteEverything wipes the data, keeps the language, and the setup runs again', () async {
    const profile = Profile(
      character: Character(sex: 'female'),
      classId: 'cablemancer',
      difficultyId: 'sofa',
      areaId: 'gainsgard',
    );
    SharedPreferences.setMockInitialValues({
      'profile_v1': jsonEncode(profile.toJson()),
      'favorites_v1': jsonEncode(['x']),
      I18n.prefsKey: 'ro',
    });
    final prefs = await SharedPreferences.getInstance();
    final store = LogStore(prefs, clock: () => DateTime(2026, 11, 30, 10));
    expect(store.profile, isNotNull);
    var told = 0;
    store.addListener(() => told++);

    await store.deleteEverything();

    expect(store.profile, isNull);
    expect(prefs.getKeys(), {I18n.prefsKey});
    expect(prefs.getString(I18n.prefsKey), 'ro');
    expect(told, 1);
  });
}
