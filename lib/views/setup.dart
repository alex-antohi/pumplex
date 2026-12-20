// Initial setup (D400): one screen (SetupView). The class and area views are the
// lifter editor's (D60).
// The character itself is drawn by the shell (one sprite for the whole app);
// these views leave room for it at the [stage] rect.

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../game/area_art.dart';
import '../game/content.dart';
import '../game/model.dart';
import '../game/reward_ladder.dart';
import '../game/rules.dart';
import '../i18n.dart';
import '../pumplex.dart';
import 'area_life.dart';
import 'area_scene.dart';
import 'carousel.dart';
import 'head_editor.dart';
import 'sprite.dart';

/// The body card's last laid-out height: the head editor's card grows from it
/// as the editor zooms in, and shrinks back to it as it zooms out (D219).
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
/// (once), instead of all appearing in one frame (D219).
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

  /// Null: the button is grey and off.
  final VoidCallback? onNext;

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

/// NEED A PLAN? with YES and NO on one row. [answer] null: neither is lit.
class _NeedPlan extends StatelessWidget {
  const _NeedPlan({required this.answer, required this.onAnswer});

  final bool? answer;
  final ValueChanged<bool> onAnswer;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    Widget button(bool yes) {
      final lit = answer == yes;
      return BrutalButton(
          key: ValueKey(yes ? 'need-plan-yes' : 'need-plan-no'),
          small: true,
          color: lit ? p.lime : p.panel,
          onTap: () => onAnswer(yes),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(t(yes ? 'plan.yes' : 'plan.no'), maxLines: 1, softWrap: false, style: display(18, lit ? p.on : p.ink)),
          ),
        );
    }

    // One row: the question, then YES and NO (the label shrinks before the buttons do).
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 2),
      child: Row(children: [
        Expanded(
          flex: 5,
          child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Shout(t('setup.needPlan'), size: 14, color: p.accentText(p.pink))),
        ),
        const SizedBox(width: 8),
        Expanded(flex: 3, child: button(true)),
        const SizedBox(width: 8),
        Expanded(flex: 3, child: button(false)),
      ]),
    );
  }
}

/// The padding of the setup screens' bottom bar (over the phone's bar).
EdgeInsets _setupBarPadding(BuildContext context) =>
    EdgeInsets.fromLTRB(16, 8, 22, 8 + MediaQuery.paddingOf(context).bottom);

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

/// Art rows kept free above the lifter's body cell on the body card: the
/// tallest hair (mohawk) is 4 rows above the cell, plus 2 rows of air.
/// ([headroomRows] is the hair image's full headroom, not this.)
const bodyHairRows = 6;

/// Where the shell draws the lifter on the body card (D63, D220) of the
/// lifter editor's BODY tab. Its height is exactly what the lifter needs at
/// its whole-number scale, with [bodyHairRows] of air above the head. The
/// scale is the biggest one (10 at most) whose card still fits: the card is
/// the stage plus a panel of a known height at [textScale], above the phone's
/// bar. A bigger text takes room from the lifter, never from the sliders; the
/// smallest lifter is 2x.
Rect bodyStage(Size a, {double bottomInset = 0, double textScale = 1}) {
  // The card's inner top: its 4 dp border.
  const top = 4.0;
  final k = textScale - 1;
  // The card minus the stage, borders included. Measured (test/body_card_scale_test.dart).
  final panel = 214 + 48 * k; // HEIGHT, WEIGHT and MUSCLE
  final under = 8 + 4 + bottomInset;
  final s = _fitScale(a.width - (16 + 10 + 64) - (22 + 10 + 60), (s) => _lifterNeed(s) + panel + under <= a.height);
  return Rect.fromLTWH(20, top, a.width - 42, _lifterNeed(s));
}

/// The stage height the lifter needs at scale [s]: the sprite's top is at
/// height - 0.45 pedestal - 68 s and the pedestal is 10% of the height, so
/// the stage keeps [bodyHairRows] * s above the sprite.
double _lifterNeed(int s) => ((spriteHeight * maxHeightScale + bodyHairRows) * s / 0.955).ceilToDouble();

