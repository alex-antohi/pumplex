// The arrow-down on every sheet (rows-setup-sheets ticket 08): each sheet that
// showBrutalSheet opens closes by `sheet-close`, and the small ones still fit.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/model.dart';
import 'package:gym_app/pumplex.dart';
import 'package:gym_app/views/day_sheet.dart';
import 'package:gym_app/views/set_log.dart';

import '../open_chalk_helper.dart';
import 'support.dart';

Profile _paladin() => Profile(character: paladin.character, classId: 'paladin', difficultyId: 'sweat', areaId: 'riptide', highestLevel: 1);

Future<void> _closeByArrow(WidgetTester t, Finder sheet) async {
  expect(sheet, findsOneWidget);
  expect(k('sheet-close'), findsOneWidget);
  await tapOn(t, k('sheet-close'));
  await frames(t);
  expect(sheet, findsNothing);
  expect(k('sheet-close'), findsNothing);
}

void main() {
  flowSetUp();

  testWidgets('the Menu closes by the arrow', (t) async {
    final p = await phone(t, plan: threeDays());
    await p.open();
    await tapKey(t, 'menu-open');
    await _closeByArrow(t, k('menu-sheet'));
  });

  testWidgets('the Level menu closes by the arrow', (t) async {
    final p = await phone(t, profile: _paladin());
    await p.show();
    await tapKey(t, 'top-level');
    await _closeByArrow(t, k('level-menu'));
  });

  testWidgets('CHALK closes by the arrow', (t) async {
    final p = await phone(t, plan: threeDays());
    await p.open();
    await openChalkSheet(t, carryWords: false);
    expect(k('chalk-sheet'), findsOneWidget);
    await _closeByArrow(t, k('chalk-sheet'));
  });

  for (final size in const [Size(1080, 2340), Size(1080, 2372), Size(1080, 1920)]) {
    for (final ro in [false, true]) {
      final name = '${size.width ~/ 3} x ${size.height ~/ 3}${ro ? ' RO 1.6' : ''}';

      Future<void> host(WidgetTester t, void Function(BuildContext context) open) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 3;
        t.view.padding = const FakeViewPadding(top: 110, bottom: 146);
        addTearDown(t.view.reset);
        if (ro) bigRomanian(t);
        await t.pumpWidget(MaterialApp(
          theme: pumplexTheme(),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                key: const ValueKey('open'),
                onPressed: () => open(context),
                child: const Text('open'),
              ),
            ),
          ),
        ));
        await tapOn(t, k('open'));
        await frames(t);
      }

      testWidgets('the keypad fits and closes by the arrow, $name', (t) async {
        await host(t, (context) => typeOnKeypad(context, '72', (_) {}, decimal: true, unit: 'KG'));
        expect(t.takeException(), isNull);
        expect(t.getBottomLeft(k('pad-ok')).dy, lessThanOrEqualTo(size.height / 3), reason: 'the whole OK key is on the screen');
        expect(t.getTopLeft(k('sheet-close')).dy, greaterThanOrEqualTo(0));
        expect(t.getBottomLeft(find.byType(ArcadeKeypad)).dy, lessThanOrEqualTo(size.height / 3));
        await _closeByArrow(t, find.byType(ArcadeKeypad));
      });

      testWidgets('the day name sheet fits and closes by the arrow, $name', (t) async {
        await host(t, (context) => showBrutalSheet<String>(context, (_) => const DayNameSheet(start: 'PUSH')));
        expect(t.takeException(), isNull);
        expect(t.getTopLeft(k('sheet-close')).dy, greaterThanOrEqualTo(0));
        expect(t.getBottomLeft(find.byType(DayNameSheet)).dy, lessThanOrEqualTo(size.height / 3));
        await _closeByArrow(t, find.byType(DayNameSheet));
      });
    }
  }
}
