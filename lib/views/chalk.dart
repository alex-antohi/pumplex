// The CHALK sheet, ADD EXERCISE (D171, D179).
//
// Opened: the grouped rows are the only screen (ChalkRows). At the top sit the
// GEAR and FOCUS cards (GearFocusCards, as on the plan screen); a change
// refilters the rows at once. One row per FOCUS part (else all six), then
// one per WHOLE BODY word (JUMP, CARRY, CARDIO). A row is a sideways carousel
// that stops on one card (D176). FORGE IT ends the list. There is no FILTERS
// and no visual map.
//
// CHALK opens fresh each time (D143): nothing picked, each card on the gear's
// default variant (D492). With words picked the results view shows, the
// LOADOUT bar (the picked words, each with x to drop it) and the results as
// loot cards, one per move. A card has the move's name, every variation of
// the move as a chip and one button: ADD TO TODAY adds the selected variation
// (IN THE DAY when it is there, D490: per variation). The list ends with
// FORGE IT. With no word left, the rows show again. A forged exercise has an
// edit icon on its card: FORGE in edit mode (D488).
// DONE sits at the bottom, in thumb reach. An add keeps the list (D144).
// CHALK searches ALL exercises: the class is a hint, never a filter (D89).
// The lit gear (class gear and my gear) comes first in the rack and the
// results; a long-press on a rack tool adds it to my gear or removes it.

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../game/chalk.dart';
import '../game/exercises.dart';
import '../i18n.dart';
import '../pumplex.dart';
import '../store.dart';
import 'forge.dart';
import 'mod_chips.dart';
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
/// CHALK opens fresh (D143): the picked words are cleared here, at each open,
/// so it holds whatever closed the last one (DONE, back, swipe, a tap outside).
Future<void> showChalkSheet(BuildContext context, LogStore store, {ChalkPick? pick}) {
  store.setChalk(const {});
  return showBrutalSheet(context, (_) => _ChalkScope(store: store, pick: pick, child: ChalkSheet(store: store)));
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

  /// The x on a picked word (the results view): it drops; with no word left
  /// the grouped rows show.
  void _drop(ChalkWord w) => store.setChalk(chalkToggle(store.chalk, w));

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final index = ChalkIndex.of(exerciseCatalog);
        final line = store.chalk;
        // The grouped rows are the screen (D171, D179). With words picked,
        // their results show.
        final showRows = line.isEmpty;
        final cards = store.chalkCards(line); // my gear first (D89)
        // The FORGE page, from the picked words, over CHALK (D425). Back from
        // it shows this list again. After a forge CHALK closes too (D385).
        Future<void> forge() async {
          final nav = Navigator.of(context);
          final chalk = ModalRoute.of(context);
          final forged = await showForge(nav, store, line, onPick: _ChalkScope.pickOf(context)?.add);
          if (forged && (chalk?.isCurrent ?? false)) nav.pop();
        }

        final animate = !MediaQuery.disableAnimationsOf(context);

        final Widget body = showRows
            ? ChalkRows(key: const ValueKey('chalk-rows-view'), store: store, onForge: forge)
            : Column(
                key: const ValueKey('chalk-results-view'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // The picked words with x.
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
                  child: Shout(t('chalk.title'), size: 22, color: p.ink),
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: animate ? const Duration(milliseconds: 200) : Duration.zero,
                    transitionBuilder: (child, anim) => FadeTransition(opacity: anim, child: child),
                    child: body,
                  ),
                ),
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
    return TapPad(
      child: Semantics(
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
      ),
    );
  }
}

bool _never(ChalkWord w) => false;

/// The character screen of VIBE SELECTION: the lifter, the six body tags
/// beside it and the WHOLE BODY words on the ground. Public, so that the plan
/// sheet can host it (FOCUS). The tags are lime when their key (`body.legs`)
/// is in [line]; a tap calls [onPick]; any number of tags can be lime, so the
/// caller decides single or multi select. [wholeBody] false leaves out the
/// WHOLE BODY words. [BodyTags.multi] is the multi-select form.
class BodyTags extends StatelessWidget {
  const BodyTags({
    super.key,
    required this.store,
    this.line = const {},
    this.off = _never,
    required this.onPick,
    this.wholeBody = true,
  });

  /// A multi-select of the six body parts by id (the ids of [bodyParts]):
  /// a tap puts a part in or out of [selected] and calls [onChanged].
  /// The WHOLE BODY words JUMP, CARRY and CARDIO show under the six tags and
  /// are picked the same way (D178): [selected] holds their ids too.
  BodyTags.multi({super.key, required this.store, required Set<String> selected, required ValueChanged<Set<String>> onChanged})
      : line = {for (final id in selected) _wholeBody.contains(id) ? 'pattern.$id' : 'body.$id'},
        off = _never,
        wholeBody = true,
        onPick = ((w) => onChanged(selected.contains(w.id) ? ({...selected}..remove(w.id)) : {...selected, w.id}));

