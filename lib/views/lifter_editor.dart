// The lifter profile under the minimised workout (D59-D62): the lifter
// editor (the setup screens without BACK / NEXT, D60), or the past
// sessions, and the frame of the minimised workout window. The shell
// (main.dart) keeps the state; these widgets only show it.

import 'package:flutter/material.dart';

import '../game/model.dart';
import '../i18n.dart';
import '../pumplex.dart';
import '../store.dart';
import 'area_life.dart';
import 'carousel.dart';
import 'profile.dart';
import 'setup.dart';
import 'sprite.dart';
import 'stage.dart';

/// The lifter editor's order (D63): BODY, CLASS, AREA. Up from BODY is
/// CLASS; down from BODY is AREA (round and round). The summary's EDIT
/// steps use it too (0 body, 1 class and difficulty, 2 area).
const lifterProps = [Scene.create, Scene.classSelect, Scene.area];

/// One property of the lifter editor (D60): the setup screen of [prop]
/// ([lifterProps]) without BACK / NEXT, its own lifter and the property
/// dots. Every change saves at once (a slider when it is let go): the shell
/// saves on [onSave] and in [onClass], [onDifficulty] and [onArea].
class LifterEditor extends StatelessWidget {
  const LifterEditor({
    super.key,
    required this.prop,
    required this.inset,
    required this.character,
    required this.classId,
    required this.difficultyId,
    required this.areaId,
    required this.headOpen,
    required this.onCharacter,
    required this.onSave,
    required this.onHead,
    required this.onClass,
    required this.onDifficulty,
    required this.onArea,
    this.inkRow,
    this.onDelete,
  });

  /// DELETE CHARACTER under the body sliders (D139).
  final VoidCallback? onDelete;

  /// The mark colour picker on the AREA card (D110).
  final Widget? inkRow;

  final int prop;

