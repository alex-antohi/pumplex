// The plan message after LET'S GO!!!: a 5 s countdown with a bar, and what the
// default of each difficulty does. Time moves with tester.pump(Duration).

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/pumplex.dart';
import 'package:gym_app/views/plan_message.dart';

import 'support.dart';

/// A new install on the CLASS step with difficulty [index] (0 SOFA .. 5 NIGHTMARE).
Future<Phone> classWith(WidgetTester t, int index) async {
  final p = await phone(t, profile: null);
  await p.open();
  await tapText(t, 'NEXT: CLASS');
  t.widget<Slider>(find.byKey(const ValueKey('slider-DIFFICULTY'))).onChanged!(index.toDouble());
  await frames(t, 4);
  return p;
}

/// LET'S GO!!!, and the sheet has slid in (about 0.4 s of the countdown run).
Future<void> goAndWait(WidgetTester t) async {
  await tapText(t, "LET'S GO!!!");
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
}

/// [ms] more of the countdown, then the sheet's slide out.
Future<void> run(WidgetTester t, int ms) async {
  await t.pump(Duration(milliseconds: ms));
  await t.pump(const Duration(milliseconds: 500));
}

double barWidth(WidgetTester t) => t.getSize(k('plan-bar-fill')).width;

void main() {
  flowSetUp();

  group('the message and its bar', () {
    testWidgets('SOFA: "We\'ll create a workout for you", a bar that runs down, no buttons', (t) async {
      final p = await classWith(t, 0);
      await goAndWait(t);
      expect(find.text("We'll create a workout for you"), findsOneWidget);
      expect(find.text('Create a workout for you?'), findsNothing);
      expect(k('plan-yes'), findsNothing);
      expect(k('plan-create'), findsNothing);
      expect(k('plan-bar'), findsOneWidget);
      final full = t.getSize(k('plan-bar')).width;
      final early = barWidth(t);
      await t.pump(const Duration(seconds: 2));
      expect(barWidth(t), lessThan(early));
      expect(barWidth(t), lessThan(full * 0.7), reason: 'about 2.4 of 5 s gone');
      expect(p.store.plan, isNull, reason: 'nothing is built before the countdown ends');
      await run(t, 3000);
      await frames(t, 60);
    });
  });

  group('difficulty 1-2: the app creates a workout', () {
    for (final i in [0, 1]) {
      testWidgets('index $i: at zero the message goes and the workout is created', (t) async {
        final p = await classWith(t, i);
        await goAndWait(t);
        expect(k('plan-message'), findsOneWidget);
        await t.pump(const Duration(seconds: 3));
        expect(k('plan-message'), findsOneWidget, reason: 'still counting at 3.4 s');
        expect(p.store.plan, isNull);
        await run(t, 2000);
        expect(k('plan-message'), findsNothing);
        expect(p.store.plan, isNotNull);
        await frames(t, 60);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('a tap on the message applies the default at once', (t) async {
      final p = await classWith(t, 0);
      await goAndWait(t);
      await tapKey(t, 'plan-message');
      await t.pump(const Duration(milliseconds: 500));
      expect(k('plan-message'), findsNothing);
      expect(p.store.plan, isNotNull);
      await frames(t, 60);
    });
  });

  group('difficulty 3-4: the app asks', () {
    testWidgets('SWEAT: YES and NO show; at zero the default YES creates the workout', (t) async {
      final p = await classWith(t, 2);
      await goAndWait(t);
      expect(find.text('Create a workout for you?'), findsOneWidget);
      expect(k('plan-yes'), findsOneWidget);
      expect(k('plan-no'), findsOneWidget);
      await run(t, 5000);
      expect(k('plan-message'), findsNothing);
      expect(p.store.plan, isNotNull);
      await frames(t, 60);
    });

    testWidgets('PAIN: at zero the default NO creates nothing', (t) async {
      final p = await classWith(t, 3);
      await goAndWait(t);
      expect(find.text('Create a workout for you?'), findsOneWidget);
      await run(t, 5000);
      expect(k('plan-message'), findsNothing);
      expect(p.store.plan, isNull);
      expect(k('day-rows'), findsNothing);
      await frames(t, 60);
      expect(t.takeException(), isNull);
    });

    testWidgets('PAIN: YES creates the workout at once; SWEAT: NO creates none', (t) async {
      final p = await classWith(t, 3);
      await goAndWait(t);
      await tapKey(t, 'plan-yes');
      await t.pump(const Duration(milliseconds: 500));
      expect(p.store.plan, isNotNull);
      await frames(t, 60);
      final q = await classWith(t, 2);
      await goAndWait(t);
      await tapKey(t, 'plan-no');
      await t.pump(const Duration(milliseconds: 500));
      expect(q.store.plan, isNull);
      await frames(t, 60);
    });

    testWidgets('a tap on the message applies the default: YES on SWEAT, NO on PAIN', (t) async {
      final p = await classWith(t, 2);
      await goAndWait(t);
      await tapKey(t, 'plan-message');
      await t.pump(const Duration(milliseconds: 500));
      expect(p.store.plan, isNotNull);
      await frames(t, 60);
      final q = await classWith(t, 3);
      await goAndWait(t);
      await tapKey(t, 'plan-message');
      await t.pump(const Duration(milliseconds: 500));
      expect(q.store.plan, isNull);
      await frames(t, 60);
    });
  });

  group('difficulty 5-6: the lifter builds the plan', () {
    for (final i in [4, 5]) {
      testWidgets('index $i: with no tap nothing is created; the lifter adds exercises as they go', (t) async {
        final p = await classWith(t, i);
        await goAndWait(t);
        expect(find.text('Create your plan, or add exercises as you go'), findsOneWidget);
        expect(find.descendant(of: k('plan-create'), matching: find.text('Create a plan for me')), findsOneWidget);
        await run(t, 5000);
        expect(k('plan-message'), findsNothing);
        expect(p.store.plan, isNull);
        await frames(t, 60);
        expect(t.takeException(), isNull);
      });

      testWidgets('index $i: during the countdown "Create a plan for me" builds the plan', (t) async {
        final p = await classWith(t, i);
        await goAndWait(t);
        await t.pump(const Duration(seconds: 2));
        await tapKey(t, 'plan-create');
        await t.pump(const Duration(milliseconds: 500));
        expect(k('plan-message'), findsNothing);
        expect(p.store.plan, isNotNull);
        await frames(t, 60);
      });
    }

    testWidgets('a tap on the message applies the default: no plan', (t) async {
      final p = await classWith(t, 4);
      await goAndWait(t);
      await tapKey(t, 'plan-message');
      await t.pump(const Duration(milliseconds: 500));
      expect(p.store.plan, isNull);
      await frames(t, 60);
    });
  });

  group('time and no double action', () {
    testWidgets('the countdown waits while the app is in the background', (t) async {
      final p = await classWith(t, 0);
      await goAndWait(t);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await t.pump(const Duration(seconds: 20));
      expect(k('plan-message'), findsOneWidget, reason: 'paused: no time passes');
      expect(p.store.plan, isNull);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pump(const Duration(seconds: 2));
      expect(k('plan-message'), findsOneWidget, reason: 'the 20 s of the background did not count');
      await run(t, 5000);
      expect(k('plan-message'), findsNothing);
      expect(p.store.plan, isNotNull);
      await frames(t, 60);
    });

    testWidgets('a tap, then the end of the countdown: the plan is built once', (t) async {
      final p = await classWith(t, 0);
      await goAndWait(t);
      await tapKey(t, 'plan-message');
      await t.pump(const Duration(milliseconds: 500));
      final days = p.store.plan!.days.map((d) => d.id).toList();
      await t.pump(const Duration(seconds: 8));
      expect(p.store.plan!.days.map((d) => d.id).toList(), days);
      expect(t.takeException(), isNull);
      await frames(t, 60);
    });

    testWidgets('YES twice in one frame still answers once', (t) async {
      final p = await classWith(t, 2);
      await goAndWait(t);
      final yes = t.widget<BrutalButton>(k('plan-yes'));
      yes.onTap!();
      yes.onTap!();
      await t.pump(const Duration(milliseconds: 500));
      expect(p.store.plan, isNotNull);
      expect(t.takeException(), isNull);
      await frames(t, 60);
    });

    testWidgets('the app closed under the message: no timer left, no error', (t) async {
      await classWith(t, 0);
      await goAndWait(t);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 10));
      expect(t.takeException(), isNull);
    });

    testWidgets('the default of each difficulty', (t) async {
      expect([for (var i = 0; i < 6; i++) planDefault(i)], [true, true, true, false, false, false]);
    });
  });
}
