// The level button in the top bar and the Level menu it opens (progression 05;
// D560-D565, D569, D574, D575, D578). The button shows LVL n and the title of
// the Highest level on line 1 and the XP bar on line 2. A tap opens the Level
// menu: the level, the XP, what opens next and the whole Reward ladder.

import 'package:flutter/material.dart';

import '../game/content.dart';
import '../game/reward_ladder.dart';
import '../game/rules.dart';
import '../i18n.dart';
import '../pumplex.dart';

/// The XP bar: [into] of [need], lime on night.
Widget _xpBar(Color ink, Color lime, int into, int need, {required double height, Key? key}) => Container(
      key: key,
      height: height,
      decoration: BoxDecoration(color: kNight, border: Border.all(color: ink, width: 2)),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: (into / need).clamp(0.0, 1.0),
        child: Container(color: lime),
      ),
    );

/// The title of [highest] in capitals.
String _titleOf(int highest) => levelTitle(highest).toUpperCase();

/// The level button (D560, D563, D589): a [Brutal] box that presses in, two
/// lines and the arrow. [xp] gives LVL n and the bar (the level now); [highest]
/// gives the title (D574). At least 44 dp high.
class LevelButton extends StatelessWidget {
  const LevelButton({super.key, required this.xp, required this.highest, required this.onTap, this.newArea = false, this.compact = false});

  /// The no-hole top bar (D680): one 18 dp line (LVL n, the title, the XP bar)
  /// inside a 44 dp tap area. False: the box of two lines (D560).
  final bool compact;

  final int xp, highest;

  /// A set opened an area and the lifter has not looked yet: a lime dot (D567).
  final bool newArea;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final l = levelFor(xp);
    final title = _titleOf(highest);
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: t('a11y.levelBar', {'n': l.level, 'title': title, 'into': l.into, 'need': l.need}) + (newArea ? ' ${t('a11y.levelNewArea')}' : ''),
      onTap: onTap,
      child: Pressable(
        shift: 2,
        key: const ValueKey('top-level'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: compact ? _compactFace(p, l, title) : SizedBox(
          height: 44,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: Padding(
            // Room for the hard shadow inside the 44 dp tap area.
            padding: const EdgeInsets.only(right: 3, bottom: 3),
            child: Brutal(
              color: p.panel2,
              shadow: p.ink,
              offset: 3,
              border: 3,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Line 1 gets smaller to fit: the title is never cut.
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(t('level.short', {'n': l.level}), key: const ValueKey('level-button-lvl'), style: display(16, p.accentText(p.pink))),
                                const SizedBox(width: 6),
                                Text(title, key: const ValueKey('level-button-title'), maxLines: 1, softWrap: false, style: mono(9, p.ink)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 3),
                        _xpBar(p.ink, p.lime, l.into, l.need, height: 8, key: const ValueKey('level-bar')),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  PxIcon('next', size: 12, color: p.ink),
                ],
              ),
            ),
          ),
              ),
              // The new-area dot (D567): lime, on the box's top right corner.
              if (newArea)
                Positioned(
                  top: -2,
                  right: 0,
                  child: Container(
                    key: const ValueKey('level-dot'),
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(color: p.lime, border: Border.all(color: p.ink, width: 2)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

extension on LevelButton {
  /// The compact button of the no-hole bar (D680): a 18 dp box with one line
  /// (LVL n, the title, the XP bar, the arrow) that shrinks to fit, in a 44 dp
  /// tap box: 16 dp above it and 10 below belong to the tap.
  Widget _compactFace(Pal p, ({int level, int into, int need}) l, String title) => SizedBox(
        height: 44,
        child: Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 10, right: 2),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: Brutal(
                  color: p.panel2,
                  shadow: p.ink,
                  offset: 2,
                  border: 2,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    children: [
                      // Gets smaller to fit: the title is never cut.
                      Flexible(
                        flex: 5,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(t('level.short', {'n': l.level}), key: const ValueKey('level-button-lvl'), style: display(12, p.accentText(p.pink))),
                              const SizedBox(width: 4),
                              Text(title, key: const ValueKey('level-button-title'), maxLines: 1, softWrap: false, style: mono(8, p.ink)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(flex: 4, child: Center(child: _xpBar(p.ink, p.lime, l.into, l.need, height: 6, key: const ValueKey('level-bar')))),
                      const SizedBox(width: 4),
                      PxIcon('next', size: 9, color: p.ink),
                    ],
                  ),
                ),
              ),
              if (newArea)
                Positioned(
                  top: -6,
                  right: -2,
                  child: Container(
                    key: const ValueKey('level-dot'),
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(color: p.lime, border: Border.all(color: p.ink, width: 2)),
                  ),
                ),
            ],
          ),
        ),
      );
}

/// What a rung opens, in words: the area, the title and the mark colour
/// (items only when their art exists, D554), joined by [sep].
String rungText(Rung r, {String sep = ' · '}) => [
      if (r.areaId != null) areaById(r.areaId).name.toUpperCase(),
      if (r.titleNo != null) t('title.${r.titleNo}').toUpperCase(),
      if (r.inkId != null) t('ink.${r.inkId}'),
    ].join(sep);

/// Opens the Level menu as a bottom sheet (D562): the same sheet as the Menu
/// (D588). [onProfile] runs after the sheet closed; [onArea] too, with the area
/// of the row.
Future<void> showLevelMenu(
  BuildContext context, {
  required Listenable store,
  VoidCallback? onOpen,
  required int Function() xp,
  required int Function() highest,
  required VoidCallback onProfile,
  required ValueChanged<String> onArea,
}) async {
  String? area;
  var profile = false;
  onOpen?.call(); // the new-area dot goes (D567)
  await showBrutalSheet(
    context,
    (sheet) => ListenableBuilder(
      listenable: store,
      builder: (_, _) => LevelMenuSheet(
        xp: xp(),
        highest: highest(),
        onProfile: () {
          profile = true;
          Navigator.of(sheet).pop();
        },
        onArea: (id) {
          area = id;
          Navigator.of(sheet).pop();
        },
      ),
    ),
  );
  if (area != null) {
    onArea(area!);
  } else if (profile) {
    onProfile();
  }
}

