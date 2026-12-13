// The profile (D394-D397), over the whole screen: BACK, one tab row BODY |
// CLASS | AREA | WORKOUTS, and under it the lifter editor (the setup screens
// without BACK / NEXT, D60) or the past workouts with the data buttons. A row
// opens one workout. The shell (main.dart) keeps the state; these widgets only
// show it.

import 'package:flutter/material.dart';

import '../game/model.dart';
import '../i18n.dart';
import '../pumplex.dart';
import '../store.dart';
import 'area_life.dart';
import 'profile.dart';
import 'setup.dart';
import 'sprite.dart';
import 'stage.dart';

/// The lifter editor's order (D63): BODY, CLASS, AREA. The summary's EDIT
/// steps use it too (0 body, 1 class and difficulty, 2 area).
const lifterProps = [Scene.create, Scene.classSelect, Scene.area];

/// One property of the lifter editor (D60): the setup screen of [prop]
/// ([lifterProps]) without BACK / NEXT, with its own lifter. Every change saves at once (a slider when it is let go): the shell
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
  });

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
        // The screen's own lifter. Hidden while the head editor draws its own (D212).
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

/// The profile page: BACK on top; the tabs; the tab's page. [prop] 0-2 is the
/// lifter editor ([editor]), 3 is WORKOUTS: the past workouts and, under them,
/// [data]. A workout open in full ([detail]) takes the tabs' place too.
class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    required this.store,
    required this.detail,
    required this.onBack,
    required this.onOpenSession,
    required this.prop,
    required this.onProp,
    required this.inset,
    required this.editor,
    required this.data,
  });

  final LogStore store;

  /// The workout open in full (null: the tabs).
  final Session? detail;
  final int prop;
  final ValueChanged<int> onOpenSession, onProp;
  final VoidCallback onBack;
  final double inset;
  final Widget Function(int prop) editor;

  /// SAVE BACKUP, LOAD BACKUP and DELETE CHARACTER.
  final Widget data;

  @override
  Widget build(BuildContext context) {
    final day = detail;
    return Column(
      key: const ValueKey('profile'),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 22, 4),
          child: Align(
            alignment: Alignment.centerLeft,
            child: BrutalButton(
              key: const ValueKey('profile-back'),
              small: true,
              color: Pal.of(context).sky,
              onTap: onBack,
              child: IconText('back', t('nav.back')),
            ),
          ),
        ),
        if (day == null) EditorTabs(prop: prop, onProp: onProp),
        Expanded(child: _page(day)),
      ],
    );
  }

  Widget _page(Session? day) {
    final pad = EdgeInsets.fromLTRB(16, 8, 22, 14 + inset);
    if (day != null) {
      return SingleChildScrollView(
        key: const ValueKey('session-detail-scroll'),
        padding: pad,
        child: SessionDetail(store: store, session: day),
      );
    }
    if (prop < lifterProps.length) return KeyedSubtree(key: const ValueKey('lifter-editor'), child: editor(prop));
    return SingleChildScrollView(
      // A PageStorageKey: the list keeps its place while a workout is open.
      key: const PageStorageKey('sessions-list'),
      padding: pad,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 18,
        children: [
          SessionsCard(store: store, onOpen: onOpenSession),
          data,
        ],
      ),
    );
  }
}

/// The tab row of the profile: BODY, CLASS, AREA, WORKOUTS. The shown one is
/// lit; the tabs are the only way to switch (D394). Each tab is 48 dp high.
class EditorTabs extends StatelessWidget {
  const EditorTabs({super.key, required this.prop, required this.onProp});

  final int prop;
  final ValueChanged<int> onProp;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final names = [t('editor.body'), t('editor.class'), t('editor.area'), t('editor.workouts')];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 22, 0),
      child: Row(
        children: [
          for (var i = 0; i < names.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              // WORKOUTS is the long word: it gets more of the row.
              flex: i == 3 ? 3 : 2,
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
                        padding: const EdgeInsets.symmetric(horizontal: 2),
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
