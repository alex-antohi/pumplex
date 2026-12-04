// The CHALK sheet, the VISUAL MAP layout (D87; docs/moodboard/chalk/
// debate-02/visual-map.html; before it D72, D79, D81, D86).
//
// Opened: the picker. It has two accordion sections. The two headers (a
// title and a small arrow) show under the title CHALK.
//   VIBE SELECTION: the lifter with six body tags beside it (SHOULDERS, ARMS,
//   LEGS / CHEST, CORE, BACK), the WHOLE BODY words under it (JUMP, CARRY,
//   CARDIO), and the GEAR RACK (one pixel icon slot per tool; the lit tools
//   first, D89).
//   MOVE SELECTION: the moves in lanes by body zone (D166), each move a tile
//   with its picture and name (5 columns; 4 or 3 when the sheet is narrow
//   or the text is big). The picked words never hide a move. The EDIT button
//   in the header turns on edit mode: a tap removes a tile (it goes to
//   HIDDEN) or adds it back, and a tap never picks. The removed moves are
//   saved (LogStore.chalkHiddenMoves).
// One section is always open; both may be. A tap on the header of the last
// open section does nothing. With ONE section open, the headers stay on the
// screen and the open content scrolls. With BOTH open, the whole picker
// scrolls as one, so the top section shows completely. The difficulty sets
// the order and the first state: Sofa to Sweat (0-2) VIBE first and open; from
// 3 on MOVE first and open. A tap on a header saves both states
// (LogStore.chalkFolds); a saved state wins over the default (both closed:
// the default opens).
//
// A picked piece is lime; one that gives no exercise is greyed (a tool
// stays tappable). A body tag or a WHOLE BODY word only toggles the word: the
// picker stays. A tool or a move opens the results view.
// When the picked words give 0 exercises, the picker stays and a FORGE button
// shows, fixed above DONE. The results view never opens with 0 matches.
//
// The results view: the LOADOUT bar (the picked words, each with x to drop
// it; a drop unfolds the picker so the lifter can pick again) and the
// results as loot cards, one per move. A card has the move's name, every
// variation of the move as a chip (always all axes and values of the move,
// the same in every state; one that the selection cannot reach is greyed,
// never hidden; one variation: no chips) and one button: ADD TO TODAY adds
// the selected variation (IN TODAY when it is there, D82: per exercise). The
// list ends with FORGE IT.
// DONE sits at the bottom, in thumb reach. CHALK opens fresh each time (D143);
// FILTERS drops the picked words (D145); an add keeps the list (D144).
// CHALK searches ALL exercises: the class is a hint, never a filter (D89).
// The lit gear (class gear and my gear) comes first in the rack and the
// results; a long-press on a rack tool adds it to my gear or removes it.

import 'package:flutter/material.dart';

import '../game/chalk.dart';
import '../game/exercises.dart';
import '../i18n.dart';
import '../pumplex.dart';
import '../store.dart';
import 'exercise_edit.dart' show ModChips;
import 'forge.dart';
import 'sprite.dart' show CharacterSprite;

/// Chalk white, for the words on the dark floor (an alias of [Pal.chalk];
/// workout.dart uses it).
const kChalk = Pal.chalkWhite;

/// A word's label in the current language: `chalk.<row>.<id>`.
String chalkLabel(ChalkWord w) => tOr('chalk.${w.key}', w.label);

/// A row's title: `chalk.row.<row>`.
String chalkRowLabel(String row) => tOr('chalk.row.$row', row);

/// Opens CHALK. With [pick] it adds to a plan day, not to Today: the "+"
/// and FORGE IT call [ChalkPick.add], DONE only closes.
///
/// CHALK opens fresh (D143): the picked words are set here, at each open, so
/// it holds whatever closed the last one (DONE, back, swipe, a tap outside).
/// [words] are the one exception, the swap icon of the EDIT sheet (D143):
/// the words of the exercise that is swapped ([chalkWordsOfExercise]). A
/// swap that waits on Today ([LogStore.swapTarget]) gives them too.
Future<void> showChalkSheet(BuildContext context, LogStore store, {ChalkPick? pick, Set<String>? words}) {
  final swap = pick == null ? store.swapTarget : null;
  store.setChalk(words ?? (swap != null ? chalkWordsOfExercise(swap) : const {}));
  return showBrutalSheet(context, (_) => _ChalkScope(store: store, pick: pick, child: ChalkSheet(store: store)));
}

/// The words CHALK opens with for the swap of exercise [id] (D143): its body
/// part, its tool and its move, one per row. A made-up variant has none.
Set<String> chalkWordsOfExercise(String id) {
  final all = ChalkIndex.of(exerciseCatalog).words[id] ?? const <String>{};
  final line = <String>{};
  for (final row in const ['body', 'tool', 'move']) {
    final k = all.where((w) => w.startsWith('$row.')).toList()..sort();
    if (k.isNotEmpty) line.add(k.first);
  }
  return line;
}

/// CHALK for a plan day: [add] gets each picked exercise id; [has] says
/// whether an id is in the day already (the card then shows IN THE DAY).
class ChalkPick {
  const ChalkPick({required this.add, required this.has});

  final ValueChanged<String> add;
  final bool Function(String id) has;
}


/// The body tags beside the lifter: left, then right (D87).
const _bodyLeft = ['shoulders', 'arms', 'legs'], _bodyRight = ['chest', 'core', 'back'];

/// The WHOLE BODY words on the ground under the lifter (D87); the other
/// patterns are covered by the body tags, the tools and the moves.
const _wholeBody = ['jump', 'carry', 'cardio'];

