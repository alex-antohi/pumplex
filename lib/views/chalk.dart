// The CHALK sheet, ADD EXERCISE (launch cut, version B; owner, 24 Dec 2026).
//
// One screen: the title, the chips (ChalkChips), one list that scrolls down,
// and DONE in thumb reach.
//  * Row 1: UPPER, LOWER, CORE and FULL BODY. They never move. None is lit at
//    first; a tap on the lit part puts it out.
//  * Below it: the muscles of the lit part (none for CORE).
//  * Then one chip per tool, the class tools first. None lit: every tool.
// A chip changes the picked words (LogStore.chalk) and the list refilters at
// once. There are no fold cards, no gear rack and no sideways rows here.
//
// The list has one loot card per move: the move's name and one button. ADD
// TO TODAY adds the gear's default variation (D492), or a variation of the
// picked tool when a tool chip is lit; the lifter picks none (IN THE DAY when
// it is there, D490). The list ends with FORGE IT. A forged exercise has an
// edit icon on its card: FORGE in edit mode (D488). An add keeps the list
// (D144).
// CHALK opens fresh each time (D143): nothing picked.
// CHALK searches ALL exercises: the class is a hint, never a filter (D89).
// The lit gear (class gear, and the my gear of an old save) comes first in the list.

import 'dart:math';

import 'package:flutter/material.dart';

import '../game/chalk.dart';
import '../game/exercises.dart';
import '../i18n.dart';
import '../pumplex.dart';
import '../store.dart';
import 'forge.dart';

/// A word's label in the current language: `chalk.<row>.<id>`.
String chalkLabel(ChalkWord w) => tOr('chalk.${w.key}', w.label);

/// A row's title: `chalk.row.<row>`.
String chalkRowLabel(String row) => tOr('chalk.row.$row', row);

/// Opens CHALK. DONE only closes.
///
/// CHALK opens fresh (D143): the picked words are cleared here, at each open,
/// so it holds whatever closed the last one (DONE, back, swipe, a tap outside).
Future<void> showChalkSheet(BuildContext context, LogStore store) {
  store.setChalk(const {});
  return showBrutalSheet(context, (_) => ChalkSheet(store: store), shellFraction: kChalkSheetFraction);
}

/// The gear-rack icon of a tool word id (tools/tool_icons.mjs).
String chalkToolIcon(String id) => 'assets/icons/tools/$id.png';

/// The light slot behind a tool icon, the same.
const _slotBg = Color(0xFFFFFFFF);

class ChalkSheet extends StatefulWidget {
  const ChalkSheet({super.key, required this.store});

  final LogStore store;

  @override
  State<ChalkSheet> createState() => _ChalkSheetState();
}

class _ChalkSheetState extends State<ChalkSheet> {
  LogStore get store => widget.store;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final index = ChalkIndex.of(exerciseCatalog);
        final line = store.chalk;
        final cards = store.chalkCards(line); // my gear first (D89)
        // The FORGE page, from the picked words, over CHALK (D425). Back from
        // it shows this list again. After a forge CHALK closes too (D385).
        Future<void> forge() async {
          final nav = Navigator.of(context);
          final chalk = ModalRoute.of(context);
          final forged = await showForge(nav, store, chalkOldWords(line));
          if (forged && (chalk?.isCurrent ?? false)) nav.pop();
        }

        // With a tool picked the card stays on a variation of that tool (the
        // search puts one first); else it is on the gear's default (D492).
        final tool = line.where((k) => k.startsWith('tool.')).firstOrNull?.substring(5);
        final shown = [for (final g in cards) tool == null ? _onDefault(g, store.litTools) : _onTool(g, tool, line, index)];
        final Widget body = Column(
          key: const ValueKey('chalk-results-view'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ChalkChips(store: store),
            const SizedBox(height: 6),
            Expanded(
              child: ChalkScroll(
                key: const ValueKey('chalk-results-scroll'),
                builder: (controller) => SingleChildScrollView(
                  // A new filter starts at the top of its list.
                  key: ValueKey('chalk-results-list-${(line.toList()..sort()).join(',')}'),
                  controller: controller,
                  padding: const EdgeInsets.fromLTRB(16, 4, 14, 8),
                  child: _LootCards(store: store, cards: shown, index: index, onForge: forge),
                ),
              ),
            ),
          ],
        );