/// The biggest scale (10 at most, 2 at least) whose lifter is no wider than
/// [between] and for which [fits] says yes.
int _fitScale(double between, bool Function(int s) fits) {
  var s = min(10, (between / spriteWidth).floor());
  while (s > 2 && !fits(s)) {
    s--;
  }
  return max(2, s);
}

/// The sex toggles, the head's outline and tap target and EDIT FACE: the
/// controls around the lifter on the body card and on the setup screen. They
/// are [Positioned] children of a [Stack]; [shift] moves the stage's
/// coordinates into that Stack's.
List<Widget> _lifterControls(BuildContext context, {
  required Rect stage,
  required Character character,
  required ValueChanged<Character> onCharacter,
  required ValueChanged<bool> onHead,
  required bool fade,
  required Offset shift,
}) {
  final p = Pal.of(context);
  final head = headRect(spriteGeometry(stage.size, character.height).sprite).shift(stage.topLeft);
  return [
    Positioned(
      left: 10 + shift.dx + 20,
      top: 10 + shift.dy + stage.top,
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
    // An outline box marks the head: tap it for the head editor.
    Positioned.fromRect(
      // Ends at the chin, so the shoulders do not hide its bottom edge.
      rect: Rect.fromLTRB(head.left - 4, head.top - 4, head.right + 4, head.bottom).shift(shift),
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
      rect: head.inflate(8).shift(shift),
      // A screen reader label: the target has no text of its own.
      child: Semantics(
        button: true,
        label: t('a11y.headOpen'),
        child: GestureDetector(
          key: const ValueKey('creator-head'),
          behavior: HitTestBehavior.translucent,
          onTap: () => onHead(true),
        ),
      ),
    ),
    // EDIT FACE: a sign beside the square that the face is a button.
    Positioned(
      left: head.right + 12 + shift.dx,
      top: head.top - 4 + shift.dy,
      width: max(0, stage.right - head.right - 18),
      child: _FadeIn(
        on: fade,
        delay: 0.35,
        child: ExcludeSemantics(
          child: GestureDetector(
            key: const ValueKey('head-edit'),
            behavior: HitTestBehavior.opaque,
            onTap: () => onHead(true),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              decoration: BoxDecoration(color: p.lime, border: Border.all(color: p.ink, width: 2)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PxIcon('edit', size: 16, color: p.on),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      t('body.editFace'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: display(11, p.on).copyWith(letterSpacing: 1),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  ];
}

/// HEIGHT, WEIGHT and MUSCLE.
List<Widget> _bodySliders(Character character, ValueChanged<Character> onCharacter, VoidCallback? onSlideEnd) => [
      _BodySlider(
        id: 'HEIGHT',
        label: t('body.height'),
        shown: t('body.heightValue', {'m': decimal(heightMetres(character.height), 2)}),
        value: character.height,
        step: 2, // 1 cm
        onChanged: (v) => onCharacter(character.copyWith(height: v)),
        onChangeEnd: (_) => onSlideEnd?.call(),
      ),
      _BodySlider(
        id: 'WEIGHT',
        label: t('body.weight'),
        shown: t('body.weightValue', {'kg': character.weight}),
        value: character.weight,
        min: minWeightKg,
        max: maxWeightKg,
        onChanged: (v) => onCharacter(character.copyWith(bodyKg: v)),
        onChangeEnd: (_) => onSlideEnd?.call(),
      ),
      _BodySlider(
        id: 'MUSCLE',
        label: t('body.muscle'),
        value: character.muscle,
        step: spriteStops[1],
        onChanged: (v) => onCharacter(character.copyWith(muscle: v)),
        onChangeEnd: (_) => onSlideEnd?.call(),
      ),
    ];

/// Where the shell draws the lifter, in global coordinates, for the head
/// editor's zoom.
Rect? _spriteGlobal(BuildContext context, Rect stage, int height) {
  final box = context.findRenderObject() as RenderBox?;
  if (box == null || !box.attached) return null;
  final r = spriteGeometry(stage.size, height).sprite.shift(stage.topLeft);
  return Rect.fromPoints(box.localToGlobal(r.topLeft), box.localToGlobal(r.bottomRight));
}

/// The lifter editor's BODY tab: the lifter and its sliders on a card (D63).
/// The first setup is [SetupView], with no card. Tap the head: the card shows
/// the head editor (D212).
class CreateView extends StatelessWidget {
  const CreateView({
    super.key,
    required this.stage,
    required this.character,
    required this.onCharacter,
    required this.headOpen,
    required this.onHead,
    this.onSlideEnd,
    this.classId,
  });

  final Rect stage;
  final Character character;

  /// The lifter's class: the head editor shows its outfit.
  final String? classId;
  final ValueChanged<Character> onCharacter;

  /// A slider drag ended (the lifter editor saves then, D60).
  final VoidCallback? onSlideEnd;

  /// The head editor is open (the shell hides its lifter; the editor draws its own).
  final bool headOpen;
  final ValueChanged<bool> onHead;

  @override
  Widget build(BuildContext context) =>
      headOpen ? _head(context) : _body(context);

  /// The head editor (D212): the lifter big in the card, the chips under it.
  /// Nothing scrolls: the card fills the view (with its shadow) and the
  /// lifter view takes what the chips leave.
  Widget _head(BuildContext context) {
    final p = Pal.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    return LayoutBuilder(
      builder: (context, box) {
        const pad = EdgeInsets.fromLTRB(16, 8, 22, 16);
        // All the height the screen has, down to the bottom (owner, 4 Dec 2026).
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
            from: () => _spriteGlobal(context, stage, character.height),
          ),
        );
        return Padding(
          padding: pad,
          child: Align(
            alignment: Alignment.topCenter,
            // The card grows from the body card's height as the editor zooms in (D219).
            child: ValueListenableBuilder<double>(
              valueListenable: HeadEditor.entered,
              builder: (context, e, child) => SizedBox(height: min(full, (_bodyCardHeight ?? full) + (full - (_bodyCardHeight ?? full)) * e), child: child),
              child: editor,
            ),
          ),
        );
      },
    );
  }

  Widget _body(BuildContext context) {
    final p = Pal.of(context);
    final fade = _bodyFadeIn;
    _bodyFadeIn = false;
    // Inside the card: its border starts at (20, 4): the stage top.
    const o = Offset(-20, -4);
    final card = Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 22, 8),
      // The body editor is a card (D63) as tall as its content (D64). Its
      // height is kept: the head editor's card grows from it (D219).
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
                  SizedBox(height: stage.bottom - 4),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 18, 10),
                    child: _FadeIn(
                      on: fade,
                      delay: 0.2,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ..._bodySliders(character, onCharacter, onSlideEnd),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              ..._lifterControls(context, stage: stage, character: character, onCharacter: onCharacter, onHead: onHead, fade: fade, shift: o),
            ],
          ),
        ),
      ),
    );
    return Align(
      alignment: Alignment.topCenter,
      child: SingleChildScrollView(child: card),
    );
  }
}

