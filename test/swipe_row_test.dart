// The swipe row (swipe-log ticket 01): a set row that follows a sideways
// drag, paints a colour and a word under it, and acts only when the finger
// lifts past half the row width (D513). A side with no action does not move;
// a side that cannot act resists (D514). A held step button latches the row
// until the finger lifts. The nudge moves only the look and a touch stops it
// (D517); it is off with reduced motion (D207). The state is keyed per set.
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/pumplex.dart' show pumplexTheme;
import 'package:gym_app/views/number_inputs.dart';
import 'package:gym_app/views/swipe_row.dart';

const _width = 360.0, _height = 60.0;

Finder get _row => find.byType(SwipeRow);
Finder _text(String s) => find.text(s);

/// The row's child, to read how far its look moved.
Finder get _face => find.byKey(const ValueKey('face'));

double _dx(WidgetTester t) => t.getTopLeft(_face).dx;

/// Records the haptics.
List<String> _haptics(WidgetTester t) {
  final buzz = <String>[];
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'HapticFeedback.vibrate') buzz.add('${call.arguments}');
    return null;
  });
  addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
  return buzz;
}

Widget _face0({Widget? child}) => Container(key: const ValueKey('face'), height: _height, color: Colors.white, child: child);

Future<void> _show(
  WidgetTester t, {
  Key? key,
  VoidCallback? onRight,
  VoidCallback? onLeft,
  bool Function()? canRight,
  String? rightLabel,
  String? leftLabel = 'DELETE',
  String? rightAction,
  String? leftAction,
  bool nudge = false,
  bool still = false,
  VoidCallback? onNudged,
  Widget? child,
  Widget Function(Widget row)? around,
}) async {
  t.view.physicalSize = const Size(_width * 3, 780 * 3);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  final row = SwipeRow(
    key: key ?? SwipeRow.keyOf('bench', 0),
    onRight: onRight,
    canRight: canRight,
    rightColor: Colors.lime,
    rightLabel: rightLabel,
    onLeft: onLeft,
    leftColor: Colors.pink,
    leftLabel: leftLabel,
    rightAction: rightAction,
    leftAction: leftAction,
    nudge: nudge,
    onNudged: onNudged,
    child: child ?? _face0(),
  );
  await t.pumpWidget(MediaQuery(
    data: MediaQueryData(size: const Size(_width, 780), disableAnimations: still),
    child: MaterialApp(theme: pumplexTheme(), home: Scaffold(body: around?.call(row) ?? Align(alignment: Alignment.topLeft, child: row))),
  ));
}

/// A drag of [fraction] of the row width from the row's middle, then a lift.
Future<void> _swipe(WidgetTester t, double fraction, {Duration step = const Duration(milliseconds: 16), int steps = 12}) async {
  final g = await t.startGesture(t.getCenter(_row), kind: PointerDeviceKind.touch);
  for (var i = 1; i <= steps; i++) {
    await g.moveBy(Offset(_width * fraction / steps, 0));
    await t.pump(step);
  }
  await g.up();
  await t.pump();
}

