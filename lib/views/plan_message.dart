// The plan message after the difficulty is chosen (LET'S GO!!!): a countdown
// of [planCountdown] with a bar, then the default of the difficulty applies.
// A tap on the message applies the default at once. The countdown stops while
// the app is in the background. The sheet closes with true (create a workout)
// or false (no workout); the setup applies it once.
//
//  * SOFA, WARM-UP (index 0-1): "We'll create a workout for you"; default: create.
//  * SWEAT, PAIN (2-3): "Create a workout for you?" with YES / NO; the default
//    is YES on SWEAT and NO on PAIN.
//  * BRUTAL, NIGHTMARE (4-5): "Create your plan, or add exercises as you go",
//    with CREATE A PLAN FOR ME; the default is no workout.

import 'package:flutter/material.dart';

import '../i18n.dart';
import '../pumplex.dart';

/// How long the message waits for the lifter.
const planCountdown = Duration(seconds: 5);

/// What happens at the end of the countdown, for difficulty [index] (0..5):
/// true = the app creates a workout.
bool planDefault(int index) => index <= 2;

/// Opens the plan message for difficulty [index]; the answer is true when a
/// workout is created. A close by the back button or a tap outside gives the
/// default.
Future<bool> askPlan(BuildContext context, int index) async {
  final answer = await showBrutalSheet<bool>(
    context,
    (_) => PlanMessage(index: index),
    scrollControlled: false,
  );
  return answer ?? planDefault(index);
}

class PlanMessage extends StatefulWidget {
  const PlanMessage({
    super.key,
    required this.index,
    this.duration = planCountdown,
  });

  /// The difficulty (0..5).
  final int index;
  final Duration duration;

  @override
  State<PlanMessage> createState() => _PlanMessageState();
}

class _PlanMessageState extends State<PlanMessage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  /// The answer went out: nothing may fire a second time.
  bool _answered = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed) _answer(planDefault(widget.index));
    });
    _c.forward();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_answered) return;
    if (state == AppLifecycleState.resumed) {
      if (!_c.isAnimating && !_c.isCompleted) _c.forward();
    } else {
      _c.stop();
    }
  }

  void _answer(bool create) {
    if (_answered || !mounted) return;
    _answered = true;
    _c.stop();
    Navigator.of(context).pop(create);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final i = widget.index;
    final asks = i == 2 || i == 3;
    final own = i >= 4;
    final text = asks ? t('plan.ask') : (own ? t('plan.own') : t('plan.auto'));
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // A tap on the message applies the default at once.
            GestureDetector(
              key: const ValueKey('plan-message'),
              behavior: HitTestBehavior.opaque,
              onTap: () => _answer(planDefault(i)),
              child: Semantics(
                container: true,
                button: true,
                label: text,
                excludeSemantics: true,
                onTap: () => _answer(planDefault(i)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    text,
                    textAlign: TextAlign.center,
                    style: display(22, p.ink),
                  ),
                ),
              ),
            ),
            _Bar(controller: _c),
            if (asks) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: BrutalButton(
                      key: const ValueKey('plan-yes'),
                      color: p.lime,
                      onTap: () => _answer(true),
                      child: Text(t('plan.yes'), textAlign: TextAlign.center),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: BrutalButton(
                      key: const ValueKey('plan-no'),
                      color: p.pink,
                      onTap: () => _answer(false),
                      child: Text(t('plan.no'), textAlign: TextAlign.center),
                    ),
                  ),
                ],
              ),
            ],
            if (own) ...[
              const SizedBox(height: 14),
              BrutalButton(
                key: const ValueKey('plan-create'),
                color: p.lime,
                onTap: () => _answer(true),
                child: Text(t('plan.createForMe'), textAlign: TextAlign.center),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The countdown bar: full at the start, empty at the end.
class _Bar extends StatelessWidget {
  const _Bar({required this.controller});

  final AnimationController controller;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Container(
      key: const ValueKey('plan-bar'),
      height: 14,
      decoration: BoxDecoration(
        color: p.panel2,
        border: Border.all(color: p.ink, width: 2),
      ),
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) => Align(
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            key: const ValueKey('plan-bar-fill'),
            widthFactor: 1 - controller.value,
            heightFactor: 1,
            child: ColoredBox(color: p.lime),
          ),
        ),
      ),
    );
  }
}
