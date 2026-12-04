// Initial setup: character + class, difficulty, starting area, summary.
// The character itself is drawn by the shell (one sprite for the whole app);
// these views leave room for it at the [stage] rect.

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../game/area_art.dart';
import '../game/chalk.dart' show fitsGear;
import '../game/content.dart';
import '../game/model.dart';
import '../game/plan.dart';
import '../game/rules.dart';
import '../i18n.dart';
import '../labels.dart' show planDayLabel;
import '../pumplex.dart';
import '../store.dart';
import 'plan_sheet.dart';
import 'area_scene.dart';
import 'carousel.dart';
import 'head_editor.dart';
import 'sprite.dart';

/// The body card's last laid-out height: the head editor's card grows from it
/// as the editor zooms in, and shrinks back to it as it zooms out (D181).
double? _bodyCardHeight;

/// Tells [onHeight] its child's height after each layout.
class _OnHeight extends SingleChildRenderObjectWidget {
  const _OnHeight({required this.onHeight, super.child});

  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderOnHeight(onHeight);

  @override
  void updateRenderObject(BuildContext context, _RenderOnHeight r) => r.onHeight = onHeight;
}

class _RenderOnHeight extends RenderProxyBox {
  _RenderOnHeight(this.onHeight);

  ValueChanged<double> onHeight;

  @override
  void performLayout() {
    super.performLayout();
    onHeight(size.height);
  }
}

/// The head editor just zoomed out: the body card's buttons and sliders fade in
/// (once), instead of all appearing in one frame (D181).
bool _bodyFadeIn = false;

/// Fades [child] in (and lifts it 8 dp) when [on]; [delay] is the share of the
/// fade it waits, so the pieces come in one after another.
class _FadeIn extends StatelessWidget {
  const _FadeIn({required this.on, this.delay = 0, required this.child});

  final bool on;
  final double delay;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: on ? 0 : 1, end: 1),
        duration: const Duration(milliseconds: 420),
        curve: Interval(delay, 1, curve: Curves.easeOutCubic),
        builder: (context, v, child) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, (1 - v) * 8), child: child)),
        child: child,
      );
}

/// Bottom row with BACK / NEXT style buttons.
class _Nav extends StatelessWidget {
  const _Nav({this.onBack, required this.next, required this.onNext});

  final VoidCallback? onBack;
  final String next;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return ActionBar(
      padding: _setupBarPadding(context),
      back: onBack == null ? null : BrutalButton(color: p.sky, onTap: onBack, child: IconText('back', t('nav.back'))),
      main: BrutalButton(
        color: p.pink,
        onTap: onNext,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(next, maxLines: 1, softWrap: false, textAlign: TextAlign.center, style: display(24, p.on)),
        ),
      ),
    );
  }
}

/// The padding of the setup screens' bottom bar (over the phone's bar).
EdgeInsets _setupBarPadding(BuildContext context) =>
    EdgeInsets.fromLTRB(16, 8, 22, 14 + MediaQuery.paddingOf(context).bottom);

/// A small square toggle beside the body card: the sex buttons on the
/// left, the language buttons on the right. [onColor] fills it when on.
class _SideToggle extends StatelessWidget {
  const _SideToggle({required this.id, required this.on, required this.onColor, required this.onTap, required this.child, this.label});

  /// For screen readers (null: the child names itself).
  final String? label;

  /// The key of the button (`sex-<sex>`, `lang-<lang>`).
  final String id;
  final bool on;
  final Color onColor;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final button = BrutalButton(
      key: ValueKey(id),
      small: true,
      color: on ? onColor : p.panel,
      onTap: onTap,
      child: SizedBox(width: 34, height: 26, child: Center(child: child)),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: label == null
          ? button
          : Semantics(label: label, selected: on, button: true, excludeSemantics: true, onTap: onTap, child: button),
    );
  }
}

// ------------------------------------------------------ character creation

/// WoW-style character screen (setup step 1): the character large in the
/// centre, the options around it, everything changes live. Tap the head:
/// the card shows the head editor (D174).
class CreateView extends StatelessWidget {
  const CreateView({
    super.key,
    required this.stage,
    required this.character,
    required this.onCharacter,
    required this.onNext,
    required this.headOpen,
    required this.onHead,
    this.buttons = true,
    this.onSlideEnd,
    this.onDelete,
    this.classId,
  });

  final Rect stage;
  final Character character;

  /// The lifter's class: the head editor shows its outfit.
  final String? classId;
  final ValueChanged<Character> onCharacter;
  final VoidCallback onNext;

  /// False when editing the lifter under the minimised workout (D60): no
  /// NEXT / DONE row; DONE sits in the head editor's card.
  final bool buttons;

  /// A slider drag ended (the lifter editor saves then, D60).
  final VoidCallback? onSlideEnd;

  /// DELETE CHARACTER under the sliders (D139): the lifter editor only.
  final VoidCallback? onDelete;

  /// The head editor is open (the shell hides its lifter; the editor draws its own).
  final bool headOpen;
  final ValueChanged<bool> onHead;

