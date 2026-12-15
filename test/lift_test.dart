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

/// Card i is 120 + 8 dp of spacing high; held, its slot keeps all of it (D519).
const slot = 128.0;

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

Future<void> open(WidgetTester t, {int cards = 4, int days = 3, List<double>? heights, bool Function(int)? canTrash, bool still = false, bool neighbour = false, int day = 0, Size size = const Size(360, 780), FakeViewPadding? insets, String lang = 'en'}) async {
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
                              height: heights?[i] ?? 120,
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

// The row of pages while a day is held (D521): 80 % of the 360 dp width, 10 dp apart.
const _pageStep = 0.8 * 360 + 10;
// A held day makes room for the next page when its centre has moved 0.75 step
// from its own place (D523). The day name sits at x = 100, so 0.77 step keeps
// the finger out of the edge zone (24 dp); 0.7 step is short of the line.
const _toNext = _pageStep * 0.77, _short = _pageStep * 0.7;
const _rightEdge = Offset(358, 500);
const _rowPad = (360 - 0.8 * 360) / 2;

void main() {
  testWidgets('a long press lifts the card: its view floats, tilted, and nothing moves (D519)', (t) async {
    await open(t);
    final thumb = await longPress(t, k('title-0'));
    expect(seen, ['card lifted 0']);
    expect(k('lift-float'), findsOneWidget);
    expect(find.text('small 0'), findsOneWidget);
    final tilt = t.widget<Transform>(k('lift-float')).transform;
    expect(tilt.storage[1], closeTo(0.0523, 0.001), reason: 'about 3 degrees');
    expect(cardAt(t, 1).dy, 144 + slot, reason: 'the card below stays put');
    await release(t, thumb);
    expect(seen.last, 'card dropped 0>0');
    expect(k('lift-float'), findsNothing);
    expect(cardAt(t, 1).dy, 144 + slot);
  });

  testWidgets('after the lift no card moves, also after the slide time (D519)', (t) async {
    await open(t);
    final before = [for (var i = 0; i < 4; i++) cardAt(t, i)];
    final thumb = await longPress(t, k('title-1'));
    await t.pump(const Duration(milliseconds: 300));
    expect([for (var i = 0; i < 4; i++) cardAt(t, i)], before);
    expect(seen, ['card lifted 1'], reason: 'a still finger moves nothing');
    await release(t, thumb);
    expect(seen.last, 'card dropped 1>1');
    expect([for (var i = 0; i < 4; i++) cardAt(t, i)], before);
  });

  testWidgets('a card passes the next one when its top passes that card\'s middle (D519)', (t) async {
    // Card 1 is 64 dp from its place when its top reaches the middle of card 2.
    for (final (dy, to) in [(55.0, 1), (60.0, 1), (70.0, 2), (80.0, 2)]) {
      await open(t);
      final thumb = await longPress(t, k('title-1'));
      await dragTo(t, thumb, titleOf(1) + Offset(0, dy), from: titleOf(1));
      await release(t, thumb);
      expect(seen.last, 'card dropped 1>$to', reason: 'down by $dy');
    }
    for (final (dy, to) in [(-55.0, 2), (-70.0, 1), (-80.0, 1)]) {
      await open(t);
      final thumb = await longPress(t, k('title-2'));
      await dragTo(t, thumb, titleOf(2) + Offset(0, dy), from: titleOf(2));
      await release(t, thumb);
      expect(seen.last, 'card dropped 2>$to', reason: 'up by $dy');
    }
  });

  testWidgets('cards of very different heights: half of the card that is passed counts (D519)', (t) async {
    // Slots: 338 (card 0, an open card), 128, 128, 128.
    const tall = 330.0;
    Future<String> hold(int card, double dy) async {
      await open(t, heights: [tall, 120, 120, 120]);
      final from = t.getCenter(k('title-$card'));
      final thumb = await longPress(t, k('title-$card'));
      await dragTo(t, thumb, from + Offset(0, dy), from: from);
      await release(t, thumb);
      return seen.last;
    }

    // Card 1 up: the tall card's middle is 169 dp above the place of card 1.
    expect(await hold(1, -160), 'card dropped 1>1');
    expect(await hold(1, -175), 'card dropped 1>0');
    // The tall card down: card 1's middle is 64 dp below its place.
    expect(await hold(0, 60), 'card dropped 0>0');
    expect(await hold(0, 70), 'card dropped 0>1');
    // Down past card 1 and 2: 128 + 64.
    expect(await hold(0, 190), 'card dropped 0>1');
    expect(await hold(0, 195), 'card dropped 0>2');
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
    expect(cardAt(t, 2).dy, 144 + 2 * slot, reason: 'the gap lies after card 1');
    await release(t, thumb);
    expect(seen.last, 'card dropped 0>1');
  });

  testWidgets('a drag up to the top: the cards above slide down', (t) async {
    await open(t);
    final thumb = await longPress(t, k('title-2'));
    await dragTo(t, thumb, const Offset(100, 150), from: titleOf(2));
    expect(seen.last, 'card moved 0');
    expect(cardAt(t, 0).dy, 144 + slot);
    expect(cardAt(t, 1).dy, 144 + 2 * slot);
    expect(cardAt(t, 3).dy, 144 + 3 * slot);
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
    expect(find.text('page 0'), findsOneWidget, reason: 'the held page only: its place is empty (D523)');
    expect(k('lift-page-0'), findsNothing);
    // Pages are 80 % of 360 wide (D521), 10 apart, the held one in the middle.
    expect(t.getTopLeft(k('lift-page-1')).dx, _rowPad + _pageStep);
    expect(t.getTopLeft(k('lift-page-2')).dx, _rowPad + 2 * _pageStep);
    await release(t, thumb);
    expect(seen.last, 'day dropped 0>0');
    expect(k('lift-row'), findsNothing);
  });

  testWidgets('a sideways drag moves the day, and the others slide aside', (t) async {
    await open(t);
    final thumb = await longPress(t, k('day-name'));
    final from = t.getCenter(k('day-name'));
    // Short of the line: the space does not move (nothing jumps around).
    await dragTo(t, thumb, Offset(from.dx + _short, from.dy + 200), from: from);
    expect(seen, ['day lifted 0']);
    expect(t.getTopLeft(k('lift-page-1')).dx, _rowPad + _pageStep);
    // Past the line: the space moves on, with no edge scroll.
    await dragTo(t, thumb, Offset(from.dx + _toNext, from.dy + 200), from: from + const Offset(_short, 200));
    expect(seen, ['day lifted 0', 'day moved 1']);
    expect(t.getTopLeft(k('lift-page-2')).dx - t.getTopLeft(k('lift-page-1')).dx, 2 * _pageStep, reason: 'the space lies between them');
    await release(t, thumb);
    expect(seen.last, 'day dropped 0>1');
  });

  testWidgets('a day moved on and then back a little keeps its new place; back past the other line it returns', (t) async {
    await open(t);
    final thumb = await longPress(t, k('day-name'));
    final from = t.getCenter(k('day-name'));
    await dragTo(t, thumb, from + const Offset(_toNext, 200), from: from);
    expect(seen.last, 'day moved 1');
    await dragTo(t, thumb, from + const Offset(_short, 200), from: from + const Offset(_toNext, 200));
    expect(seen.last, 'day moved 1', reason: 'back a little: the same place');
    await dragTo(t, thumb, from + const Offset(_pageStep - _toNext, 200), from: from + const Offset(_short, 200));
    expect(seen.last, 'day moved 0', reason: 'back past the line on the other side');
    await release(t, thumb);
  });

  testWidgets('near the right edge the row scrolls to the last place', (t) async {
    await open(t, days: 5);
    final thumb = await longPress(t, k('day-name'));
    final from = t.getCenter(k('day-name'));
    await dragTo(t, thumb, _rightEdge, from: from);
    await frames(t, 120); // six seconds of slow edge scroll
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
    // The page follows the finger as it is taken: nothing moves under it.
    await dragTo(t, thumb, const Offset(30 + _short, 300), from: const Offset(30, 122));
    expect(seen, ['day lifted 0']);
    await dragTo(t, thumb, const Offset(30 + _pageStep * 0.85, 300), from: const Offset(30 + _short, 300));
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
