// The day pages of the Home (D448, D482, D485): a page view that follows the
// finger, one page for each day in plan order, then + NEW WORKOUT; and the
// block at the end of the list.

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../i18n.dart';
import '../pumplex.dart';
import '../store.dart';
import 'exercise_card.dart' show AddExerciseCard, EntryCard;
import 'grow_in.dart';
import 'number_inputs.dart' show StepButton;

/// The pages the swipe goes through: all the day pages before the first set,
/// only the open one in a workout (D448). A one-off card (no page of the
/// plan) comes first.
List<String> pagesOf(LogStore store) {
  if (store.started) return [store.cardKey];
  final pages = store.dayPages;
  return pages.contains(store.cardKey) ? pages : [store.cardKey, ...pages];
}

/// The snap of a release: the page more than half in view, or one on after a
/// flick; the ends bounce. With reduced motion (D486, D207) there is no
/// spring: the page settles at once, where the spring would have come to rest.
class _PagePhysics extends PageScrollPhysics {
  const _PagePhysics({super.parent});

  bool get still => false;

  @override
  _PagePhysics applyTo(ScrollPhysics? ancestor) =>
      _PagePhysics(parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final sim = super.createBallisticSimulation(position, velocity);
    return !still || sim == null ? sim : _AtOnce(sim.x(30));
  }
}

/// A type of its own: the scrollable keeps its position when only a field changes.
class _StillPhysics extends _PagePhysics {
  const _StillPhysics({super.parent});

  @override
  bool get still => true;

  @override
  _StillPhysics applyTo(ScrollPhysics? ancestor) =>
      _StillPhysics(parent: buildParent(ancestor));
}

class _AtOnce extends Simulation {
  _AtOnce(this.to);

  final double to;

  @override
  double x(double time) => to;

  @override
  double dx(double time) => 0;

  @override
  bool isDone(double time) => true;
}

/// The page view of the day pages (D482): the page of day [day] (the store's
/// card key) shows [children], scrolling freely; the pages beside it show
/// [peek] and take no tap. The pages follow the finger and a release snaps to
/// the page more than half in view, or one on after a flick. There is no
/// wrap-around: the two ends bounce. A day opens only when the swipe has
/// settled (D422). The pages are locked from the first set (D457), and while a
/// +/- button is held (D463).
class DayPager extends StatefulWidget {
  const DayPager({
    super.key,
    required this.store,
    required this.day,
    required this.onOpened,
    required this.children,
    required this.peek,
    this.position,
    this.hold = false,
  });

  final LogStore store;
  final String day;

  /// A swipe or a jump opened another page.
  final VoidCallback onOpened;
  final List<Widget> children;

  /// The cards of page [key], to peek at: it takes no tap.
  final Widget Function(String key) peek;

  /// Gets the place of the pages (1.5: half way from the second to the third).
  final ValueNotifier<double>? position;

  /// A day is held (the day rows show): the pages take no swipe.
  final bool hold;

  @override
  State<DayPager> createState() => DayPagerState();
}

class DayPagerState extends State<DayPager> {
  final _scroll = ScrollController();
  late PageController _pages;
  late String _sig;
  bool _moving = false;

  LogStore get _store => widget.store;

  int get _at => max(0, pagesOf(_store).indexOf(_store.cardKey));

  @override
  void initState() {
    super.initState();
    _sig = pagesOf(_store).join(',');
    _pages = _make(_at);
    StepButton.held.addListener(_held);
  }