  @override
  Widget build(BuildContext context) =>
      headOpen ? _head(context) : _body(context);

  /// The head editor (D174): the lifter big in the card, the chips under it,
  /// DONE under them in the lifter editor. Nothing scrolls: the card fills the
  /// view (with its shadow) and the lifter view takes what the chips leave.
  Widget _head(BuildContext context) {
    final p = Pal.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Column(
      children: [
        Expanded(
          // An up / down drag on the card is the editor's, not the carousel's (D63).
          child: GestureDetector(
            onVerticalDragStart: (_) {},
            child: LayoutBuilder(
              builder: (context, box) {
                const pad = EdgeInsets.fromLTRB(16, 8, 22, 16);
                // All the height the setup screen has, down to the bottom (owner, 4 Dec 2026).
                final full = box.maxHeight - pad.vertical - bottom;
                final editor = Brutal(
                  key: const ValueKey('body-card'),
                  shadow: p.pink,
                  padding: const EdgeInsets.all(10),
                  child: HeadEditor(
                    character: character,
                    classId: classId,
                    onCharacter: onCharacter,
                    onBack: () {
                      _bodyFadeIn = true;
                      onHead(false);
                    },
                    from: () => _spriteRect(context),
                  ),
                );
                return Padding(
                  padding: pad,
                  child: Align(
                    alignment: Alignment.topCenter,
                    // The card grows from the body card's height as the editor zooms in (D181).
                    child: ValueListenableBuilder<double>(
                      valueListenable: HeadEditor.entered,
                      builder: (context, e, child) => SizedBox(height: min(full, (_bodyCardHeight ?? full) + (full - (_bodyCardHeight ?? full)) * e), child: child),
                      child: editor,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  /// Where the shell draws the lifter on the body card (global).
  Rect? _spriteRect(BuildContext context) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) return null;
    final r = spriteGeometry(stage.size, character.height).sprite.shift(stage.topLeft);
    return Rect.fromPoints(box.localToGlobal(r.topLeft), box.localToGlobal(r.bottomRight));
  }

  Widget _body(BuildContext context) {
    final p = Pal.of(context);
    final fade = _bodyFadeIn;
    _bodyFadeIn = false;
    final head = headRect(spriteGeometry(stage.size, character.height).sprite).shift(stage.topLeft);
    // Inside the card: its border starts at (20, 12) in the view.
    const o = Offset(-20, -12);
    final card = Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 22, 8),
      // The body editor is a card (D63) as tall as its content (D64). Its
      // height is kept: the head editor's card grows from it (D181).
      child: _OnHeight(
        onHeight: (h) => _bodyCardHeight = h,
        child: Brutal(
          key: const ValueKey('body-card'),
          shadow: p.pink,
          child: Stack(
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: stage.bottom - 12),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 18, 14),
                    child: _FadeIn(
                      on: fade,
                      delay: 0.2,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: _bodyPanel(p),
                      ),
                    ),
                  ),
                ],
              ),
              Positioned(
                left: 10,
                top: stage.top - 6,
                child: _FadeIn(on: fade, child: Column(children: [
                  for (final sex in ['male', 'female'])
                    _SideToggle(
                      id: 'sex-$sex',
                      label: t('setup.$sex'),
                      on: character.sex == sex,
                      onColor: p.pink,
                      onTap: () => onCharacter(character.copyWith(sex: sex)),
                      child: PxIcon(sex, size: 24, color: character.sex == sex ? p.on : p.ink),
                    ),
                ])),
              ),
            
              Positioned(
                right: 10,
                top: stage.top - 6,
                // The language (D68): EN / RO on the right, like the sex
                // buttons on the left.
                child: _FadeIn(on: fade, child: Semantics(
                  label: t('lang.label'),
                  child: Column(children: [
                    for (final l in I18n.languages)
                      _SideToggle(
                        id: 'lang-$l',
                        on: I18n.instance.language == l,
                        onColor: p.lime,
                        onTap: () => switchLanguage(l),
                        child: Text(l.toUpperCase(), style: display(17, I18n.instance.language == l ? p.on : p.ink)),
                      ),
                  ]),
                )),
              ),
            // An outline box marks the head: tap it for the head editor.
              Positioned.fromRect(
                // Ends at the chin, so the shoulders do not hide its bottom edge.
                rect: Rect.fromLTRB(head.left - 4, head.top - 4, head.right + 4, head.bottom).shift(o),
                child: IgnorePointer(
                  child: _FadeIn(
                    on: fade,
                    delay: 0.35,
                    child: Container(
                      key: const ValueKey('head-outline'),
                      decoration: BoxDecoration(border: Border.all(color: p.lime, width: 3)),
                    ),
                  ),
                ),
              ),
            Positioned.fromRect(
                rect: head.inflate(8).shift(o),
                child: GestureDetector(
                  key: const ValueKey('creator-head'),
                  behavior: HitTestBehavior.translucent,
                  onTap: () => onHead(true),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Column(
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.topCenter,
            child: SingleChildScrollView(
              // In the lifter editor the vertical drag belongs to the carousel (D63).
              physics: buttons ? null : const NeverScrollableScrollPhysics(),
              child: card,
            ),
          ),
        ),
        // NEXT names the next screen (D65).
        if (buttons) _FadeIn(on: fade, delay: 0.3, child: _Nav(next: t('nav.nextClass'), onNext: onNext)),
      ],
    );
  }

  List<Widget> _bodyPanel(Pal p) => [
        Shout(t('body.title'), size: 14, color: p.accentText(p.pink)),
        const SizedBox(height: 10),
        _BodySlider(
          id: 'HEIGHT',
          label: t('body.height'),
          shown: t('body.heightValue', {'m': decimal(heightMetres(character.height), 2)}),
          value: character.height,
          onChanged: (v) => onCharacter(character.copyWith(height: v)),
          onChangeEnd: (_) => onSlideEnd?.call(),
        ),
        _BodySlider(
          id: 'WEIGHT',
          label: t('body.weight'),
          shown: t('body.weightValue', {'kg': weightKg(character.fat)}),
          value: character.fat,
          onChanged: (v) => onCharacter(character.copyWith(fat: v)),
          onChangeEnd: (_) => onSlideEnd?.call(),
        ),
        _BodySlider(
          id: 'MUSCLE',
          label: t('body.muscle'),
          value: character.muscle,
          onChanged: (v) => onCharacter(character.copyWith(muscle: v)),
          onChangeEnd: (_) => onSlideEnd?.call(),
        ),
        if (onDelete != null) ...[
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: BrutalButton(
              key: const ValueKey('delete-character'),
              small: true,
              color: p.pink,
              onTap: onDelete,
              child: Text(t('profile.deleteCharacter')),
            ),
          ),
        ],
      ];

  
}

// ------------------------------------------------------------ class select

/// The class screen, top to bottom: the difficulty card, the class card,
/// the dots row and the BACK / NEXT row.
const _classDotsHeight = 48.0, _classDifficultyHeight = 128.0, _classNavHeight = 92.0;

/// Top of the setup cards (class, area): no title block above them.
const _setupCardTop = 8.0;

/// Gap between the difficulty card (with its shadow) and the class card.
const _classCardGap = 6.0;

/// Height of the class info at the bottom of the class card (name and
/// equipment, with room around them).
const classTextHeight = 112.0;

/// The class card and, inside it, where the shell draws the lifter, in a
/// view of [area] with [bottomInset] (the phone's navigation bar).
/// The card starts under the difficulty card; the dots sit under it.
/// The lifter gets the biggest whole-number scale that leaves
/// [classTextHeight] for the texts, and the stage is cut to that size, so
/// there is no empty band above the head.
/// [buttons] false: no BACK / NEXT row under it (the lifter editor, D60).
({Rect card, Rect stage}) classLayout(Size area, double bottomInset, {bool buttons = true}) {
  final card = Rect.fromLTRB(16, _setupCardTop + _classDifficultyHeight + _classCardGap, area.width - 22,
      area.height - bottomInset - (buttons ? _classNavHeight : 8) - _classDotsHeight);
  // CharacterSprite: pedestal = 10% of the box, the sprite gets the rest
  // minus half of it, at most spriteHeight × maxHeightScale × scale.
  const perScale = spriteHeight * maxHeightScale / 0.945;
  final avail = card.height - 12 - classTextHeight;
  final byWidth = (card.width - 24) / spriteWidth;
  final scale = max(2, min(byWidth, avail / perScale).floor());
  // The lifter stands right on the class info at the bottom (D64).
  final h = min(avail, perScale * scale + 2);
  final stage = Rect.fromLTWH(card.left + 12, card.top + 8 + avail - h, card.width - 24, h);
  return (card: card, stage: stage);
}

/// Setup step 2 (docs/moodboard/README.md "Class select", D46, D47): on
/// top, the DIFFICULTY card (6 modes): the mode name on the right, who it
/// is for, the slider. Under it one big card with the lifter, the class
/// name and the equipment. Swipe the card to change the class, both ways,
/// round and round. Dots under it show where you are.
class ClassView extends StatefulWidget {
  const ClassView({
    super.key,
    required this.stage,
    required this.classId,
    required this.difficultyId,
    required this.onPick,
    required this.onDifficulty,
    required this.onBack,
    required this.onNext,
    required this.editing,
    this.buttons = true,
  });

  final Rect stage;
  final String classId, difficultyId;
  final ValueChanged<String> onPick, onDifficulty;
  final VoidCallback onBack, onNext;
  final bool editing;

  /// False when editing the lifter under the minimised workout (D60).
  final bool buttons;

  @override
  State<ClassView> createState() => _ClassViewState();
}

class _ClassViewState extends State<ClassView> with SwipeCarousel<ClassView> {
  @override
  int get count => gameClasses.length;

  @override
  int get index => max(0, gameClasses.indexWhere((c) => c.id == widget.classId));

  @override
  void select(int i) => widget.onPick(gameClasses[i].id);

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final cls = classById(widget.classId);
    final color = classColor(p, cls.id);
    final di = difficultyIndex(widget.difficultyId);
    return LayoutBuilder(builder: (context, box) {
      final layout = classLayout(box.biggest, MediaQuery.paddingOf(context).bottom, buttons: widget.buttons);
      final card = layout.card;
      // The gap under the difficulty card (its shadow and [_classCardGap]).
      const gap = _classCardGap + 8;
      return Stack(
        children: [
          Positioned(
            left: card.left,
            width: card.width,
            top: _setupCardTop,
            bottom: box.maxHeight - card.bottom,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Difficulty (D47): 6 modes, the current one named on the right, who
                // the mode is for, then the slider. In a card on top (D74). When
                // its line needs more room, it takes it from the empty top of the
                // class card, never from the lifter.
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: max(DifficultyCard.minHeight, layout.stage.top - 4 - gap - _setupCardTop)),
                  child: DifficultyCard(
                    index: di,
                    onChanged: (i) => widget.onDifficulty(difficulties[i].id),
                  ),
                ),
                const SizedBox(height: gap),
                // The card: the shell draws the lifter at [stage], at its top.
                Expanded(
                  child: swipe(
                    key: const ValueKey('class-card'),
                    child: Brutal(
                      shadow: color,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // The lifter fills the top; the class info sits at the bottom (D64).
                          const Spacer(),
                          SizedBox(
                            height: classTextHeight,
                            child: slide(cls.id, ClassCardText(cls: cls, color: color)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: card.bottom,
            height: _classDotsHeight,
            child: CarouselDots(
              prefix: 'class',
              ids: [for (final c in gameClasses) c.id],
              names: [for (final c in gameClasses) c.name],
              current: cls.id,
              colorOf: (id) => classColor(p, id),
              onTap: jump,
            ),
          ),
          if (widget.buttons)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _Nav(onBack: widget.onBack, next: widget.editing ? t('nav.next') : t('nav.nextArea'), onNext: widget.onNext),
            ),
        ],
      );
    });
  }
}

/// The texts of one class in the card: the name and the equipment, big,
/// with room around them. With large system fonts both get smaller to fit
/// the card's text room (the flex values are the font sizes).
class ClassCardText extends StatelessWidget {
  const ClassCardText({super.key, required this.cls, required this.color});

  final GameClass cls;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(flex: 38, child: ShadowTitle(cls.name.toUpperCase(), size: 38, shadowColor: color)),
          const SizedBox(height: 8),
          Flexible(
            flex: 20,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(cls.equipment.toUpperCase(),
                  style: display(20, Pal.of(context).accentText(color)).copyWith(letterSpacing: 1.4)),
            ),
          ),
        ],
      ),
    );
  }
}