        return SizedBox(
          key: const ValueKey('chalk-sheet'),
          height: MediaQuery.sizeOf(context).height * kChalkSheetFraction,
          child: SafeArea(
            top: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 20, 6),
                  child: Shout(t('chalk.title'), size: 22, color: p.ink),
                ),
                Expanded(child: body),
                // DONE in thumb reach (D87).
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 22, 12),
                  child: BrutalButton(
                    key: const ValueKey('chalk-back-today'),
                    color: p.sky,
                    onTap: () {
                      store.setChalk(const {});
                      Navigator.of(context).pop();
                    },
                    child: Center(child: Text(t('chalk.done'), textAlign: TextAlign.center)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// One chip of [ChalkChips]: 40 dp high with a 48 dp tap area, lime when
/// picked, dim when it gives no exercise. [icon] is a tool's icon in a light
/// slot. A focus chip has no icon: it fills its column, its words centred and
/// [height] high (more with large text).
class _Chip extends StatelessWidget {
  const _Chip({required this.id, required this.label, this.icon, required this.selected, this.off = false, required this.onTap, this.text, this.height = 40, this.edge});

  /// The key is `chalk-<id>`.
  final String id, label;
  final String? icon;
  final bool selected, off;
  final VoidCallback onTap;

  /// The words as a focus chip shows them: [label], on two lines when it does
  /// not fit on one.
  final String? text;
  final double height;

  /// The border of a chip that is not lit (the muscles are violet).
  final Color? edge;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final fg = selected ? p.on : p.ink;
    return TapPad(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        excludeSemantics: true,
        onTap: onTap,
        child: Pressable(
          key: ValueKey('chalk-$id'),
          // Dimmed, still tappable: a clash leads to 0 matches (FORGE, drop one).
          onTap: onTap,
          child: Opacity(
            opacity: off && !selected ? 0.35 : 1,
            child: Container(
              height: height,
              padding: EdgeInsets.fromLTRB(icon == null ? _pad : 5, 0, icon == null ? _pad : 8, 0),
              decoration: BoxDecoration(
                color: selected ? p.lime : p.panel,
                border: Border.all(color: selected ? p.on : edge ?? p.ink, width: _border),
                boxShadow: selected ? [BoxShadow(color: p.ink, offset: const Offset(3, 3))] : null,
              ),
              child: icon == null
                  // A word too wide even on its own line gets smaller, never cut.
                  ? Center(child: FittedBox(fit: BoxFit.scaleDown, child: Text(text ?? label.toUpperCase(), textAlign: TextAlign.center, style: display(14, fg))))
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          padding: const EdgeInsets.all(2),
                          color: _slotBg,
                          child: Image.asset(icon!, fit: BoxFit.contain, filterQuality: FilterQuality.none, errorBuilder: (_, _, _) => const SizedBox.shrink()),
                        ),
                        const SizedBox(width: 6),
                        Text(label.toUpperCase(), style: display(14, fg)),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The border and the side padding of a focus chip.
const _border = 3.0, _pad = 2.0;

/// The chips of ADD EXERCISE, fixed above the list. Row 1: the four parts
/// ([chalkFocus]), equal, never moving; a tap on the lit one puts it out.
/// Below it, the muscles of the lit part, at most three in a line (two when a
/// word does not fit); a tap on the lit one shows the whole part. Then one
/// chip per tool in [rackOrder] (the class tools first), in a row that scrolls
/// sideways; none lit shows every tool. A tap changes [LogStore.chalk].
class ChalkChips extends StatelessWidget {
  const ChalkChips({super.key, required this.store});

  final LogStore store;

  static const _gap = 6.0;
  static const _side = EdgeInsets.fromLTRB(16, 0, 20, 0);

  @override
  Widget build(BuildContext context) {
    final index = ChalkIndex.of(exerciseCatalog);
    final line = store.chalk;
    final tools = {for (final k in line) if (k.startsWith('tool.')) k};
    final noTool = {for (final k in line) if (!k.startsWith('tool.')) k};
    final part = chalkFocus.keys.where((p) => line.contains('focus.$p')).firstOrNull;
    final muscles = part == null ? const <String>[] : chalkFocus[part]!;
    final scaler = MediaQuery.textScalerOf(context);

    double wordWidth(String word) {
      final painter = TextPainter(text: TextSpan(text: word, style: display(14)), textDirection: TextDirection.ltr, textScaler: scaler)..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    return LayoutBuilder(
      builder: (context, box) {
        // The words' room in a chip of a line of [n].
        double room(int n) => (box.maxWidth - _side.horizontal - (n - 1) * _gap) / n - 2 * (_border + _pad);

        // One line of [n] equal columns. All its chips have the same height:
        // one with words that need two lines makes them all taller.
        Widget focusLine(int n, List<String> ids, Set<String> Function(String id) pick, {Color? edge}) {
          final labels = [for (final id in ids) chalkLabel(chalkFocusWords[id]!)];
          final texts = [
            for (final l in labels) wordWidth(l.toUpperCase()) > room(n) ? l.toUpperCase().replaceAll(' ', '\n') : l.toUpperCase(),
          ];
          final rows = texts.map((s) => '\n'.allMatches(s).length + 1).reduce(max);
          final height = max(40.0, rows * scaler.scale(14) + 2 * _border + 6);
          return SizedBox(
            height: height + 8,
            child: Padding(
              padding: _side,
              child: Row(
                children: [
                  for (var i = 0; i < n; i++) ...[
                    if (i > 0) const SizedBox(width: _gap),
                    Expanded(
                      child: i >= ids.length
                          ? const SizedBox.shrink()
                          : _Chip(
                              id: 'focus.${ids[i]}',
                              label: labels[i],
                              text: texts[i],
                              height: height,
                              edge: edge,
                              selected: line.contains('focus.${ids[i]}'),
                              off: index.count({...tools, ...pick(ids[i])}) == 0,
                              onTap: () => store.setChalk({...tools, if (!line.contains('focus.${ids[i]}')) ...pick(ids[i]) else if (ids[i] != part) 'focus.$part'}),
                            ),
                    ),
                  ],
                ],
              ),
            ),
          );
        }

        final perLine = muscles.any((m) => chalkLabel(chalkFocusWords[m]!).toUpperCase().split(' ').any((w) => wordWidth(w) > room(3))) ? 2 : 3;
        return Column(
          key: const ValueKey('chalk-chips'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KeyedSubtree(
              key: const ValueKey('chalk-chips-body'),
              child: focusLine(chalkFocus.length, [...chalkFocus.keys], (id) => {'focus.$id'}),
            ),
            if (muscles.isNotEmpty)
              Column(
                key: const ValueKey('chalk-chips-muscle'),
                children: [
                  for (var i = 0; i < muscles.length; i += perLine)
                    focusLine(perLine, muscles.sublist(i, min(i + perLine, muscles.length)), (id) => {'focus.$part', 'focus.$id'}, edge: Pal.of(context).violet),
                ],
              ),
            SizedBox(
              height: 48,
              child: SingleChildScrollView(
                key: const ValueKey('chalk-chips-gear'),
                scrollDirection: Axis.horizontal,
                padding: _side,
                child: Row(
                  children: [
                    for (final (i, w) in rackOrder(store.gameClass.id).indexed) ...[
                      if (i > 0) const SizedBox(width: 8),
                      _Chip(
                        id: w.key,
                        label: chalkLabel(w),
                        icon: chalkToolIcon(w.id),
                        selected: line.contains(w.key),
                        off: index.count({...noTool, w.key}) == 0,
                        onTap: () => store.setChalk(chalkToggle(line, w)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}


/// A scroll area with no scrollbar (owner, 16 Dec 2026): a fade at the
/// bottom edge shows that more content is below.
class ChalkScroll extends StatefulWidget {
  const ChalkScroll({super.key, required this.builder, this.fade = true});

  /// The fade over the bottom edge; off where the view is only a row high.
  final bool fade;

  final Widget Function(ScrollController controller) builder;

  @override
  State<ChalkScroll> createState() => _ChalkScrollState();
}

class _ChalkScrollState extends State<ChalkScroll> {
  final _controller = ScrollController();
  bool _more = false, _scrolls = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _onMetrics(ScrollMetrics m) {
    final more = m.extentAfter > 0.5, scrolls = m.maxScrollExtent > 0.5;
    if (more != _more || scrolls != _scrolls) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _more = more;
            _scrolls = scrolls;
          });
        }
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (n) => _onMetrics(n.metrics),
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) => _onMetrics(n.metrics),
        child: Stack(
          children: [
            widget.builder(_controller),
            if (_more && widget.fade)
              Positioned(
                key: const ValueKey('chalk-fade'),
                left: 0,
                right: 8,
                bottom: 0,
                height: 28,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [p.bg.withValues(alpha: 0), p.bg],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The little words that tie a tool to a name ("with bands", "cu gantere",
/// "la cablu"): never a pip label on their own.
const chalkConnectors = {'WITH', 'ON', 'AT', 'CU', 'LA', 'PE'};

/// What tells a variation apart on its loot card: the words of its name that
/// are not in the move's name (INCLINE, ONE ARM, WITH BANDS...). The
/// variation's own tool goes too ("cu" / "with" before it as well), but only
/// when every variation of the card has that tool; on a mixed card the tool
/// is what tells them apart (DUMBBELL, BARBELL). Other tools stay (BARBELL
/// BENCH PRESS WITH BANDS is WITH BANDS). The base variation is STANDARD; a
/// move with one exercise shows its whole name.
String chalkPipLabel(CatalogExercise v, ExerciseGroup card) {
  String clean(String s) => s.toUpperCase().replaceAll(RegExp(r'[^A-ZĂÂÎȘȚŞŢ0-9 ]'), ' ');
  // Romanian names and tool labels do not always agree on the diacritics
  // ("bara EZ" / "Bară EZ"): compare without them.
  String fold(String w) => w
      .replaceAll(RegExp('[ĂÂ]'), 'A')
      .replaceAll('Î', 'I')
      .replaceAll(RegExp('[ȘŞ]'), 'S')
      .replaceAll(RegExp('[ȚŢ]'), 'T');
  Set<String> words(String s) => {for (final w in clean(s).split(' ')) if (w.isNotEmpty) fold(w)};
  final full = clean(displayName(v)).split(' ').where((w) => w.isNotEmpty).toList();
  final name = {...words(groupLabel(card.key, card.name)), ...words(card.name)};
  final tool = chalkToolOf(v);
  final shared = tool != null && card.variants.every((x) => chalkToolOf(x) == tool);
  final toolWords = shared ? words(chalkLabel(chalkWordByKey('tool.$tool')!)) : const <String>{};
  final drop = [for (final w in full) name.contains(fold(w))];
  for (var i = 0; i < full.length; i++) {
    if (!toolWords.contains(fold(full[i]))) continue;
    // The start of the tool's words: its "with" / "cu" goes with it.
    final start = i == 0 || !toolWords.contains(fold(full[i - 1]));
    if (start && i > 0 && chalkConnectors.contains(full[i - 1])) drop[i - 1] = true;
    drop[i] = true;
  }
  final rest = [for (var i = 0; i < full.length; i++) if (!drop[i]) full[i]];
  if (rest.any((w) => !chalkConnectors.contains(w))) return rest.join(' ');
  return card.variants.length > 1 ? t('chalk.standard') : displayName(v).toUpperCase();
}

/// [g] with a variation of the picked [tool] first: the rack default among
/// its real variations of that tool that have every word of [line]. With
/// none, [g] as the search gave it.
ExerciseGroup _onTool(ExerciseGroup g, String tool, Set<String> line, ChalkIndex index) {
  final fit = [
    for (final e in g.variants)
      if (!e.made && chalkToolOf(e) == tool && (index.words[e.id]?.containsAll(line) ?? false)) e,
  ];
  if (fit.isEmpty) return g;
  final home = rackDefault(g.only(fit), [tool]);
  return g.only([home, for (final e in g.variants) if (e != home) e]);
}

/// [g] with the gear's default variation first (D492).
ExerciseGroup _onDefault(ExerciseGroup g, List<String> lit) {
  final home = rackDefault(g, lit);
  return g.variants.first == home ? g : g.only([home, for (final e in g.variants) if (e != home) e]);
}

/// The results as loot cards (D87): one card per move, the lit gear first,
/// then the most common. The list ends with FORGE IT.
class _LootCards extends StatelessWidget {
  const _LootCards({required this.store, required this.cards, required this.index, required this.onForge});

  final LogStore store;

  /// One card per move, each on the variation it shows and adds (its first).
  final List<ExerciseGroup> cards;
  final ChalkIndex index;
  final VoidCallback onForge;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Column(
      key: const ValueKey('chalk-results'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // No exercise has all the words: one plain line, then FORGE IT (when
        // FORGE is shown).
        if (cards.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(t(forgeShown ? 'chalk.forge' : 'chalk.none'), key: const ValueKey('chalk-results-empty'), style: mono(12, p.inkSoft)),
          ),
        for (final g in cards) ...[
          _LootCard(key: ValueKey('chalk-loot-${g.key}'), store: store, card: g, index: index),
          const SizedBox(height: 12),
        ],
        if (forgeShown) _QuietButton(
          key: const ValueKey('chalk-forge-it'),
          onTap: onForge,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Image.asset(chalkToolIcon('hammer'), width: 18, height: 18, fit: BoxFit.contain, filterQuality: FilterQuality.none),
            const SizedBox(width: 6),
            Text(t('forge.go'), style: display(14, p.ink)),
          ]),
        ),
      ],
    );
  }
}

/// A quiet outline button: ink border, no fill, no shadow, 44 dp tall.
class _QuietButton extends StatelessWidget {
  const _QuietButton({super.key, required this.child, required this.onTap});

  final Widget child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Semantics(
      button: true,
      child: Pressable(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: kChalkTap),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(border: Border.all(color: p.ink, width: 2)),
          child: child,
        ),
      ),
    );
  }
}

/// One result card: the move's name and ONE button: ADD TO TODAY adds the
/// move on the gear's default variation (CHALK stays open); once it is in
/// Today the card says IN TODAY (IN THE DAY for a plan day).
class _LootCard extends StatefulWidget {
  const _LootCard({super.key, required this.store, required this.card, required this.index});

  final LogStore store;
  final ExerciseGroup card;
  final ChalkIndex index;

  @override
  State<_LootCard> createState() => _LootCardState();
}

/// The shortest tap height of a chip and of the card button.
const kChalkTap = 44.0;

class _LootCardState extends State<_LootCard> {
  LogStore get store => widget.store;
  ExerciseGroup get card => widget.card;

  /// The card's move on the gear's default variation (D492): the card's
  /// first variation, which the rows and the search put first. The lifter
  /// does not pick another.
  CatalogExercise get _v => card.variants.first;

  void _add(CatalogExercise v) {
    store.addToToday(store.useVariant(v).id);
    // Added: CHALK stays on the list; the card shows IN TODAY /
    // IN THE DAY (D144).
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final v = _v;
    final picked = card.variants.any((x) => store.pickedCard == x.id);
    // "In" is in the list an edit changes, so an exercise out of the plan can
    // come back. CHALK only adds (D384).
    final inToday = store.isAdded(v.id);
    // A full plan day takes no more.
    final full = store.dayFull;
    final forged = store.forgedById(v.id);
    return Container(
      key: ValueKey('chalk-card-${card.key}'),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: p.panel,
        border: Border.all(color: picked ? p.pink : p.ink, width: 3),
        boxShadow: [BoxShadow(color: p.ink, offset: const Offset(4, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            // The class mark (D89): a hint only.
            value: store.fitsMyGear(v) ? 'my gear' : null,
            child: Row(
              children: [
                // The name and its mark take all the room left of the pencil.
                Expanded(
                  child: Row(
                    children: [
                      Flexible(child: Text(groupLabel(card.key, card.name).toUpperCase(), style: display(20, p.ink))),
                    ],
                  ),
                ),
                // A forged exercise is edited in FORGE, from here (D488).
                if (forged != null && forgeShown)
                  Semantics(
                    container: true,
                    button: true,
                    label: t('today.edit'),
                    excludeSemantics: true,
                    onTap: () => showForgeEdit(Navigator.of(context), store, forged),
                    child: Pressable(
                      key: ValueKey('chalk-forge-edit-${v.id}'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => showForgeEdit(Navigator.of(context), store, forged),
                      child: SizedBox(width: kChalkTap, height: kChalkTap, child: Center(child: PxIcon('edit', size: 20, color: p.ink))),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (!inToday && full)
            ConstrainedBox(
              key: ValueKey('chalk-add-${card.key}'),
              constraints: const BoxConstraints(minHeight: kChalkTap),
              child: Center(child: Text(t('chalk.dayFull'), key: ValueKey('chalk-result-full-${v.id}'), style: display(14, p.inkSoft))),
            )
          else if (!inToday)
            Semantics(
              button: true,
              label: '${t('chalk.addToday')}, ${groupLabel(card.key, card.name)}',
              excludeSemantics: true,
              onTap: () => _add(v),
              child: Pressable(
                key: ValueKey('chalk-result-add-${v.id}'),
                onTap: () => _add(v),
                child: Container(
                  key: ValueKey('chalk-add-${card.key}'),
                  constraints: const BoxConstraints(minHeight: kChalkTap),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: p.orange,
                    border: Border.all(color: p.ink, width: 3),
                    boxShadow: [BoxShadow(color: p.ink, offset: const Offset(3, 3))],
                  ),
                  child: Text(t('chalk.addToday'), textAlign: TextAlign.center, style: display(14, kNight)),
                ),
              ),
            )
          else
            ConstrainedBox(
              key: ValueKey('chalk-add-${card.key}'),
              constraints: const BoxConstraints(minHeight: kChalkTap),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      key: ValueKey('chalk-result-today-${v.id}'),
                      children: [
                        PxIcon('check', size: 18, color: p.ink),
                        const SizedBox(width: 6),
                        Flexible(child: Text(t(store.plan?.dayById(store.cardKey) != null ? 'chalk.inDay' : 'chalk.inToday'), style: display(14, p.ink), overflow: TextOverflow.ellipsis)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