  PageController _make(int at) {
    // The title row builds in the same frame: tell it after.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.position?.value = at.toDouble();
    });
    return PageController(initialPage: at)..addListener(_report);
  }

  void _held() {
    if (mounted) setState(() {});
  }

  bool get _ready =>
      _pages.hasClients &&
      _pages.position.hasPixels &&
      _pages.position.hasContentDimensions;

  /// The place of the pages goes to the title row. Not while the tree lays out.
  void _report() {
    final note = widget.position;
    if (note == null || !_ready) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted && _ready) note.value = _pages.page ?? note.value;
      });
    } else {
      note.value = _pages.page ?? note.value;
    }
  }

  /// Straight to page [i] (a square tap): the pages slide, then the day opens.
  void jump(int i) {
    final pages = pagesOf(_store);
    if (_store.started || i < 0 || i >= pages.length || i == _at) return;
    if (MediaQuery.disableAnimationsOf(context) || !_pages.hasClients) {
      if (_pages.hasClients) _pages.jumpToPage(i);
      _open(i);
    } else {
      _pages.animateToPage(
        i,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    }
  }

  /// The swipe or a jump came to rest on page [i]: its draft opens (D422).
  void _open(int i) {
    final pages = pagesOf(_store);
    if (_store.started || i < 0 || i >= pages.length) return;
    final key = pages[i];
    if (key == _store.cardKey) return;
    _store.openCard(key);
    widget.onOpened();
  }

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.horizontal) return false;
    if (n is ScrollStartNotification) _moving = true;
    if (n is ScrollEndNotification) {
      _moving = false;
      if (_ready) _open((_pages.page ?? _at).round());
    }
    return false;
  }

  @override
  void didUpdateWidget(DayPager oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.day != oldWidget.day) toTop();
  }

  /// The list from its first card.
  void toTop() {
    for (final p in _scroll.positions) {
      p.jumpTo(0);
    }
  }

  @override
  void dispose() {
    StepButton.held.removeListener(_held);
    _pages.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = pagesOf(_store);
    final at = _at;
    // The pages changed (a day came or went, a workout began or ended): the
    // view starts again on the open one.
    final sig = pages.join(',');
    if (sig != _sig) {
      _sig = sig;
      final old = _pages;
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
      _pages = _make(at);
    } else if (!_moving) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_moving && _ready && (_pages.page ?? at).round() != _at) _pages.jumpToPage(_at);
      });
    }
    final locked = _store.started || pages.length < 2 || StepButton.held.value || widget.hold;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: t('a11y.exerciseList'),
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: KeyedSubtree(
          // Another set of pages: a new page view, which starts on the open one.
          key: ValueKey(sig),
          child: PageView.builder(
            key: const ValueKey('day-swipe'),
            controller: _pages,
            pageSnapping:
                false, // the physics snaps (and settles at once with reduced motion)
            physics: locked
                ? const NeverScrollableScrollPhysics()
                : MediaQuery.disableAnimationsOf(context)
                ? const _StillPhysics(parent: BouncingScrollPhysics())
                : const _PagePhysics(parent: BouncingScrollPhysics()),
            itemCount: pages.length,
            itemBuilder: (context, i) {
              final key = pages[i];
              if (key == _store.cardKey) {
                return SingleChildScrollView(
                  key: const ValueKey('exercise-list'),
                  controller: _scroll,
                  physics: const ClampingScrollPhysics(),
                  padding: const EdgeInsets.only(top: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: widget.children,
                  ),
                );
              }
              return IgnorePointer(
                child: ExcludeSemantics(
                  child: SingleChildScrollView(
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(top: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [widget.peek(key)],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The end of the list (D451): BUILD A PLAN (with [onBuildPlan]), + ADD
/// EXERCISE, which opens CHALK, the way to the catalog ([onAdd]), or on the
/// + NEW WORKOUT page its button ([onNew]), and
/// FINISH after the first set ([onFinish]; lime when every exercise has a
/// set).
class DayEndBlock extends StatelessWidget {
  const DayEndBlock({super.key, this.onAdd, this.onNew, this.onReorder, this.onBuildPlan, this.onFinish, this.showFinish = false, this.grow = false, this.finishKey, this.loud = false});

  final VoidCallback? onAdd, onNew, onReorder, onBuildPlan, onFinish;
  final Key? finishKey;
  final bool loud;

  /// FINISH shows (D692): greyed and off while [onFinish] is null, that is,
  /// before the first set.
  final bool showFinish;

  /// The add card grows in when it is built (D693): the live list only, not
  /// the peeks of the pages that move.
  final bool grow;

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
    const sides = EdgeInsets.symmetric(horizontal: 14);
    final build = onBuildPlan, add = onAdd;
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (build != null) ...[
            Padding(padding: sides, child: button('today-build-plan', t('summary.planBuildPlan'), p.sky, build)),
            const SizedBox(height: 10),
          ],
          // A card of the list (D504), at the cards' own place.
          if (add != null)
            KeyedSubtree(key: const ValueKey('today-open-chalk'), child: grow ? GrowIn(child: AddExerciseCard(onTap: add)) : AddExerciseCard(onTap: add)),
          // The + NEW WORKOUT page: a boxed card, like the day cards. With days,
          // REORDER DAYS takes its place (owner, 16 Dec 2026): the day rows as a
          // screen of their own, and NEW DAY on it adds a day.
          if (onNew != null && onReorder != null)
            KeyedSubtree(key: const ValueKey('day-reorder'), child: EntryCard(label: t('day.reorder'), onTap: onReorder!))
          else if (onNew != null)
            KeyedSubtree(key: const ValueKey('day-new'), child: EntryCard(label: '+ ${t('dialogue.new')}', onTap: onNew!)),
          if (showFinish || onFinish != null) ...[
            const SizedBox(height: 10),
            // With the room of its shadow: the list shows FINISH whole.
            Padding(
              key: finishKey,
              padding: sides.add(const EdgeInsets.only(bottom: 4)),
              child: button('complete-quest', t('questDone.button'), loud ? p.lime : p.pink, onFinish),
            ),
          ],
        ],
      ),
    );
  }
}