/// The difficulty card (D47, D74): the mode name on the right, who the mode
/// is for, then the slider over the 6 modes. At least [minHeight] high,
/// higher when the line needs it (Romanian, large system fonts).
class DifficultyCard extends StatelessWidget {
  const DifficultyCard({super.key, required this.index, required this.onChanged});

  /// The difficulty shown (0..5).
  final int index;
  final ValueChanged<int> onChanged;

  /// The least height (with the border; the shadow is outside).
  static const minHeight = _classDifficultyHeight - 8;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final di = index;
    final dColor = difficultyColor(p, di);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: minHeight),
      child: Brutal(
        key: const ValueKey('difficulty-card'),
        shadow: dColor,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 2),
          // As high as the texts need; with room to spare, the slider sits at
          // the bottom.
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Shout(t('label.difficulty'), size: 14),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(difficulties[di].name.toUpperCase(),
                                key: const ValueKey('value-DIFFICULTY'), style: display(16, p.accentText(dColor))),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    // The whole line, on at most 3 lines: at most 1.3 times the
                    // font and smaller when the card has no more room (it never
                    // takes the lifter's room).
                    Flexible(
                      child: FitLinesText(
                        difficulties[di].line,
                        key: const ValueKey('difficulty-line'),
                        maxLines: 3,
                        maxScale: 1.3,
                        style: mono(11.5, p.ink),
                      ),
                    ),
                  ],
                ),
              ),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 10,
                  activeTrackColor: dColor,
                  inactiveTrackColor: p.panel2,
                  thumbColor: p.lime,
                  overlayColor: dColor.withValues(alpha: 0.2),
                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 11),
                  tickMarkShape: const _StopMarks(),
                  activeTickMarkColor: p.on,
                  inactiveTickMarkColor: p.ink,
                ),
                child: Slider(
                  key: const ValueKey('slider-DIFFICULTY'),
                  value: di.toDouble(),
                  max: difficulties.length - 1.0,
                  divisions: difficulties.length - 1,
                  onChanged: (v) => onChanged(v.round()),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// [text] in [style] on at most [maxLines] lines and in the height it is
/// given: at the phone's font scale (at most [maxScale]), made smaller in
/// 5 % steps (never below 1) until the whole text fits; only then cut with
/// an ellipsis.
class FitLinesText extends StatelessWidget {
  const FitLinesText(this.text, {super.key, required this.style, required this.maxLines, this.maxScale = double.infinity});

  final String text;
  final TextStyle style;
  final int maxLines;
  final double maxScale;

  @override
  Widget build(BuildContext context) {
    final size = style.fontSize ?? 14;
    final phone = MediaQuery.textScalerOf(context).scale(size) / size;
    final dir = Directionality.of(context);
    // As the Text draws it (the theme adds letter spacing, for example).
    final drawn = DefaultTextStyle.of(context).style.merge(style);
    return LayoutBuilder(builder: (context, box) {
      bool fits(double f) {
        final tp = TextPainter(
          text: TextSpan(text: text, style: drawn),
          textDirection: dir,
          textScaler: TextScaler.linear(f),
          maxLines: maxLines,
        )..layout(maxWidth: box.maxWidth);
        final ok = !tp.didExceedMaxLines && tp.height <= box.maxHeight;
        tp.dispose();
        return ok;
      }

      var f = min(phone, maxScale);
      while (f > 1 && !fits(f)) {
        f = max(1.0, f - 0.05);
      }
      return Text(text, maxLines: maxLines, overflow: TextOverflow.ellipsis, style: style, textScaler: TextScaler.linear(f));
    });
  }
}

/// Small square tick marks on a slider track, one per stop.
class _StopMarks extends SliderTickMarkShape {
  const _StopMarks();

  @override
  Size getPreferredSize({required SliderThemeData sliderTheme, required bool isEnabled}) => const Size(4, 4);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required Offset thumbCenter,
    required bool isEnabled,
    required TextDirection textDirection,
  }) {
    final active = switch (textDirection) {
      TextDirection.ltr => center.dx <= thumbCenter.dx,
      TextDirection.rtl => center.dx >= thumbCenter.dx,
    };
    final color = (active ? sliderTheme.activeTickMarkColor : sliderTheme.inactiveTickMarkColor) ?? Colors.white;
    context.canvas.drawRect(Rect.fromCenter(center: center, width: 4, height: 4), Paint()..color = color);
  }
}