// ------------------------------------------------------------ first setup

/// The first setup screen, top to bottom: the lifter (swipe it for the class),
/// the class name and gear, the class dots, the sliders, NEED A PLAN? and the
/// LET'S GO!!! bar. Heights in dp; the panel is measured
/// (test/body_card_scale_test.dart) and grows with the text by [_setupPanelPerText].
const setupTop = 2.0, setupTextHeight = 72.0, setupDotsHeight = 22.0, _setupBar = 68.0;
const _setupPanel = 232.0, _setupPanelPerText = 66.0;

/// The room the sliders and NEED A PLAN? take at [textScale].
double setupPanelHeight(double textScale) => _setupPanel + _setupPanelPerText * (textScale - 1);

/// Where the shell draws the lifter on the first setup screen, in a view of
/// [a] with [bottomInset] (the phone's navigation bar) at [textScale]: the
/// biggest whole-number scale whose lifter leaves room for everything under
/// it; the smallest is 2x (then the panel scrolls, and LET'S GO!!! stays).
Rect setupStage(Size a, {double bottomInset = 0, double textScale = 1}) {
  final under = setupTextHeight + setupDotsHeight + setupPanelHeight(textScale) + _setupBar + bottomInset;
  // The widest lifter must fit between the male / female column and EDIT FACE.
  final s = _fitScale(a.width - (16 + 10 + 64) - (22 + 10 + 60), (s) => setupTop + _lifterNeed(s) + under <= a.height);
  return Rect.fromLTWH(20, setupTop, a.width - 42, _lifterNeed(s));
}

