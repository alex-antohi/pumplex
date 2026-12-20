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

/// The first group (E): BUILD A PLAN FOR ME alone. [off] (after the first
/// set) greys it and turns it off.
List<Widget> planGroup({required bool off, required MenuAction build}) =>
    [_ActionRow(key: const ValueKey('menu-build-plan'), id: 'menu-build-plan', label: 'summary.planBuildPlan', run: build, off: off)];

/// Group 1: LANGUAGE and SOUND (D581). Both switch in place; the Menu stays open.
List<Widget> settingsGroup() => const [_LanguageRow(), _SoundRow()];

/// The CONTACT and PRIVACY POLICY group (D584).
List<Widget> linksGroup() => const [
      _LinkRow(id: 'menu-contact', label: 'menu.contact', link: contactMailto, shown: contactEmail),
      _LinkRow(id: 'menu-privacy', label: 'menu.privacy', link: privacyPolicyUrl, shown: privacyPolicyUrl),
    ];

/// What a backup or delete row does. [say] puts its result line under the row
/// (D591); [close] closes the Menu with its own context, before the app goes
/// to Home or setup (D592).
typedef MenuAction = Future<void> Function(void Function(String line) say, VoidCallback close);

/// The backup group: SAVE BACKUP and LOAD BACKUP (D590).
List<Widget> backupGroup({required MenuAction save, required MenuAction load}) => [
      _ActionRow(key: const ValueKey('backup-save'), id: 'backup-save', label: 'backup.save', run: save),
      _ActionRow(key: const ValueKey('backup-load'), id: 'backup-load', label: 'backup.load', run: load),
    ];

/// The last group: DELETE CHARACTER alone, in its danger colour (D590).
List<Widget> deleteGroup(MenuAction delete) => [
      _ActionRow(key: const ValueKey('delete-character'), id: 'delete-character', label: 'profile.deleteCharacter', run: delete, danger: true),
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
  final VoidCallback? onTap;
  final Widget? trailing;

  /// What a screen reader says (null: [label]).
  final String? semantics;
  final Color? color;
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    // No tap: greyed and off, read as disabled.
    final off = onTap == null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          enabled: !off,
          label: semantics ?? label,
          excludeSemantics: true,
          onTap: onTap,
          child: Opacity(
            opacity: off ? 0.4 : 1,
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
    final now = I18n.instance.language;
    return MenuRow(
      key: const ValueKey('menu-language'),
      label: t('menu.language'),
      semantics: '${t('menu.language')} ${now.toUpperCase()}',
      onTap: () => switchLanguage(_nextLanguage()),
      trailing: const LanguageToggle(tappable: false),
    );
  }
}

String _nextLanguage() {
  final now = I18n.instance.language;
  return I18n.languages[(I18n.languages.indexOf(now) + 1) % I18n.languages.length];
}

/// The EN | RO box, the active language on lime. In the Menu's LANGUAGE row
/// the row takes the tap ([tappable] false); alone (the setup top bar) it is
/// a 48 dp button that switches the language, read as "Language EN".
class LanguageToggle extends StatelessWidget {
  const LanguageToggle({super.key, this.tappable = true});

  final bool tappable;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final now = I18n.instance.language;
    final box = DecoratedBox(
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
    );
    if (!tappable) return box;
    void tap() => switchLanguage(_nextLanguage());
    return Semantics(
      button: true,
      label: '${t('menu.language')} ${now.toUpperCase()}',
      excludeSemantics: true,
      onTap: tap,
      child: Pressable(
        onTap: tap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Center(widthFactor: 1, child: box),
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

/// A row that runs a handler and keeps its last result line under it (D591).
class _ActionRow extends StatefulWidget {
  const _ActionRow({super.key, required this.id, required this.label, required this.run, this.danger = false, this.off = false});

  final String id;
  final String label;
  final MenuAction run;
  final bool danger;

  /// Greyed and off: no tap.
  final bool off;

  @override
  State<_ActionRow> createState() => _ActionRowState();
}

class _ActionRowState extends State<_ActionRow> {
  String? _line;
  bool _busy = false;

  Future<void> _tap() async {
    if (_busy) return;
    _busy = true;
    if (_line != null) setState(() => _line = null);
    try {
      await widget.run(
        (line) {
          if (mounted) setState(() => _line = line);
        },
        () {
          // The sheet's own context: pops the Menu, not a page under it.
          if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) Navigator.of(context).pop();
        },
      );
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final line = _line;
    return MenuRow(
      label: t(widget.label),
      color: widget.danger ? p.pink : null,
      onTap: widget.off ? null : _tap,
      below: line == null
          ? null
          : Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(line, key: ValueKey('${widget.id}-line'), style: mono(12, p.ink)),
            ),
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