/// The content of the Level menu: head, NEXT box and the ladder list.
class LevelMenuSheet extends StatelessWidget {
  const LevelMenuSheet({super.key, required this.xp, required this.highest, required this.onProfile, required this.onArea});

  /// XP now (the head and the bar follow the level now) and the Highest level
  /// (the title, NEXT and the rows follow it, D574).
  final int xp, highest;
  final VoidCallback onProfile;
  final ValueChanged<String> onArea;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final l = levelFor(xp);
    final next = nextRung(highest);
    final rungs = [for (final r in rewardLadder) if (itemRungShows(r)) r];
    return ColoredBox(
      key: const ValueKey('level-menu'),
      color: p.panel,
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * kChalkSheetFraction),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(t('level.short', {'n': l.level}), key: const ValueKey('level-menu-lvl'), style: display(34, p.accentText(p.pink))),
                            const SizedBox(width: 10),
                            Text(_titleOf(highest), key: const ValueKey('level-menu-title'), maxLines: 1, softWrap: false, style: display(18, p.ink)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    _ProfileButton(onTap: onProfile),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _xpBar(p.ink, p.lime, l.into, l.need, height: 12, key: const ValueKey('level-menu-bar'))),
                    const SizedBox(width: 8),
                    Text(t('level.xp', {'into': l.into, 'need': l.need}), key: const ValueKey('level-menu-xp'), style: mono(11, p.ink)),
                  ],
                ),
                if (next != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    key: const ValueKey('level-next'),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: p.panel2, border: Border.all(color: p.lime, width: 3)),
                    child: Row(
                      children: [
                        PxIcon('star', size: 22, color: p.lime),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${t('level.next')} · ${t('area.level', {'n': next.level})}', style: mono(10, p.lime)),
                              Text(rungText(next, sep: ' + '), style: display(17, p.ink)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                for (final r in rungs) _LadderRow(rung: r, state: r.level <= highest ? _Row.open : (r == next ? _Row.next : _Row.locked), onArea: onArea),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum _Row { open, next, locked }

/// PROFILE (D562): sky, with the user icon.
class _ProfileButton extends StatelessWidget {
  const _ProfileButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: t('level.profile'),
      onTap: onTap,
      child: Pressable(
        key: const ValueKey('level-menu-profile'),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Center(
            heightFactor: 1,
            child: Brutal(
              color: p.sky,
              shadow: p.ink,
              offset: 4,
              border: 3,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PxIcon('user', size: 14, color: p.on),
                  const SizedBox(width: 6),
                  accentRoom(Text(t('level.profile'), style: display(15, p.on)), size: 15),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One rung of the ladder: the level, what it opens and a mark: a check on an
/// open row, lime on the next one, a lock on a locked row (D565). An open
/// area row has the AREA button (D569); a locked row takes no tap.
class _LadderRow extends StatelessWidget {
  const _LadderRow({required this.rung, required this.state, required this.onArea});

  final Rung rung;
  final _Row state;
  final ValueChanged<String> onArea;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final color = switch (state) {
      _Row.open => p.ink.withValues(alpha: 0.8),
      _Row.next => p.lime,
      _Row.locked => p.ink.withValues(alpha: 0.45),
    };
    final area = rung.areaId;
    return Semantics(
      container: true,
      label: '${t('area.level', {'n': rung.level})}, ${rungText(rung)}${state == _Row.locked ? ', ${t('ink.locked', {'n': rung.level})}' : ''}',
      excludeSemantics: area == null || state != _Row.open,
      child: Container(
        key: ValueKey('ladder-row-${rung.level}'),
        constraints: const BoxConstraints(minHeight: 36),
        decoration: BoxDecoration(border: Border(top: BorderSide(color: p.ink.withValues(alpha: 0.2), width: 2))),
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            SizedBox(width: 32, child: Text('${rung.level}', textAlign: TextAlign.right, style: display(15, color))),
            const SizedBox(width: 10),
            Expanded(child: Text(rungText(rung), style: mono(12, color))),
            const SizedBox(width: 8),
            switch (state) {
              _Row.open => PxIcon('check', size: 14, color: color),
              _Row.next => PxIcon('next', size: 12, color: color),
              _Row.locked => PxIcon('lock', size: 14, color: color),
            },
            if (area != null && state == _Row.open) ...[
              const SizedBox(width: 8),
              _AreaButton(areaId: area, onTap: () => onArea(area)),
            ],
          ],
        ),
      ),
    );
  }
}

/// AREA on an open area row (D569): picks that area and opens the profile on
/// the AREA tab. 44 dp high.
class _AreaButton extends StatelessWidget {
  const _AreaButton({required this.areaId, required this.onTap});

  final String areaId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: '${t('editor.area')}: ${areaById(areaId).name}',
      onTap: onTap,
      child: Pressable(
        key: ValueKey('ladder-area-$areaId'),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          child: Center(
            heightFactor: 1,
            child: Brutal(
              color: p.sky,
              shadow: p.ink,
              offset: 3,
              border: 3,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  accentRoom(Text(t('editor.area'), style: display(13, p.on)), size: 13),
                  const SizedBox(width: 4),
                  PxIcon('next', size: 10, color: p.on),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