/// The first setup, one full screen with no card (D400, ticket 06): the lifter
/// on the dot background, a sideways swipe on it changes the class ([ClassSwipe]),
/// male / female, EDIT FACE, HEIGHT, WEIGHT, MUSCLE, NEED A PLAN? and LET'S GO!!!.
/// A tap on the head, or EDIT FACE, opens the head editor, full screen too.
class SetupView extends StatelessWidget {
  const SetupView({
    super.key,
    required this.stage,
    required this.character,
    required this.classId,
    required this.onCharacter,
    required this.onClass,
    required this.needPlan,
    required this.onNeedPlan,
    required this.onGo,
    required this.headOpen,
    required this.onHead,
  });

  final Rect stage;
  final Character character;
  final String classId;
  final ValueChanged<Character> onCharacter;
  final ValueChanged<String> onClass;

  /// NEED A PLAN?: null until the lifter picks YES or NO. LET'S GO!!! is off until then.
  final bool? needPlan;
  final ValueChanged<bool> onNeedPlan;
  final VoidCallback onGo;

  /// The head editor is open (the shell hides its lifter; the editor draws its own).
  final bool headOpen;
  final ValueChanged<bool> onHead;

  @override
  Widget build(BuildContext context) => headOpen ? _head(context) : _screen(context);

  /// The head editor: the lifter big on the dot background, the chips under
  /// it, all the height down to the phone's bar.
  Widget _head(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 8, 16, 8 + bottom),
      child: HeadEditor(
        key: const ValueKey('head-editor'),
        character: character,
        classId: classId,
        onCharacter: onCharacter,
        onBack: () {
          _bodyFadeIn = true;
          onHead(false);
        },
        from: () => _spriteGlobal(context, stage, character.height),
      ),
    );
  }

  Widget _screen(BuildContext context) {
    final fade = _bodyFadeIn;
    _bodyFadeIn = false;
    return Column(
      children: [
        ClassSwipe(
          classId: classId,
          onPick: onClass,
          areaHeight: stage.bottom,
          textHeight: setupTextHeight,
          dotsHeight: setupDotsHeight,
          // The shell draws the lifter here; the controls sit around it.
          area: Stack(children: _lifterControls(context, stage: stage, character: character, onCharacter: onCharacter, onHead: onHead, fade: fade, shift: Offset.zero)),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 22, 0),
            child: _FadeIn(
              on: fade,
              delay: 0.2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: _bodySliders(character, onCharacter, null)),
                  ),
                  _NeedPlan(answer: needPlan, onAnswer: onNeedPlan),
                ],
              ),
            ),
          ),
        ),
        // LET'S GO!!!: grey and off until NEED A PLAN? is answered.
        _FadeIn(on: fade, delay: 0.3, child: _Nav(next: t('nav.go'), onNext: needPlan == null ? null : onGo)),
      ],
    );
  }
}

// ------------------------------------------------------------ class select

/// The class screen, top to bottom: the class card, the dots row and the
/// BACK / NEXT row.
const _classDotsHeight = 48.0, _classNavHeight = 92.0;

/// Top of the setup cards (class, area): no title block above them.
const _setupCardTop = 8.0;

/// Height of the class info at the bottom of the class card (name and
/// equipment, with room around them).
const classTextHeight = 112.0;