  final LogStore store;
  final Set<String> line;
  final bool Function(ChalkWord) off;
  final ValueChanged<ChalkWord> onPick;
  final bool wholeBody;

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
          if (wholeBody)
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
/// pegboard (D87). The order is fixed (D201: the class tools first, then the
/// rest); the lit tools (D89: class gear and my gear) are only drawn lit.
/// A long-press on a tool adds it to my gear or removes it. Public, so that
/// BUILD A PLAN can host it (D389). With [onPick] null a tap does the same
/// as the long-press (it lights or puts out the tool: "my gear").
class GearRack extends StatelessWidget {
  const GearRack({super.key, required this.store, this.line = const {}, this.off = _never, this.onPick});

  final LogStore store;
  final Set<String> line;
  final bool Function(ChalkWord) off;
  final ValueChanged<ChalkWord>? onPick;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final lit = store.litTools;
    // D201: a fixed order (the class tools first); a tap never moves a tool.
    final tools = rackOrder(store.gameClass.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            // Shrinks at a large text size.
            Flexible(flex: 3, child: FittedBox(fit: BoxFit.scaleDown, child: Shout(t('chalk.gearRack'), size: 13, color: p.ink))),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: Text(t('chalk.tapTool'), textAlign: TextAlign.right, style: mono(9.5, p.inkQuiet)),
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
                      onTap: () => onPick != null ? onPick!(tool) : store.toggleGear(tool.id),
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
/// one (two words on two lines: CORP / LIBER), else the tool's own label.
String chalkRackLabel(ChalkWord w) => tOr('chalk.rack.${w.id}', chalkLabel(w)).toUpperCase();

/// The one font size of the gear-rack labels: 9, or smaller so that the
/// words of up to 8 letters fit a slot of width [w]. A one-word label that is
/// still too wide (KETTLEBELL) shrinks alone; a word is never broken (R5-1).
double _rackLabelSize(BuildContext context, List<ChalkWord> tools, double w) {
  const max = 9.0;
  final scaler = MediaQuery.textScalerOf(context);
  var widest = 0.0;
  for (final tool in tools) {
    for (final word in chalkRackLabel(tool).split(RegExp(r'\s+')).where((w) => w.length <= 8)) {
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

/// One word cannot wrap, so it shrinks; more words take two lines.
Widget _rackText(String label, TextStyle style) => label.contains(RegExp(r'\s'))
    ? Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: style)
    : FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.topCenter, child: Text(label, maxLines: 1, style: style));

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
                    child: _rackText(chalkRackLabel(word), mono(labelSize, selected ? p.lime : kChalk).copyWith(height: _rackLabelLine)),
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

/// The header of one accordion section: a title and a small arrow. It is
/// fixed on the screen; a tap shows or hides the content under it. Public,
/// so that the plan sheet draws its GEAR and FOCUS cards in the same style:
/// [body] sits under the title, [tapKey] replaces the key, [lit] puts a lime
/// frame on an open card.
class ChalkFoldHeader extends StatelessWidget {
  const ChalkFoldHeader({super.key, required this.id, required this.title, required this.open, required this.onToggle, this.trailing, this.body, this.tapKey, this.lit = false});

  /// `vibe` or `move`: the header's key is `chalk-fold-<id>`.
  final String id, title;
  final bool open;
  final VoidCallback onToggle;
  final Widget? body;
  final Key? tapKey;
  final bool lit;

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
        key: tapKey ?? ValueKey('chalk-fold-$id'),
        onTap: onToggle,
        shift: 2,
        child: Container(
          constraints: const BoxConstraints(minHeight: kChalkTap + 6),
          padding: EdgeInsets.symmetric(horizontal: 10, vertical: body == null ? 0 : 6),
          decoration: BoxDecoration(
            color: p.panel2,
            border: Border.all(color: lit ? p.lime : p.ink, width: 3),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  // One word cannot wrap: it shrinks instead of breaking.
                  Expanded(
                    child: title.contains(' ')
                        ? Shout(title, size: 15, color: p.ink)
                        : FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Shout(title, size: 15, color: p.ink)),
                  ),
                  if (trailing != null) ...[trailing!, const SizedBox(width: 2)],
                  AnimatedRotation(
                    turns: open ? 0.25 : 0,
                    duration: animate ? const Duration(milliseconds: 180) : Duration.zero,
                    child: PxIcon('next', size: 14, color: p.ink),
                  ),
                ],
              ),
              if (body != null) ...[const SizedBox(height: 4), body!],
            ],
          ),
        ),
      ),
    );
  }
}

