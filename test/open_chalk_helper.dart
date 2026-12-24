import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/main.dart' show GymApp;
import 'package:gym_app/pumplex.dart' show pumplexTheme;
import 'package:gym_app/store.dart';
import 'package:gym_app/views/chalk.dart' show GearRack;

/// The store of the app under test.
LogStore chalkStoreOf(WidgetTester t) => t.widget<GymApp>(find.byType(GymApp)).store;

/// Taps [target] (a button that opens CHALK). CHALK opens fresh (D143): the
/// open clears the picked words. To test the RESULTS view, the words in
/// `store.chalk` before the tap ([words]; null: none) are put back right
/// after the tap, before CHALK builds, so it starts on its results as it
/// would after a swap. With [words] null or empty CHALK starts with nothing picked.
Future<void> tapOpeningChalk(WidgetTester t, Finder target, {Set<String>? words, LogStore? store}) async {
  final s = store ?? chalkStoreOf(t);
  final keep = {...(words ?? const <String>{})};
  await t.tap(target);
  if (keep.isNotEmpty) {
    s.setChalk(keep);
  }
}

/// Opens the CHALK sheet from + ADD EXERCISE at the end of the list (D451).
///
/// [carryWords] true: the words set in `store.chalk` before the call are
/// shown (the results view), see [tapOpeningChalk]; false: CHALK opens as it
/// does for the lifter, with nothing picked.
Future<void> openChalkSheet(WidgetTester t, {bool carryWords = true}) async {
  final button = find.byKey(const ValueKey('today-open-chalk'));
  final words = carryWords ? chalkStoreOf(t).chalk : const <String>{};
  Future<void> frames() async {
    for (var f = 0; f < 10; f++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  await frames();
  await t.ensureVisible(button);
  await frames();
  await tapOpeningChalk(t, button, words: words);
  await frames();
}

/// Shows the gear rack on its own, with the padding of the BUILD A PLAN sheet
/// that hosts it (buildPlanFromGear). CHALK has no rack (owner, 24 Dec 2026).
Future<void> pumpGearRack(WidgetTester t, LogStore store) async {
  await t.pumpWidget(MaterialApp(
    theme: pumplexTheme(),
    home: Scaffold(body: SingleChildScrollView(padding: const EdgeInsets.all(14), child: GearRack(store: store))),
  ));
  await t.pump(const Duration(milliseconds: 100));
}