/// The class card and, inside it, where the shell draws the lifter, in a
/// view of [area] with [bottomInset] (the phone's navigation bar).
/// The dots sit under the card.
/// The lifter gets the biggest whole-number scale that leaves
/// [classTextHeight] for the texts, and the stage is cut to that size, so
/// there is no empty band above the head.
/// [buttons] false: no BACK / NEXT row under it (the lifter editor, D60).
({Rect card, Rect stage}) classLayout(Size area, double bottomInset, {bool buttons = true}) {
  final card = Rect.fromLTRB(16, _setupCardTop, area.width - 22,
      area.height - bottomInset - (buttons ? _classNavHeight : 8) - _classDotsHeight);
  // CharacterSprite: pedestal = 10% of the box, the sprite gets the rest
  // minus half of it, at most spriteHeight × maxHeightScale × scale.
  const perScale = spriteHeight * maxHeightScale / 0.945;
  final avail = card.height - 12 - classTextHeight;
  final byWidth = (card.width - 24) / spriteWidth;
  final scale = max(2, min(byWidth, avail / perScale).floor());
  // The lifter stands right on the class info at the bottom (D64).
  double height(int s) => min(avail, perScale * s + 2);
  final h = height(scale);
  final stage = Rect.fromLTWH(card.left + 12, card.top + 8 + avail - h, card.width - 24, h);
  return (card: card, stage: stage);
}

/// Setup step 2 (docs/moodboard/README.md "Class select", D46, D400): one
/// big card with the lifter, the class name and the equipment. Swipe the card to change the class, both ways,
/// round and round. Dots under it show where you are.
class ClassView extends StatefulWidget {
  const ClassView({
    super.key,
    required this.stage,
    required this.classId,
    required this.onPick,
    required this.onBack,
    required this.onGo,
    this.buttons = true,
  });

  final Rect stage;
  final String classId;
  final ValueChanged<String> onPick;
  final VoidCallback onBack;

  /// LET'S GO!!!: the setup ends (D400).
  final VoidCallback? onGo;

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
    return LayoutBuilder(builder: (context, box) {
      final layout = classLayout(box.biggest, MediaQuery.paddingOf(context).bottom, buttons: widget.buttons);
      final card = layout.card;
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
                // The card: the shell draws the lifter at [stage], at its top.
                Expanded(
                  child: swipe(
                    key: const ValueKey('class-card'),
                    label: t('a11y.classCard', {'name': cls.name}),
                    steps: (next: t('a11y.classNext'), previous: t('a11y.classPrev')),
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
              child: _Nav(onBack: widget.onBack, next: t('nav.go'), onNext: widget.onGo),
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
  const ClassCardText({super.key, required this.cls, required this.color, this.center = false});

  final GameClass cls;
  final Color color;

  /// The texts in the middle (under the lifter on the setup screen) instead of at the left.
  final bool center;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: center ? const EdgeInsets.fromLTRB(18, 4, 18, 4) : const EdgeInsets.fromLTRB(18, 12, 18, 20),
      child: Column(
        crossAxisAlignment: center ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(flex: 38, child: center ? Center(child: ShadowTitle(cls.name.toUpperCase(), size: 38, shadowColor: color)) : ShadowTitle(cls.name.toUpperCase(), size: 38, shadowColor: color)),
          const SizedBox(height: 8),
          Flexible(
            flex: 20,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: center ? Alignment.center : Alignment.centerLeft,
              child: Text(cls.equipment.toUpperCase(),
                  style: display(20, Pal.of(context).accentText(color)).copyWith(letterSpacing: 1.4)),
            ),
          ),
        ],
      ),
    );
  }
}

/// The class swipe (ticket 06): [area] (the lifter's room: the shell draws the
/// lifter there, the controls sit on it) over the class name and gear, and one
/// dot per class under them (lit = the shown class). A sideways swipe on the
/// area or the texts, or a dot's tap, picks the class; the texts slide in
/// (at once with reduced motion). A screen reader gets the class label, the
/// swipe hint, and the Next class / Previous class actions. No card, no shadow.
class ClassSwipe extends StatefulWidget {
  const ClassSwipe({
    super.key,
    required this.classId,
    required this.onPick,
    required this.areaHeight,
    required this.area,
    this.textHeight = setupTextHeight,
    this.dotsHeight = setupDotsHeight,
  });

  final String classId;
  final ValueChanged<String> onPick;

  /// The height of the lifter's room above the texts, and what is drawn on it.
  final double areaHeight;
  final Widget area;
  final double textHeight, dotsHeight;

  @override
  State<ClassSwipe> createState() => _ClassSwipeState();
}