/// The GEAR card (the lit tools) and the FOCUS card (the picked parts and
/// WHOLE BODY words, or NONE), side by side in the [ChalkFoldHeader] style
/// (D167). A tap opens a card: the [GearRack], or [BodyTags.multi]; a second
/// tap closes it. They change the lit tools and [LogStore.planFocus], so the
/// screen that hosts them refilters when it listens to [store]. [keyPrefix]
/// starts the keys (`<prefix>-gear-card`, `<prefix>-focus-card`).
class GearFocusCards extends StatefulWidget {
  const GearFocusCards({super.key, required this.store, this.keyPrefix = 'plan'});

  final LogStore store;
  final String keyPrefix;

  @override
  State<GearFocusCards> createState() => _GearFocusCardsState();
}

class _GearFocusCardsState extends State<GearFocusCards> {
  String? _card;

  void _toggle(String id) => setState(() => _card = _card == id ? null : id);

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final store = widget.store;
    final prefix = widget.keyPrefix;
    final focus = store.planFocus;
    final parts = [
      for (final b in bodyParts) if (focus.contains(b.id)) t('chalk.body.${b.id}').toUpperCase(),
      for (final id in chalkWholeBodyIds) if (focus.contains(id)) chalkLabel(chalkWordByKey('pattern.$id')!).toUpperCase(),
    ];
    Widget card(String id, String title, Widget body) => Expanded(
          child: ChalkFoldHeader(
            id: id,
            tapKey: ValueKey('$prefix-$id-card'),
            title: title,
            open: _card == id,
            lit: _card == id,
            onToggle: () => _toggle(id),
            body: SizedBox(
              height: 26,
              child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: body),
            ),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            card(
              'gear',
              t('summary.planGear'),
              Row(
                key: ValueKey('$prefix-gear-icons'),
                children: [
                  // D202: the row keeps its height at 0 tools.
                  const SizedBox(height: 24),
                  for (final id in store.litTools)
                    Container(
                      width: 24,
                      height: 24,
                      margin: const EdgeInsets.only(right: 4),
                      color: Colors.white,
                      padding: const EdgeInsets.all(2),
                      child: Image.asset(chalkToolIcon(id), fit: BoxFit.contain, filterQuality: FilterQuality.none),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            card(
              'focus',
              t('summary.planFocus'),
              Text(parts.isEmpty ? t('summary.planNone') : parts.join(' + '),
                  key: ValueKey('$prefix-focus-value'), style: display(16, parts.isEmpty ? p.inkQuiet : p.ink)),
            ),
          ],
        ),
        if (_card == 'gear') Padding(padding: const EdgeInsets.only(top: 10), child: GearRack(store: store)),
        if (_card == 'focus')
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: BodyTags.multi(store: store, selected: focus, onChanged: store.setPlanFocus),
          ),
      ],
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
  const ChalkScroll({super.key, required this.builder, this.fade = true, this.minThumb});

  /// The least thumb length; a view a row high needs less than the default,
  /// else the thumb fills its track and does not say there is more.
  final double? minThumb;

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
            ScrollbarTheme(
              data: ScrollbarThemeData(
                thumbColor: WidgetStatePropertyAll(p.ink),
                trackColor: WidgetStatePropertyAll(p.lime.withValues(alpha: 0.45)),
                trackBorderColor: WidgetStatePropertyAll(p.inkFaint),
                thickness: const WidgetStatePropertyAll(6),
                radius: Radius.zero,
                crossAxisMargin: 1,
                minThumbLength: widget.minThumb,
              ),
              child: Scrollbar(
                controller: _controller,
                thumbVisibility: true,
                trackVisibility: _scrolls,
                child: widget.builder(_controller),
              ),
            ),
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
        // No exercise has all the words: one plain line, then FORGE IT.
        if (cards.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(t('chalk.forge'), key: const ValueKey('chalk-results-empty'), style: mono(12, p.inkSoft)),
          ),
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
    // For a plan day ([ChalkPick]) "in" is in that day. On HOME it is in the
    // list an edit changes, so an exercise out of the plan can come back.
    // CHALK only adds (D384).
    final pick = _ChalkScope.pickOf(context);
    final inToday = pick != null ? pick.has(v.id) : store.isAdded(v.id);
    // A full plan day takes no more.
    final full = pick == null && store.dayFull;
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
                // A forged exercise is edited in FORGE, from here (D488).
                if (forged != null)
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
          if (!inToday && full)
            ConstrainedBox(
              key: ValueKey('chalk-add-${card.key}'),
              constraints: const BoxConstraints(minHeight: kChalkTap),
              child: Center(child: Text(t('chalk.dayFull'), key: ValueKey('chalk-result-full-${v.id}'), style: display(14, p.inkSoft))),
            )
          else if (!inToday)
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
                        Flexible(child: Text(t(pick != null || store.plan?.dayById(store.cardKey) != null ? 'chalk.inDay' : 'chalk.inToday'), style: display(14, p.ink), overflow: TextOverflow.ellipsis)),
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


/// The first and only screen of ADD EXERCISE (D171, D179): the GEAR and FOCUS
/// cards at the top, then the grouped rows. One row per FOCUS part (else all
/// six), then one per picked WHOLE BODY word (else JUMP, CARRY, CARDIO), each
/// a sideways carousel of the full CHALK move card ([_LootCard]); the list
/// scrolls down. GEAR filters: only moves and variants of a lit tool show
/// (D170). The rows come from [chalkGroupedRows]; a change in the cards
/// refilters them at once. FORGE IT ends the list.
class ChalkRows extends StatelessWidget {
  const ChalkRows({super.key, required this.store, this.onForge});

  final LogStore store;

  /// FORGE IT, at the end of the list (D82).
  final VoidCallback? onForge;

  /// The height of the empty state (D202): about a screen of list under the
  /// cards, so that going from 1 tool to 0 keeps the layout in place.
  static double _emptyHeight(BuildContext context) => (MediaQuery.sizeOf(context).height * 0.6).clamp(240.0, 600.0);

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final index = ChalkIndex.of(exerciseCatalog);
    final rows = chalkGroupedRows(index, lit: store.litTools, focus: store.planFocus);
    return ChalkScroll(
      key: const ValueKey('chalk-rows-scroll'),
      builder: (controller) => SingleChildScrollView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(0, 4, 14, 8),
        child: Column(
          key: const ValueKey('chalk-rows'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 0, 12),
              child: GearFocusCards(key: const ValueKey('chalk-gear-focus'), store: store, keyPrefix: 'chalk'),
            ),
            // No lit tool, or no move for the FOCUS: the message sits in a
            // space as tall as a list, so the screen does not jump (D202).
            if (rows.isEmpty)
              SizedBox(
                key: const ValueKey('chalk-rows-empty-space'),
                height: _emptyHeight(context),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 0, 12),
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: Text(t('chalk.forge'), key: const ValueKey('chalk-rows-empty'), style: mono(12, p.inkSoft)),
                  ),
                ),
              ),
            for (final r in rows) _PartRow(key: ValueKey('chalk-row-${r.id}'), store: store, row: r, index: index),
            if (onForge != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 0, 4),
                child: _QuietButton(
                  key: const ValueKey('chalk-forge-it'),
                  onTap: onForge!,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Image.asset(chalkToolIcon('hammer'), width: 18, height: 18, fit: BoxFit.contain, filterQuality: FilterQuality.none),
                    const SizedBox(width: 6),
                    Text(t('forge.go'), style: display(14, p.ink)),
                  ]),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The scroll physics of a card carousel (D176): a drag or a fling settles on
