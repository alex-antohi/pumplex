// The day pages of the Home (D448): the list of the open day, which a sideways
// swipe changes before the first set, and the block at the end of the list.

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../i18n.dart';
import '../pumplex.dart';
import '../store.dart';
import 'carousel.dart';

/// The list of day [day] (the store's card key) with its [children], scrolling
/// freely. A sideways swipe, or [DayPagerState.jump], opens another day page;
/// the pages go round and round and are locked from the first set (D457).
/// Another day slides in from its side and starts at the top.
class DayPager extends StatefulWidget {
  const DayPager({super.key, required this.store, required this.day, required this.onOpened, required this.children});

  final LogStore store;
  final String day;

  /// A swipe or a jump opened another page.
  final VoidCallback onOpened;
  final List<Widget> children;

  @override
  State<DayPager> createState() => DayPagerState();
}

class DayPagerState extends State<DayPager> with SwipeCarousel {
  final _scroll = ScrollController();

  LogStore get _store => widget.store;

  @override
  int get count => _store.started ? 1 : _store.dayPages.length;

  @override
  int get index => max(0, _store.dayPages.indexOf(_store.cardKey));

  /// The swipe or a jump came to rest on page [i]: its draft opens (D422).
  @override
  void select(int i) {
    if (_store.started) return;
    final key = _store.dayPages[i];
    if (key == _store.cardKey) return;
    _store.openCard(key);
    widget.onOpened();
  }

  @override
  void didUpdateWidget(DayPager oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.day != oldWidget.day) toTop();
  }

  /// The list from its first card.
  void toTop() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        explicitChildNodes: true,
        label: t('a11y.exerciseList'),
        child: swipe(
          key: const ValueKey('day-swipe'),
          child: SingleChildScrollView(
            key: const ValueKey('exercise-list'),
            controller: _scroll,
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.only(top: 8),
            child: slide(
              widget.day,
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: widget.children),
            ),
          ),
        ),
      );
}

/// The end of the list (D451): BUILD A PLAN (with [onBuildPlan]), + ADD
/// EXERCISE, which opens CHALK, the way to the catalog ([onAdd]), or on the
/// + NEW WORKOUT page its button ([onNew]; [newOff]: the plan is full), and
/// FINISH after the first set ([onFinish]; lime when every exercise has a
/// set).
class DayEndBlock extends StatelessWidget {
  const DayEndBlock({super.key, this.onAdd, this.onNew, this.newOff = false, this.onBuildPlan, this.onFinish, this.finishKey, this.loud = false});

  final VoidCallback? onAdd, onNew, onBuildPlan, onFinish;
  final Key? finishKey;
  final bool newOff, loud;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    Widget button(String key, String label, Color color, VoidCallback? onTap) => SizedBox(
          height: 44, // a full tap target (D100)
          child: BrutalButton(
            key: ValueKey(key),
            small: true,
            color: color,
            onTap: onTap == null
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    onTap();
                  },
            child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1))),
          ),
        );
    final build = onBuildPlan, finish = onFinish, add = onAdd;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (build != null) ...[
            button('today-build-plan', t('summary.planBuildPlan'), p.sky, build),
            const SizedBox(height: 10),
          ],
          if (add != null) button('today-open-chalk', '+ ${t('today.openChalk')}', p.lime, add),
          if (onNew != null) button('day-new', '+ ${t('dialogue.new')}', p.lime, newOff ? null : onNew),
          if (finish != null) ...[
            const SizedBox(height: 10),
            // With the room of its shadow: the list shows FINISH whole.
            Padding(key: finishKey, padding: const EdgeInsets.only(bottom: 4), child: button('complete-quest', t('questDone.button'), loud ? p.lime : p.pink, finish)),
          ],
        ],
      ),
    );
  }
}
