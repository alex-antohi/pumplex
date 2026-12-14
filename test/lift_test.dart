// The lift engine (lib/views/lift.dart) on a plain screen: a trash place at
// the top, a day name, and a list of cards. The Home does not use it yet.

import 'dart:io';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/i18n.dart';
import 'package:gym_app/pumplex.dart';
import 'package:gym_app/views/lift.dart';

import 'flows/support.dart';

/// Card i is 120 + 8 dp of spacing high; held, it closes to 60 dp.
const slot = 128.0, held = 68.0;

/// What the engine told the caller.
final seen = <String>[];
var taps = 0;

LiftList _list(String name, int count, Widget Function(BuildContext, int) view, {EdgeInsets inset = EdgeInsets.zero, bool Function(int)? canTrash}) => LiftList(
      count: count,
      view: view,
      inset: inset,
      canTrash: canTrash,
      onLifted: (i) => seen.add('$name lifted $i'),
      onMoved: (to) => seen.add('$name moved $to'),
      onDropped: (from, to) => seen.add('$name dropped $from>$to'),
      onTrash: (i) => seen.add('$name trash $i'),
      onCancelled: (i) => seen.add('$name cancelled $i'),
    );

Future<void> open(WidgetTester t, {int cards = 4, int days = 3, bool Function(int)? canTrash, bool still = false, bool neighbour = false, int day = 0, Size size = const Size(360, 780), FakeViewPadding? insets, String lang = 'en'}) async {
  seen.clear();
  taps = 0;
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  if (insets != null) t.view.padding = insets;
  addTearDown(t.view.reset);
  I18n.instance.useJson({for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()}, lang: lang);
  addTearDown(() => I18n.instance.useJson({for (final l in I18n.languages) l: File(I18n.asset(l)).readAsStringSync()}, lang: 'en'));
  await t.pumpWidget(MaterialApp(
    theme: pumplexTheme(Brightness.dark),
    builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: still), child: child!),
    home: Scaffold(
      body: SafeArea(child: LiftLayer(
        cards: _list(
          'card',
          cards,
          (_, i) => SizedBox(height: 60, child: Text('small $i')),
          inset: const EdgeInsets.only(bottom: 8),
          canTrash: canTrash,
        ),
        days: _list('day', days, (_, i) => Center(child: Text('page $i'))),
        child: Column(
          children: [
            if (neighbour)
              const SizedBox(
                height: 0,
                child: SingleChildScrollView(child: LiftSlot(index: 0, child: SizedBox(height: 500))),
              ),
            const SizedBox(
              height: 100,
              child: Align(alignment: Alignment.topRight, child: LiftTrash()),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: LiftHandle(
                axis: Axis.horizontal,
                index: day,
                child: const SizedBox(key: ValueKey('day-name'), height: 44, width: 200, child: Text('DAY 1')),
              ),
            ),
            Expanded(
              child: LiftViewport(
                child: SingleChildScrollView(
                  key: const ValueKey('list'),
                  physics: const ClampingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < cards; i++)
                        LiftSlot(
                          key: ValueKey('slot-$i'),
                          index: i,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: SizedBox(
                              key: ValueKey('card-$i'),
                              height: 120,
                              child: Align(
                                alignment: Alignment.topLeft,
                                child: LiftHandle(
                                  axis: Axis.vertical,
                                  index: i,
                                  child: GestureDetector(
                                    onTap: () => taps++,
                                    child: SizedBox(key: ValueKey('title-$i'), height: 40, width: 200, child: Text('card $i')),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      )),
    ),
  ));
}

/// Card [i]'s top left on the screen, its slide counted.
Offset cardAt(WidgetTester t, int i) => t.getTopLeft(find.byKey(ValueKey('card-$i'), skipOffstage: false));

double scrolled(WidgetTester t) => t.state<ScrollableState>(find.byType(Scrollable)).position.pixels;

/// The list starts at y = 144: card i's title is at 144 + 128 i + 20.
Offset titleOf(int i) => Offset(100, 144 + slot * i + 20);

void main() {
  testWidgets('a long press lifts the card: its small form floats, tilted, and the rest closes up', (t) async {
    await open(t);
    final thumb = await longPress(t, k('title-0'));
    await frames(t); // the card closes up
    expect(seen, ['card lifted 0']);
    expect(k('lift-float'), findsOneWidget);
    expect(find.text('small 0'), findsOneWidget);
    final tilt = t.widget<Transform>(k('lift-float')).transform;
    expect(tilt.storage[1], closeTo(0.0523, 0.001), reason: 'about 3 degrees');
    expect(cardAt(t, 1).dy, 144 + held);
    await release(t, thumb);
    expect(seen.last, 'card dropped 0>0');
    expect(k('lift-float'), findsNothing);
    expect(cardAt(t, 1).dy, 144 + slot);
  });

  testWidgets('a tap still taps, and a finger that moves at once scrolls', (t) async {
    await open(t, cards: 8);
    await t.tap(k('title-1'));
    await frames(t);
    expect(taps, 1);
    await t.drag(k('title-2'), const Offset(0, -200));
    await frames(t);
    expect(scrolled(t), greaterThan(100));
    expect(seen, isEmpty);
  });

  testWidgets('a drag down past one card: the others make room and it drops there', (t) async {
    await open(t);
    final thumb = await longPress(t, k('title-0'));
    // Card 1 closed up is at 212..332: its middle is passed by the held card's.
    await dragTo(t, thumb, titleOf(0) + const Offset(0, 120), from: titleOf(0));
    expect(seen, ['card lifted 0', 'card moved 1']);
    expect(cardAt(t, 1).dy, 144, reason: 'card 1 slid up into the first place');
    expect(cardAt(t, 2).dy, 144 + slot + held, reason: 'the gap lies after card 1');
    await release(t, thumb);
    expect(seen.last, 'card dropped 0>1');
  });

  testWidgets('a drag up to the top: the cards above slide down', (t) async {
    await open(t);
    final thumb = await longPress(t, k('title-2'));
    await dragTo(t, thumb, const Offset(100, 150), from: titleOf(2));
    expect(seen.last, 'card moved 0');
    expect(cardAt(t, 0).dy, 144 + held);
    expect(cardAt(t, 1).dy, 144 + slot + held);
    expect(cardAt(t, 3).dy, 144 + 2 * slot + held);
    await release(t, thumb);
    expect(seen.last, 'card dropped 2>0');
  });

  testWidgets('only the finger point decides a drop on the trash (D486)', (t) async {
    await open(t);
    final thumb = await longPress(t, k('title-1'));
    final trash = t.getRect(k('lift-trash'));
    // The held card covers the trash, the finger stays 20 dp under it.
    await dragTo(t, thumb, Offset(trash.center.dx, trash.bottom + 20), from: titleOf(1));
    expect(k('lift-trash-hot'), findsNothing);
    await dragTo(t, thumb, trash.center, from: Offset(trash.center.dx, trash.bottom + 20));
    expect(k('lift-trash-hot'), findsOneWidget);
    seen.clear();
    await release(t, thumb);
    expect(seen, ['card trash 1']);
    expect(k('lift-trash-hot'), findsNothing);
  });

  testWidgets('the trash shows only while something is held, and can be off for a card', (t) async {
    await open(t, canTrash: (i) => i != 0);
    expect(k('lift-trash'), findsNothing);
    var thumb = await longPress(t, k('title-1'));
    expect(k('lift-trash'), findsOneWidget);
    expect(find.text('REMOVE'), findsOneWidget);
    await release(t, thumb);
    expect(k('lift-trash'), findsNothing);
    thumb = await longPress(t, k('title-0'));
    expect(k('lift-trash'), findsNothing);
    await release(t, thumb);
  });

  testWidgets('near the bottom edge the list scrolls on, and the card reaches the end', (t) async {
    await open(t, cards: 9);
    final thumb = await longPress(t, k('title-0'));
    await dragTo(t, thumb, const Offset(100, 778), from: titleOf(0));
    await frames(t, 40); // two seconds of edge scroll
    expect(scrolled(t), greaterThan(300));
    expect(seen.last, 'card moved 8');
    // Back near the top of the list, it scrolls back.
    final before = scrolled(t);
    await dragTo(t, thumb, const Offset(100, 150), from: const Offset(100, 778));
    expect(scrolled(t), lessThan(before));
    await release(t, thumb);
  });

  testWidgets('on the trash, above the list, nothing scrolls', (t) async {
    await open(t, cards: 9);
    await t.drag(k('list'), const Offset(0, -200));
    await frames(t);
    final before = scrolled(t);
    final thumb = await longPress(t, k('title-3'));
    await dragTo(t, thumb, const Offset(320, 40));
    await frames(t, 20);
    expect(scrolled(t), before);
    await release(t, thumb);
    expect(seen.last, 'card trash 3');
  });

  testWidgets('while a card is held, other taps and swipes do nothing', (t) async {
    await open(t, cards: 9);
    final other = await t.startGesture(t.getCenter(k('title-2')), pointer: 7);
    final thumb = await longPress(t, k('title-0'));
    await other.up(); // a finger that was already down
    await frames(t);
    await t.tapAt(titleOf(2));
    await t.dragFrom(const Offset(200, 600), const Offset(0, -200));
    await frames(t);
    expect(taps, 0);
    expect(scrolled(t), 0);
    expect(seen.where((s) => s.startsWith('card lifted')), ['card lifted 0']);
    await release(t, thumb);
    await t.tap(k('title-2'));
    expect(taps, 1);
  });

  testWidgets('the back button puts the card down with no drop', (t) async {
    await open(t);
    final thumb = await longPress(t, k('title-0'));
    await dragTo(t, thumb, const Offset(100, 300), from: titleOf(0));
    await phoneBack(t);
    expect(seen.last, 'card cancelled 0');
    expect(k('lift-float'), findsNothing);
    expect(cardAt(t, 1).dy, 144 + slot);
    seen.clear();
    await release(t, thumb);
    expect(seen, isEmpty);
  });

  testWidgets('a touch the system takes away cancels the lift', (t) async {
    await open(t);
    final thumb = await longPress(t, k('title-1'));
    await thumb.cancel();
    await frames(t);
    expect(seen.last, 'card cancelled 1');
    expect(k('lift-float'), findsNothing);
  });

  testWidgets('a light haptic on the lift and on the drop', (t) async {
    await open(t);
    final buzz = <Object?>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') buzz.add(call.arguments);
      return null;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    final thumb = await longPress(t, k('title-0'));
    expect(buzz, ['HapticFeedbackType.lightImpact']);
    await release(t, thumb);
    expect(buzz, ['HapticFeedbackType.lightImpact', 'HapticFeedbackType.lightImpact']);
  });

  testWidgets('reduced motion: the tilt is there at once and the moves are instant (D207)', (t) async {
    await open(t, still: true);
    final thumb = await t.startGesture(titleOf(0), kind: PointerDeviceKind.touch);
    await t.pump(const Duration(milliseconds: 450));
    await t.pump();
    expect(t.widget<Transform>(k('lift-float')).transform.storage[1], closeTo(0.0523, 0.001));
    await t.pump(); // the small card is measured
    await thumb.moveTo(titleOf(0) + const Offset(0, 120));
    await t.pump();
    await t.pump();
    expect(cardAt(t, 1).dy, 144);
    await thumb.up();
    await t.pump();
    expect(seen.last, 'card dropped 0>1', reason: 'no settle to wait for');
  });

  testWidgets('a long press on the day name lifts the day into a row of small pages', (t) async {
    await open(t);
    final thumb = await longPress(t, k('day-name'));
    expect(seen, ['day lifted 0']);
    expect(k('lift-row'), findsOneWidget);
    expect(find.text('page 0'), findsNWidgets(2), reason: 'the held page and its place');
    // Pages are 60 % of 360 wide, 10 apart, the held one in the middle.
    expect(t.getTopLeft(k('lift-page-0')).dx, 72);
    expect(t.getTopLeft(k('lift-page-1')).dx, 72 + 226);
    await release(t, thumb);
    expect(seen.last, 'day dropped 0>0');
    expect(k('lift-row'), findsNothing);
  });

  testWidgets('a sideways drag moves the day, and the others slide aside', (t) async {
    await open(t);
    final thumb = await longPress(t, k('day-name'));
    final from = t.getCenter(k('day-name'));
    await dragTo(t, thumb, Offset(300, from.dy + 200), from: from);
    expect(seen.last, 'day moved 1');
    expect(t.getTopLeft(k('lift-page-1')).dx, 72);
    expect(t.getTopLeft(k('lift-page-0')).dx, 72 + 226);
    await release(t, thumb);
    expect(seen.last, 'day dropped 0>1');
  });

  testWidgets('near the right edge the row scrolls to the last place', (t) async {
    await open(t, days: 5);
    final thumb = await longPress(t, k('day-name'));
    final from = t.getCenter(k('day-name'));
    await dragTo(t, thumb, const Offset(358, 500), from: from);
    await frames(t, 60); // three seconds of edge scroll
    expect(seen.last, 'day moved 4');
    await release(t, thumb);
    expect(seen.last, 'day dropped 0>4');
  });

  testWidgets('the day name at the left edge: a still finger moves no day and scrolls nothing', (t) async {
    await open(t, days: 5, day: 2);
    const at = Offset(20, 122); // on 'DAY 3', left of the page before it
    final thumb = await t.startGesture(at);
    await frames(t, 12);
    await thumb.moveTo(at + const Offset(1, 1));
    await frames(t, 20);
    expect(seen, ['day lifted 2']);
    await release(t, thumb);
    expect(seen.last, 'day dropped 2>2');
  });

  testWidgets('a day follows the finger from where it was taken', (t) async {
    await open(t);
    final thumb = await t.startGesture(const Offset(30, 122));
    await frames(t, 12);
    // 150 dp to the right: the middle of the page is over the second place.
    await dragTo(t, thumb, const Offset(180, 300), from: const Offset(30, 122));
    expect(seen.last, 'day moved 1');
    await release(t, thumb);
  });

  testWidgets('a card taken near the top of a scrolled list does not scroll it by itself', (t) async {
    await open(t, cards: 9);
    await t.drag(k('list'), const Offset(0, -slot));
    await frames(t);
    final before = scrolled(t);
    final at = t.getCenter(k('title-1')); // at the top of the list
    final thumb = await longPress(t, k('title-1'));
    await dragTo(t, thumb, at + const Offset(2, 2), from: at);
    await frames(t, 20);
    expect(scrolled(t), before);
    // Moved on toward the edge, it does scroll.
    await dragTo(t, thumb, at + const Offset(0, -18), from: at);
    await frames(t, 5);
    expect(scrolled(t), lessThan(before));
    await release(t, thumb);
  });

  testWidgets('a slot of another list does not count', (t) async {
    await open(t, neighbour: true);
    final thumb = await longPress(t, k('title-0'));
    await dragTo(t, thumb, titleOf(0) + const Offset(0, 120), from: titleOf(0));
    await release(t, thumb);
    expect(seen.last, 'card dropped 0>1');
  });

  testWidgets('back while the view settles keeps the drop', (t) async {
    await open(t);
    final thumb = await longPress(t, k('title-0'));
    await dragTo(t, thumb, titleOf(0) + const Offset(0, 120), from: titleOf(0));
    await thumb.up();
    await t.pump(const Duration(milliseconds: 30));
    await phoneBack(t);
    expect(seen.last, 'card dropped 0>1');
  });

  for (final size in const [Size(360, 780), Size(360, 791)]) {
    testWidgets('${size.height} dp with insets, Romanian at 1.6: the trash takes the card', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await open(t, size: size, insets: const FakeViewPadding(top: 36, bottom: 24), lang: 'ro');
      final from = t.getCenter(k('title-1'));
      final thumb = await longPress(t, k('title-1'));
      final trash = t.getRect(k('lift-trash'));
      expect(trash.top, greaterThanOrEqualTo(36));
      await dragTo(t, thumb, trash.center, from: from);
      expect(k('lift-trash-hot'), findsOneWidget);
      expect(t.takeException(), isNull);
      await release(t, thumb);
      expect(seen.last, 'card trash 1');
    });
  }

  testWidgets('a day dropped on the trash', (t) async {
    await open(t);
    final thumb = await longPress(t, k('day-name'));
    await dragTo(t, thumb, t.getCenter(k('lift-trash')), from: t.getCenter(k('day-name')));
    expect(k('lift-trash-hot'), findsOneWidget);
    seen.clear();
    await release(t, thumb);
    expect(seen, ['day trash 0']);
  });
}
