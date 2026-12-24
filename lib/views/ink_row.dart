// The mark colour picker (D110): a row of 5 square buttons, one per ink, and
// one line of small text under it. The level opens the colours. It shows on
// the AREA card of the lifter editor.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/rules.dart';
import '../i18n.dart';
import '../pumplex.dart';
import 'area_scene.dart';

class InkRow extends StatelessWidget {
  const InkRow({super.key, required this.level, required this.ink, required this.areaId, required this.onPick});

  final int level;
  final String ink, areaId;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final next = nextInkLevel(level);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (id, need) in inkLevels)
              _InkButton(
                id: id,
                need: need,
                open: inkOpen(id, level),
                picked: id == ink,
                areaId: areaId,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onPick(id);
                },
              ),
          ],
        ),
        const SizedBox(height: 2),
        // One line that shrinks when it is long, so the level shows (R4-3).
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            t('ink.$ink') + (next == null ? '' : t('ink.next', {'n': next})),
            maxLines: 1,
            style: mono(11, p.ink),
          ),
        ),
      ],
    );
  }
}

class _InkButton extends StatelessWidget {
  const _InkButton({
    required this.id,
    required this.need,
    required this.open,
    required this.picked,
    required this.areaId,
    required this.onTap,
  });

  final String id, areaId;
  final int need;
  final bool open, picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final color = inkColors[id];
    final name = t('ink.$id');
    // The selected state is in the Semantics flag, not in the label text.
    final label = open ? name : '$name, ${t('ink.locked', {'n': need})}';
    final Widget face;
    if (!open) {
      face = Center(child: PxIcon('lock', size: 24, color: p.ink.withValues(alpha: 0.5)));
    } else if (color == null) {
      // Natural: the area's own mark.
      face = Center(child: PxIcon('mark-$areaId', size: 24, color: p.ink));
    } else {
      face = const SizedBox.expand();
    }
    return Semantics(
      button: true,
      selected: picked,
      enabled: open,
      label: label,
      excludeSemantics: true,
      onTap: open ? onTap : null,
      child: Pressable(
        shift: 2,
        key: ValueKey('ink-$id'),
        behavior: HitTestBehavior.opaque,
        onTap: open ? onTap : null,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: Opacity(
              opacity: open ? 1 : 0.45,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  // A locked colour still shows (dim), so the reward is visible.
                  color: color ?? p.panel2,
                  border: Border.all(color: picked ? p.lime : p.ink, width: picked ? 4 : 2),
                ),
                child: face,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