/// one card, with that card in place, and a swipe moves one card only: the
/// target is never more than one card from the card where the gesture began
/// ([from] gives the scroll offset at that moment). The cards are [extent]
/// apart (width and gap).
class _OneCardPhysics extends ScrollPhysics {
  const _OneCardPhysics({required this.extent, required this.from, super.parent});

  final double extent;
  final double Function() from;

  @override
  _OneCardPhysics applyTo(ScrollPhysics? ancestor) => _OneCardPhysics(extent: extent, from: from, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    if ((velocity <= 0 && position.pixels <= position.minScrollExtent) || (velocity >= 0 && position.pixels >= position.maxScrollExtent)) {
      return super.createBallisticSimulation(position, velocity);
    }
    final tol = toleranceFor(position);
    var page = position.pixels / extent;
    if (velocity < -tol.velocity) {
      page -= 0.5;
    } else if (velocity > tol.velocity) {
      page += 0.5;
    }
    final start = (from() / extent).roundToDouble();
    page = page.roundToDouble().clamp(start - 1, start + 1);
    final target = (page * extent).clamp(position.minScrollExtent, position.maxScrollExtent);
    if ((target - position.pixels).abs() < tol.distance) return null;
    return ScrollSpringSimulation(spring, position.pixels, target, velocity, tolerance: tol);
  }
}