/// A body slider (0..100). [shown] is the current value, above the slider
/// on the right.
class _BodySlider extends StatelessWidget {
  const _BodySlider({
    required this.id,
    required this.label,
    this.shown,
    required this.value,
    required this.onChanged,
    this.onChangeEnd,
  });

  /// The same in every language (the widget keys use it).
  final String id;
  final String label;
  final String? shown;
  final int value;
  final ValueChanged<int> onChanged;

  /// The drag ended (the editors save then, D60).
  final ValueChanged<int>? onChangeEnd;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Shout(label, size: 14),
            const Spacer(),
            if (shown != null) Text(shown!, key: ValueKey('value-$id'), style: display(16, p.accentText(p.lime))),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 10,
            activeTrackColor: p.pink,
            inactiveTrackColor: p.panel2,
            thumbColor: p.lime,
            overlayColor: p.pink.withValues(alpha: 0.2),
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 11),
          ),
          child: Slider(
            key: ValueKey('slider-$id'),
            value: value.toDouble(),
            max: 100,
            onChanged: (v) => onChanged(v.round()),
            onChangeEnd: onChangeEnd == null ? null : (v) => onChangeEnd!(v.round()),
          ),
        ),
      ],
    );
  }
}

// -------------------------------------------------------------- difficulty

