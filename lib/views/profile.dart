// The pages of the profile's WORKOUTS tab (D395, D396): the past workouts,
// one workout in full, the data buttons under the list and the question
// before a backup file replaces the data.

import 'package:flutter/material.dart';

import '../dates.dart';
import '../game/model.dart';
import '../game/rules.dart';
import '../i18n.dart';
import '../pumplex.dart';
import '../store.dart';
import 'play.dart';

/// Past sessions: every training day, one under the other, newest first.
/// A tap on a row opens that day's full workout ([SessionDetail]).
class SessionsCard extends StatelessWidget {
  const SessionsCard({super.key, required this.store, required this.onOpen});

  final LogStore store;

  /// Opens the day at this index of [LogStore.history].
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final sessions = store.history;
    return Brutal(
      key: const ValueKey('profile-sessions'),
      shadow: p.violet,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Shout(t('sessions.title'), color: p.accentText(p.violet), size: 14),
            const SizedBox(height: 8),
            if (sessions.isEmpty)
              Terminal([t('sessions.empty1')])
            else
              for (final (i, s) in sessions.indexed)
                Padding(
                  padding: EdgeInsets.only(bottom: i == sessions.length - 1 ? 4 : 8),
                  child: _SessionRow(store: store, session: s, onTap: () => onOpen(i)),
                ),
          ],
        ),
      ),
    );
  }
}

/// The day of [s] as the past sessions show it: TODAY · for a session started today.
String sessionDate(LogStore store, Session s) =>
    (s.date == store.today ? '${t('session.today')} · ' : '') + shortDate(parseDateKey(s.date)).toUpperCase();

/// The XP of a training day, as the session tile shows it.
int sessionXp(LogStore store, Session s) => s.legacy && s.classId.isEmpty ? xpPerLegacySession : store.xpOfSession(s);

/// One compact row of the past sessions: the date, then exercises and sets
/// (5 EX · 18 SETS), and the XP. Old days: OLD WORKOUT (D54).
class _SessionRow extends StatelessWidget {
  const _SessionRow({required this.store, required this.session, required this.onTap});

  final LogStore store;
  final Session session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final s = session;
    final moves = s.exercises.where((e) => e.sets > 0).length;
    return Pressable(
      shift: 3,
      key: ValueKey('session-row-${s.id}'),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Brutal(
        padding: const EdgeInsets.fromLTRB(10, 5, 10, 5),
        border: 3,
        shadow: p.violet,
        offset: 4,
        duration: Duration.zero,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(sessionDate(store, s), style: display(14, p.ink), maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(
                    s.legacy ? t('session.old') : '${tn('exShort', moves)} · ${tn('sets', s.totalSets)}',
                    style: mono(11, p.ink),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Tag('+${sessionXp(store, s)} XP', bg: p.lime, fg: p.on, size: 12, angle: 2),
          ],
        ),
      ),
    );
  }
}

/// One training day in full ([SessionPage]): every exercise in order with
/// its sets, and the weight and reps of each logged set.
class SessionDetail extends StatelessWidget {
  const SessionDetail({super.key, required this.store, required this.session});

  final LogStore store;
  final Session session;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Brutal(
      key: const ValueKey('session-detail'),
      shadow: p.violet,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Shout(t('session.title'), color: p.accentText(p.violet), size: 14),
            const SizedBox(height: 8),
            SessionPage(
              session: session,
              xp: sessionXp(store, session),
              live: session.date == store.today,
              setLines: true,
            ),
          ],
        ),
      ),
    );
  }
}

/// SAVE BACKUP, LOAD BACKUP and DELETE CHARACTER, under the past workouts
/// (D396). The backup buttons look quiet (panel fill): rare actions, and LOAD
/// replaces all data.
class DataButtons extends StatelessWidget {
  const DataButtons({super.key, required this.onSave, required this.onLoad, required this.onDelete});

  final VoidCallback onSave, onLoad, onDelete;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    Widget button(String key, String text, Color color, VoidCallback onTap) => BrutalButton(
          key: ValueKey(key),
          small: true,
          color: color,
          onTap: onTap,
          child: Center(
            child: FittedBox(fit: BoxFit.scaleDown, child: Text(text, textAlign: TextAlign.center)),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        button('backup-save', t('backup.save'), p.panel, onSave),
        button('backup-load', t('backup.load'), p.panel, onLoad),
        button('delete-character', t('profile.deleteCharacter'), p.pink, onDelete),
      ],
    );
  }
}

/// Asks before a backup file replaces the data on the phone: everything,
/// or only the sessions and XP when the file has no profile ([keepsProfile]).
/// True: load.
Future<bool?> confirmReplaceBackup(BuildContext context, {required bool keepsProfile}) => showDialog<bool>(
      context: context,
      builder: (context) {
        final p = Pal.of(context);
        return Dialog(
          key: const ValueKey('backup-replace-dialog'),
          backgroundColor: p.bg,
          shape: Border.all(color: p.ink, width: 3),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Shout(t('backup.replaceTitle'), size: 18, color: p.ink),
                const SizedBox(height: 4),
                Text(t(keepsProfile ? 'backup.replaceSessions' : 'backup.replaceAll'), style: mono(12, p.ink)),
                const SizedBox(height: 14),
                Row(
                  spacing: 10,
                  children: [
                    Expanded(
                      child: BrutalButton(
                        key: const ValueKey('backup-replace-cancel'),
                        small: true,
                        color: p.sky,
                        onTap: () => Navigator.pop(context, false),
                        child: FittedBox(fit: BoxFit.scaleDown, child: Text(t('backup.cancel'))),
                      ),
                    ),
                    Expanded(
                      child: BrutalButton(
                        key: const ValueKey('backup-replace-confirm'),
                        small: true,
                        color: p.pink,
                        onTap: () => Navigator.pop(context, true),
                        child: FittedBox(fit: BoxFit.scaleDown, child: Text(t('backup.replace'))),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