/// The gear-rack icon of a tool word id (tools/tool_icons.mjs).
String chalkToolIcon(String id) => 'assets/icons/tools/$id.png';

/// The light slot behind a tool icon, the same in both themes.
const _slotBg = Color(0xFFFFFFFF);

class ChalkSheet extends StatefulWidget {
  const ChalkSheet({super.key, required this.store});

  final LogStore store;

  @override
  State<ChalkSheet> createState() => _ChalkSheetState();
}

class _ChalkSheetState extends State<ChalkSheet> {
  /// The picker (vibe and move folds) is open; a tap on a tool or a move
  /// that gives matches shows the results view instead, and FILTERS comes
  /// back with the words kept.
  bool _open = true;

  /// The two folds. One is always open, both may be. A saved state wins over
  /// the difficulty default.
  late bool _vibeOpen, _moveOpen;

  /// Edit mode of the move tiles: every move shows, a tap removes or adds
  /// back, a tap never picks.
  bool _edit = false;

  /// The removed move ids (saved: LogStore.chalkHiddenMoves). [_addedBack]:
  /// the moves added back in this sheet, shown after the others.
  late Set<String> _removed;
  final List<String> _addedBack = [];

  LogStore get store => widget.store;

  /// The difficulty (Sofa .. Nightmare, 0..5) puts VIBE first below 3, MOVE
  /// first from 3 on; the first fold starts open.
  bool get _vibeFirst => store.difficulty < 3;

  /// A tap on a header: it flips the fold and saves both states. The last
  /// open fold stays open: a tap on it does nothing.
  void _fold({required bool vibe}) {
    if (vibe ? (_vibeOpen && !_moveOpen) : (_moveOpen && !_vibeOpen)) return;
    setState(() {
      vibe ? _vibeOpen = !_vibeOpen : _moveOpen = !_moveOpen;
      if (!_moveOpen) _edit = false;
    });
    store.setChalkFolds(vibe: _vibeOpen, move: _moveOpen);
  }

  /// A tap on the EDIT button: it opens the MOVE fold if closed and turns
  /// edit mode on; a tap in edit mode leaves it.
  void _toggleEdit() {
    final wasOpen = _moveOpen;
    setState(() {
      _moveOpen = true;
      _edit = wasOpen ? !_edit : true;
    });
    if (!wasOpen) store.setChalkFolds(vibe: _vibeOpen, move: _moveOpen);
  }

  /// A tap on a tile in edit mode: a shown tile moves to HIDDEN, a hidden
  /// one comes back at the end of the shown ones.
  void _toggleRemoved(ChalkWord w) {
    setState(() {
      if (_removed.remove(w.id)) {
        _addedBack.add(w.id);
      } else {
        _removed.add(w.id);
        _addedBack.remove(w.id);
      }
    });
    store.setChalkHiddenMoves(_removed);
  }

  /// A tap on a word. A body tag or a WHOLE BODY word only toggles: the
  /// picker stays. A tool or a move that selects opens the results view, but
  /// only when it gives matches: with 0 matches the picker stays (FORGE).
  void _pick(ChalkWord w) {
    final had = store.chalk.contains(w.key);
    final line = chalkToggle(store.chalk, w);
    final selects = w.row == 'tool' || w.row == 'move';
    setState(() {
      if (line.isEmpty) {
        _open = true;
      } else if (!had && selects && ChalkIndex.of(exerciseCatalog).count(line) > 0) {
        _open = false;
      }
    });
    store.setChalk(line);
  }

  /// The x on a picked word: it drops; with no word left the picker opens.
  void _drop(ChalkWord w) {
    final line = chalkToggle(store.chalk, w);
    if (line.isEmpty) setState(() => _open = true);
    store.setChalk(line);
  }

