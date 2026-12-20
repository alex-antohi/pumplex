// The shared bottom sheet follows a drag down at once and closes smoothly
// (D694): no dead zone, no jump, also over a list that sits at its top.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/pumplex.dart';
import 'package:gym_app/sheet_drag.dart';

Widget _host(WidgetBuilder sheet, {bool still = false}) => MaterialApp(
      theme: pumplexTheme(),
      builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: still), child: child!),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(key: const ValueKey('open'), onPressed: () => showBrutalSheet(context, sheet), child: const Text('open')),
          ),
        ),
      ),
    );

Future<void> _open(WidgetTester t, WidgetBuilder sheet) async {
  await t.pumpWidget(_host(sheet));
  await t.tap(find.byKey(const ValueKey('open')));
  await t.pumpAndSettle();
}

double _top(WidgetTester t) => t.getTopLeft(find.byKey(const ValueKey('probe'))).dy;

/// Moves the finger down by [total] dp in steps of 8, one frame each.
Future<void> _pull(WidgetTester t, TestGesture g, double total) async {
  for (var done = 0.0; done < total; done += 8) {
    await g.moveBy(const Offset(0, 8));
    await t.pump(const Duration(milliseconds: 16));
  }
}

void main() {
  testWidgets('a short sheet follows the finger from the first pixels', (t) async {
    await _open(t, (_) => const SizedBox(key: ValueKey('probe'), height: 200, child: Center(child: Text('x'))));
    final rest = _top(t);
    final g = await t.startGesture(t.getCenter(find.byKey(const ValueKey('probe'))));
    await _pull(t, g, 32);
    expect(_top(t) - rest, closeTo(32, 10), reason: 'the sheet is where the finger is');
    await g.up();
    await t.pumpAndSettle();
  });

  testWidgets('a sheet with a list at its top follows a drag down', (t) async {
    await _open(
      t,
      (_) => SizedBox(
        key: const ValueKey('probe'),
        height: 400,
        child: ListView(children: [for (var i = 0; i < 30; i++) SizedBox(height: 50, child: Text('row $i'))]),
      ),
    );
    final rest = _top(t);
    final g = await t.startGesture(const Offset(200, 500));
    await _pull(t, g, 72);
    expect(_top(t) - rest, closeTo(72, 12));
    await g.up();
    await t.pumpAndSettle();
  });

  testWidgets('a drag down past the middle closes it; a short one springs back', (t) async {
    await _open(t, (_) => const SizedBox(key: ValueKey('probe'), height: 200, child: Center(child: Text('x'))));
    final rest = _top(t);
    var g = await t.startGesture(t.getCenter(find.byKey(const ValueKey('probe'))));
    await g.moveBy(const Offset(0, 40));
    await t.pump();
    await g.up();
    await t.pumpAndSettle();
    expect(_top(t), rest);
    g = await t.startGesture(t.getCenter(find.byKey(const ValueKey('probe'))));
    // The sheet is 240 dp high with its 40 dp strip: 3 x 80 is past the middle.
    for (var i = 0; i < 3; i++) {
      await g.moveBy(const Offset(0, 80));
      await t.pump();
    }
    await g.up();
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('probe')), findsNothing);
  });

  testWidgets('a scrolled list scrolls; it does not move the sheet', (t) async {
    await _open(
      t,
      (_) => SizedBox(
        key: const ValueKey('probe'),
        height: 400,
        child: ListView(children: [for (var i = 0; i < 30; i++) SizedBox(height: 50, child: Text('row $i'))]),
      ),
    );
    final rest = _top(t);
    await t.drag(find.byKey(const ValueKey('probe')), const Offset(0, -120));
    await t.pumpAndSettle();
    expect(_top(t), rest);
    expect(find.text('row 0'), findsNothing);
  });

  testWidgets('with reduced motion the sheet still closes by a drag', (t) async {
    await t.pumpWidget(_host((_) => const SizedBox(key: ValueKey('probe'), height: 200, child: Center(child: Text('x'))), still: true));
    await t.tap(find.byKey(const ValueKey('open')));
    await t.pumpAndSettle();
    await t.fling(find.byKey(const ValueKey('probe')), const Offset(0, 300), 1500);
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('probe')), findsNothing);
  });

  testWidgets('drag down then up a little: the sheet follows both ways (list shape)', (t) async {
    await _open(
      t,
      (_) => SizedBox(
        key: const ValueKey('probe'),
        height: 400,
        child: SingleChildScrollView(child: Column(children: [for (var i = 0; i < 30; i++) SizedBox(height: 50, width: double.infinity, child: Text("row $i"))])),
      ),
    );
    final rest = _top(t);
    final g = await t.startGesture(const Offset(200, 500));
    await _pull(t, g, 80);
    final down = _top(t) - rest;
    expect(down, closeTo(80, 12));
    for (var i = 0; i < 3; i++) {
      await g.moveBy(const Offset(0, -8));
      await t.pump(const Duration(milliseconds: 16));
    }
    expect(_top(t) - rest, closeTo(down - 24, 8), reason: 'up a little: the sheet comes up a little');
    await g.up();
    await t.pumpAndSettle();
    expect(_top(t), rest);
  });

  testWidgets('drag down then up on a plain sheet follows both ways', (t) async {
    await _open(t, (_) => const SizedBox(key: ValueKey('probe'), height: 200, child: Center(child: Text('x'))));
    final rest = _top(t);
    final g = await t.startGesture(t.getCenter(find.byKey(const ValueKey('probe'))));
    await _pull(t, g, 48);
    final down = _top(t) - rest;
    for (var i = 0; i < 2; i++) {
      await g.moveBy(const Offset(0, -8));
      await t.pump(const Duration(milliseconds: 16));
    }
    expect(_top(t) - rest, closeTo(down - 16, 6));
    await g.up();
    await t.pumpAndSettle();
  });

  testWidgets('the arrow in the top strip: a tap closes the sheet with no result; content starts under the strip', (t) async {
    Object? result = 'unset';
    await t.pumpWidget(MaterialApp(
      theme: pumplexTheme(),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            key: const ValueKey('open'),
            onPressed: () async => result = await showBrutalSheet<String>(context, (_) => const SizedBox(key: ValueKey('probe'), height: 200)),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await t.tap(find.byKey(const ValueKey('open')));
    await t.pumpAndSettle();
    final arrow = find.byKey(const ValueKey('sheet-close'));
    expect(arrow, findsOneWidget);
    expect(t.getSize(arrow), const Size(48, 40));
    expect(t.getTopRight(arrow).dx, closeTo(t.getTopRight(find.byType(SheetDrag)).dx, 0.5));
    expect(find.descendant(of: arrow, matching: find.byWidgetPredicate((w) => w is PxIcon && w.id == 'down')), findsOneWidget);
    expect(t.getTopLeft(find.byKey(const ValueKey('probe'))).dy, greaterThanOrEqualTo(t.getBottomLeft(arrow).dy));
    expect(find.bySemanticsLabel('a11y.closeSheet'), findsOneWidget);
    await t.tap(arrow);
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('probe')), findsNothing);
    expect(result, isNull);
  });

  testWidgets('a drag that starts on the arrow moves the sheet; past half it closes, a short one springs back', (t) async {
    await _open(t, (_) => const SizedBox(key: ValueKey('probe'), height: 200, child: Center(child: Text('x'))));
    final rest = _top(t);
    final arrow = find.byKey(const ValueKey('sheet-close'));
    var g = await t.startGesture(t.getCenter(arrow));
    await _pull(t, g, 40);
    expect(_top(t) - rest, closeTo(40, 12), reason: 'the sheet is where the finger is');
    await g.up();
    await t.pumpAndSettle();
    expect(_top(t), rest);
    expect(find.byKey(const ValueKey('probe')), findsOneWidget);
    g = await t.startGesture(t.getCenter(arrow));
    await _pull(t, g, 200);
    await g.up();
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('probe')), findsNothing);
  });

  testWidgets('with reduced motion the arrow closes the sheet at once', (t) async {
    await t.pumpWidget(_host((_) => const SizedBox(key: ValueKey('probe'), height: 200), still: true));
    await t.tap(find.byKey(const ValueKey('open')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('sheet-close')));
    await t.pump();
    await t.pump();
    expect(find.byKey(const ValueKey('probe')), findsNothing);
  });
}