/// Rarity-ladder colour of difficulty [i] (borderlands-reference.md §4):
/// muted, lime, sky, violet, orange, pink. Harder reads as rarer.
Color difficultyColor(Pal p, int i) =>
    [p.muted, p.lime, p.sky, p.violet, p.orange, p.pink][i.clamp(0, 5)];

// ----------------------------------------------------------- starting area

/// Room under the area card: the dots row and the BACK / NEXT row.
const _areaDotsHeight = 48.0;

/// Height of the texts at the bottom of the area card (name, home tag).
const _areaTextHeight = 92.0;

/// The same in the lifter editor (no BACK / NEXT buttons), where the mark
/// colour row sits under the name (D110). The first setup keeps 92.
const _areaTextHeightInk = 124.0;

/// The art-pixel span (left, right) that holds the lifter, the object and all
/// marks of every area: it must stay visible in the area card.
final (double, double) _areaContentSpan = () {
  var l = 6.0, r = 58.0;
  for (final a in areaArt.values) {
    final rects = <Rect>[
      Rect.fromLTWH(a.lifterPos.dx, a.lifterPos.dy, 52, 64),
      a.objectPos & a.objectSize,
      for (final m in a.markPositions) ...[
        m & a.mark.size,
        if (a.markFifth != null) m & a.markFifth!.size,
      ],
    ];
    for (final q in rects) {
      l = min(l, q.left);
      r = max(r, q.right);
    }
  }
  return (l, r);
}();