class _ClassSwipeState extends State<ClassSwipe> with SwipeCarousel<ClassSwipe> {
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
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        swipe(
          key: const ValueKey('class-swipe'),
          label: t('a11y.classCard', {'name': cls.name}),
          steps: (next: t('a11y.classNext'), previous: t('a11y.classPrev')),
          child: Column(
            children: [
              SizedBox(height: widget.areaHeight, width: double.infinity, child: widget.area),
              SizedBox(
                height: widget.textHeight,
                width: double.infinity,
                child: slide(cls.id, ClassCardText(cls: cls, color: color, center: true)),
              ),
            ],
          ),
        ),
        SizedBox(
          height: widget.dotsHeight,
          child: CarouselDots(
            prefix: 'class',
            height: widget.dotsHeight,
            ids: [for (final c in gameClasses) c.id],
            names: [for (final c in gameClasses) c.name],
            current: cls.id,
            colorOf: (id) => classColor(p, id),
            onTap: jump,
          ),
        ),
      ],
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

/// A body slider from [min] to [max] in steps of [step]. HEIGHT (1 cm) and
/// WEIGHT (1 kg) move freely, so a player can set their own (D224); MUSCLE
/// snaps to the five stops the lifter art has, with the stop marks of the
/// body slider (D223). [shown] is the current value, above the slider
/// on the right.
class _BodySlider extends StatelessWidget {
  const _BodySlider({
    required this.id,
    required this.label,
    this.shown,
    required this.value,
    this.min = 0,
    this.max = 100,
    this.step = 1,
    required this.onChanged,
    this.onChangeEnd,
  });

  /// The same in every language (the widget keys use it).
  final String id;
  final String label;
  final String? shown;
  final int value, min, max, step;
  final ValueChanged<int> onChanged;

  /// The drag ended (the editors save then, D60).
  final ValueChanged<int>? onChangeEnd;

  int get divisions => (max - min) ~/ step;

  /// [v] on the nearest step, inside min..max.
  int _snap(num v) => (min + ((v - min) / step).round() * step).clamp(min, max);

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            // A long label with a large font gets smaller, never pushes the value out.
            Expanded(
              child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Shout(label, size: 14)),
            ),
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
            // Marks only where they are few: the 5 MUSCLE stops.
            tickMarkShape: divisions <= 10 ? const _StopMarks() : SliderTickMarkShape.noTickMark,
            activeTickMarkColor: p.on,
            inactiveTickMarkColor: p.ink,
          ),
          child: Slider(
            key: ValueKey('slider-$id'),
            value: _snap(value).toDouble(),
            min: min.toDouble(),
            max: max.toDouble(),
            divisions: divisions,
            onChanged: (v) => onChanged(_snap(v)),
            onChangeEnd: onChangeEnd == null ? null : (v) => onChangeEnd!(_snap(v)),
          ),
        ),
      ],
    );
  }
}

// ----------------------------------------------------------- starting area

/// Room under the area card: the dots row.
const _areaDotsHeight = 48.0;

