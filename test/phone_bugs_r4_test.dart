// Round 4 of the OPPO test (BUGS-phone.md) and the owner's calls after it:
// portrait only (D438, R4-1) and NEXT past the NOT IN THE PLAN cards (D439).

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/game/plan.dart';
import 'package:gym_app/main.dart' show lockPortrait;

import 'flows/support.dart';

/// Removes the card in front, a plan day's card with a set.
Future<void> removeCard(WidgetTester t) async {
  await tapKey(t, 'today-edit');
  await tapKey(t, 'edit-remove');
  await tapKey(t, 'today-remove-confirm');
}

void main() {
  flowSetUp();

  group('D438: the app is portrait only', () {
    testWidgets('the app asks for portrait at start', (t) async {
      final calls = <MethodCall>[];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
        calls.add(c);
        return null;
      });
      addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await lockPortrait();
      final call = calls.singleWhere((c) => c.method == 'SystemChrome.setPreferredOrientations');
      expect(call.arguments, ['DeviceOrientation.portraitUp']);
    });

    test('main() calls it, and the Android activity is portrait', () {
      expect(File('lib/main.dart').readAsStringSync(), contains('await lockPortrait();'));
      expect(File('android/app/src/main/AndroidManifest.xml').readAsStringSync(), contains('android:screenOrientation="portrait"'));
    });
  });

  testWidgets('D439: NEXT on a NOT IN THE PLAN card skips the others and opens ADD EXERCISE', (t) async {
    final p = await phone(t, plan: Plan(const [PlanDay(id: 'd1', kind: 'full', exercises: [squat, bench, row])]));
    await p.open();
    await tapKey(t, 'dialogue-next');
    await logSet(t);
    await removeCard(t); // bench: at the end
    while (cardName(t) != nameOf(row)) {
      await tapKey(t, 'dialogue-next');
    }
    await logSet(t);
    await removeCard(t); // row: after bench
    p.store.setPickedCard(bench); // back to the first one out of the plan
    await p.open();
    expect(cardName(t), nameOf(bench));
    expect(k('card-off-plan'), findsOneWidget);
    await tapKey(t, 'dialogue-next');
    expect(k('today-open-chalk'), findsOneWidget);
  });
}
