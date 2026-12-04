import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/main.dart' show GymApp;
import 'package:gym_app/store.dart';

/// The store of the app under test.
LogStore chalkStoreOf(WidgetTester t) => t.widget<GymApp>(find.byType(GymApp)).store;

/// Taps [target] (a button that opens CHALK). CHALK opens fresh (D143): the
/// open clears the picked words. To test the RESULTS view, the words in
/// `store.chalk` before the tap ([words]; null: none) are put back right
/// after the tap, before CHALK builds, so it starts on its results as it
/// would after the lifter picked them. With [words] null or empty CHALK
/// starts on the picker, whatever `store.chalk` held.
Future<void> tapOpeningChalk(WidgetTester t, Finder target, {Set<String>? words, LogStore? store, bool map = true}) async {
  final s = store ?? chalkStoreOf(t);
  final keep = {...(words ?? const <String>{})};
  await t.tap(target);
  if (keep.isNotEmpty) {
    s.setChalk(keep);
  } else if (map) {
    await showChalkMap(t);
  }
}

/// CHALK's first screen is the grouped rows (D171). Most CHALK tests are about
/// the visual map (D87) behind FILTERS: this waits for the rows and taps
/// FILTERS. It does nothing when the rows are not there.
Future<void> showChalkMap(WidgetTester t) async {
  final filters = find.byKey(const ValueKey('chalk-filters'));
  // The sheet slides in: let it settle first.
  for (var i = 0; i < 20; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
  if (find.byKey(const ValueKey('chalk-rows-view')).evaluate().isEmpty || filters.evaluate().isEmpty) return;
  await t.tap(filters);
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// Opens the CHALK sheet from the Today carousel: goes to the ADD EXERCISE
/// card (the last one) and taps its button. The swipe goes round: from the
/// first Today card, one swipe right shows the last card.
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
  final first = find.byKey(const ValueKey('today-dot-0'));
  if (button.evaluate().isEmpty && first.evaluate().isNotEmpty) {
    await t.tap(first);
    await frames();
  }
  for (var i = 0; i < 30 && button.evaluate().isEmpty; i++) {
    await t.fling(find.byKey(const ValueKey('exercise-card')), const Offset(300, 0), 1000);
    await frames();
  }
  await frames();
  await tapOpeningChalk(t, button, words: words);
  await frames();
}