/// Height of the texts at the bottom of the area card (name, home tag and
/// the mark colour row, D110).
const _areaTextHeight = 124.0;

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
({Rect card, Rect arena, Rect scene, double scale, Rect stage}) areaLayout(Size area, double bottomInset) {
  final card = Rect.fromLTRB(16, _setupCardTop, area.width - 22, area.height - bottomInset - 8 - _areaDotsHeight);
  // Inside the card's 4 px border, above the texts.
  final arena = Rect.fromLTRB(card.left + 4, card.top + 4, card.right - 4, card.bottom - 4 - _areaTextHeight);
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

/// The lifter editor's AREA (docs/moodboard/README.md "Starting areas"): one big
/// card like the class card: the area's scene with the lifter in it, then
/// the name and the default-path tag. Swipe the
/// card to change the area, both ways, round and round. Dots show where
/// you are. Every lifter starts in Riptide Shore; an area the Highest level
/// has not opened shows locked, and a swipe onto it picks nothing (D570, D575).
class AreaView extends StatefulWidget {
  const AreaView({
    super.key,
    required this.stage,
    required this.areaId,
    required this.onPick,
    this.openAreas = const {},
    this.inkRow,
  });

  /// The ids of the open areas. Every other card shows locked.
  final Set<String> openAreas;

  /// The mark colour picker (D110).
  final Widget? inkRow;
  final Rect stage;
  /// The picked area (the profile's).
  final String areaId;
  final ValueChanged<String> onPick;

  @override
  State<AreaView> createState() => _AreaViewState();
}

class _AreaViewState extends State<AreaView> with SwipeCarousel<AreaView> {
  /// The card on show. It is not always the picked area: a swipe onto a locked
  /// card shows it but picks nothing (D575).
  late String _shown = areaById(widget.areaId).id;

  bool _open(String id) => widget.openAreas.contains(id) || id == widget.areaId;

  @override
  void initState() {
    super.initState();
    _announceLock();
  }

  @override
  void didUpdateWidget(AreaView old) {
    super.didUpdateWidget(old);
    // The picked area changed from outside: the card follows it.
    if (old.areaId != widget.areaId && _open(_shown)) _shown = areaById(widget.areaId).id;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.addPostFrameCallback((_) => LifterFx.areaLocked.value = false);
    super.dispose();
  }

  /// Tells the lifter editor whether the card on show is locked.
  void _announceLock() =>
      WidgetsBinding.instance.addPostFrameCallback((_) => LifterFx.areaLocked.value = !_open(_shown));

  @override
  int get count => areas.length;

  @override
  int get index => max(0, areas.indexWhere((a) => a.id == _shown));

  @override
  void select(int i) {
    final id = areas[i].id;
    setState(() => _shown = id);
    _announceLock();
    if (_open(id)) widget.onPick(id);
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final a = areaById(_shown);
    final locked = !_open(a.id);
    final need = areaOpenLevel(a.id) ?? 1;
    final accent = locked ? p.panel2 : Color(a.accent);
    return LayoutBuilder(builder: (context, box) {
      final l = areaLayout(box.biggest, MediaQuery.paddingOf(context).bottom);
      return Stack(
        children: [
          Positioned.fromRect(
            rect: l.card,
            child: swipe(
              key: const ValueKey('area-card'),
              label: locked ? t('a11y.areaLocked', {'name': a.name, 'n': need}) : t('a11y.areaCard', {'name': a.name}),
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
                            color: locked ? p.panel2 : Color(a.sky),
                            border: Border(bottom: BorderSide(color: p.ink, width: 3)),
                          ),
                          child: locked
                              ? Center(
                                  key: const ValueKey('area-locked-scene'),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      PxIcon('lock', size: 72, color: p.ink),
                                      const SizedBox(height: 12),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: ShadowTitle(t('area.level', {'n': need}), size: 30, shadowColor: p.bg),
                                      ),
                                    ],
                                  ),
                                )
                              : ClipRect(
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
                        height: _areaTextHeight - 3,
                        child: _AreaText(area: a, lockedAt: locked ? need : null, extra: locked ? null : widget.inkRow),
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
              names: [
                for (final x in areas)
                  _open(x.id) ? x.name : t('a11y.areaLocked', {'name': x.name, 'n': areaOpenLevel(x.id) ?? 1}),
              ],
              lockedIds: {for (final x in areas) if (!_open(x.id)) x.id},
              current: a.id,
              colorOf: (id) => Color(areaById(id).accent),
              onTap: jump,
            ),
          ),
        ],
      );
    });
  }
}

/// The texts of one area in the card: the name and, on a locked area, the
/// level that opens it.
class _AreaText extends StatelessWidget {
  const _AreaText({required this.area, this.lockedAt, this.extra});

  final Area area;

  /// The level that opens the area, null when it is open.
  final int? lockedAt;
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
              child: LayoutBuilder(
                builder: (context, box) => Row(children: [
                  Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: ShadowTitle(area.name.toUpperCase(), size: 30, shadowColor: accent))),
                ]),
              ),
            ),
            const SizedBox(height: 4),
            extra!,
          ] else ...[
          Flexible(child: ShadowTitle(area.name.toUpperCase(), size: 30, shadowColor: accent)),
          if (lockedAt != null) ...[
            const SizedBox(height: 8),
            Tag(t('area.locked', {'n': lockedAt}), bg: p.panel2, fg: p.ink, size: 12, angle: 0),
          ],
          ],
        ],
      ),
    );
  }
}
