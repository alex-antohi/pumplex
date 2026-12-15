// The Menu (burger-menu, D580-D594): a bottom sheet from the burger on Home
// with the app things. Text rows in groups, a divider between groups, no
// group titles and no sheet title, and the version line last.

import 'package:flutter/material.dart';

import '../files.dart';
import '../i18n.dart';
import '../links.dart';
import '../pumplex.dart';
import '../sound.dart';

/// Opens the Menu with [groups] (top to bottom) as a bottom sheet, the same
/// sheet as the DAY sheet (D588). Back, a tap outside or a swipe down closes it.
Future<void> showMenuSheet(BuildContext context, List<List<Widget>> groups) =>
    showBrutalSheet(context, (_) => MenuSheet(groups: groups));

/// Group 1: LANGUAGE and SOUND (D581). Both switch in place; the Menu stays open.
List<Widget> settingsGroup() => const [_LanguageRow(), _SoundRow()];

/// The CONTACT and PRIVACY POLICY group (D584).
List<Widget> linksGroup() => const [
      _LinkRow(id: 'menu-contact', label: 'menu.contact', link: contactMailto, shown: contactEmail),
      _LinkRow(id: 'menu-privacy', label: 'menu.privacy', link: privacyPolicyUrl, shown: privacyPolicyUrl),
    ];

class MenuSheet extends StatelessWidget {
  const MenuSheet({super.key, required this.groups});

  /// The row groups, top to bottom; a divider sits between them (D582).
  final List<List<Widget>> groups;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return ColoredBox(
      key: const ValueKey('menu-sheet'),
      color: p.panel,
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * kChalkSheetFraction),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < groups.length; i++) ...[
                  if (i > 0) Container(height: 3, margin: const EdgeInsets.symmetric(vertical: 4), color: p.ink),
                  ...groups[i],
                ],
                const SizedBox(height: 8),
                const _Version(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One Menu row (D594): text only, at least 48 dp, the [Pressable] press.
/// [trailing] sits at the right end; [below] is a line under the row.
class MenuRow extends StatelessWidget {
  const MenuRow({super.key, required this.label, required this.onTap, this.trailing, this.semantics, this.color, this.below});

  final String label;
  final VoidCallback onTap;
  final Widget? trailing;

  /// What a screen reader says (null: [label]).
  final String? semantics;
  final Color? color;
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          label: semantics ?? label,
          excludeSemantics: true,
          onTap: onTap,
          child: Pressable(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(label, style: display(19, color ?? p.ink)),
                    ),
                  ),
                  if (trailing != null) ...[const SizedBox(width: 12), trailing!],
                ],
              ),
            ),
          ),
        ),
        if (below != null) below!,
      ],
    );
  }
}

class _LanguageRow extends StatelessWidget {
  const _LanguageRow();

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final now = I18n.instance.language;
    final next = I18n.languages[(I18n.languages.indexOf(now) + 1) % I18n.languages.length];
    return MenuRow(
      key: const ValueKey('menu-language'),
      label: t('menu.language'),
      semantics: '${t('menu.language')} ${now.toUpperCase()}',
      onTap: () => switchLanguage(next),
      // EN | RO, the active one on lime.
      trailing: DecoratedBox(
        decoration: BoxDecoration(border: Border.all(color: p.ink, width: 3)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final l in I18n.languages)
              Container(
                color: l == now ? p.lime : null,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                child: Text(l.toUpperCase(), style: mono(14, l == now ? p.on : p.ink)),
              ),
          ],
        ),
      ),
    );
  }
}

class _SoundRow extends StatelessWidget {
  const _SoundRow();

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: Sfx.on,
        builder: (context, on, _) => MenuRow(
          key: const ValueKey('menu-sound'),
          label: t(on ? 'sound.on' : 'sound.off'),
          onTap: () => Sfx.setOn(!on),
        ),
      );
}

/// A row that opens [link] in another app. With no app for it, [shown]
/// shows under the row as selectable text (D584).
class _LinkRow extends StatefulWidget {
  const _LinkRow({required this.id, required this.label, required this.link, required this.shown});

  final String id;
  final String label;
  final String link;
  final String shown;

  @override
  State<_LinkRow> createState() => _LinkRowState();
}

class _LinkRowState extends State<_LinkRow> {
  bool _noApp = false;

  Future<void> _open() async {
    bool ok;
    try {
      ok = await openLink(widget.link);
    } catch (_) {
      ok = false;
    }
    if (mounted && ok == _noApp) setState(() => _noApp = !ok);
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return MenuRow(
      key: ValueKey(widget.id),
      label: t(widget.label),
      onTap: _open,
      below: _noApp
          ? Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: SelectableText(widget.shown, key: ValueKey('${widget.id}-address'), style: mono(12, p.ink)),
            )
          : null,
    );
  }
}

/// `PUMPLEX 1.0.x`: the build's version, not a button, not translated.
class _Version extends StatefulWidget {
  const _Version();

  @override
  State<_Version> createState() => _VersionState();
}

class _VersionState extends State<_Version> {
  String? _version;

  @override
  void initState() {
    super.initState();
    appVersion().then((v) {
      if (mounted && v.isNotEmpty) setState(() => _version = v);
    }, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) => Text(
        _version == null ? 'PUMPLEX' : 'PUMPLEX $_version',
        key: const ValueKey('menu-version'),
        textAlign: TextAlign.center,
        style: mono(11, Pal.of(context).muted),
      );
}