  @override
  void initState() {
    super.initState();
    // Words from before (the FORGE card's BACK): show their results.
    _open = store.chalk.isEmpty;
    _removed = {...store.chalkHiddenMoves};
    final saved = store.chalkFolds;
    _vibeOpen = saved?.vibe ?? _vibeFirst;
    _moveOpen = saved?.move ?? !_vibeFirst;
    // Never both closed: the first fold of the difficulty opens.
    if (!_vibeOpen && !_moveOpen) {
      if (_vibeFirst) {
        _vibeOpen = true;
      } else {
        _moveOpen = true;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final index = ChalkIndex.of(exerciseCatalog);
        final line = store.chalk;
        if (line.isEmpty) _open = true; // no words: the start view
        final cards = store.chalkCards(line); // my gear first (D89)
        final total = index.count(line);
        // The results view never opens with 0 matches.
        final open = _open || line.isEmpty || total == 0;
        // The FORGE card, from the picked words (CHALK closes first).
        void forge() {
          final pick = _ChalkScope.pickOf(context);
          final nav = Navigator.of(context)..pop();
          showForge(nav, store, line, onPick: pick?.add, onBackToChalk: () => showChalkSheet(nav.context, store, pick: pick, words: line),
              onFreshChalk: () => showChalkSheet(nav.context, store, pick: pick, words: const {}));
        }

        // The folds never filter each other: a vibe word is greyed by the
        // other vibe words only (the line without its move); a move tile is
        // never hidden or greyed by a picked word.
        final vibeLine = {for (final k in line) if (!k.startsWith('move.')) k};
        bool off(ChalkWord w) => !line.contains(w.key) && index.count(chalkToggle(vibeLine, w)) == 0;
        // The two headers always show. The difficulty sets the order. One
        // open fold: its content has its own scroll under its header. Both
        // open: one scroll for the whole picker, so the top fold shows
        // completely.
        Widget header({required bool vibe}) => _FoldHeader(
          id: vibe ? 'vibe' : 'move',
          title: t(vibe ? 'chalk.vibe' : 'chalk.moveFold'),
          open: vibe ? _vibeOpen : _moveOpen,
          onToggle: () => _fold(vibe: vibe),
          trailing: vibe ? null : _EditButton(editing: _edit, onTap: _toggleEdit),
        );
        Widget content({required bool vibe}) => vibe
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _LifterPanel(store: store, line: line, off: off, onPick: _pick),
                  const SizedBox(height: 14),
                  _GearRack(store: store, line: line, off: off, onPick: _pick),
                ],
              )
            : _SayMove(
                line: line,
                removed: _removed,
                addedBack: _addedBack,
                editing: _edit,
                onPick: _pick,
                onToggleRemoved: _toggleRemoved,
              );
        Widget fold({required bool vibe}) {
          final isOpen = vibe ? _vibeOpen : _moveOpen;
          if (!isOpen) return header(vibe: vibe);
          return Flexible(
            flex: vibe ? 2 : 1,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header(vibe: vibe),
                Flexible(
                  child: ChalkScroll(
                    key: ValueKey('chalk-scroll-${vibe ? 'vibe' : 'move'}'),
                    builder: (controller) => SingleChildScrollView(
                      controller: controller,
                      padding: const EdgeInsets.fromLTRB(0, 10, 14, 10),
                      child: content(vibe: vibe),
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        Widget section({required bool vibe}) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header(vibe: vibe),
            Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: content(vibe: vibe)),
          ],
        );

        final animate = !MediaQuery.disableAnimationsOf(context);

        final Widget body = open
            ? Padding(
                key: const ValueKey('chalk-tiles'),
                padding: const EdgeInsets.fromLTRB(16, 4, 6, 8),
                child: _vibeOpen && _moveOpen
                    ? ChalkScroll(
                        key: const ValueKey('chalk-scroll-all'),
                        builder: (controller) => SingleChildScrollView(
                          controller: controller,
                          padding: const EdgeInsets.only(right: 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [section(vibe: _vibeFirst), const SizedBox(height: 8), section(vibe: !_vibeFirst)],
                          ),
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          fold(vibe: _vibeFirst),
                          const SizedBox(height: 8),
                          fold(vibe: !_vibeFirst),
                        ],
                      ),
              )
            : Column(
                key: const ValueKey('chalk-results-view'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // The picked words with x (the back button is in the title row).
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 20, 4),
                    child: _Loadout(line: line, onDrop: _drop),
                  ),
                  Expanded(
                    child: ChalkScroll(
                      key: const ValueKey('chalk-results-scroll'),
                      builder: (controller) => SingleChildScrollView(
                        controller: controller,
                        padding: const EdgeInsets.fromLTRB(16, 4, 14, 8),
                        child: _LootCards(store: store, cards: cards, index: index, onForge: forge),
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
                  child: Row(
                    children: [
                      Expanded(child: Shout(t('chalk.title'), size: 22, color: p.ink)),
                      if (!open)
                        Pressable(
                          key: const ValueKey('chalk-filters'),
                          shift: 2,
                          // FILTERS drops every picked word (D145).
                          onTap: () {
                            setState(() => _open = true);
                            store.setChalk(const {});
                          },
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: kChalkTap),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              PxIcon('back', size: 16, color: p.ink),
                              const SizedBox(width: 6),
                              Shout(t('chalk.filters'), size: 14, color: p.ink),
                            ]),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: animate ? const Duration(milliseconds: 200) : Duration.zero,
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: SlideTransition(
                        position: Tween(begin: Offset(open ? -0.08 : 0.08, 0), end: Offset.zero).animate(anim),
                        child: child,
                      ),
                    ),
                    child: body,
                  ),
                ),
                // The picked words give 0 exercises: FORGE one, fixed above DONE.
                if (open && line.isNotEmpty && total == 0)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 22, 4),
                    child: BrutalButton(
                      key: const ValueKey('chalk-forge'),
                      color: p.pink,
                      onTap: forge,
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Image.asset(chalkToolIcon('hammer'), width: 22, height: 22, fit: BoxFit.contain, filterQuality: FilterQuality.none),
                        const SizedBox(width: 8),
                        Text(t('forge.go')),
                      ]),
                    ),
                  ),
                // DONE in thumb reach (D87).
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 22, 12),
                  child: BrutalButton(
                    key: const ValueKey('chalk-back-today'),
                    color: p.sky,
                    onTap: () {
                      // For a plan day DONE only closes: Today stays as it is.
                      if (_ChalkScope.pickOf(context) == null) store.backToToday();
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

/// A body tag or a WHOLE BODY word: 40 dp, a small square marker, lime when
/// picked, greyed when it gives no exercise.
class _BodyTag extends StatelessWidget {
  const _BodyTag({required this.word, required this.selected, required this.off, required this.onTap});

  final ChalkWord word;
  final bool selected, off;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final fg = selected ? p.on : p.ink;
    return Semantics(
      button: true,
      selected: selected,
      enabled: !off,
      child: Pressable(
        key: ValueKey('chalk-${word.key}'),
        // Dimmed, still tappable: a clash leads to 0 matches (FORGE, drop one).
        onTap: onTap,
        child: Opacity(
          opacity: off ? 0.35 : 1,
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: selected ? p.lime : p.panel,
              border: Border.all(color: selected ? p.on : p.ink, width: 3),
              boxShadow: selected ? [BoxShadow(color: p.ink, offset: const Offset(3, 3))] : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 8, height: 8, color: selected ? p.on : p.pink),
                const SizedBox(width: 6),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(chalkLabel(word).toUpperCase(), style: display(14, fg)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The character screen: the lifter, the body tags beside it and the WHOLE
/// BODY words on the ground.
class _LifterPanel extends StatelessWidget {
  const _LifterPanel({required this.store, required this.line, required this.off, required this.onPick});

  final LogStore store;
  final Set<String> line;
  final bool Function(ChalkWord) off;
  final ValueChanged<ChalkWord> onPick;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final profile = store.profile;
    Widget tag(String row, String id) {
      final w = chalkWordByKey('$row.$id')!;
      return _BodyTag(word: w, selected: line.contains(w.key), off: off(w), onTap: () => onPick(w));
    }

    Widget column(List<String> ids, CrossAxisAlignment align) => Column(
      crossAxisAlignment: align,
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [for (final id in ids) tag('body', id)],
    );

    return Container(
      key: const ValueKey('chalk-lifter-panel'),
      decoration: BoxDecoration(
        color: p.panel,
        border: Border.all(color: p.ink, width: 3),
        boxShadow: [BoxShadow(color: p.ink, offset: const Offset(4, 4))],
      ),
      child: Column(
        children: [
          SizedBox(
            height: 176,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Padding(padding: const EdgeInsets.only(left: 8), child: column(_bodyLeft, CrossAxisAlignment.start)),
                ),
                // Your own lifter (body + class outfit), D87.
                SizedBox(
                  key: const ValueKey('chalk-lifter'),
                  width: 104,
                  child: profile == null
                      ? null
                      : Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: CharacterSprite(character: profile.character, classId: store.gameClass.id, pedestal: false),
                        ),
                ),
                Expanded(
                  child: Padding(padding: const EdgeInsets.only(right: 8), child: column(_bodyRight, CrossAxisAlignment.end)),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
            decoration: BoxDecoration(
              color: p.panel2,
              border: Border(top: BorderSide(color: p.ink, width: 3)),
            ),
            child: Row(
              children: [
                Text(t('chalk.wholeBody'), style: mono(10, p.inkSoft)),
                const SizedBox(width: 6),
                for (final id in _wholeBody) ...[Expanded(child: tag('pattern', id)), if (id != _wholeBody.last) const SizedBox(width: 5)],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The gear rack: one pixel-icon slot per tool, six to a row, on a dark
/// pegboard (D87). The lit tools (D89: class gear and my gear) come first;
/// a long-press on a tool adds it to my gear or removes it.
class _GearRack extends StatelessWidget {
  const _GearRack({required this.store, required this.line, required this.off, required this.onPick});

  final LogStore store;
  final Set<String> line;
  final bool Function(ChalkWord) off;
  final ValueChanged<ChalkWord> onPick;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final lit = store.litTools;
    final tools = rackOrder(lit);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Shout(t('chalk.gearRack'), size: 13, color: p.ink),
            const SizedBox(width: 8),
            Expanded(
              child: Text(t('chalk.tapTool'),
                  textAlign: TextAlign.right, maxLines: 1, overflow: TextOverflow.ellipsis, style: mono(9.5, p.inkQuiet)),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          key: const ValueKey('chalk-gear-rack'),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: kNight,
            border: Border.all(color: p.ink, width: 3),
            boxShadow: [BoxShadow(color: p.ink, offset: const Offset(4, 4))],
          ),
          child: LayoutBuilder(
            builder: (context, box) {
              const per = 6, gap = 6.0;
              final w = (box.maxWidth - gap * (per - 1)) / per;
              final label = _rackLabelSize(context, tools, w);
              return Wrap(
                spacing: gap,
                runSpacing: 8,
                children: [
                  for (final tool in tools)
                    _ToolSlot(
                      word: tool,
                      width: w,
                      labelSize: label,
                      selected: line.contains(tool.key),
                      off: off(tool),
                      lit: lit.contains(tool.id),
                      onTap: () => onPick(tool),
                      onLongPress: () => store.toggleGear(tool.id),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

/// The line height of the rack labels.
const _rackLabelLine = 1.2;

/// A tool's label in the gear rack: `chalk.rack.<id>` when the language has
/// one (a long word on two lines: KETTLE / BELL), else the tool's own label.
String chalkRackLabel(ChalkWord w) => tOr('chalk.rack.${w.id}', chalkLabel(w)).toUpperCase();

/// The one font size of the gear-rack labels: 9, or smaller so that the
/// longest word of any label fits a slot of width [w]. Long names (SMITH
/// MACHINE, KETTLE / BELL) take two lines, not a smaller size.
double _rackLabelSize(BuildContext context, List<ChalkWord> tools, double w) {
  const max = 9.0;
  final scaler = MediaQuery.textScalerOf(context);
  var widest = 0.0;
  for (final tool in tools) {
    for (final word in chalkRackLabel(tool).split(RegExp(r'\s+'))) {
      final tp = TextPainter(
        text: TextSpan(text: word, style: mono(max, kChalk)),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      if (tp.width > widest) widest = tp.width;
      tp.dispose();
    }
  }
  if (widest <= w - 2) return max;
  // A little room for rounding; floored to 0.1.
  return (max * (w - 2) / widest * 10).floorToDouble() / 10;
}

class _ToolSlot extends StatelessWidget {
  const _ToolSlot({
    required this.word,
    required this.width,
    required this.labelSize,
    required this.selected,
    required this.off,
    required this.lit,
    required this.onTap,
    required this.onLongPress,
  });

  final ChalkWord word;

  /// [labelSize]: the one font size of every rack label ([_rackLabelSize]).
  final double width, labelSize;

  /// [lit]: my gear (D89). A dim tool still works with one tap.
  final bool selected, off, lit;
  final VoidCallback onTap, onLongPress;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Semantics(
      button: true,
      selected: selected,
      enabled: !off,
      label: chalkLabel(word),
      // Placeholder state until the design team's lit / dim look (D89).
      value: lit ? 'lit' : 'dim',
      child: Pressable(
        key: ValueKey('chalk-${word.key}'),
        // Dimmed, still tappable: a clash leads to 0 matches (FORGE, drop one).
        onTap: onTap,
        onLongPress: onLongPress,
        child: Opacity(
          // Placeholder: a dim tool is a little faded; a clash more.
          opacity: off ? 0.3 : lit ? 1 : 0.6,
          child: SizedBox(
            width: width,
            child: Column(
              children: [
                Container(
                  height: width,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? p.lime : _slotBg,
                    border: Border.all(color: selected ? p.pink : kNight, width: selected ? 3 : 2),
                  ),
                  child: Image.asset(
                    chalkToolIcon(word.id),
                    width: width * 0.72,
                    height: width * 0.72,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.none,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
                const SizedBox(height: 3),
                // Two lines for every label, so every slot has one height.
                SizedBox(
                  key: ValueKey('chalk-rack-label-${word.id}'),
                  height: MediaQuery.textScalerOf(context).scale(labelSize) * _rackLabelLine * 2,
                  // The slot's Semantics names the tool: the split label is
                  // for the eye only.
                  child: ExcludeSemantics(
                    child: Text(
                      chalkRackLabel(word),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: mono(labelSize, selected ? p.lime : kChalk).copyWith(height: _rackLabelLine),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The columns of a move lane (D166): 5, 4 when the sheet is narrower than
/// 340 dp, 3 with a text scale above 1.3. Never so many that a tile gets
/// narrower than [kChalkTileMinWidth] in [width].
int chalkMoveColumns(BuildContext context, [double? width]) {
  final narrow = MediaQuery.sizeOf(context).width < 340;
  final big = MediaQuery.textScalerOf(context).scale(10) > 13;
  var cols = big ? 3 : narrow ? 4 : 5;
  if (width != null) {
    while (cols > 2 && (width - _laneGap * (cols - 1)) / cols < kChalkTileMinWidth) {
      cols--;
    }
  }
  return cols;
}

/// The white picture window of a move tile: the 24 px icon at 2x (48 dp), a
/// 1 dp dark edge and 1 dp of white around it.
const _picture = 48.0, _window = _picture + 4;

/// The narrowest move tile: the picture window and the 2 dp border.
const kChalkTileMinWidth = _window + 4;

/// The height of a move tile: border, top room (the zone strip), picture,
/// name, border.
const kChalkTileHeight = 2 + 7 + _window + 2 + 15 + 2 + 2.0;

/// The gap between tiles, the zone bar width and the room before the tiles.
const _laneGap = 4.0, _laneBar = 4.0, _laneIndent = 8.0;

/// The colour of body zone [zone] (D166): the tank tops of the pictures.
Color chalkZoneColor(Pal p, String zone) => switch (zone) {
      'chest' => p.pink,
      'arms' => p.sky,
      'back' => p.violet,
      'legs' => p.orange,
      'shoulders' => p.lime,
      _ => p.ink,
    };

/// MOVE SELECTION (D166, docs/moodboard/move-picker, version A): the moves in
/// lanes by body zone (CHEST, ARMS, BACK, LEGS, SHOULDERS, CORE), each lane a
/// bar and a label in the zone colour and its tiles (5 columns; 4 or 3 when
/// narrow or with big text; a long lane wraps). Two short lanes that fit one
/// row with a free cell between share it (SHOULDERS and CORE). A lane with
/// no tile is not shown. A picked BODY word lights its lane up. A removed
/// move is [removed]; a picked move always shows. In edit mode the lanes
/// show every move that is not removed and HIDDEN follows; a tap removes or
/// adds back and never picks. A move added back goes to the end of its lane.
class _SayMove extends StatelessWidget {
  const _SayMove({
    required this.line,
    required this.removed,
    required this.addedBack,
    required this.editing,
    required this.onPick,
    required this.onToggleRemoved,
  });

  final Set<String> line, removed;
  final List<String> addedBack;
  final bool editing;
  final ValueChanged<ChalkWord> onPick, onToggleRemoved;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final index = ChalkIndex.of(exerciseCatalog);
    int rank(ChalkWord w) {
      final i = chalkMoveOrder.indexOf(w.id);
      return (addedBack.contains(w.id) ? 1000 + addedBack.indexOf(w.id) : 0) + (i < 0 ? chalkMoveOrder.length : i);
    }

    final all = chalkWords.where((w) => w.row == 'move').toList()..sort((a, b) => rank(a) - rank(b));
    bool shows(ChalkWord w) => editing ? !removed.contains(w.id) : line.contains(w.key) || !removed.contains(w.id);
    final lanes = [
      for (final z in chalkZones)
        (zone: z, moves: [for (final w in all) if (index.zoneOf(w.id) == z && shows(w)) w]),
    ].where((l) => l.moves.isNotEmpty).toList();
    final gone = editing ? [for (final w in all) if (removed.contains(w.id)) w] : const <ChalkWord>[];
    return LayoutBuilder(
      builder: (context, box) {
        final room = box.maxWidth - _laneIndent;
        final cols = chalkMoveColumns(context, room);
        final w = ((room - _laneGap * (cols - 1)) / cols).floorToDouble();
        Widget tile(ChalkWord m, {required bool dim}) => _MoveTile(
          word: m,
          zone: index.zoneOf(m.id),
          width: w,
          selected: !editing && line.contains(m.key),
          edit: editing,
          dim: dim,
          onTap: () => editing ? onToggleRemoved(m) : onPick(m),
        );
        Widget lane(String zone, List<ChalkWord> moves) => _Lane(
          zone: zone,
          lit: line.contains('body.$zone'),
          child: Wrap(
            spacing: _laneGap,
            runSpacing: _laneGap,
            children: [for (final m in moves) tile(m, dim: false)],
          ),
        );
        // The rows: a lane, or two short lanes side by side with one free
        // cell between them (the second one's bar sits in that cell).
        final rows = <Widget>[];
        for (var i = 0; i < lanes.length; i++) {
          final a = lanes[i];
          final b = i + 1 < lanes.length ? lanes[i + 1] : null;
          if (b != null && a.moves.length + 1 + b.moves.length <= cols) {
            final aWidth = _laneIndent + a.moves.length * (w + _laneGap) - _laneGap;
            rows.add(Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: aWidth, child: lane(a.zone, a.moves)),
                SizedBox(width: w + 2 * _laneGap - _laneIndent),
                Expanded(child: lane(b.zone, b.moves)),
              ],
            ));
            i++;
          } else {
            rows.add(lane(a.zone, a.moves));
          }
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Column(
              key: const ValueKey('chalk-moves'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (k, r) in rows.indexed) ...[if (k > 0) const SizedBox(height: 10), r],
              ],
            ),
            if (editing) ...[
              const SizedBox(height: 12),
              Row(
                key: const ValueKey('chalk-hidden-divider'),
                children: [
                  Text(t('chalk.hiddenTiles'), style: mono(10, p.inkSoft)),
                  const SizedBox(width: 8),
                  Expanded(child: Container(height: 2, color: p.ink)),
                ],
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.only(left: _laneIndent),
                child: Wrap(
                  key: const ValueKey('chalk-moves-hidden'),
                  spacing: _laneGap,
                  runSpacing: _laneGap,
                  children: [for (final m in gone) tile(m, dim: true)],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// One lane of MOVE SELECTION: a bar in the zone colour down the left, the
/// zone's name above the tiles. [lit] (its BODY word is picked): a wider bar
/// and a bright name.
class _Lane extends StatelessWidget {
  const _Lane({required this.zone, required this.lit, required this.child});

  final String zone;
  final bool lit;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final c = chalkZoneColor(p, zone);
    final label = chalkLabel(chalkWordByKey('body.$zone')!).toUpperCase();
    return Stack(
      key: ValueKey('chalk-lane-$zone'),
      children: [
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          child: Container(key: ValueKey('chalk-lane-$zone-bar'), width: lit ? _laneIndent : _laneBar, color: c),
        ),
        Padding(
          padding: const EdgeInsets.only(left: _laneIndent),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.visible,
                  style: display(12, p.accentText(c).withValues(alpha: lit ? 1 : 0.8))
                      .copyWith(letterSpacing: 1.5, height: 14 / 12, decoration: lit ? TextDecoration.underline : null, decorationColor: p.accentText(c)),
                ),
              ),
              const SizedBox(height: 5),
              child,
            ],
          ),
        ),
      ],
    );
  }
}

/// A move tile (D166): the move's picture in a white window, its name under
/// it (one line; a long name gets smaller), a strip in the zone colour along
/// the top. Lime when picked. In edit mode a corner badge shows "-" (shown
/// tile) or "+" (hidden tile, [dim]).
class _MoveTile extends StatelessWidget {
  const _MoveTile({
    required this.word,
    required this.zone,
    required this.width,
    required this.selected,
    required this.edit,
    required this.dim,
    required this.onTap,
  });

  final ChalkWord word;
  final String zone;
  final double width;
  final bool selected, edit, dim;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final id = 'chalk-${word.key}';
    final label = chalkLabel(word);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Pressable(
        key: ValueKey(id),
        onTap: onTap,
        shift: 2,
        child: ExcludeSemantics(
          child: Opacity(
            opacity: dim ? 0.45 : 1,
            child: SizedBox(
              width: width,
              height: kChalkTileHeight,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: selected ? p.lime : p.panel,
                        border: Border.all(color: selected ? p.on : p.ink, width: 2),
                        boxShadow: [BoxShadow(color: selected ? p.ink : p.inkFaint, offset: const Offset(2, 2))],
                      ),
                      padding: const EdgeInsets.fromLTRB(2, 7, 2, 2),
                      child: Column(
                        children: [
                          Container(
                            width: _window,
                            height: _window,
                            padding: const EdgeInsets.all(1),
                            decoration: BoxDecoration(color: _slotBg, border: Border.all(color: kNight, width: 1)),
                            child: Image.asset(
                              chalkMoveIcon(word.id),
                              width: _picture,
                              height: _picture,
                              // The 24 px file fills the 48 dp box (2x).
                              fit: BoxFit.contain,
                              filterQuality: FilterQuality.none,
                              errorBuilder: (_, _, _) => const SizedBox.shrink(),
                            ),
                          ),
                          const SizedBox(height: 2),
                          SizedBox(
                            height: 15,
                            width: double.infinity,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                label.toUpperCase(),
                                maxLines: 1,
                                softWrap: false,
                                style: display(12, selected ? p.on : p.ink).copyWith(letterSpacing: 0.3),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // The zone strip, inside the border.
                  Positioned(
                    left: 2,
                    right: 2,
                    top: 2,
                    child: Container(height: 4, color: chalkZoneColor(p, zone)),
                  ),
                  if (edit)
                    Positioned(
                      top: 0,
                      right: 0,
                      child: Container(
                        key: ValueKey('$id-badge'),
                        width: 18,
                        height: 18,
                        alignment: Alignment.center,
                        color: p.ink,
                        child: Text(dim ? '+' : '−', style: mono(13, p.panel).copyWith(height: 1, fontWeight: FontWeight.w700)),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The EDIT button at the right of the MOVE header: a pencil, or a check in
/// edit mode. The tap area is 44 dp.
class _EditButton extends StatelessWidget {
  const _EditButton({required this.editing, required this.onTap});

  final bool editing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Semantics(
      button: true,
      selected: editing,
      label: t('chalk.editTiles'),
      child: Pressable(
        key: const ValueKey('chalk-move-edit'),
        onTap: onTap,
        shift: 2,
        child: ExcludeSemantics(
          child: SizedBox(
            width: kChalkTap,
            height: kChalkTap,
            child: Center(child: PxIcon(editing ? 'check' : 'edit', size: 18, color: p.ink)),
          ),
        ),
      ),
    );
  }
}

/// The header of one accordion section: a title and a small arrow. It is
/// fixed on the screen; a tap shows or hides the content under it.
class _FoldHeader extends StatelessWidget {
  const _FoldHeader({required this.id, required this.title, required this.open, required this.onToggle, this.trailing});

  /// `vibe` or `move`: the header's key is `chalk-fold-<id>`.
  final String id, title;
  final bool open;
  final VoidCallback onToggle;

  /// A button before the arrow (the EDIT button of MOVE SELECTION).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final animate = !MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      expanded: open,
      child: Pressable(
        key: ValueKey('chalk-fold-$id'),
        onTap: onToggle,
        shift: 2,
        child: Container(
          constraints: const BoxConstraints(minHeight: kChalkTap + 6),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: p.panel2,
            border: Border.all(color: p.ink, width: 3),
          ),
          child: Row(
            children: [
              Expanded(child: Shout(title, size: 15, color: p.ink)),
              if (trailing != null) ...[trailing!, const SizedBox(width: 2)],
              AnimatedRotation(
                turns: open ? 0.25 : 0,
                duration: animate ? const Duration(milliseconds: 180) : Duration.zero,
                child: PxIcon('next', size: 14, color: p.ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The store for the small pictures in the sheet (the lifter thumbnails).
class _ChalkScope extends InheritedWidget {
  const _ChalkScope({required this.store, this.pick, required super.child});

  final LogStore store;

  static LogStore? of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_ChalkScope>()?.store;

  /// Set when CHALK adds to a plan day ([showChalkSheet]).
  final ChalkPick? pick;

  static ChalkPick? pickOf(BuildContext context) => context.getInheritedWidgetOfExactType<_ChalkScope>()?.pick;

  @override
  bool updateShouldNotify(_ChalkScope old) => old.store != store;
}

/// The small picture of a picked word: the tool's icon, else your lifter
/// (a body part or a whole-body word), else nothing (a move).
class _Thumb extends StatelessWidget {
  const _Thumb({required this.word, this.size = 30});

  final ChalkWord word;
  final double size;

  @override
  Widget build(BuildContext context) {
    final store = _ChalkScope.of(context);
    final profile = store?.profile;
    final Widget? art = word.row == 'tool'
        ? Image.asset(chalkToolIcon(word.id), fit: BoxFit.contain, filterQuality: FilterQuality.none)
        : profile != null && word.row != 'move'
            ? FittedBox(
                child: SizedBox(
                  width: 48,
                  height: 80,
                  child: CharacterSprite(character: profile.character, classId: store!.gameClass.id, pedestal: false),
                ),
              )
            : null;
    if (art == null) return const SizedBox.shrink();
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(color: _slotBg, border: Border.all(color: kNight, width: 2)),
      child: ClipRect(child: art),
    );
  }
}

/// The picked pieces (D87), right under the title: each with its picture
/// and ×, lime. A tap drops
/// the piece and opens the picture again.
class _Loadout extends StatelessWidget {
  const _Loadout({required this.line, required this.onDrop});

  final Set<String> line;
  final ValueChanged<ChalkWord> onDrop;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    const order = ['body', 'pattern', 'tool', 'move'];
    final words = [for (final k in line) ?chalkWordByKey(k)]..sort((a, b) => order.indexOf(a.row) - order.indexOf(b.row));
    return Wrap(
      key: const ValueKey('chalk-loadout'),
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final w in words)
          Pressable(
            key: ValueKey('chalk-word-${w.key}'),
            onTap: () => onDrop(w),
            child: Container(
              height: 46,
              padding: const EdgeInsets.fromLTRB(5, 4, 8, 4),
              decoration: BoxDecoration(
                color: p.lime,
                border: Border.all(color: kNight, width: 3),
                boxShadow: [BoxShadow(color: kNight, offset: const Offset(3, 3))],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _Thumb(word: w, size: 34),
                  if (w.row == 'tool' || w.row != 'move') const SizedBox(width: 6),
                  Text(chalkLabel(w).toUpperCase(), style: display(14, kNight)),
                  const SizedBox(width: 8),
                  PxIcon('close', size: 14, color: kNight),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// A scroll area that shows it scrolls: an always-visible ink scrollbar on
/// a lime track, and a fade at the bottom edge while more content is below.
class ChalkScroll extends StatefulWidget {
  const ChalkScroll({super.key, required this.builder});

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
            ScrollbarTheme(
              data: ScrollbarThemeData(
                thumbColor: WidgetStatePropertyAll(p.ink),
                trackColor: WidgetStatePropertyAll(p.lime.withValues(alpha: 0.45)),
                trackBorderColor: WidgetStatePropertyAll(p.inkFaint),
                thickness: const WidgetStatePropertyAll(6),
                radius: Radius.zero,
                crossAxisMargin: 1,
              ),
              child: Scrollbar(
                controller: _controller,
                thumbVisibility: true,
                trackVisibility: _scrolls,
                child: widget.builder(_controller),
              ),
            ),
            if (_more)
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

/// The results as loot cards (D87): one card per move, most common first.
/// The list ends with FORGE IT.
class _LootCards extends StatelessWidget {
  const _LootCards({required this.store, required this.cards, required this.index, required this.onForge});

  final LogStore store;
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
        for (final g in cards) ...[
          _LootCard(store: store, card: g, index: index),
          const SizedBox(height: 12),
        ],
        _QuietButton(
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

/// One result card, like the workout card: the move's name, the info line,
/// then every variation as a chip in a [Wrap] (one is selected, the first at
/// the start; a card with one variation has no chips) and ONE button: ADD TO
/// TODAY adds the selected variation (CHALK stays open); once it is in Today
/// the button removes it again (a variation with sets is not removed).
class _LootCard extends StatefulWidget {
  const _LootCard({required this.store, required this.card, required this.index});

  final LogStore store;
  final ExerciseGroup card;
  final ChalkIndex index;

  @override
  State<_LootCard> createState() => _LootCardState();
}

/// The shortest tap height of a chip and of the card button.
const kChalkTap = 44.0;

class _LootCardState extends State<_LootCard> {
  /// The variation the chips picked: a real one, or a made-up one that the
  /// list does not hold until it is used (R3).
  CatalogExercise? _sel;

  @override
  void initState() {
    super.initState();
    // A variation already in Today is the one the card shows first.
    for (final v in widget.card.variants) {
      if (widget.store.todayIds.contains(v.id)) {
        _sel = v;
        break;
      }
    }
  }

  LogStore get store => widget.store;
  ExerciseGroup get card => widget.card;

  CatalogExercise get _v {
    final s = _sel;
    // No pick: the card's first variation, which the search puts first (the
    // rack default, R1 of the variation fixes).
    if (s == null) return card.variants.first;
    return card.variants.where((v) => v.id == s.id).firstOrNull ?? (s.made ? s : card.variants.first);
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final v = _v;
    final single = card.variants.length == 1;
    // The chips of the selected tool (R2 of the variation fixes), every one
    // open: a combination the list lacks is made up (R3).
    final axes = single ? <(ModifierAxis, List<String?>)>[] : card.axesFor(v);
    final picked = card.variants.any((x) => store.pickedCard == x.id);
    // For a plan day ([ChalkPick]) "in" is in that day, and no REMOVE here.
    final pick = _ChalkScope.pickOf(context);
    final inToday = pick != null ? pick.has(v.id) : store.inToday(v.id);
    final sets = pick != null ? 0 : store.setsToday(v.id);
    final locked = pick != null || (inToday && sets > 0);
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
                Flexible(child: Text(groupLabel(card.key, card.name).toUpperCase(), style: display(20, p.ink))),
                // A made-up variant (not in the list): the forge hammer.
                if (v.made) ...[
                  const SizedBox(width: 6),
                  Image.asset(
                    chalkToolIcon('hammer'),
                    key: const ValueKey('chalk-made-icon'),
                    width: 14,
                    height: 14,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.none,
                  ),
                ],
              ],
            ),
          ),
          if (axes.isNotEmpty)
            LayoutBuilder(
              builder: (context, c) => ModChips(
                g: card,
                v: v,
                axes: axes,
                width: c.maxWidth,
                onPick: (x) => setState(() => _sel = x),
              ),
            ),
          const SizedBox(height: 12),
          if (!inToday)
            Semantics(
              button: true,
              child: Pressable(
                key: ValueKey('chalk-result-add-${v.id}'),
                onTap: () {
                  final id = store.useVariant(v).id;
                  if (pick == null) {
                    store.addToToday(id);
                  } else {
                    pick.add(id);
                  }
                  // Added: CHALK stays on the list; the card shows IN TODAY /
                  // IN THE DAY (D144).
                  setState(() {});
                },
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
                  child: Text(t(pick != null ? 'chalk.addDay' : 'chalk.addToday'), textAlign: TextAlign.center, style: display(14, kNight)),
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
                        Flexible(child: Text(t(pick != null ? 'chalk.inDay' : 'chalk.inToday'), style: display(14, p.ink), overflow: TextOverflow.ellipsis)),
                      ],
                    ),
                  ),
                  if (!locked)
                    _QuietButton(
                      key: ValueKey('chalk-result-remove-${v.id}'),
                      onTap: () async {
                        // Asks first, as the Today trash does.
                        final sets = store.setsToday(v.id);
                        final ok = await confirmRemove(
                          context,
                          title: t(sets > 0 ? 'today.removeTitle' : 'today.removeEmpty'),
                          detail: sets > 0 ? tn('today.removeSets', sets) : null,
                          yes: t('today.removeYes'),
                          keep: t('today.removeKeep'),
                          keyPrefix: 'today-remove',
                        );
                        if (ok) store.removeFromToday(v.id);
                      },
                      child: Text(t('chalk.remove'), style: display(12, p.ink)),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