void main() {
  // The nudge is off in tests (flutter_test_config.dart): these need it.
  setUp(() => SwipeRow.nudges = true);
  tearDown(() => SwipeRow.nudges = false);

  testWidgets('the row follows a sideways drag; the colour and the word show under it', (t) async {
    await _show(t, onRight: () {}, onLeft: () {}, rightLabel: 'DONE');
    final g = await t.startGesture(t.getCenter(_row), kind: PointerDeviceKind.touch);
    await g.moveBy(const Offset(40, 0));
    await t.pump();
    await g.moveBy(const Offset(40, 0));
    await t.pump();
    expect(_dx(t), closeTo(80, 0.5));
    expect(_text('DONE'), findsOneWidget);
    expect(_text('DELETE'), findsNothing);
    await g.moveBy(const Offset(-160, 0));
    await t.pump();
    expect(_dx(t), closeTo(-80, 0.5));
    expect(_text('DELETE'), findsOneWidget);
    expect(_text('DONE'), findsNothing);
    await g.up();
    await t.pumpAndSettle();
    expect(_dx(t), 0);
  });

  testWidgets('a vertical drag is not claimed: the list around it scrolls', (t) async {
    final scroll = ScrollController();
    await _show(t, onRight: () {}, onLeft: () {}, around: (row) => ListView(controller: scroll, children: [row, const SizedBox(height: 2000)]));
    await t.drag(_row, const Offset(0, -200));
    await t.pumpAndSettle();
    expect(scroll.offset, greaterThan(100));
  });

  testWidgets('release at half the width or more acts; earlier the row springs back', (t) async {
    var right = 0, left = 0;
    await _show(t, onRight: () => right++, onLeft: () => left++);
    await _swipe(t, 0.45);
    await t.pumpAndSettle();
    expect((right, left), (0, 0));
    expect(_dx(t), 0);
    await _swipe(t, 0.55);
    expect((right, left), (1, 0));
    await t.pumpAndSettle();
    expect(_dx(t), 0);
    await _swipe(t, -0.6);
    expect((right, left), (1, 1));
  });

  testWidgets('a fast flick that ends before half never acts (D513)', (t) async {
    var right = 0, left = 0;
    await _show(t, onRight: () => right++, onLeft: () => left++);
    await t.fling(_row, const Offset(120, 0), 3000);
    await t.pumpAndSettle();
    await t.fling(_row, const Offset(-120, 0), 3000);
    await t.pumpAndSettle();
    expect((right, left), (0, 0));
  });

  testWidgets('a side with no action does not move', (t) async {
    var right = 0;
    await _show(t, onRight: () => right++);
    final g = await t.startGesture(t.getCenter(_row), kind: PointerDeviceKind.touch);
    await g.moveBy(const Offset(-100, 0));
    await t.pump();
    await g.moveBy(const Offset(-100, 0));
    await t.pump();
    expect(_dx(t), 0);
    expect(_text('DELETE'), findsNothing);
    await g.up();
    await t.pumpAndSettle();
    expect(right, 0);
  });

  testWidgets('a light haptic tick when the row crosses half (D513)', (t) async {
    final buzz = _haptics(t);
    await _show(t, onRight: () {}, onLeft: () {});
    final g = await t.startGesture(t.getCenter(_row), kind: PointerDeviceKind.touch);
    await g.moveBy(const Offset(170, 0));
    await t.pump();
    expect(buzz, isEmpty);
    await g.moveBy(const Offset(20, 0)); // 190: past 180
    await t.pump();
    expect(buzz, ['HapticFeedbackType.lightImpact']);
    await g.moveBy(const Offset(20, 0)); // still past: no more ticks
    await t.pump();
    expect(buzz, ['HapticFeedbackType.lightImpact']);
    await g.moveBy(const Offset(-60, 0)); // back under half: a tick again
    await t.pump();
    expect(buzz, ['HapticFeedbackType.lightImpact', 'HapticFeedbackType.lightImpact']);
    await g.up();
    await t.pumpAndSettle();
  });

  testWidgets('a side that cannot act moves a little, shows no colour, springs back, rejects (D514)', (t) async {
    final buzz = _haptics(t);
    var right = 0;
    await _show(t, onRight: () => right++, canRight: () => false, rightLabel: 'LOG');
    final g = await t.startGesture(t.getCenter(_row), kind: PointerDeviceKind.touch);
    for (var i = 0; i < 6; i++) {
      await g.moveBy(const Offset(40, 0));
      await t.pump();
    }
    expect(_dx(t), greaterThan(0));
    expect(_dx(t), lessThanOrEqualTo(SwipeRow.resist));
    expect(_text('LOG'), findsNothing);
    final under = find.descendant(of: _row, matching: find.byWidgetPredicate((w) => w is ColoredBox && w.color == Colors.lime));
    expect(under, findsNothing);
    await g.up();
    await t.pumpAndSettle();
    expect(right, 0);
    expect(_dx(t), 0);
    expect(buzz, ['HapticFeedbackType.heavyImpact']);
  });

  testWidgets('hold latch: a step button that repeated holds the row until the finger is up', (t) async {
    var right = 0, steps = 0;
    await _show(
      t,
      onRight: () => right++,
      child: _face0(
        child: Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(width: 80, child: StepButton(key: const ValueKey('plus'), label: '+', fill: Colors.white, onStep: () => ++steps > 0)),
        ),
      ),
    );
    final g = await t.startGesture(t.getCenter(find.byKey(const ValueKey('plus'))), kind: PointerDeviceKind.touch);
    await t.pump(const Duration(milliseconds: 800)); // repeats after 500 ms
    expect(steps, greaterThan(1));
    for (var i = 0; i < 10; i++) {
      await g.moveBy(const Offset(30, 0)); // the drift cancels the tap and clears held
      await t.pump(const Duration(milliseconds: 16));
    }
    expect(StepButton.held.value, isFalse);
    expect(_dx(t), 0);
    await g.up();
    await t.pumpAndSettle();
    expect(right, 0);
    // The next finger swipes as usual.
    await _swipe(t, 0.6);
    expect(right, 1);
  });

  testWidgets('the nudge slides the look right and back once; taps hit where the row stands (D517)', (t) async {
    var taps = 0;
    await _show(
      t,
      onRight: () {},
      nudge: true,
      child: _face0(child: Align(alignment: Alignment.centerLeft, child: SizedBox(width: 60, child: TextButton(key: const ValueKey('btn'), onPressed: () => taps++, child: const Text('B'))))),
    );
    var most = 0.0;
    for (var i = 0; i < 40; i++) {
      await t.pump(const Duration(milliseconds: 50));
      most = _dx(t) > most ? _dx(t) : most;
    }
    expect(most, greaterThan(8));
    expect(_dx(t), 0);
    // Once only, also after a rebuild.
    await _show(t, onRight: () {}, nudge: true);
    await t.pump(const Duration(milliseconds: 600));
    expect(_dx(t), 0);
    expect(taps, 0);
  });

  testWidgets('a tap during the nudge hits the button under the finger and stops the nudge (D517)', (t) async {
    var taps = 0;
    await _show(
      t,
      onRight: () {},
      nudge: true,
      child: _face0(child: Align(alignment: Alignment.centerLeft, child: SizedBox(width: 60, child: TextButton(key: const ValueKey('btn'), onPressed: () => taps++, child: const Text('B'))))),
    );
    final at = t.getCenter(find.byKey(const ValueKey('btn')));
    var moved = false;
    for (var i = 0; i < 20 && !moved; i++) {
      await t.pump(const Duration(milliseconds: 40));
      moved = _dx(t) > 8;
    }
    expect(moved, isTrue);
    // The button's left edge where it stands: its look has moved past it.
    await t.tapAt(at - const Offset(27, 0));
    await t.pump();
    expect(taps, 1);
    expect(_dx(t), 0);
    await t.pump(const Duration(milliseconds: 300));
    expect(_dx(t), 0);
  });

  testWidgets('onNudged is called once, when the nudge starts', (t) async {
    var calls = 0;
    await _show(t, onRight: () {}, nudge: true, onNudged: () => calls++);
    await t.pump(const Duration(milliseconds: 1500));
    await _show(t, onRight: () {}, nudge: true, onNudged: () => calls++);
    await t.pump(const Duration(milliseconds: 1500));
    expect(calls, 1);
  });

  testWidgets('no nudge and no onNudged when nudges are off (tests)', (t) async {
    SwipeRow.nudges = false;
    var calls = 0;
    await _show(t, onRight: () {}, nudge: true, onNudged: () => calls++);
    for (var i = 0; i < 30; i++) {
      await t.pump(const Duration(milliseconds: 50));
      expect(_dx(t), 0);
    }
    expect(calls, 0);
  });

  testWidgets('no nudge with reduced motion (D207)', (t) async {
    await _show(t, onRight: () {}, nudge: true, still: true);
    for (var i = 0; i < 30; i++) {
      await t.pump(const Duration(milliseconds: 50));
      expect(_dx(t), 0);
    }
  });

  testWidgets('the state is keyed per set: a drag or a nudge never passes to the next row', (t) async {
    await _show(t, key: SwipeRow.keyOf('bench', 0), onRight: () {}, onLeft: () {});
    final g = await t.startGesture(t.getCenter(_row), kind: PointerDeviceKind.touch);
    await g.moveBy(const Offset(60, 0));
    await t.pump();
    await g.moveBy(const Offset(60, 0));
    await t.pump();
    expect(_dx(t), closeTo(120, 0.5));
    // The set logs elsewhere and the next set takes this place: it starts still.
    await _show(t, key: SwipeRow.keyOf('bench', 1), onRight: () {}, onLeft: () {});
    expect(_dx(t), 0);
    await g.up();
    await t.pumpAndSettle();
    expect(SwipeRow.keyOf('bench', 1), isNot(SwipeRow.keyOf('bench', 0)));
    expect(SwipeRow.keyOf('bench', 1), SwipeRow.keyOf('bench', 1));
    // A nudge that ran on one set runs on the next one too.
    await _show(t, key: SwipeRow.keyOf('bench', 2), onRight: () {}, nudge: true);
    await t.pump(const Duration(milliseconds: 1500));
    await _show(t, key: SwipeRow.keyOf('bench', 3), onRight: () {}, nudge: true);
    var most = 0.0;
    for (var i = 0; i < 30; i++) {
      await t.pump(const Duration(milliseconds: 50));
      most = _dx(t) > most ? _dx(t) : most;
    }
    expect(most, greaterThan(8));
  });

  testWidgets('a swipe on the row never changes the page; a swipe beside it does', (t) async {
    final pages = PageController();
    var right = 0;
    await _show(
      t,
      onRight: () => right++,
      around: (row) => PageView(controller: pages, children: [
        Column(children: [row, const Expanded(child: SizedBox.expand(key: ValueKey('beside')))]),
        const SizedBox.expand(),
      ]),
    );
    await _swipe(t, -0.7);
    await t.pumpAndSettle();
    expect(pages.page, 0);
    await _swipe(t, 0.7);
    await t.pumpAndSettle();
    expect((pages.page, right), (0, 1));
    await t.dragFrom(const Offset(180, 400), const Offset(-250, 0));
    await t.pumpAndSettle();
    expect(pages.page, 1);
  });

  testWidgets('screen reader: one node with an action for each side; none while the right side cannot act (D516)', (t) async {
    final handle = t.ensureSemantics();
    var right = 0, left = 0, can = false;
    await _show(t, onRight: () => right++, onLeft: () => left++, canRight: () => can, rightAction: 'Log set', leftAction: 'Delete set');
    int id(String label) => CustomSemanticsAction.getIdentifier(CustomSemanticsAction(label: label));
    var node = t.getSemantics(find.byType(SwipeRow));
    expect(node.getSemanticsData().customSemanticsActionIds, [id('Delete set')]);
    expect(node.getSemanticsData().hasAction(SemanticsAction.scrollRight), isFalse, reason: 'the swipes are no scroll actions');
    can = true;
    await _show(t, onRight: () => right++, onLeft: () => left++, canRight: () => can, rightAction: 'Log set', leftAction: 'Delete set');
    node = t.getSemantics(find.byType(SwipeRow));
    expect(node.getSemanticsData().customSemanticsActionIds, containsAll([id('Log set'), id('Delete set')]));
    node.owner!.performAction(node.id, SemanticsAction.customAction, id('Log set'));
    node.owner!.performAction(node.id, SemanticsAction.customAction, id('Delete set'));
    expect((right, left), (1, 1));
    handle.dispose();
  });
}