/// One row of [ChalkRows]: the header (the part name and "1 / 6") and the
/// sideways carousel. The cards are the existing [_LootCard]; the carousel
/// stops on one card ([_OneCardPhysics]) and the header follows it.
class _PartRow extends StatefulWidget {
  const _PartRow({super.key, required this.store, required this.row, required this.index});

  final LogStore store;
  final ChalkRowData row;
  final ChalkIndex index;

  @override
  State<_PartRow> createState() => _PartRowState();
}

class _PartRowState extends State<_PartRow> {
  final _controller = ScrollController();
  int _at = 0;

  /// The scroll offset where the last swipe began ([_OneCardPhysics]).
  double _from = 0;

  /// The width of a card and the gap between two.
  double _width = 300;
  static const _gap = 10.0;
  static const _inset = 16.0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  int get _count => widget.row.cards.length;

  /// The measured height of each card; the row is as tall as the current one.
  late List<double?> _heights = List<double?>.filled(_count, null);

  void _setHeight(int i, double h) {
    if (i >= _heights.length || _heights[i] == h) return;
    _heights[i] = h;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didUpdateWidget(_PartRow old) {
    super.didUpdateWidget(old);
    if (_heights.length != _count) _heights = List<double?>.filled(_count, null);
  }

  int _indexAt(double offset) {
    if (!_controller.hasClients) return 0;
    final end = _controller.position.maxScrollExtent;
    if (end > 0 && offset >= end - 1) return _count - 1;
    return (offset / (_width + _gap)).round().clamp(0, _count - 1);
  }

  void _onScroll() {
    final i = _indexAt(_controller.offset);
    if (i != _at) setState(() => _at = i);
  }

  String get _title => chalkWholeBodyIds.contains(widget.row.id)
      ? chalkLabel(chalkWordByKey('pattern.${widget.row.id}')!).toUpperCase()
      : chalkLabel(chalkWordByKey('body.${widget.row.id}')!).toUpperCase();

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final id = widget.row.id;
    final at = _at.clamp(0, _count - 1);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            key: ValueKey('chalk-row-head-$id'),
            padding: const EdgeInsets.fromLTRB(16, 0, 6, 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(child: Text(_title, key: ValueKey('chalk-row-name-$id'), style: display(20, p.ink))),
                // One move: the part name only.
                if (_count > 1) Text('${at + 1} / $_count', key: ValueKey('chalk-row-pager-$id'), style: mono(12, p.sky)),
              ],
            ),
          ),
          LayoutBuilder(
            builder: (context, box) {
              _width = (box.maxWidth - _inset - 36).clamp(240.0, 340.0);
              return NotificationListener<ScrollStartNotification>(
                onNotification: (n) {
                  if (n.metrics.axis == Axis.horizontal) _from = n.metrics.pixels;
                  return false;
                },
                child: AnimatedContainer(
                key: ValueKey('chalk-row-height-$id'),
                duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                height: _heights[at] == null ? null : _heights[at]! + 6,
                child: SingleChildScrollView(
                key: ValueKey('chalk-row-strip-$id'),
                controller: _controller,
                scrollDirection: Axis.horizontal,
                physics: _OneCardPhysics(extent: _width + _gap, from: () => _from),
                padding: const EdgeInsets.fromLTRB(_inset, 0, 8, 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < _count; i++)
                      Padding(
                        padding: const EdgeInsets.only(right: _gap),
                        // Top-aligned; a card taller than the row is clipped.
                        child: SizedBox(
                          width: _width,
                          child: _SizeReporter(
                            onHeight: (h) => _setHeight(i, h),
                            child: SizedBox(width: _width, child: _LootCard(store: widget.store, card: widget.row.cards[i], index: widget.index)),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Reports the height its child takes, at each layout.
class _SizeReporter extends SingleChildRenderObjectWidget {
  const _SizeReporter({required this.onHeight, required super.child});

  final void Function(double) onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSizeReporter(onHeight);

  @override
  void updateRenderObject(BuildContext context, _RenderSizeReporter r) => r.onHeight = onHeight;
}

class _RenderSizeReporter extends RenderProxyBox {
  _RenderSizeReporter(this.onHeight);

  void Function(double) onHeight;

  @override
  void performLayout() {
    final c = child;
    if (c == null) {
      size = constraints.smallest;
      return;
    }
    // The child takes its own height; a tight parent height only clips it.
    c.layout(constraints.copyWith(minHeight: 0, maxHeight: double.infinity), parentUsesSize: true);
    onHeight(c.size.height);
    size = constraints.constrain(c.size);
  }
}
