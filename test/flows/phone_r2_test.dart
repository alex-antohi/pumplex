// The bugs of the second phone check of the Home list
// (docs/tickets/home-list/BUGS-phone.md, round 2): the open row stays in view
// when the list changes under it (D444), and the accents of a dialog button
// stay inside its border. Real fonts: the accents are the fonts' own.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/plan.dart';
import 'package:gym_app/main.dart';

import 'support.dart';

Future<void> _loadFonts() async {
  Future<ByteData> font(String file) async => ByteData.sublistView(File('assets/fonts/$file').readAsBytesSync());
  await (FontLoader('Anton')..addFont(font('Anton-Regular.ttf'))).load();
  await (FontLoader('Space Mono')
        ..addFont(font('SpaceMono-Regular.ttf'))
        ..addFont(font('SpaceMono-Bold.ttf')))
      .load();
}

Plan longDay() => Plan([const PlanDay(id: 'd1', kind: 'push', exercises: [squat, bench, row, curl, deadlift])]);

void expectOpenRowInView(WidgetTester t) {
  final view = t.getRect(k('exercise-list')), open = t.getRect(k('open-set'));
  expect(open.top, greaterThanOrEqualTo(view.top - 0.5), reason: 'the open row, list $view');
  expect(open.bottom, lessThanOrEqualTo(view.bottom + 0.5), reason: 'the open row, list $view');
}

Future<Phone> openDay(WidgetTester t) async {
  final p = await phone(t, plan: longDay());
  t.view.padding = const FakeViewPadding(top: 108, bottom: 144);
  await p.open();
  return p;
}

/// The EDIT pencil of [id], then [key] [times] times, then the sheet closes.
Future<void> edit(WidgetTester t, String id, String key, {int times = 1}) async {
  await tapOn(t, inSection(id, 'today-edit'));
  for (var i = 0; i < times; i++) {
    await tapKey(t, key);
  }
  await tapKey(t, 'edit-done');
}

/// Whether the label of the button [key] stays inside its [border]: the
/// pixels in the fill just under the top border are all the fill's colour.
Future<void> expectInsideBorder(WidgetTester t, GlobalKey boundary, String key, {double border = 3}) async {
  const ratio = 3.0;
  final render = boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final button = t.getRect(k(key));
  late ByteData bytes;
  late int width;
  await t.runAsync(() async {
    final image = await render.toImage(pixelRatio: ratio);
    width = image.width;
    bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    image.dispose();
  });
  int pixel(double x, double y) => bytes.getUint32(((y * ratio).floor() * width + (x * ratio).floor()) * 4);
  final fill = pixel(button.left + 6, button.center.dy);
  var other = 0;
  for (var y = button.top + border + 0.4; y < button.top + border + 1.4; y += 1 / ratio) {
    for (var x = button.left + 5; x < button.right - 5; x += 1 / ratio) {
      if (pixel(x, y) != fill) other++;
    }
  }
  expect(other, 0, reason: '$key: the label reaches the border');
}

void main() {
  flowSetUp();
  setUpAll(_loadFonts);

  group('the open row stays in view when the list changes (D444)', () {
    testWidgets('MOVE LATER of the open exercise', (t) async {
      await openDay(t);
      await edit(t, squat, 'edit-later', times: 4);
      expectOpenRowInView(t);
    });

    testWidgets('MOVE EARLIER of the open exercise', (t) async {
      await openDay(t);
      await tapOn(t, inSection(deadlift, 'set-row-0'));
      await edit(t, deadlift, 'edit-earlier', times: 4);
      expectOpenRowInView(t);
    });

    testWidgets('REMOVE of the open exercise with a logged set moves it to the end', (t) async {
      final p = await openDay(t);
      await logSet(t);
      await tapOn(t, inSection(squat, 'today-edit'));
      await tapKey(t, 'edit-remove');
      await tapKey(t, 'today-remove-confirm');
      expect(p.store.isOffPlan(squat), isTrue);
      expectOpenRowInView(t);
    });

    // Round 5: the move in the sheet makes DAY 1 when the sheet closes (D470),
    // and a new day starts at the top.
    testWidgets('MOVE LATER on LAST TIME, which makes DAY 1', (t) async {
      final p = await phone(t);
      t.view.padding = const FakeViewPadding(top: 108, bottom: 144);
      pastWorkout(p, {squat: 3, bench: 3, row: 3});
      await p.open();
      await edit(t, squat, 'edit-later', times: 2);
      expect(p.store.plan!.days.single.exercises, [bench, row, squat]);
      expect(openExercise(t), squat);
      expectOpenRowInView(t);
    });
  });

  group('the accents stay inside the dialog buttons, ro 1.6', () {
    Future<GlobalKey> open(WidgetTester t) async {
      final p = await phone(t, plan: threeDays());
      bigRomanian(t);
      final boundary = GlobalKey();
      await t.pumpWidget(RepaintBoundary(key: boundary, child: GymApp(store: p.store)));
      await frames(t);
      await logSet(t);
      return boundary;
    }

    testWidgets('the REMOVE question', (t) async {
      final boundary = await open(t);
      await tapOn(t, inSection(squat, 'today-edit'));
      await tapKey(t, 'edit-remove');
      for (final key in ['today-remove-cancel', 'today-remove-confirm']) {
        await expectInsideBorder(t, boundary, key);
      }
      expect(t.takeException(), isNull);
    });

    testWidgets('the FINISH question', (t) async {
      final boundary = await open(t);
      await tapKey(t, 'complete-quest');
      for (final key in ['finish-save', 'finish-discard', 'finish-keep']) {
        await expectInsideBorder(t, boundary, key, border: key == 'finish-save' ? 4 : 3);
      }
      expect(t.takeException(), isNull);
    });
  });
}