/// The area card, the scene in it (fractional scale) and where the shell
/// draws the lifter (standing in the scene, like on the hub). The arena
/// fills the card above the texts (D63): the biggest whole-number scale for
/// that height, the sides cut off if it is wider (crop, never stretch),
/// standing on the texts; the sky colour fills any room above it.
({Rect card, Rect arena, Rect scene, double scale, Rect stage}) areaLayout(Size area, double bottomInset, {bool buttons = true}) {
  final card = Rect.fromLTRB(16, _setupCardTop, area.width - 22,
      area.height - bottomInset - (buttons ? _classNavHeight : 8) - _areaDotsHeight);
  // Inside the card's 4 px border, above the texts.
  final arena = Rect.fromLTRB(
      card.left + 4, card.top + 4, card.right - 4, card.bottom - 4 - (buttons ? _areaTextHeight : _areaTextHeightInk));
  // The sides may be cropped, but never the lifter, the object or a mark of
  // any area: the scale is capped so that span stays inside the arena.
  final (spanL, spanR) = _areaContentSpan;
  final scale = min(arena.height / sceneSize.height, arena.width / (spanR - spanL));
  final w = sceneSize.width * scale, h = sceneSize.height * scale;
  final left = w >= arena.width
      ? (arena.center.dx - (spanL + spanR) / 2 * scale).clamp(arena.right - w, arena.left).toDouble()
      : arena.center.dx - w / 2;
  final scene = Rect.fromLTWH(left, arena.bottom - h, w, h);
  return (card: card, arena: arena, scene: scene, scale: scale, stage: sceneLifterRect(areaArt.values.first, scene, scale));
}

/// Setup step 3 (docs/moodboard/README.md "Starting areas", D47): one big
/// card like the class card: the area's scene with the lifter in it, then
/// the name and the default-path tag. Swipe the
/// card to change the area, both ways, round and round. Dots show where
/// you are. The class picks the default; the player can choose any area.
class AreaView extends StatefulWidget {
  const AreaView({
    super.key,
    required this.stage,
    required this.areaId,
    required this.classId,
    required this.editing,
    required this.onPick,
    required this.onBack,
    required this.onNext,
    this.buttons = true,
    this.inkRow,
  });

  /// The mark colour picker (D110): only in the lifter editor.
  final Widget? inkRow;
  final Rect stage;
  final String areaId, classId;
  final bool editing;
  final ValueChanged<String> onPick;
  final VoidCallback onBack, onNext;

  /// False when editing the lifter under the minimised workout (D60).
  final bool buttons;

  @override
  State<AreaView> createState() => _AreaViewState();
}

class _AreaViewState extends State<AreaView> with SwipeCarousel<AreaView> {
  @override
  int get count => areas.length;

  @override
  int get index => max(0, areas.indexWhere((a) => a.id == areaById(widget.areaId).id));

  @override
  void select(int i) => widget.onPick(areas[i].id);

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final a = areaById(widget.areaId);
    final accent = Color(a.accent);
    return LayoutBuilder(builder: (context, box) {
      final l = areaLayout(box.biggest, MediaQuery.paddingOf(context).bottom, buttons: widget.buttons);
      return Stack(
        children: [
          Positioned.fromRect(
            rect: l.card,
            child: swipe(
              key: const ValueKey('area-card'),
              child: Brutal(
                shadow: accent,
                child: slide(
                  a.id,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // The arena fills the card (the shell draws the lifter in it).
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: Color(a.sky),
                            border: Border(bottom: BorderSide(color: p.ink, width: 3)),
                          ),
                          child: ClipRect(
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Positioned(
                                  left: l.scene.left - l.arena.left,
                                  bottom: 0,
                                  width: l.scene.width,
                                  height: l.scene.height + 160 * l.scale,
                                  child: Column(
                                    children: [
                                      // Optional sky strip above the scene (175 x 160 base).
                                      Image.asset(
                                        'assets/areas/${a.id}/sky.png',
                                        width: l.scene.width,
                                        height: 160 * l.scale,
                                        fit: BoxFit.fill,
                                        filterQuality: FilterQuality.none,
                                        isAntiAlias: false,
                                        gaplessPlayback: true,
                                        excludeFromSemantics: true,
                                        errorBuilder: (_, _, _) => SizedBox(height: 160 * l.scale),
                                      ),
                                      AreaScene(art: areaArt[a.id]!, scale: l.scale, loops: true),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      // The title and the subtext at the bottom.
                      SizedBox(
                        height: (widget.buttons ? _areaTextHeight : _areaTextHeightInk) - 3,
                        child: _AreaText(area: a, isDefault: a.defaultFor == widget.classId, extra: widget.inkRow),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: l.card.bottom,
            height: _areaDotsHeight,
            child: CarouselDots(
              prefix: 'area',
              ids: [for (final x in areas) x.id],
              names: [for (final x in areas) x.name],
              current: a.id,
              colorOf: (id) => Color(areaById(id).accent),
              onTap: jump,
            ),
          ),
          if (widget.buttons)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _Nav(onBack: widget.onBack, next: widget.editing ? t('nav.next') : t('nav.nextReady'), onNext: widget.onNext),
            ),
        ],
      );
    });
  }
}

/// The texts of one area in the card: the name and, on the class's own
/// area, the default-path tag.
class _AreaText extends StatelessWidget {
  const _AreaText({required this.area, required this.isDefault, this.extra});

  final Area area;
  final bool isDefault;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final accent = Color(area.accent);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // The name is Flexible: with large system fonts it gets smaller
          // to leave room for the rest.
          if (extra != null) ...[
            Flexible(
              child: Row(children: [
                Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: ShadowTitle(area.name.toUpperCase(), size: 30, shadowColor: accent))),
                if (isDefault) ...[
                  const SizedBox(width: 8),
                  FittedBox(fit: BoxFit.scaleDown, child: Tag(t('area.home'), bg: accent, fg: p.on, size: 12, angle: 0)),
                ],
              ]),
            ),
            const SizedBox(height: 4),
            extra!,
          ] else ...[
          Flexible(child: ShadowTitle(area.name.toUpperCase(), size: 30, shadowColor: accent)),
          if (isDefault) ...[
            const SizedBox(height: 8),
            Tag(t('area.home'), bg: accent, fg: p.on, size: 12, angle: 0),
          ],
          ],
        ],
      ),
    );
  }
}