  /// The phone's navigation bar.
  final double inset;
  final Character character;
  final String classId, difficultyId, areaId;
  final bool headOpen;
  final ValueChanged<Character> onCharacter;
  final VoidCallback onSave;
  final ValueChanged<bool> onHead;
  final ValueChanged<String> onClass, onDifficulty, onArea;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) => _page(context, box.biggest));

  Widget _page(BuildContext context, Size size) {
    final scene = lifterProps[prop];
    final stage = stageRect(scene, size, bottomInset: inset, buttons: false, textScale: MediaQuery.textScalerOf(context).scale(1));
    final view = switch (scene) {
      Scene.create => CreateView(
          stage: stage,
          character: character,
          classId: classId,
          buttons: false,
          onCharacter: (c) {
            // A tap (sex, skin, hair, hair style, facial hair) saves at once; a slider
            // saves when it is let go.
            final tapped = c.sex != character.sex ||
                c.skin != character.skin ||
                c.hair != character.hair ||
                c.hairStyle != character.hairStyle ||
                c.facialHair != character.facialHair ||
                c.beardColour != character.beardColour;
            onCharacter(c);
            if (tapped) onSave();
          },
          onSlideEnd: onSave,
          onDelete: onDelete,
          onNext: () {},
          headOpen: headOpen,
          onHead: onHead,
        ),
      Scene.classSelect => ClassView(
          stage: stage,
          classId: classId,
          difficultyId: difficultyId,
          editing: true,
          buttons: false,
          onPick: onClass,
          onDifficulty: onDifficulty,
          onBack: () {},
          onNext: () {},
        ),
      _ => AreaView(
          stage: stage,
          areaId: areaId,
          classId: classId,
          editing: true,
          buttons: false,
          onPick: (id) {
            // The lifter jumps out of the old area and lands in the new one
            // (the same jump as in the setup flow, main.dart).
            if (id != areaId) LifterFx.jump.value++;
            onArea(id);
          },
          inkRow: inkRow,
          onBack: () {},
          onNext: () {},
        ),
    };
    return Stack(
      key: ValueKey('lifter-edit-$prop'),
      children: [
        Positioned.fill(child: view),
        // The screen's own lifter (the small workout window has its own).
        // Hidden while the head editor draws its own (D194).
        AnimatedPositioned.fromRect(
          rect: stage,
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeInOutCubic,
          child: IgnorePointer(
            child: Opacity(
              opacity: scene == Scene.create && headOpen ? 0 : 1,
              child: CharacterSprite(
              key: const ValueKey('edit-lifter'),
              character: character,
              classId: classId,
              pedestal: scene != Scene.area,
              pixelScale: scene == Scene.area ? areaLayout(size, inset, buttons: false).scale : null,
            ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Under the minimised workout (D62): the past-sessions list when
/// [sessions] (one day in full when [detail] is set), else the lifter
/// editor as a vertical carousel (D63): flick up / down for the next
/// property, round and round. [editor] builds the editor of a property.
/// The shell puts BACK for the list and the day at the top right, in the
/// free tile space.
class LifterPanel extends StatelessWidget {
  const LifterPanel({
    super.key,
    required this.store,
    required this.sessions,
    required this.detail,
    required this.onOpenSession,
    required this.prop,
    required this.onProp,
    required this.inset,
    required this.editor,
  });

  final LogStore store;
  final bool sessions;

  /// The day open in full (null: the list).
  final Session? detail;
  final int prop;
  final ValueChanged<int> onOpenSession, onProp;
  final double inset;
  final Widget Function(int prop) editor;

  @override
  Widget build(BuildContext context) {
    if (sessions) {
      final day = detail;
      return SingleChildScrollView(
        // A PageStorageKey: the list keeps its place while a day is open.
        key: day == null ? const PageStorageKey('sessions-list') : const ValueKey('session-detail-scroll'),
        padding: EdgeInsets.fromLTRB(16, 0, 22, 14 + inset),
        child: day == null ? SessionsCard(store: store, onOpen: onOpenSession) : SessionDetail(store: store, session: day),
      );
    }
    return Column(
      children: [
        EditorTabs(prop: prop, onProp: onProp),
        Expanded(
          child: VerticalCarousel(
            key: const ValueKey('lifter-editor'),
            index: prop,
            count: lifterProps.length,
            onIndex: onProp,
            builder: (context, i) => editor(i),
          ),
        ),
      ],
    );
  }
}

/// The tab row above the lifter editor: BODY, CLASS, AREA. The shown one is
/// lit; a tap jumps to a property. Each tab is 48 dp high to tap.
class EditorTabs extends StatelessWidget {
  const EditorTabs({super.key, required this.prop, required this.onProp});

  final int prop;
  final ValueChanged<int> onProp;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final names = [t('editor.body'), t('editor.class'), t('editor.area')];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 22, 0),
      child: Row(
        children: [
          for (var i = 0; i < names.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: Semantics(
                label: names[i],
                selected: i == prop,
                button: true,
                excludeSemantics: true,
                child: Pressable(
                  shift: 2,
                  key: ValueKey('editor-tab-$i'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onProp(i),
                  child: SizedBox(
                    height: 48,
                    child: Center(
                      child: Container(
                        height: 32,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: i == prop ? p.lime : null,
                          border: Border.all(color: p.ink, width: 2),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(names[i].toUpperCase(), maxLines: 1, style: display(16, i == prop ? p.on : p.ink)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The frame of the minimised workout window (D61, D75): an ink border that
/// fades in with [t] (0 full screen, 1 minimised). Tap it to go back
/// ([onTap] null: not tappable).
class MiniWorkoutFrame extends StatelessWidget {
  const MiniWorkoutFrame({super.key, required this.t, required this.onTap});

  final double t;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        // The tile is the way back to the workout: say so (D100).
        label: onTap == null ? null : tOr('nav.toWorkout', 'Back to the workout'),
        button: onTap != null,
        child: Pressable(
          shift: 2,
          key: const ValueKey('mini-workout'),
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          // A card only while minimised (D75).
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: Pal.of(context).ink.withValues(alpha: t), width: 3),
            ),
          ),
        ),
      );
}