// ----------------------------------------------------------------- summary

class SummaryView extends StatefulWidget {
  const SummaryView({
    super.key,
    required this.stage,
    required this.store,
    required this.classId,
    required this.difficultyId,
    required this.areaId,
    required this.editing,
    required this.onEdit,
    required this.onBack,
    required this.onGo,
  });

  final Rect stage;
  final LogStore store;
  final String classId, difficultyId, areaId;

  /// Changing an existing profile from the menu (not the first launch).
  final bool editing;

  /// Jump back to a step: 0 character, 1 class and difficulty, 2 area.
  final ValueChanged<int> onEdit;
  final VoidCallback onBack;

  /// GO. On the first setup it gets the lifter's own plan, or null for
  /// BUILD ME ONE; then the second value is the built plan as edited in the
  /// plan sheet, or null when the sheet was not opened (the caller builds
  /// the starter cycle).
  final void Function(Plan? own, Plan? built) onGo;

  @override
  State<SummaryView> createState() => _SummaryViewState();
}

class _SummaryViewState extends State<SummaryView> {
  /// The plan from I HAVE MY OWN; null: BUILD ME ONE.
  Plan? _own;

  /// The plan sheet of I HAVE MY OWN returned a plan (DONE or a change); the
  /// button then tells it. Opened and closed, it keeps its own label.
  bool _ownSaid = false;

  /// BUILD ME ONE's plan after the plan sheet (D141); null: not opened yet.
  Plan? _built;

  /// A plan choice was made (D147): BUILD ME ONE opened, or I HAVE MY OWN
  /// answered (also with no exercise). LET'S GO!!! needs it.
  bool _chose = false;

  /// LET'S GO!!! was tapped with no choice: the message shows.
  bool _needChoice = false;

  /// BUILD ME ONE opens the plan sheet with the built plan (D141), the same
  /// sheet as I HAVE MY OWN.
  Future<void> _pickBuilt() async {
    final start = _built ??
        Plan(starterCycle(widget.classId, difficultyIndex(widget.difficultyId),
            fits: (e) => fitsGear(e, widget.store.myGear.lit(widget.classId))));
    setState(() {
      _own = null;
      _ownSaid = false;
      _chose = true;
      _needChoice = false;
    });
    final plan = await showPlanSheet(context, widget.store, initial: start);
    if (!mounted) return;
    setState(() => _built = plan ?? start);
  }

  Future<void> _pickOwn() async {
    // Opening the sheet is the choice (D147, owner Q49): closing it with
    // no DONE keeps the plan as it was, an empty one at first (NO PLAN card).
    setState(() {
      _own ??= Plan(const []);
      _chose = true;
      _needChoice = false;
    });
    final plan = await showPlanSheet(context, widget.store, initial: _ownSaid ? _own : null);
    if (!mounted) return;
    if (plan != null) {
      setState(() {
        _own = plan;
        _ownSaid = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final cls = classById(widget.classId);
    final d = difficulties[difficultyIndex(widget.difficultyId)];
    final a = areaById(widget.areaId);
    final color = classColor(p, cls.id);
    final plan = widget.store.plan;
    return Column(
      children: [
        SizedBox(height: widget.stage.bottom + 10),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 24, 8),
            children: [
              Center(child: Tag(t('summary.tag'), bg: p.lime, fg: p.on, size: 18)),
              const SizedBox(height: 14),
              // GOT A PLAN? first, side by side, so it is above the fold on
              // every phone: it is the one choice left on this screen.
              if (!widget.editing) ...[
                Center(child: Shout(t('summary.planAsk'), color: p.ink, size: 15)),
                const SizedBox(height: 8),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _PlanChoice(
                          key: const ValueKey('plan-build'),
                          label: t('summary.planBuild'),
                          selected: _chose && _own == null,
                          color: p.lime,
                          onTap: _pickBuilt,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _PlanChoice(
                          key: const ValueKey('plan-own'),
                          label: _own == null || !_ownSaid
                              ? t('summary.planOwn')
                              : _own!.days.isEmpty
                                  ? t('summary.planNoDays')
                                  : _own!.days.length == 1
                                  ? t('summary.planMineOne')
                                  : t('summary.planMine', {'n': _own!.days.length}),
                          selected: _own != null,
                          color: p.sky,
                          onTap: _pickOwn,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_needChoice) ...[
                  const SizedBox(height: 10),
                  Center(
                    child: Text(t('summary.planNeed'),
                        key: const ValueKey('summary-need-choice'), textAlign: TextAlign.center, style: display(15, p.pink)),
                  ),
                ],
                const SizedBox(height: 18),
              ],
              Brutal(
                color: kNight,
                shadow: color,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Column(
                    children: [
                      // D158: no pencil, no tap; BACK changes a value.
                      _SummaryRow(label: t('label.class'), value: cls.name, color: color),
                      _SummaryRow(label: t('label.gear'), value: cls.equipment, color: p.sky),
                      _SummaryRow(label: t('label.difficulty'), value: d.name, color: p.pink),
                      _SummaryRow(label: t('label.area'), value: a.name, color: p.orange),
                      if (widget.editing)
                        _SummaryRow(
                          key: const ValueKey('summary-plan'),
                          label: t('summary.planRow'),
                          value: plan == null ? t('summary.planNone') : plan.days.map((d) => planDayLabel(d, plan)).join(' / '),
                          color: p.lime,
                          onTap: () async {
                            await editPlan(context, widget.store);
                            if (mounted) setState(() {});
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        _Nav(
          onBack: widget.onBack,
          next: widget.editing ? t('nav.save') : t('nav.go'),
          onNext: () {
            // D147: the first setup needs a plan choice.
            if (!widget.editing && !_chose) {
              setState(() => _needChoice = true);
              return;
            }
            widget.onGo(_own, _own == null ? _built : null);
          },
        ),
      ],
    );
  }
}

/// One of the two big plan choices of the setup summary (at least 56 dp).
class _PlanChoice extends StatelessWidget {
  const _PlanChoice({super.key, required this.label, required this.selected, required this.color, required this.onTap});

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: Pressable(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? color : p.panel,
            border: Border.all(color: p.ink, width: selected ? 4 : 3),
            boxShadow: selected ? [BoxShadow(color: p.ink, offset: const Offset(5, 5))] : null,
          ),
          child: Text(
            label.toUpperCase(),
            textAlign: TextAlign.center,
            style: display(18, selected ? buttonText(p, color) : p.ink).copyWith(letterSpacing: 1),
          ),
        ),
      ),
    );
  }
}

/// One summary line: the label and the value. With [onTap] (the editing
/// PLAN row) it shows the edit icon and a tap opens that.
class _SummaryRow extends StatelessWidget {
  const _SummaryRow({super.key, required this.label, required this.value, required this.color, this.onTap});

  final String label, value;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          SizedBox(width: 92, child: Shout(label, color: color, size: 12)),
          Expanded(child: Text(value.toUpperCase(), style: display(19, Pal.of(context).onNight))),
          if (onTap != null) PxIcon('edit', size: 18, color: color),
        ],
      ),
    );
    return onTap == null ? row : Pressable(shift: 2, onTap: onTap!, child: row);
  }
}

// --------------------------------------------------------------- migration

/// One time, before the setup: the old app's data. A backup file is saved
/// first; only then are the old sessions turned into XP and the old kg /
/// reps data deleted (docs/data-schema.md §5).
class MigrateView extends StatelessWidget {
  const MigrateView({
    super.key,
    required this.stage,
    required this.oldWorkouts,
    required this.onUpgrade,
    required this.onLater,
  });

  final Rect stage;
  final int oldWorkouts;
  final VoidCallback onUpgrade, onLater;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Column(
      children: [
        SizedBox(height: stage.bottom + 10),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 24, 8),
            children: [
              Center(child: Tag(t('migrate.found'), bg: p.orange, fg: p.on, size: 20)),
              const SizedBox(height: 16),
              Terminal([
                tn('migrate.days', oldWorkouts),
                t('migrate.xp', {'xp': xpPerLegacySession}),
                t('migrate.delete'),
                t('migrate.first'),
              ]),
            ],
          ),
        ),
        ActionBar(
          padding: _setupBarPadding(context),
          back: BrutalButton(color: p.sky, onTap: onLater, child: Text(t('migrate.later'))),
          main: BrutalButton(
            color: p.pink,
            onTap: onUpgrade,
            child: Text(t('migrate.upgrade'), textAlign: TextAlign.center, style: display(19, p.on)),
          ),
        ),
      ],
    );
  }
}
