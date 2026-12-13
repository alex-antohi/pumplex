import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dates.dart';
import 'game/content.dart';
import 'game/chalk.dart';
import 'game/exercises.dart';
import 'game/forge.dart';
import 'game/model.dart';
import 'game/plan.dart';
import 'game/rules.dart';
import 'i18n.dart' show I18n;
import 'labels.dart' show planDayLabel, planKindLabel;
import 'sound.dart';

/// Everything the app remembers, on the phone only (shared_preferences).
/// The keys and formats are in lib/game/model.dart (docs/data-schema.md).
class LogStore extends ChangeNotifier {
  LogStore(this._prefs, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now {
    _dropOldWorkoutKeysWhenDone();
    _load();
    _migrateIds();
    _freezeStreakXp();
    _freezeOldWorkouts();
    _migrateSessions();
    _pruneMade(); // a record with no Today place and no sets is not kept
    removedKeys.forEach(_prefs.remove);
    Sfx.load(_prefs); // the SOUND switch (D188)
  }

  static const _profileKey = 'profile_v1';
  static const _bodyKey = 'body_history_v1';

  /// The old sessions (before D150): a map date -> session, one per day.
  /// Read once by [_migrateSessions], then deleted.
  static const _sessionsKey = 'sessions_v3';

  /// The finished sessions (D150, docs/data-schema.md §7.2): a list of
  /// session records, oldest start first. A day can have several.
  static const sessionsKey = 'sessions_v4';

  /// The open session (the workout running now), or missing: STARTED is
  /// "this key exists" (D150). Its cards and set order are in it.
  static const openSessionKey = 'open_session_v1';

  /// The moves picked on HOME before the first set (D152):
  /// `{"exercises": [ids]}`, no date. No session is open for them.
  static const pickedMovesKey = 'picked_moves_v1';

  /// Written once by [_migrateSessions]: the old texts of the keys it replaces.
  static const sessionsBackupKey = 'sessions_by_day_v0_backup';
  static const _xpKey = 'xp_events_v1';
  static const _favoritesKey = 'favorites_v1';

  /// "My gear" (D89): the lifter's adds to and removes from the class gear
  /// ([MyGear]). In the backup; an old save has none.
  static const myGearKey = 'my_gear_v1';

  /// Copy of the sessions as they were before the old exercise lists were
  /// dropped (D54), kept on the phone.
  static const oldExercisesBackupKey = 'old_exercises_v0_backup';

  /// Keys of removed features, deleted on start: achievements (D35; the XP
  /// they gave stays as saved `achievement` XP events), gear (D38), chaos
  /// mode (D39), cel shader (D40) and sound (D41).
  static const removedKeys = ['achievements_v1', 'gear_v1', 'chaos', 'cel', 'sound'];

  /// Set once the streak bonus of every session is saved as XP events (D34).
  static const streakFrozenKey = 'streak_xp_frozen_v1';

  /// Copy of the profile and sessions as they were before the class id
  /// migration (D31) and the area id migration (D36), kept on the phone.
  static const classIdBackupKey = 'class_ids_v0_backup';
  static const areaIdBackupKey = 'area_ids_v0_backup';

  /// Keys of the old app (deleted by the one-time migration).
  static const oldKeys = ['sessions_v2', 'logs_v2', 'swaps_v2', 'session_started_ms'];
  static const oldKeyPrefix = 'snooze2_';

  static bool _isOldKey(String k) => oldKeys.contains(k) || k.startsWith(oldKeyPrefix);

  final SharedPreferences _prefs;
  final DateTime Function() _clock;

  Profile? _profile;
  final List<BodyChange> _body = [];

  /// The finished sessions, by id (a session from before D150: its date).
  final Map<String, Session> _sessions = {};

  /// The open card of HOME (D422): a draft workout in memory (no sets), or,
  /// from its first set, the open session. Null: not built yet ([_shown]).
  /// Every change goes through [_put].
  Session? _card;

  /// The ladder row the draft was built from; null: the opening order (D375).
  String? _rowKey;

  /// The open session (STARTED: the card has a set, D374), or null.
  Session? get _open => (_card?.totalSets ?? 0) > 0 ? _card : null;

  /// The moves picked on HOME (D152).
  final List<String> _pickedMoves = [];

  /// True while the sessions are still the old date map ([_sessionsKey]),
  /// before [_migrateSessions]: the old one-time steps save that map.
  bool _dayMap = false;
  final List<XpEvent> _events = [];
  final Set<String> _favorites = {};
  MyGear _gear = MyGear.none;

  dynamic _json(String key, Object fallback) {
    final raw = _prefs.getString(key);
    return raw == null ? fallback : jsonDecode(raw);
  }

  /// A list of UI data: a broken value is an empty list.
  List<Object?> _uiList(String key) {
    try {
      final v = _json(key, const []);
      return v is List ? v : const [];
    } on FormatException {
      return const [];
    }
  }

  /// One-time: saved data with old class ids (speedy, rogue, warrior, mage;
  /// D31) or old area ids (beach, castle, summit; D36) is written back with
  /// the design ids. _load already maps the ids; this keeps a copy of the
  /// old text first, then saves the new text.
  void _migrateIds() {
    final rawProfile = _prefs.getString(_profileKey) ?? '';
    final rawSessions = _prefs.getString(_sessionsKey) ?? '';
    bool has(RegExp old) => old.hasMatch(rawProfile) || old.hasMatch(rawSessions);
    final oldClass = has(RegExp('"(${oldClassIds.keys.join('|')})[".]'));
    final oldArea = has(RegExp('"areaId": ?"(${oldAreaIds.keys.join('|')})"'));
    if (!oldClass && !oldArea) return;
    final copy = jsonEncode({'profile': rawProfile, 'sessions': rawSessions});
    for (final (old, key) in [(oldClass, classIdBackupKey), (oldArea, areaIdBackupKey)]) {
      if (old && !_prefs.containsKey(key)) _prefs.setString(key, copy);
    }
    if (_profile != null) _prefs.setString(_profileKey, jsonEncode(_profile!.toJson()));
    _saveSessions();
  }

  /// One-time (D34): the streak is gone. The streak bonus each session had
  /// is saved as a `streak` XP event, so no one loses XP.
  void _freezeStreakXp() {
    if (_prefs.getBool(streakFrozenKey) ?? false) return;
    final known = {for (final e in _events) if (e.source == 'streak') e.ref};
    _events.addAll(_oldStreakEvents(_rawSessions()).where((e) => !known.contains(e.ref)));
    _saveEvents();
    _prefs.setBool(streakFrozenKey, true);
  }

  /// The saved sessions with the old fields the parsed model no longer has
  /// (each exercise's target), for the one-time XP freezes.
  List<_RawSession> _rawSessions() => [
        for (final e in (_json(_sessionsKey, const {}) as Map).entries)
          if (e.value is Map)
            (
              date: e.key as String,
              difficultyId: (e.value as Map)['difficultyId'] as String? ?? '',
              legacy: (e.value as Map)['legacy'] as bool? ?? false,
              lastMarkAt: (e.value as Map)['lastMarkAt'] as String?,
              exercises: [
                for (final x in (e.value as Map)['exercises'] as List? ?? const [])
                  if (x is Map && x['exerciseId'] is String)
                    (
                      id: newExerciseId(x['exerciseId'] as String),
                      target: (x['targetSets'] as num?)?.toInt() ?? 0,
                      sets: (x['sets'] as num?)?.toInt() ?? 0,
                    ),
              ],
            ),
      ];

  /// One-time (D54): sessions from before the exercise list use the old
  /// class-pool ids (`paladin.squat`). Their exercise lists are dropped;
  /// each training day stays in history as a legacy day, and its XP (sets
  /// by the old target rules, and the first-set bonus) is saved as a
  /// `workout` XP event, so no one loses XP.
  void _freezeOldWorkouts() {
    final old = _rawSessions().where((s) => !s.legacy && s.exercises.any((e) => e.id.contains('.'))).toList();
    if (old.isEmpty) return;
    if (!_prefs.containsKey(oldExercisesBackupKey)) {
      _prefs.setString(oldExercisesBackupKey, _prefs.getString(_sessionsKey) ?? '');
    }
    final known = {for (final e in _events) if (e.source == 'workout') e.ref};
    for (final s in old) {
      final had = _sessions[s.date]!;
      final sets = s.exercises.fold(0, (a, e) => a + e.sets);
      if (sets == 0) {
        _sessions.remove(s.date);
        continue;
      }
      final d = difficultyIndex(s.difficultyId);
      var xp = 0;
      for (final e in s.exercises) {
        for (var n = 1; n <= e.sets; n++) {
          xp += oldSetXp(setNumber: n, target: e.target, difficulty: d, critical: isCritical(s.date, e.id, n)).round();
        }
      }
      if (!known.contains(s.date)) {
        _events.add(XpEvent(
          at: s.lastMarkAt ?? '${s.date}T00:00:00',
          source: 'workout',
          amount: xp + xpFirstSetOfSession,
          ref: s.date,
        ));
      }
      _sessions[s.date] = Session(
        date: s.date,
        classId: had.classId,
        difficultyId: had.difficultyId,
        areaId: had.areaId,
        firstMarkAt: had.firstMarkAt,
        lastMarkAt: had.lastMarkAt,
        legacy: true,
      );
    }
    _saveEvents();
    _saveSessions();
  }

  /// The streak bonus of each session, by the rules before D34: a week with
  /// N training days (N by difficulty: 2, 2, 2, 3, 3, 4) is a streak week; a
  /// session gets +5% set XP per streak week in a row before its week, at
  /// most +25%, rounded set by set.
  static List<XpEvent> _oldStreakEvents(List<_RawSession> all) {
    const streakN = [2, 2, 2, 3, 3, 4];
    String weekOf(String date) {
      final d = parseDateKey(date);
      return dateKey(addDays(d, 1 - d.weekday));
    }

    String before(String w) => dateKey(addDays(parseDateKey(w), -7));
    final played = all.where((s) => !s.legacy && s.exercises.any((e) => e.sets > 0)).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final weeks = <String, ({int days, int n})>{};
    for (final s in played) {
      final w = weekOf(s.date);
      weeks[w] = (days: (weeks[w]?.days ?? 0) + 1, n: streakN[difficultyIndex(s.difficultyId).clamp(0, 5)]);
    }
    bool met(String w) => (weeks[w]?.days ?? 0) >= (weeks[w]?.n ?? 999);
    final out = <XpEvent>[];
    for (final s in played) {
      var run = 0;
      for (var w = before(weekOf(s.date)); met(w); w = before(w)) {
        run++;
      }
      if (run == 0) continue;
      final mult = 1 + min(0.25, 0.05 * run);
      final d = difficultyIndex(s.difficultyId);
      var bonus = 0;
      for (final e in s.exercises) {
        for (var n = 1; n <= e.sets; n++) {
          final xp = oldSetXp(setNumber: n, target: e.target, difficulty: d, critical: isCritical(s.date, e.id, n));
          bonus += (xp * mult).round() - xp.round();
        }
      }
      if (bonus > 0) out.add(XpEvent(at: s.lastMarkAt ?? '${s.date}T00:00:00', source: 'streak', amount: bonus, ref: s.date));
    }
    return out;
  }

  void _load() {
    final p = _json(_profileKey, const {}) as Map;
    _profile = p.isEmpty ? null : Profile.fromJson(Map<String, dynamic>.from(p));
    _body
      ..clear()
      ..addAll([
        for (final b in _json(_bodyKey, const []) as List) BodyChange.fromJson(Map<String, dynamic>.from(b as Map)),
      ]);
    _dayMap = _prefs.containsKey(_sessionsKey) && !_prefs.containsKey(sessionsKey);
    _sessions.clear();
    _card = null;
    _rowKey = null;
    _planned.clear();
    _pickedMoves.clear();
    if (_dayMap) {
      for (final e in (_json(_sessionsKey, const {}) as Map).entries) {
        // old ids of merged exercises (D90)
        _sessions[e.key as String] = Session.fromJson(e.key as String, Map<String, dynamic>.from(e.value as Map))
            .withExerciseIds(exerciseCatalog.resolveId);
      }
    } else {
      for (final j in _json(sessionsKey, const []) as List) {
        final s = Session.fromRecord(Map<String, dynamic>.from(j as Map)).withExerciseIds(exerciseCatalog.resolveId);
        _sessions[s.id] = s;
      }
      try {
        final j = _json(openSessionKey, const {});
        if (j is Map && j['day'] is String) {
          final s = Session.fromRecord(Map<String, dynamic>.from(j)).withExerciseIds(exerciseCatalog.resolveId);
          _card = s.copyWith(
            moves: {for (final id in s.moves) exerciseCatalog.resolveId(id)}.toList(),
            setOrder: [for (final id in s.setOrder) exerciseCatalog.resolveId(id)],
          );
        }
      } on FormatException {
        // A broken value: no open session.
      }
      // The app died between the two writes of FINISH (§7.2): the session
      // is already a past one, so the open key goes; no set counts twice.
      // An open session with no set (before D374) is not one any more.
      if (_card != null && (_card!.totalSets == 0 || _sessions.containsKey(_card!.id))) {
        _card = null;
        _prefs.remove(openSessionKey);
      }
      try {
        final j = _json(pickedMovesKey, const {});
        if (j is Map && j['exercises'] is List) {
          _pickedMoves.addAll({for (final id in j['exercises'] as List) if (id is String) exerciseCatalog.resolveId(id)});
        }
      } on FormatException {
        // A broken value: nothing picked.
      }
    }
    _events
      ..clear()
      ..addAll([
        for (final e in _json(_xpKey, const []) as List) XpEvent.fromJson(Map<String, dynamic>.from(e as Map)),
      ]);
    _favorites
      ..clear()
      ..addAll([for (final id in _json(_favoritesKey, const []) as List) if (id is String) exerciseCatalog.resolveId(id)]);
    try {
      _gear = MyGear.fromJson(_json(myGearKey, const {}));
    } on FormatException {
      _gear = MyGear.none; // a broken value: the class gear only
    }
    _picked.clear();
    final forgedJson = _uiList(forgedKey);
    _forged
      ..clear()
      ..addAll([
        for (final j in forgedJson)
          if (j is Map && j['id'] is String) ForgedMove.fromJson(Map<String, dynamic>.from(j)),
      ]);
    // An older entry kept an English name: keep only the words (the name
    // is composed in the current language), once.
    if (forgedJson.any((j) => j is Map && j.containsKey('name'))) {
      _prefs.setString(forgedKey, jsonEncode([for (final f in _forged) f.toJson()]));
    }
    exerciseCatalog = catalogWithForged(exerciseCatalog, _forged);
    _made
      ..clear()
      ..addAll([for (final j in _uiList(madeKey)) ?MadeVariant.tryParse(j)]);
    _applyMade();
    try {
      final raw = _json(pickedVariantsKey, const {});
      if (raw is Map) {
        for (final e in raw.entries) {
          if (e.key is String && e.value is List) {
            // An old card key goes to the card that took it over (B1); its
            // picks join the ones already there.
            final key = exerciseCatalog.resolveKey(e.key as String);
            _picked[key] = [
              for (final id in {
                ...?_picked[key],
                for (final id in e.value as List) if (id is String) exerciseCatalog.resolveId(id),
              })
                id,
            ].take(_pickedPerCard).toList();
          }
        }
      }
    } on FormatException {
      // A broken value is only UI state: start without picks.
    }
    _loadPlan();
  }

  String get _now => isoNow(_clock());
  String get _today => dateKey(_clock());

  /// Today's date key (yyyy-MM-dd), by the store's clock.
  String get today => _today;

  /// Old sessions as saved before D150: date -> session.
  static Map<String, Object?> _sessionsJson(Iterable<Session> sessions) =>
      {for (final s in sessions) s.date: s.toDayJson()};

  /// Sessions in their saved order: the oldest start first.
  static List<Session> _byStart(Iterable<Session> sessions) => sessions.toList()
    ..sort((a, b) {
      final c = a.date.compareTo(b.date);
      if (c != 0) return c;
      final t = (a.startedAt ?? '').compareTo(b.startedAt ?? '');
      return t != 0 ? t : a.id.compareTo(b.id);
    });

  static List<Object?> _recordsJson(Iterable<Session> sessions) => [for (final s in _byStart(sessions)) s.toJson()];

  void _saveSessions() => _dayMap
      ? _prefs.setString(_sessionsKey, jsonEncode(_sessionsJson(_sessions.values)))
      : _prefs.setString(sessionsKey, jsonEncode(_recordsJson(_sessions.values)));
  /// The open session is saved from its first set (D374). A draft is not:
  /// only the picks of a one-off card stay on the phone (D429).
  void _saveCard() {
    final s = _card;
    if (s != null && s.totalSets > 0) {
      _prefs.setString(openSessionKey, jsonEncode(s.toJson()));
      return;
    }
    _prefs.remove(openSessionKey);
    if (s?.from?.kind == 'picked') {
      _pickedMoves
        ..clear()
        ..addAll(s!.moves);
      _savePicked();
    }
  }
  void _savePicked() => _pickedMoves.isEmpty
      ? _prefs.remove(pickedMovesKey)
      : _prefs.setString(pickedMovesKey, jsonEncode({'exercises': _pickedMoves}));
  void _saveEvents() => _prefs.setString(_xpKey, jsonEncode([for (final e in _events) e.toJson()]));

  // ---------------------------------------------- sessions by day -> sessions

  /// The keys that held the workout before D150 (docs/data-schema.md §7.5).
  static const _oldWorkoutKeys = [_sessionsKey, todayKey, oldTodayKey, endedKey, questDaysKey, questDoneKey];

  /// A start after a run of [_migrateSessions] that died in its last step
  /// (`sessions_v4` is there): only the old keys that are left go.
  void _dropOldWorkoutKeysWhenDone() {
    if (!_prefs.containsKey(sessionsKey)) return;
    for (final k in _oldWorkoutKeys) {
      if (_prefs.containsKey(k)) _prefs.remove(k);
    }
  }

  /// One time (D150, docs/data-schema.md §7.5): the date map becomes a list
  /// of sessions with ids; the Today of the day of the update becomes the
  /// open session or the picked moves. Runs after the older one-time steps,
  /// which work on the date map. Safe to run twice: it reads only the old
  /// keys and today's date, and writes `sessions_v4` before it deletes them.
  /// [backup] false (a loaded backup file): no backup key.
  void _migrateSessions({bool backup = true}) {
    if (_prefs.containsKey(sessionsKey) || !_oldWorkoutKeys.any(_prefs.containsKey)) return;
    // 1. The old texts, once.
    if (backup && !_prefs.containsKey(sessionsBackupKey)) {
      _prefs.setString(sessionsBackupKey, jsonEncode({
        for (final k in [_sessionsKey, todayKey, endedKey, questDaysKey, questDoneKey]) k: _prefs.getString(k),
      }));
    }
    // 2. The date map (read by _load, ids already mapped). The plan day of each date.
    final questDays = <String, String>{};
    try {
      final j = _json(questDaysKey, const {});
      if (j is Map) {
        for (final e in j.entries) {
          if (e.key is String && e.value is String) questDays[e.key as String] = e.value as String;
        }
      }
    } on FormatException {
      // A broken value: no plan day history.
    }
    // 3. Today's list as the old todayIds gave it.
    _loadToday();
    final day = _today;
    final todayEntry = _sessions[day];
    final ended = _readEnded();
    final endedIds = ended.date == day ? ended.ids : const <String>{};
    final list = <String>[if (_todayDate == day) ..._todaySaved];
    for (final e in todayEntry == null || todayEntry.legacy ? const <SessionExercise>[] : todayEntry.exercises) {
      if (e.sets > 0 && !list.contains(e.exerciseId) && !endedIds.contains(e.exerciseId)) list.add(e.exerciseId);
    }
    list.removeWhere((id) => !exerciseCatalog.byId.containsKey(id));
    // 4. One session per date.
    final refs = {for (final e in _events) e.ref};
    final out = <String, Session>{};
    for (final s in _sessions.values) {
      if (!s.legacy && s.totalSets == 0 && !refs.contains(s.date)) continue;
      out[s.date] = Session(
        id: s.date,
        date: s.date,
        classId: s.classId,
        difficultyId: s.difficultyId,
        areaId: s.areaId,
        firstMarkAt: s.firstMarkAt,
        lastMarkAt: s.lastMarkAt,
        legacy: s.legacy,
        exercises: s.exercises,
        startedAt: s.firstMarkAt,
        endedAt: s.lastMarkAt ?? s.firstMarkAt ?? '${s.date}T23:59:59',
        from: questDays[s.date] == null ? null : SessionFrom.plan(questDays[s.date]!),
      );
    }
    // 5. The day of the update.
    Session? open;
    final picked = <String>[];
    final todayDone = out[day];
    if (list.isNotEmpty && todayDone != null && !todayDone.legacy && todayDone.totalSets > 0) {
      // In a workout with sets: it stays open with its sets (and all the
      // sets of the day when one was finished earlier, Q43).
      final moves = <String>[
        for (final e in todayDone.exercises)
          if (e.sets > 0 && endedIds.contains(e.exerciseId) && exerciseCatalog.byId.containsKey(e.exerciseId)) e.exerciseId,
      ];
      for (final id in list) {
        if (!moves.contains(id)) moves.add(id);
      }
      open = Session(
        id: day,
        date: day,
        classId: todayDone.classId,
        difficultyId: todayDone.difficultyId,
        areaId: todayDone.areaId,
        firstMarkAt: todayDone.firstMarkAt,
        lastMarkAt: todayDone.lastMarkAt,
        exercises: todayDone.exercises,
        startedAt: todayDone.firstMarkAt,
        from: todayDone.from,
        moves: moves,
        setOrder: [
          for (final e in todayDone.exercises)
            for (var k = 0; k < e.sets; k++) e.exerciseId,
        ],
      );
      out.remove(day);
    } else if (list.isNotEmpty) {
      // Cards and no set: picked, unless it is the plan day as it is.
      final q = questDays[day] == null ? null : _plan?.dayById(questDays[day]!);
      if (q == null || !listEquals(list, questTemplate(q))) picked.addAll(list);
    }
    // 6. Write: the open session and the picked moves, then the sessions.
    // (An open session or picked moves already saved in the new keys stay.)
    if (_open == null && open != null && open.totalSets > 0) {
      _card = open;
      _saveCard();
    }
    if (_pickedMoves.isEmpty && picked.isNotEmpty) {
      _pickedMoves.addAll(picked);
      _savePicked();
    }
    _sessions
      ..clear()
      ..addAll(out);
    _dayMap = false;
    _saveSessions();
    // 7. The old keys go.
    for (final k in _oldWorkoutKeys) {
      _prefs.remove(k);
    }
    _todayDate = null;
    _todaySaved.clear();
  }

  // ------------------------------------------------------------- old data

  /// True while the old app's data is still on the phone (before the
  /// one-time migration, docs/data-schema.md §5).
  bool get hasOldData => _prefs.getKeys().any(_isOldKey);

  /// Old workout days still waiting for the migration (for the screen text).
  int get oldWorkoutCount => _oldWorkoutDates(_json('sessions_v2', const []) as List).length;

  /// Step 1 of the migration: the old data as a version-2 backup file,
  /// with every old key (extra keys under `raw`).
  String oldBackupJson() => const JsonEncoder.withIndent(' ').convert({
        'app': 'pumplex',
        'version': 2,
        'sessions': _json('sessions_v2', const []),
        'logs': _json('logs_v2', const {}),
        'swaps': _json('swaps_v2', const {}),
        'raw': {
          for (final k in _prefs.getKeys())
            if (_isOldKey(k)) k: _prefs.get(k),
        },
      });

  /// Dates of old workout days (rest days dropped, one per date).
  static Set<String> _oldWorkoutDates(List raw) => {
        for (final s in raw)
          if (s is Map && s['rested'] != true && s['date'] is String) s['date'] as String,
      };

  /// Old sessions -> legacy sessions + one legacy XP event each.
  static (List<Session>, List<XpEvent>) _convertOld(List raw) {
    String? iso(Object? ms) => ms is num ? isoNow(DateTime.fromMillisecondsSinceEpoch(ms.toInt())) : null;
    final byDate = <String, Session>{};
    for (final s in raw) {
      if (s is! Map || s['rested'] == true || s['date'] is! String) continue;
      final date = s['date'] as String;
      final had = byDate[date];
      byDate[date] = Session(
        date: date,
        classId: '',
        difficultyId: '',
        areaId: '',
        legacy: true,
        firstMarkAt: had?.firstMarkAt ?? iso(s['startMs']),
        lastMarkAt: iso(s['endMs']) ?? had?.lastMarkAt,
      );
    }
    final sessions = byDate.values.toList()..sort((a, b) => a.date.compareTo(b.date));
    return (
      sessions,
      [
        for (final s in sessions)
          XpEvent(at: '${s.date}T00:00:00', source: 'legacy', amount: xpPerLegacySession, ref: s.date),
      ],
    );
  }

  /// Steps 2-5 of the migration. Call it only after the backup file from
  /// [oldBackupJson] was saved.
  Future<void> migrateOld() async {
    final (legacy, events) = _convertOld(_json('sessions_v2', const []) as List);
    for (final s in legacy) {
      _sessions.putIfAbsent(
          s.id, () => _dayMap ? s : s.copyWith(endedAt: s.lastMarkAt ?? s.firstMarkAt ?? '${s.date}T23:59:59', open: false));
    }
    final known = {for (final e in _events) if (e.source == 'legacy') e.ref};
    _events.addAll(events.where((e) => !known.contains(e.ref)));
    _saveSessions();
    _saveEvents();
    for (final k in _prefs.getKeys().toList()) {
      if (_isOldKey(k)) await _prefs.remove(k);
    }
    notifyListeners();
  }

  // -------------------------------------------------------------- profile

  /// Null until the initial setup is done.
  Profile? get profile => _profile;

  GameClass get gameClass => classById(_profile?.classId);
  int get difficulty => difficultyIndex(_profile?.difficultyId);

  /// Every saved body change, oldest first (for charts later).
  List<BodyChange> get bodyHistory => List.unmodifiable(_body);

  /// Saves the setup. A changed body goes into [bodyHistory].
  ///
  /// Class, difficulty and area can change any time (XP does not depend on
  /// them, D406). Each session keeps the ones it was made with; the open one
  /// takes a new area (D64). It is never deleted.
  void setProfile(Profile p) {
    final first = _profile;
    // The editor's draft does not know the ink: keep the saved one.
    final saved = p.copyWith(
        createdAt: first?.createdAt.isNotEmpty == true ? first!.createdAt : _now,
        ink: first != null && p.ink == 'natural' ? first.ink : p.ink);
    _profile = saved;
    _prefs.setString(_profileKey, jsonEncode(saved.toJson()));
    if (_body.isEmpty || !_body.last.character.sameBody(p.character)) {
      _body.add(BodyChange(at: _now, character: p.character));
      _prefs.setString(_bodyKey, jsonEncode([for (final b in _body) b.toJson()]));
    }
    // The area is only the look and the marks (no XP): a change shows on the
    // workout at once, also after sets (D64). A draft takes the profile's
    // class, mode and area at its first set ([_stamp]).
    final t = _open;
    if (t != null && t.areaId != p.areaId) _put(t.copyWith(areaId: p.areaId));
    notifyListeners();
  }

  /// The mark colour (D110): only an open one. A saved ink stays if the
  /// level later drops.
  void setInk(String id) {
    final p = _profile;
    if (p == null || p.ink == id || !inkOpen(id, levelFor(totalXp).level)) return;
    _profile = p.copyWith(ink: id);
    _prefs.setString(_profileKey, jsonEncode(_profile!.toJson()));
    notifyListeners();
  }

  // --------------------------------------------------- favorites and picks

  /// Favorite exercises (D53, D72): the star saves the exact exercise (the
  /// variant), not the card.
  Set<String> get favorites => Set.unmodifiable(_favorites);

  bool isFavorite(String exerciseId) => _favorites.contains(exerciseId);

  void toggleFavorite(String exerciseId) {
    if (!_favorites.remove(exerciseId)) _favorites.add(exerciseId);
    _prefs.setString(_favoritesKey, jsonEncode(_favorites.toList()));
    notifyListeners();
  }

  /// A favorite saved as a card (`move:<name>`, D55, before D72) becomes the
  /// exercise picked on that card last, else its rack default (R1).
  void _favoritesToVariants() {
    final moved = {
      for (final f in _favorites)
        if (exerciseCatalog.byId.containsKey(f) || exerciseCatalog.byKey[exerciseCatalog.resolveKey(f)] == null)
          f
        else
          (_picked[exerciseCatalog.resolveKey(f)]?.firstOrNull ??
              rackDefault(exerciseCatalog.byKey[exerciseCatalog.resolveKey(f)]!, litTools).id),
    };
    if (moved.length == _favorites.length && moved.containsAll(_favorites)) return;
    _favorites
      ..clear()
      ..addAll(moved);
    _prefs.setString(_favoritesKey, jsonEncode(_favorites.toList()));
  }

  /// The exercises picked on each card, the last one first: group key ->
  /// ids. Kept on the phone, so the exercise picked is still there after
  /// leaving the workout or the app. UI state only: not in the backup.
  static const pickedVariantsKey = 'workout_variants_v1';
  final Map<String, List<String>> _picked = {};

  /// How many picks a card remembers.
  static const _pickedPerCard = 8;

  /// The exercise to show for card [g] (one of its exercises that pass the
  /// filters): the one picked last that passes, else the one used last
  /// today, else the rack default (R1 of the variation fixes). A favorite
  /// does not count any more (D190: the star is gone, its data stays).
  CatalogExercise variantFor(ExerciseGroup g) {
    final ids = {for (final v in g.variants) v.id};
    final picked = _picked[g.key]?.where(ids.contains).firstOrNull;
    if (picked != null) return exerciseCatalog.byId[picked]!;
    final used = _open?.exercises.lastWhere((e) => ids.contains(e.exerciseId) && e.sets > 0,
        orElse: () => const SessionExercise(exerciseId: ''));
    if (used != null && used.exerciseId.isNotEmpty) return exerciseCatalog.byId[used.exerciseId]!;
    return rackDefault(g, litTools);
  }

  /// A modifier chip picked exercise [id] on its card.
  void pickVariant(String id) {
    _remember(id);
    notifyListeners();
  }

  /// Exercise [id] is the one picked last on its move ([variantFor]).
  void _remember(String id) {
    final key = exerciseCatalog.groupKeyOf(id);
    _picked[key] = [id, ...?_picked[key]?.where((p) => p != id)].take(_pickedPerCard).toList();
    _prefs.setString(pickedVariantsKey, jsonEncode(_picked));
  }

  // ------------------------------------------------------- my gear (D89)

  /// The lifter's own changes to the class gear.
  MyGear get myGear => _gear;

  /// The lit tools (D89): the class gear, Bodyweight, the lifter's adds,
  /// minus their removes. The class's tools first. A hint, never a filter.
  List<String> get litTools => _gear.lit(gameClass.id);

  /// A long-press on [tool] in the gear rack: a lit tool goes out, a dim one is lit.
  void toggleGear(String tool) {
    _gear = _gear.toggle(gameClass.id, tool);
    _prefs.setString(myGearKey, jsonEncode(_gear.toJson()));
    notifyListeners();
  }

  /// Variation [e] fits my gear: the class mark (D89). No XP effect.
  bool fitsMyGear(CatalogExercise e) => fitsGear(e, litTools);

  /// The CHALK cards for [line] (D89): every card (no lift is hidden),
  /// the cards of my gear first (by gear), my-gear variations first in a card.
  List<ExerciseGroup> chalkCards(Iterable<String> line) => ChalkIndex.of(exerciseCatalog).search(line, lit: litTools);

  /// The first 5 move words of OR SAY THE MOVE (D89): the class's.
  List<String> get topMoves => classMoves[gameClass.id] ?? const [];

  /// The workout card picked last (its exercise id: one card per Today
  /// exercise, D82; an old group key just shows the first card), kept on the phone so it is
  /// still there after leaving the workout or the app (D75). UI state only:
  /// not in the backup.
  static const pickedCardKey = 'workout_card_v1';
  /// Counts [setPickedCard]: did CHALK pick a card while it was open?
  int cardPicks = 0;

  String? get pickedCard {
    final id = _prefs.getString(pickedCardKey);
    return id == null ? null : exerciseCatalog.resolveId(id); // an old id of a merged exercise (D90)
  }
  void setPickedCard(String key) {
    cardPicks++;
    if (key != _preview) _preview = null; // leaving the preview drops it (D82)
    if (_prefs.getString(pickedCardKey) != key) _prefs.setString(pickedCardKey, key);
  }

  /// The CHALK picker's two folds, open or closed: `{"vibe":bool,"move":bool}`.
  /// Null until the lifter taps a header; then it wins over the difficulty
  /// default. UI state only: not in the backup.
  static const chalkFoldsKey = 'chalk_folds_v1';
  ({bool vibe, bool move})? get chalkFolds {
    final raw = _prefs.getString(chalkFoldsKey);
    if (raw == null) return null;
    try {
      final j = jsonDecode(raw);
      if (j is Map && j['vibe'] is bool && j['move'] is bool) return (vibe: j['vibe'] as bool, move: j['move'] as bool);
    } catch (_) {}
    return null;
  }

  void setChalkFolds({required bool vibe, required bool move}) =>
      _prefs.setString(chalkFoldsKey, jsonEncode({'vibe': vibe, 'move': move}));

  /// The move ids the lifter removed from the CHALK move tiles (a JSON list).
  /// Empty until a tile is removed. UI state only: not in the backup.
  static const chalkHiddenMovesKey = 'chalk_hidden_moves_v1';
  Set<String> get chalkHiddenMoves {
    final raw = _prefs.getString(chalkHiddenMovesKey);
    if (raw == null) return const {};
    try {
      final j = jsonDecode(raw);
      if (j is List) return {for (final e in j) if (e is String) e};
    } catch (_) {}
    return const {};
  }

  void setChalkHiddenMoves(Set<String> ids) => _prefs.setString(chalkHiddenMovesKey, jsonEncode(ids.toList()..sort()));


  /// FOCUS (D170, D178): the body parts (ids of [bodyParts]) and WHOLE BODY
  /// words ([chalkWholeBodyIds]) the lifter trains,
  /// one value for the whole app, not per day. Empty: all six parts. Kept
  /// on the phone only: not in the backup.
  static const planFocusKey = 'plan_focus_v1';
  static final _focusIds = [for (final b in bodyParts) b.id, ...chalkWholeBodyIds];
  Set<String> get planFocus {
    final raw = _prefs.getString(planFocusKey);
    if (raw == null) return const {};
    try {
      final j = jsonDecode(raw);
      if (j is List) return {for (final e in j) if (e is String && _focusIds.contains(e)) e};
    } catch (_) {}
    return const {};
  }

  void setPlanFocus(Set<String> parts) {
    final ids = [for (final id in _focusIds) if (parts.contains(id)) id];
    if (ids.isEmpty) {
      _prefs.remove(planFocusKey);
    } else {
      _prefs.setString(planFocusKey, jsonEncode(ids));
    }
    notifyListeners();
  }

  /// The CHALK line (D72): the words picked in the search, one per row
  /// (`<row>.<id>`, lib/game/chalk.dart). While it has words, the cards are
  /// the search results over ALL exercises (no class, no filters). In
  /// memory only.
  final Set<String> _chalk = {};
  Set<String> get chalk => Set.unmodifiable(_chalk);

  void setChalk(Set<String> line) {
    _chalk
      ..clear()
      ..addAll(line);
    notifyListeners();
  }

  /// The forged moves (D72, lib/game/forge.dart), kept on the phone. UI
  /// data: not in the backup file yet (still open, HANDOFF.md).
  static const forgedKey = 'custom_exercises_v1';
  final List<ForgedMove> _forged = [];
  List<ForgedMove> get forged => List.unmodifiable(_forged);

  /// Forge a move from the chalk [words]: it joins the exercise list, and
  /// the workout shows it (the chalk line becomes its words).
  /// A [typed] move word (D83) takes the place of the MOVE word.
  /// [toToday] false (CHALK for a plan day): the move does not join Today.
  ForgedMove forge(Set<String> words, String muscle, String? nickname, {String? typed, bool toToday = true}) {
    var n = _forged.length + 1;
    while (exerciseCatalog.byId.containsKey('custom_$n')) {
      n++;
    }
    final own = cleanTyped(typed);
    final move = ForgedMove(
      id: 'custom_$n',
      words: own == null ? words : {for (final w in words) if (!w.startsWith('move.')) w},
      muscle: muscle,
      nickname: nickname,
      typed: own,
    );
    _forged.add(move);
    _saveForged();
    _chalk
      ..clear()
      ..addAll(ChalkIndex.of(exerciseCatalog).words[move.id] ?? const {});
    // FORGE IT adds it to the card as CHALK's "+" does (D79), so a waiting
    // SWAP takes it; a plan day's CHALK picks it itself.
    if (toToday) {
      addToToday(move.id);
    } else {
      notifyListeners();
    }
    return move;
  }

  /// Saves the forged moves and puts them in the exercise list again.
  void _saveForged() {
    _prefs.setString(forgedKey, jsonEncode([for (final f in _forged) f.toJson()]));
    exerciseCatalog = catalogWithForged(exerciseCatalog, _forged);
  }

  /// The forged move [id], or null.
  ForgedMove? forgedById(String id) => _forged.where((f) => f.id == id).firstOrNull;

  /// SAVE on the FORGE card in edit mode (D78): forged move [id] gets new
  /// words, muscle, nickname and typed word. Its id stays, so its sets,
  /// XP and Today place stay.
  void editForged(String id, Set<String> words, String muscle, String? nickname, {String? typed}) {
    final i = _forged.indexWhere((f) => f.id == id);
    if (i < 0) return;
    final own = cleanTyped(typed);
    _forged[i] = ForgedMove(
      id: id,
      words: own == null ? words : {for (final w in words) if (!w.startsWith('move.')) w},
      muscle: muscle,
      nickname: nickname,
      typed: own,
    );
    _saveForged();
    notifyListeners();
  }

  /// All the working sets of exercise [id], in every session (the open one too).
  int allSets(String id) => [..._sessions.values, ?_open]
      .expand((s) => s.exercises)
      .where((e) => e.exerciseId == id)
      .fold(0, (a, e) => a + e.sets);

  /// MELT on the FORGE card in edit mode (D78): forged move [id] is
  /// deleted. It leaves Today, the favorites and the list, and its sets on
  /// every day go too (so does their XP: XP is worked out from the sets).
  void meltForged(String id) {
    if (forgedById(id) == null) return;
    _dropFromCard(id); // the open session's sets of it go too
    // It leaves every plan day, so no day gets a stand-in for it.
    final p = _plan;
    if (p != null && p.days.any((d) => d.exercises?.contains(id) ?? false)) {
      _plan = Plan([
        for (final d in p.days)
          d.exercises == null ? d : d.copyWith(exercises: [for (final x in d.exercises!) if (x != id) x]),
      ]);
      _savePlan();
    }
    if (_pickedMoves.remove(id)) _savePicked();
    if (_favorites.remove(id)) _prefs.setString(_favoritesKey, jsonEncode(_favorites.toList()));
    if (allSets(id) > 0) {
      for (final e in _sessions.entries.toList()) {
        if (e.value.exercises.any((x) => x.exerciseId == id)) {
          _sessions[e.key] = e.value.copyWith(exercises: [
            for (final x in e.value.exercises)
              if (x.exerciseId != id) x,
          ]);
        }
      }
      _saveSessions();
    }
    _forged.removeWhere((f) => f.id == id);
    _saveForged();
    if (pickedCard == id) _prefs.remove(pickedCardKey);
    _dropDraft(); // LAST TIME and the plan day are read again
    notifyListeners();
  }

  // ------------------------------------------ made-up variants (R3)

  /// The made-up variants in use (lib/game/exercises.dart [MadeVariant]),
  /// kept on the phone and in the backup file. A chip picks any combination
  /// of a move's modifiers; one the list lacks is made up from the nearest
  /// real variant, and is only kept here once it is used: it joins Today
  /// ([useVariant]). It leaves with its Today place when it has no sets.
  static const madeKey = 'made_variants_v1';
  final List<MadeVariant> _made = [];
  List<MadeVariant> get madeVariants => List.unmodifiable(_made);

  /// Rebuilds the made-up variants in the exercise list. A record whose id
  /// the real list has now is dropped (the list's exercise wins).
  void _applyMade() {
    final real = ExerciseCatalog([for (final e in exerciseCatalog.all) if (!e.made) e]);
    final before = _made.length;
    _made.removeWhere((m) => real.byId.containsKey(m.id) || real.aliasOf.containsKey(m.id));
    if (_made.length != before) _prefs.setString(madeKey, jsonEncode([for (final m in _made) m.toJson()]));
    exerciseCatalog = catalogWithMade(exerciseCatalog, _made, look: I18n.instance.lookup);
  }

  /// Exercise [e] (real, or made up by a chip) is used: a made-up one is
  /// kept and joins the exercise list. Returns the exercise of the list. No
  /// notify: the caller does it.
  CatalogExercise useVariant(CatalogExercise e) {
    if (e.made && !exerciseCatalog.byId.containsKey(e.id)) {
      _made.add(MadeVariant.of(e));
      _prefs.setString(madeKey, jsonEncode([for (final m in _made) m.toJson()]));
      _applyMade();
    }
    return exerciseCatalog.byId[e.id] ?? e;
  }

  /// Drops the records that are not in Today and have no sets on any day.
  /// True when one went.
  bool _pruneMade() {
    if (_made.isEmpty) return false;
    final live = {
      ...?_card?.moves,
      ...pickedMoves,
      for (final d in _plan?.days ?? const <PlanDay>[]) ...?d.exercises,
    };
    final before = _made.length;
    _made.removeWhere((m) => !live.contains(m.id) && allSets(m.id) == 0);
    if (_made.length == before) return false;
    _prefs.setString(madeKey, jsonEncode([for (final m in _made) m.toJson()]));
    _applyMade();
    return true;
  }

  /// The HARD badge (D89) for exercise [e]: above your mode. For every
  /// lift, of any gear; nothing is hidden or locked.
  bool isHard(CatalogExercise e) => isHardFor(e, difficulty);

  // ---------------------------------------------------------------- today

  /// The old TODAY (before D150): `{"date": "yyyy-MM-dd", "exercises":
  /// [ids]}`. Read once by [_migrateSessions], then deleted. Today's cards
  /// are now the open session's [Session.moves].
  static const todayKey = 'today_v2';

  /// The older Today (card keys), read once and changed to [todayKey].
  static const oldTodayKey = 'today_v1';

  /// The old Today, for [_migrateSessions] only.
  String? _todayDate;
  final List<String> _todaySaved = [];

  void _loadToday() {
    _todayDate = null;
    _todaySaved.clear();
    try {
      final j = _json(todayKey, const {});
      if (j is Map && j['date'] is String && j['exercises'] is List) {
        _todayDate = j['date'] as String;
        // An old id of a merged exercise goes to the one that replaces it (D90).
        _todaySaved.addAll({for (final k in j['exercises'] as List) if (k is String) exerciseCatalog.resolveId(k)});
      }
    } on FormatException {
      // A broken value is only UI data: start with an empty Today.
    }
    if (_prefs.containsKey(oldTodayKey)) _migrateToday();
  }

  /// Once: the old Today held card keys. Each card becomes its variations
  /// with sets on that day, else the one picked on it, else its first one.
  /// The picked card becomes its first variation.
  void _migrateToday() {
    try {
      final j = _json(oldTodayKey, const {});
      if (_todayDate == null && j is Map && j['date'] is String && j['cards'] is List) {
        final date = j['date'] as String, s = _sessions[date];
        final ids = <String>[];
        String? pickedTo;
        final picked = pickedCard;
        for (final k in j['cards'] as List) {
          final g = k is String ? exerciseCatalog.byKey[exerciseCatalog.resolveKey(k)] : null;
          if (g == null) continue;
          final of = {for (final v in g.variants) v.id};
          final done = [
            for (final e in s == null || s.legacy ? const <SessionExercise>[] : s.exercises)
              if (e.sets > 0 && of.contains(e.exerciseId)) e.exerciseId,
          ];
          final add = done.isNotEmpty ? done : [_picked[g.key]?.where(of.contains).firstOrNull ?? rackDefault(g, litTools).id];
          if (k == picked) pickedTo = add.first;
          ids.addAll([for (final id in add) if (!ids.contains(id)) id]);
        }
        _todayDate = date;
        _todaySaved
          ..clear()
          ..addAll(ids);
        _prefs.setString(todayKey, jsonEncode({'date': date, 'exercises': ids}));
        if (pickedTo != null) _prefs.setString(pickedCardKey, pickedTo);
      }
    } on FormatException {
      // A broken old value: nothing to keep.
    }
    _prefs.remove(oldTodayKey);
  }

  /// STARTED (D374): the open card has a set. Nothing else decides it: not
  /// the cards, not the date.
  bool get started => _open != null;

  /// The open session (the workout running now), or null.
  Session? get openSession => _open;

  // ------------------------------------------------- the open card (D422)

  /// The keys of the two rows that are no plan day: LAST TIME, and the
  /// one-off card of the picked moves.
  static const lastKey = 'last', freeKey = 'free';

  /// The card shown: the open session, else the draft (made on first use).
  Session get _shown => _card ??= _draftFor(_rowKey);

  /// The row of the card shown: a plan day id, [lastKey] or [freeKey].
  String get cardKey {
    final from = _shown.from;
    return from?.planDayId ?? (from?.kind == 'last' ? lastKey : freeKey);
  }

  /// The opening order (D375): today's plan day, else LAST TIME (no plan),
  /// else the one-off card (empty with no picks).
  String get _openingKey => nextPlanDay?.id ?? (_plan == null && lastDayQuest != null ? lastKey : freeKey);

  /// A draft of row [key] (null: the opening order). A row that is gone
  /// gives the opening one.
  Session _draftFor(String? key) {
    final k = key ?? _openingKey;
    final day = _plan?.dayById(k);
    final last = k == lastKey ? lastDayQuest : null;
    if (day == null && last == null && k != freeKey) return _draftFor(null);
    final (from, moves) = day != null
        ? (SessionFrom.plan(day.id), questTemplate(day))
        : last != null
            ? (SessionFrom.last(last.id), [for (final m in last.moves) m.id])
            : (const SessionFrom.picked(), pickedMoves);
    return Session(
      id: '',
      date: _today,
      classId: gameClass.id,
      difficultyId: difficulties[difficulty].id,
      areaId: areaById(_profile?.areaId).id,
      from: from,
      moves: moves,
    );
  }

  /// JUST TODAY of + NEW WORKOUT (D388): an empty one-off card; the earlier
  /// picks go. Nothing happens in a workout.
  void newOneOff() {
    if (started) return;
    _pickedMoves.clear();
    _savePicked();
    openCard(freeKey);
  }

  /// PLAN DAY of + NEW WORKOUT (D388): a new empty plan day at the end (a plan
  /// is made when there is none), opened. False when the plan is full or a
  /// workout is open.
  bool addPlanDay() {
    if (started || planFull) return false;
    final d = PlanDay(id: freshPlanDayId(), exercises: const []);
    _plan = Plan([...?_plan?.days, d]);
    _savePlan();
    openCard(d.id);
    return true;
  }

  /// The plan has its [maxPlanDays] days, empty ones too (D390, D426).
  bool get planFull => (_plan?.days.length ?? 0) >= maxPlanDays;

  /// MOVE EARLIER / LATER of the DAY sheet: plan day [id] goes [by] places.
  void moveDay(String id, int by) {
    final days = [...?_plan?.days];
    final i = days.indexWhere((d) => d.id == id), k = i + by;
    if (i < 0 || k < 0 || k >= days.length) return;
    days.insert(k, days.removeAt(i));
    _changeDays(days);
  }

  /// The name of plan day [id] (empty: back to DAY n).
  void renameDay(String id, String name) => _changeDays([
        for (final d in [...?_plan?.days])
          d.id != id ? d : PlanDay(id: d.id, kind: d.kind, name: name.isEmpty ? null : name, exercises: d.exercises),
      ]);

  /// The days change but the card's exercises do not: the card stays on its
  /// day and its draft is kept (the CRITICAL! roll too).
  void _changeDays(List<PlanDay> days) {
    if (!started) _rowKey = cardKey;
    _plan = Plan(days);
    _savePlan();
    notifyListeners();
  }

  /// REMOVE DAY of the DAY sheet; with its last day the plan goes too.
  void removePlanDay(String id) {
    final p = _plan;
    if (p == null) return;
    if (cardKey == id) _rowKey = null;
    setPlan(Plan([for (final d in p.days) if (d.id != id) d]));
  }

  /// BUILD A PLAN (D389): days from my gear and the CHALK focus, built fresh
  /// (D432), opened on day 1.
  void buildFreshPlan() {
    _rowKey = null;
    setPlan(Plan(buildPlan(
        classId: _profile?.classId ?? gameClass.id, difficulty: difficulty, fits: fitsMyGear, focus: planFocus)));
    setPlanAsked();
    if (_plan != null) openCard(_plan!.days.first.id);
  }

  /// A tap on row [key]: its draft takes the place of the one shown (D422).
  /// Nothing happens in a workout.
  void openCard(String key) {
    if (started) return;
    _rowKey = key;
    _card = null;
    _planned.clear();
    _preview = null;
    final first = todayIds.firstOrNull;
    if (first != null) {
      setPickedCard(first);
    } else {
      _prefs.remove(pickedCardKey);
    }
    notifyListeners();
  }

  /// The draft is made again on its next use (its plan or history changed).
  void _dropDraft() {
    if (!started) _card = null;
  }

  /// The only write of the card. Its first set makes it the open session
  /// ([_stamp]); with its last set taken back it is a draft again (D380).
  void _put(Session next, {bool persist = true}) {
    final was = started;
    _card = !was && next.totalSets > 0 ? _stamp(next) : next;
    if (!was && started) _rowKey = null;
    if (was && !started) _rowKey = cardKey;
    if (persist) _saveCard();
  }

  /// The draft [s] with its first set: it starts now, with the profile's
  /// class, mode and area. A card whose only set was taken back today keeps
  /// its id, so UNDO and LOG SET do not roll CRITICAL again.
  Session _stamp(Session s) {
    final at = _now;
    return Session(
      id: s.id.isNotEmpty && s.date == _today ? s.id : _newSessionId(at),
      date: _today,
      classId: gameClass.id,
      difficultyId: difficulties[difficulty].id,
      areaId: areaById(_profile?.areaId).id,
      firstMarkAt: s.lastMarkAt,
      lastMarkAt: s.lastMarkAt,
      startedAt: at,
      from: s.from,
      moves: s.moves,
      setOrder: s.setOrder,
      exercises: s.exercises,
    );
  }

  /// The plan day the card was built from; null: a one-off or LAST TIME
  /// card, or the day is gone.
  PlanDay? get _cardDay => switch (_shown.from?.planDayId) { final id? => _plan?.dayById(id), _ => null };

  /// The cards an edit changes: the exercises of the card's plan day (D387),
  /// else the card's own moves. A new list each time.
  List<String> get _editable => switch (_cardDay) {
        final d? => questTemplate(d),
        null => [
            for (final id in _shown.moves)
              if (exerciseCatalog.byId.containsKey(id)) id,
          ],
      };

  /// The cards of the workout, in order (D79, D423): [_editable], then every
  /// exercise with sets that is no longer in it. Two variations of one move
  /// can both be there; each one is its own card. Only exercises the list has.
  List<String> get todayIds {
    final ids = _editable;
    return [
      ...ids,
      for (final e in _shown.exercises)
        if (e.sets > 0 && !ids.contains(e.exerciseId) && exerciseCatalog.byId.containsKey(e.exerciseId)) e.exerciseId,
    ];
  }

  /// A card of the workout that its plan day no longer has (D423).
  bool isOffPlan(String id) => _cardDay != null && inToday(id) && !_editable.contains(id);

  /// The plan exercise that comes after the off-plan card [id] (D436): the
  /// one after those that were before it. [Session.moves] keeps the order the
  /// workout started with. Null: none comes after it.
  String? nextAfterOffPlan(String id) {
    if (!isOffPlan(id)) return null;
    final at = _shown.moves.indexOf(id);
    if (at < 0) return null;
    final before = _shown.moves.take(at).toSet();
    final next = _editable.lastIndexWhere(before.contains) + 1;
    return next < _editable.length ? _editable[next] : null;
  }

  /// The cards EDIT can change (MOVE EARLIER / LATER count in these).
  List<String> get editableIds => _editable;

  /// A plan day's card takes no more exercises ([maxDayMoves]).
  bool get dayFull => _cardDay != null && _editable.length >= maxDayMoves;

  /// Whether CHALK shows [id] as added: an exercise taken out of the plan
  /// can be added again.
  bool isAdded(String id) => _editable.contains(id);

  /// The moves of the one-off card before its first set (D152, D429), in
  /// order: they stay after an app close.
  List<String> get pickedMoves => [
        for (final id in _pickedMoves)
          if (exerciseCatalog.byId.containsKey(id)) id,
      ];

  /// The exercises of today's finished workouts before D150 (D140). Read
  /// once by [_migrateSessions], then deleted.
  static const endedKey = 'ended_today_v1';

  ({String date, Set<String> ids}) _readEnded() {
    try {
      final j = _json(endedKey, const {});
      if (j is Map && j['date'] is String && j['ids'] is List) {
        return (date: j['date'] as String, ids: {for (final id in j['ids'] as List) if (id is String) id});
      }
    } on FormatException {
      // A broken value: nothing ended.
    }
    return (date: '', ids: const <String>{});
  }

  /// A new id for a session started at [at]: the time, or `#2`, `#3` when
  /// a session already has it.
  String _newSessionId(String at) {
    bool taken(String id) => _sessions.containsKey(id) || _open?.id == id;
    if (!taken(at)) return at;
    var n = 2;
    while (taken('$at#$n')) {
      n++;
    }
    return '$at#$n';
  }

  /// A workout with no new set for this long is saved by itself (D377).
  static const autoSaveAfter = Duration(hours: 4);

  /// At app open and on resume (D377, D430): the open workout whose last set
  /// is [autoSaveAfter] old is saved, ending at that set's time (D427). The
  /// saved workout, or null when there is nothing to save.
  Session? autoSave() {
    final s = _open, last = _open?.lastMarkAt;
    if (s == null || last == null || _clock().difference(DateTime.parse(last)) < autoSaveAfter) return null;
    finishWorkout(endedAt: last);
    return _sessions[s.id];
  }

  /// SAVE of FINISH (D376), or the auto-save: the session becomes a past one
  /// (first written to the past sessions, then the open key goes), and nothing
  /// is picked any more. True when a session was saved.
  bool finishWorkout({String? endedAt}) {
    final s = _open;
    if (s == null) return false;
    // An exercise with 0 sets (all its sets taken back, D193) is not saved.
    final done = s.copyWith(endedAt: endedAt ?? _now, open: false, exercises: [for (final e in s.exercises) if (e.sets > 0) e]);
    _sessions[done.id] = done;
    _saveSessions();
    _pickedMoves.clear();
    _savePicked();
    _closeCard();
    return true;
  }

  /// DISCARD of FINISH (D376): the open session goes with its sets, so their XP
  /// goes too (and the level follows, it is never saved). The picked moves
  /// stay.
  void cancelWorkout() {
    if (_open != null) _closeCard();
  }

  /// The workout is over: HOME opens on its first row again.
  void _closeCard() {
    _card = null;
    _rowKey = null;
    _planned.clear();
    _preview = null;
    _prefs.remove(openSessionKey);
    _prefs.remove(pickedCardKey);
    _pruneMade();
    notifyListeners();
  }

  /// Whether exercise (variation) [id] is a card of the workout.
  bool inToday(String id) => todayIds.contains(id);

  /// Puts exercises [ids] at the end of the cards (each one once; a plan day
  /// takes at most [maxDayMoves]). No notify: the callers do it.
  void _addToToday(Iterable<String> ids) {
    final list = _editable;
    final add = {for (final id in ids) if (exerciseCatalog.byId.containsKey(id) && !list.contains(id)) id};
    final next = [...list, ...add];
    if (add.isNotEmpty) _saveToday(_cardDay == null ? next : next.take(max(maxDayMoves, list.length)).toList());
    if (ids.contains(_preview)) _preview = null;
  }

  /// The cards that can change become [ids]: the one write of a card edit.
  /// A plan day's card writes its plan day only (D387, D423).
  void _saveToday(List<String> ids) {
    final day = _cardDay;
    if (day == null) {
      _put(_shown.copyWith(moves: ids));
      return;
    }
    _plan = _plan!.withDay(day.copyWith(exercises: ids));
    _savePlan();
  }

  /// REMOVE in the EDIT sheet (D384): exercise [id] leaves the cards. On a
  /// plan day's card it leaves the plan day, and its sets stay (D387). On a
  /// one-off card its sets go too (so does their XP: XP is worked out from
  /// the sets). Other variations of the same move keep theirs. The carousel
  /// goes to the card in its place, else the one before.
  void removeFromToday(String id) {
    if (_cardDay == null) {
      _dropFromCard(id);
      return;
    }
    final list = _editable;
    final before = todayIds;
    if (!list.remove(id)) return;
    if (_preview == id) _preview = null;
    _saveToday(list);
    _pickNeighbour(id, before);
    _pruneMade();
    notifyListeners();
  }

  /// The card picked [id] is gone from the cards [before]: the one in its
  /// place is picked.
  void _pickNeighbour(String id, List<String> before) {
    final rest = todayIds;
    if (pickedCard != id || rest.contains(id)) return;
    if (rest.isEmpty) {
      _prefs.remove(pickedCardKey);
    } else {
      setPickedCard(rest[min(max(before.indexOf(id), 0), rest.length - 1)]);
    }
  }

  /// Exercise [id] leaves the open card with its sets (a one-off's REMOVE, or
  /// MELT). When the last card of a workout goes, the session ends like
  /// DISCARD with no confirm (D151).
  void _dropFromCard(String id) {
    final list = todayIds;
    if (!list.contains(id)) return;
    final rest = [...list]..remove(id);
    if (_preview == id) _preview = null;
    if (rest.isEmpty && started) {
      cancelWorkout(); // notifies
      return;
    }
    _put(_shown.copyWith(
      moves: [for (final x in _shown.moves) if (x != id) x],
      exercises: [for (final e in _shown.exercises) if (e.exerciseId != id) e],
      setOrder: [for (final x in _shown.setOrder) if (x != id) x],
    ));
    _pickNeighbour(id, list);
    _pruneMade();
    notifyListeners();
  }

  /// The CHALK "+" (D81): exercise [id] joins the open card and is shown
  /// (D79). No workout starts; the first set does that.
  void addToToday(String id) {
    final target = _swapTarget;
    _swapTarget = null;
    if (target != null && target != id && _editable.contains(target) && exerciseCatalog.byId.containsKey(id)) {
      _swapIn(target, id);
    } else {
      _addToToday([id]);
    }
    _pruneMade();
    setPickedCard(id);
    notifyListeners();
  }

  /// The exercise whose card the EDIT sheet's SWAP EXERCISE is replacing.
  /// The next CHALK "+" takes its place. In memory only.
  String? _swapTarget;
  String? get swapTarget => _swapTarget;

  /// SWAP EXERCISE: the next exercise CHALK adds takes the place of [id].
  void startSwap(String id) => _swapTarget = id;

  /// CHALK closed with no pick: no swap waits.
  void clearSwap() => _swapTarget = null;

  /// [id] takes the place of [target] in the cards. On a plan day's card the
  /// sets of [target] stay (D387); on a one-off card they go.
  void _swapIn(String target, String id) {
    final list = _editable..remove(id);
    final i = list.indexOf(target);
    list[i] = id;
    final plan = _cardDay != null;
    _saveToday(list);
    if (_preview == id || _preview == target) _preview = null;
    if (!plan && setsToday(target) > 0) {
      _edit((l) => l..removeWhere((e) => e.exerciseId == target), order: [for (final x in _shown.setOrder) if (x != target) x]);
    }
  }

  /// MOVE EARLIER / MOVE LATER: exercise [id] moves [delta] places in the
  /// cards. The carousel stays on it.
  void moveInToday(String id, int delta) {
    final list = _editable;
    final i = list.indexOf(id);
    if (i < 0) return;
    final j = (i + delta).clamp(0, list.length - 1);
    if (j == i) return;
    list
      ..removeAt(i)
      ..insert(j, id);
    _saveToday(list);
    setPickedCard(id);
    notifyListeners();
  }

  /// A modifier chip on the card of exercise [from] picked exercise [to]
  /// (D55). On a card the chip changes that card's variation: [to] takes the
  /// place of [from], in the plan day too (D387). When [to] is a card
  /// already, the carousel goes there (no duplicates). When [from] has sets,
  /// its card stays: on a plan day as NOT IN THE PLAN (D423), on a one-off
  /// with [to] right after it. A plan day that has [to] already keeps both. On the CHALK preview, the preview becomes [to].
  void changeVariant(String from, String to) {
    _remember(to);
    if (from != to) {
      final list = _editable;
      final i = list.indexOf(from);
      final keeps = _cardDay == null && setsToday(from) > 0;
      if (i >= 0 && !list.contains(to)) {
        if (keeps) {
          list.insert(i + 1, to);
        } else {
          list[i] = to;
        }
        _saveToday(list);
      } else if (i >= 0 && _cardDay == null && !keeps) {
        _saveToday(list..removeAt(i));
      }
      final preview = _preview == from;
      setPickedCard(to);
      if (preview && !list.contains(to)) _preview = to;
    }
    _pruneMade();
    notifyListeners();
  }

  /// A tap on a CHALK result row (D81): the carousel goes to exercise
  /// [id]. It does not join Today; the first set does that (D79). An
  /// exercise not in Today shows as a preview at the end of the carousel
  /// until the lifter swipes away from it (D82). This is per variation:
  /// another variation of a Today move is a preview too.
  void selectExercise(String id) {
    _remember(id);
    setPickedCard(id);
    _preview = inToday(id) || !exerciseCatalog.byId.containsKey(id) ? null : id;
    notifyListeners();
  }

  /// The exercise a CHALK row selected that is not in Today (D82), in
  /// memory only: it shows after the Today cards until the carousel leaves it.
  String? _preview;
  String? get previewId =>
      _preview != null && !inToday(_preview!) && exerciseCatalog.byId.containsKey(_preview) ? _preview : null;

  /// DONE on the CHALK sheet: the words are wiped. The picked card stays,
  /// so the exercise just added is the one in front.
  void backToToday() {
    _chalk.clear();
    _preview = null;
    notifyListeners();
  }

  /// The exercises (variations) a finished session trained, each one once,
  /// in its order. Exercises the list no longer has are left out.
  List<CatalogExercise> sessionMoves(Session s) {
    if (s.legacy) return const [];
    final seen = <String>{};
    return [
      for (final e in s.exercises)
        if (e.sets > 0 && exerciseCatalog.byId[e.exerciseId] != null && seen.add(e.exerciseId))
          exerciseCatalog.byId[e.exerciseId]!,
    ];
  }

  // ------------------------------------------- plan and quests (never empty)

  /// The training plan (lib/game/plan.dart), kept on the phone and in the
  /// backup. Null: no plan.
  static const planKey = 'plan_v1';

  /// Set once the plan setup question was answered (yes or no).
  static const planAskedKey = 'plan_asked_v1';

  /// Before D150: which plan day was started on each date (date -> plan day
  /// id). Read once by [_migrateSessions] into each session's `from`.
  static const questDaysKey = 'quest_days_v1';

  Plan? _plan;

  /// The plan day ids the sessions were started from (the quest history).
  Set<String> get _usedPlanDayIds => {
        for (final s in [..._sessions.values, ?_open])
          if (s.from?.planDayId case final id?) id,
      };

  void _loadPlan() {
    _plan = null;
    try {
      final j = _json(planKey, const {});
      if (j is Map && j['days'] is List) {
        final p = Plan.fromJson(Map<String, dynamic>.from(j));
        _plan = p.days.isEmpty ? null : _fillOldDays(p);
      }
    } on FormatException {
      // A broken value: no plan.
    }
  }

  /// An old saved plan: a day with no move list (made from its kind) gets
  /// its moves once ([buildDay]) and the plan is saved, so nothing changes
  /// for the lifter. After that, an empty list is an empty day.
  Plan _fillOldDays(Plan p) {
    if (p.days.every((d) => d.exercises != null)) return p;
    final filled = Plan([
      for (final d in p.days)
        d.exercises != null ? d : d.copyWith(exercises: buildDay(d.kind ?? 'full', difficulty: difficulty, fits: fitsMyGear)),
    ]);
    _prefs.setString(planKey, jsonEncode(filled.toJson()));
    return filled;
  }

  void _savePlan() =>
      _plan == null ? _prefs.remove(planKey) : _prefs.setString(planKey, jsonEncode(_plan!.toJson()));

  Plan? get plan => _plan;

  /// A new plan (null or no days: no plan).
  void setPlan(Plan? p) {
    if (p != null) {
      // A new day must not take an id of the quest history (the history
      // would then point at it). A day of the current plan keeps its id.
      final keep = {...?_plan?.days.map((d) => d.id)};
      final taken = <String>{...p.days.map((d) => d.id)};
      final days = <PlanDay>[];
      for (final d in p.days) {
        if (!keep.contains(d.id) && _usedPlanDayIds.contains(d.id)) {
          final id = freshPlanDayId(taken: taken);
          taken.add(id);
          days.add(PlanDay(id: id, kind: d.kind, name: d.name, exercises: d.exercises));
        } else {
          days.add(d);
        }
      }
      p = Plan(days);
    }
    // The open workout's plan day goes: its card keeps its own list (D423).
    final dayId = _open?.from?.planDayId;
    if (dayId != null && _cardDay != null && p?.dayById(dayId) == null) _put(_card!.copyWith(moves: todayIds));
    _plan = p == null || p.days.isEmpty ? null : p;
    _savePlan();
    _dropDraft();
    notifyListeners();
  }

  bool get planAsked => _prefs.getBool(planAskedKey) ?? false;

  void setPlanAsked() {
    _prefs.setBool(planAskedKey, true);
    notifyListeners();
  }

  /// A plan day id used by no day of the plan, no date of the quest
  /// history and nothing in [taken]. Every new plan day gets one.
  String freshPlanDayId({Iterable<String> taken = const []}) =>
      (_plan ?? Plan(const [])).newDayId(used: {..._usedPlanDayIds, ...taken});

  /// The next plan day: the one after the plan day of the newest finished
  /// session with sets that had one (the open session does not count);
  /// wrapping. It never moves by the calendar: a missed week is the same
  /// day. No history: the first day. An empty day counts too (D426). Null
  /// when there is no plan.
  PlanDay? get nextPlanDay {
    final p = _plan;
    if (p == null) return null;
    for (final s in history) {
      if (s.legacy || s.totalSets == 0) continue;
      final id = s.from?.planDayId;
      if (id == null) continue;
      final i = p.days.indexWhere((x) => x.id == id);
      if (i >= 0) return p.days[(i + 1) % p.days.length];
    }
    return p.days.first;
  }

  /// The plan days in cycle order, [nextPlanDay] first.
  List<PlanDay> get questOptions {
    final p = _plan, next = nextPlanDay;
    if (p == null || next == null) return const [];
    final i = p.days.indexOf(next);
    return [for (var k = 0; k < p.days.length; k++) p.days[(i + k) % p.days.length]];
  }

  /// The plan day the open session was started from, or null.
  PlanDay? get questToday {
    final id = _open?.from?.planDayId;
    return id == null ? null : _plan?.dayById(id);
  }

  /// The exercises of plan day [d] now: its template (ids resolved, unknown
  /// ones dropped). Empty for an empty day.
  List<String> questTemplate(PlanDay d) {
    final ids = <String>[];
    for (final raw in d.exercises ?? const <String>[]) {
      final id = exerciseCatalog.resolveId(raw);
      if (exerciseCatalog.byId.containsKey(id) && !ids.contains(id)) ids.add(id);
    }
    if (ids.isEmpty) return ids; // an empty day: no moves from the kind
    // Some saved moves are gone: pad back up to the saved count.
    final want = d.exercises!.toSet().length;
    if (ids.length < want) {
      ids.addAll(buildFromPatterns(dayPatterns[d.kind ?? 'full'] ?? dayPatterns['full']!,
          size: want - ids.length, difficulty: difficulty, fits: fitsMyGear, avoid: ids.toSet()));
    }
    return ids;
  }

  /// The SIDE QUEST: a day from the core patterns trained least recently
  /// (patterns never trained first), sized by the mode.
  List<String> get sideQuest {
    final last = <String, String>{};
    for (final s in _sessions.values) {
      if (s.legacy) continue;
      for (final e in s.exercises) {
        final p = e.sets > 0 ? exerciseCatalog.byId[e.exerciseId]?.pattern : null;
        if (p != null && (last[p] ?? '').compareTo(s.date) < 0) last[p] = s.date;
      }
    }
    final order = {for (final (i, p) in corePatterns.indexed) p: i};
    final patterns = [...corePatterns]..sort((a, b) {
        final c = (last[a] ?? '').compareTo(last[b] ?? '');
        return c != 0 ? c : order[a]! - order[b]!;
      });
    return buildFromPatterns(patterns, size: daySize(difficulty), difficulty: difficulty, fits: fitsMyGear);
  }

  /// The date of the newest finished session with sets of plan day [id];
  /// null: never done.
  String? lastDateOfDay(String id) => history.where((s) => s.from?.planDayId == id).firstOrNull?.date;

  /// LAST TIME AGAIN: the newest finished session with moves, its label
  /// (its plan day's name or kind text when it had one, else the kind text
  /// of [dayKindOf]) and kind.
  ({String id, String date, String label, String kind, List<CatalogExercise> moves})? get lastDayQuest {
    final s = history.where((s) => sessionMoves(s).isNotEmpty).firstOrNull;
    if (s == null) return null;
    final moves = sessionMoves(s);
    final q = s.from?.planDayId == null ? null : _plan?.dayById(s.from!.planDayId!);
    final kind = q?.kind ?? dayKindOf(moves);
    return (id: s.id, date: s.date, label: q != null ? planDayLabel(q, _plan) : planKindLabel(kind), kind: kind, moves: moves);
  }

  /// SAVE AS PLAN DAY: a new plan day of [kind] with the workout's cards (a
  /// plan is made when there is none). An open workout is now started from
  /// it, else the new day's card opens. Null when the plan is full or the
  /// card is empty.
  PlanDay? saveTodayAsDay(String kind, {String? name}) {
    if (planFull || todayIds.isEmpty) return null;
    final d = PlanDay(id: freshPlanDayId(), kind: kind, name: name, exercises: todayIds);
    final picks = cardKey == freeKey;
    _plan = Plan([...?_plan?.days, d]);
    _savePlan();
    if (_open != null) {
      _put(_open!.copyWith(from: SessionFrom.plan(d.id)));
      notifyListeners();
    } else {
      // The picks are the day now.
      if (picks) {
        _pickedMoves.clear();
        _savePicked();
      }
      openCard(d.id);
    }
    return d;
  }

  /// Before D150: the dates whose workout was marked done (FINISH). Deleted
  /// by [_migrateSessions].
  static const questDoneKey = 'quest_done_v1';

  /// Every card of the workout has at least one set in this session.
  bool get allTodayCardsHaveSets {
    final ids = todayIds;
    return ids.isNotEmpty && ids.every((id) => setsToday(id) > 0);
  }

  /// The workout carousel (D82): one card per Today exercise, then the
  /// CHALK preview when there is one. No catalog after them: CHALK is the
  /// way to the other cards. A card keeps all the exercises of its move: no
  /// chip is greyed by class (D89).
  List<TodayEntry> get carousel {
    _favoritesToVariants();
    final preview = previewId;
    final out = <TodayEntry>[];
    for (final id in [...todayIds, ?preview]) {
      final e = exerciseCatalog.byId[id];
      if (e == null) continue;
      final key = exerciseCatalog.groupKeyOf(id);
      final full = exerciseCatalog.byKey[key];
      final g = full != null && full.variants.any((v) => v.id == id) ? full : ExerciseGroup(key, e.name, [e]);
      out.add(TodayEntry(e, g));
    }
    return out;
  }

  // ------------------------------------------------------------- sessions

  /// Every finished session (legacy too), by id. The open session is not
  /// here ([openSession]).
  Map<String, Session> get sessions => Map.unmodifiable(_sessions);

  /// The finished session [id], or null.
  Session? sessionById(String id) => _sessions[id];

  /// PAST SESSIONS (D150): one row per finished session (skipped days are
  /// not shown), newest first by its start day, then by its start time.
  /// The open session is not listed (Q40).
  List<Session> get history => _sessions.values.where((s) => s.trained).toList()
    ..sort((a, b) {
      final c = b.date.compareTo(a.date);
      if (c != 0) return c;
      final t = (b.startedAt ?? '').compareTo(a.startedAt ?? '');
      return t != 0 ? t : b.id.compareTo(a.id);
    });

  /// The open session's working sets of exercise [id].
  int setsToday(String id) =>
      _open?.exercises.where((e) => e.exerciseId == id).firstOrNull?.sets ?? 0;

  /// The open session's working sets of all the exercises of card [key] (D55).
  int groupSetsToday(String key) => (_open?.exercises ?? const <SessionExercise>[])
      .where((e) => exerciseCatalog.groupKeyOf(e.exerciseId) == key)
      .fold(0, (a, e) => a + e.sets);

  /// Changes the open card's sets. [mark]: it is a new set mark (a log edit
  /// is not, ticket 09); [persist]: save to disk now (a dial saves once, at
  /// the end of its drag).
  void _edit(List<SessionExercise> Function(List<SessionExercise> list) edit, {bool mark = true, bool persist = true, List<String>? order}) {
    final s = _shown;
    final next = s.copyWith(exercises: edit([...s.exercises]), setOrder: order);
    _put(mark ? next.copyWith(lastMarkAt: _now) : next, persist: persist);
    notifyListeners();
  }

  /// Saves the open session to disk: after a dial drag that edited a done
  /// set with [setSetLog] `persist: false`.
  void saveOpenSession() {
    if (_open != null) _saveCard();
  }

  /// LOG SET: one more working set of exercise [id] on the open card; the
  /// first one starts the workout (D374). The exercise becomes a card
  /// (D79, D82). It never writes the plan: on a plan day's card, an exercise
  /// the day does not have is a NOT IN THE PLAN card (D423).
  void addSet(String id) {
    if (_cardDay == null) _addToToday([id]);
    if (id == _preview) _preview = null;
    _addSet(id);
  }

  void _addSet(String id) {
    // A weighted move logs the set's weight and reps (D84), carried from
    // the set before (this session, else the last session with this exercise).
    // The first set takes what the strip set before it (D85).
    // After an UNDO the set takes the undone set's values (D193).
    final first = _next.remove(id);
    final log = isWeighted(id) ? [..._logPadded(id, setsToday(id)), first ?? _defaultLog(id, setsToday(id))] : null;
    _edit((l) {
      final i = l.indexWhere((e) => e.exerciseId == id);
      return i < 0
          ? (l..add(SessionExercise(exerciseId: id, sets: 1, log: log ?? const [], score: exerciseCatalog.byId[id]?.score, loaded: isLoadedMove(id) && !forgedMoves.containsKey(id))))
          : (l..[i] = l[i].copyWith(sets: l[i].sets + 1, log: log));
    }, order: [..._shown.setOrder, id]);
  }

  /// One working set less, with its weight and reps (D84): set [at] (0 = the
  /// first; a hold on its row, D278), else the newest (UNDO). After the
  /// newest, the next set starts with its values (D193). An exercise with no
  /// sets left keeps its card and its entry, with 0 sets.
  void removeSet(String id, [int? at]) {
    final n = setsToday(id);
    final k = at ?? n - 1;
    if (k < 0 || k >= n) return;
    if (k == n - 1) {
      final undone = _logPadded(id, n).last;
      if (isWeighted(id) && !undone.isEmpty) {
        _next[id] = undone;
      } else {
        _next.remove(id);
      }
    }
    final before = todayIds;
    // The set's own place in the order of the sets: the k-th of this move.
    var seen = 0;
    final order = [
      for (final x in _open!.setOrder)
        if (x != id || seen++ != k) x,
    ];
    _edit((l) {
      final i = l.indexWhere((e) => e.exerciseId == id);
      final e = l[i];
      return l..[i] = e.copyWith(sets: n - 1, log: [for (var j = 0; j < e.log.length && j < n; j++) if (j != k) e.log[j]]);
    }, mark: false, order: order); // a set taken back is no new set (D377)
    // A NOT IN THE PLAN card goes with its last set.
    _pickNeighbour(id, before);
  }

  /// The exercise of the newest set of the open session (of any move), or
  /// null with no set (D155).
  String? get newestSetId {
    final s = _open;
    if (s == null) return null;
    for (final id in s.setOrder.reversed) {
      if (setsToday(id) > 0) return id;
    }
    // An order that lost track (should not happen): the last entry with sets.
    return s.exercises.where((e) => e.sets > 0).lastOrNull?.exerciseId;
  }

  /// UNDO (D155): the newest set of the open session goes, of any move.
  /// Returns its exercise id, or null when there was no set.
  String? undoNewestSet() {
    final id = newestSetId;
    if (id != null) removeSet(id);
    return id;
  }

  // -------------------------------------------------- weight and reps (D84)

  /// The tools that load a weight (D84, D93): barbell, dumbbell, kettlebell,
  /// cable, machine (and Smith machine), EZ bar.
  static const weightedEquipment = {'barbell', 'dumbbell', 'kettlebells', 'cable', 'machine', 'e-z curl bar'};

  /// Whether exercise [id] is a loaded move: it takes a weight (no XP effect).
  bool isLoadedMove(String id) {
    final e = exerciseCatalog.byId[id];
    if (forgedById(id)?.typedTool != null) return true; // a typed tool (gear other) loads a weight
    return e != null && e.category != 'cardio' && weightedEquipment.contains(e.equipment);
  }

  /// Whether exercise [id] logs weight and reps: every move but cardio. A
  /// move with no load starts at 0 kg (added weight is optional).
  bool isWeighted(String id) {
    final e = exerciseCatalog.byId[id];
    if (forgedById(id)?.typedTool != null) return true;
    return e != null && e.category != 'cardio';
  }

  /// The open session's set logs of exercise [id], one per set (empty for sets with none).
  List<SetLog> setLogs(String id) => _logPadded(id, setsToday(id));

  List<SetLog> _logPadded(String id, int n) {
    final log = _open?.exercises.where((e) => e.exerciseId == id).firstOrNull?.log ?? const <SetLog>[];
    return [for (var k = 0; k < n; k++) k < log.length ? log[k] : const SetLog()];
  }

  /// The finished sessions with exercises, newest first by their end
  /// (else their day): what "last time" reads (D159, §7.4). A workout
  /// finished earlier today counts; the open session does not.
  List<Session> get _pastNewestFirst => _sessions.values.where((s) => !s.legacy).toList()
    ..sort((a, b) => (b.endedAt ?? b.date).compareTo(a.endedAt ?? a.date));

  /// The last set log of exercise [id] with values: this session's, else
  /// the newest past session's with that exercise. Null with no history.
  SetLog? lastSetLog(String id) {
    final now = setLogs(id).lastWhere((l) => !l.isEmpty, orElse: () => const SetLog());
    if (!now.isEmpty) return now;
    for (final s in _pastNewestFirst) {
      final log = s.exercises.where((e) => e.exerciseId == id).firstOrNull?.log ?? const <SetLog>[];
      final last = log.lastWhere((l) => !l.isEmpty, orElse: () => const SetLog());
      if (!last.isEmpty) return last;
    }
    return null;
  }

  /// The coming set of exercise [id] when set by hand (D85, the first set)
  /// or by an UNDO (D193, the set taken back). In memory only.
  final Map<String, SetLog> _next = {};

  /// The values the first set of [id] in this session will get: the
  /// strip's, else the last session's last set (carried), else empty.
  SetLog nextSetLog(String id) => _next[id] ?? _defaultLog(id, setsToday(id));

  /// The newest finished session with sets of exercise [id]: its start
  /// day, the log of every set (empty logs for sets with no values) and its
  /// set count. Null with none. With no session of this variation and
  /// [sameMove], the newest session of another variation of the same move:
  /// [other] is its id.
  ({String date, List<SetLog> log, int sets, String? other})? lastDaySets(String id, {bool sameMove = false}) {
    final all = lastDaysSets(id, days: 1 << 30, sameMove: sameMove);
    // Own sessions first; with none, the newest session of another variation.
    return all.where((d) => d.other == null).firstOrNull ?? all.firstOrNull;
  }

  /// The newest finished sessions (newest first, at most [days]) with sets
  /// of [id], as [lastDaySets] returns them. With [sameMove] a session with
  /// no set of this variation counts when it has sets of another variation
  /// of the move ([other] is its id); per session this variation wins.
  List<({String date, List<SetLog> log, int sets, String? other})> lastDaysSets(String id, {int days = 3, bool sameMove = false}) {
    final move = sameMove ? exerciseCatalog.groupOf(id) : null;
    final out = <({String date, List<SetLog> log, int sets, String? other})>[];
    for (final s in _pastNewestFirst) {
      if (out.length >= days) break;
      final es = s.exercises.where((e) => e.sets > 0);
      final own = es.where((e) => e.exerciseId == id).firstOrNull;
      final e = own ?? (move == null ? null : es.where((e) => identical(exerciseCatalog.groupOf(e.exerciseId), move)).firstOrNull);
      if (e == null) continue;
      out.add((
        date: s.date,
        log: [for (var k = 0; k < e.sets; k++) k < e.log.length ? e.log[k] : const SetLog()],
        sets: e.sets,
        other: own != null ? null : e.exerciseId,
      ));
    }
    return out;
  }

  /// The values set [k] (0 = the first) of [id] starts with today: set k of
  /// the last day when it has values (weighted moves), else the set before,
  /// carried.
  SetLog _defaultLog(String id, int k) {
    if (isWeighted(id)) {
      final last = lastDaySets(id);
      if (last != null && k < last.log.length && !last.log[k].isEmpty) return last.log[k].carried;
    }
    final carried = lastSetLog(id)?.carried ?? const SetLog();
    // A move with no load: the weight starts at 0 kg.
    return carried.kg == null && !isLoadedMove(id) ? SetLog(kg: 0, reps: carried.reps) : carried;
  }

  // ------------------------------------------------ the card's set rows (D235)

  /// The planned sets of a move with no last day (the mockup's three rows).
  static const defaultTargetSets = 3;

  /// The target of exercise [id]: the set count of its last day (D111),
  /// else [defaultTargetSets].
  int targetSets(String id) => lastDaySets(id, sameMove: true)?.sets ?? defaultTargetSets;

  /// ONE MORE SET (D230): the planned rows of each card of the open card.
  /// In memory only: no set, no XP.
  final Map<String, int> _planned = {};

  /// The rows the card of [id] plans: the target, or more after ONE MORE SET.
  int plannedSets(String id) => _planned[id] ?? targetSets(id);

  /// ONE MORE SET: one planned row past the target, and past the coming
  /// set's row (the card always shows that one).
  void addPlannedSet(String id) {
    _planned[id] = max(plannedSets(id), setsToday(id) + 1) + 1;
    notifyListeners();
  }

  /// The values a ghost row [k] (0 = set 1, at or past the sets done) of
  /// [id] shows: the coming set's, else set k of the last day, else the
  /// coming set's again. Weighted moves only have values.
  SetLog plannedSetLog(String id, int k) {
    final n = setsToday(id);
    final next = nextSetLog(id);
    if (k <= n || !isWeighted(id)) return next;
    final last = lastDaySets(id);
    if (last != null && k < last.log.length && !last.log[k].isEmpty) return last.log[k].carried;
    return next.carried;
  }

  /// The best set of exercise [id] in the finished sessions: the heaviest,
  /// then the most reps; on a move with no weight, the most reps. Null with
  /// no set that has values.
  SetLog? bestSet(String id) {
    SetLog? best;
    for (final s in _sessions.values) {
      for (final e in s.exercises) {
        if (e.exerciseId != id) continue;
        for (final l in e.log.take(e.sets)) {
          if (l.isEmpty) continue;
          final b = best;
          final kg = l.kg ?? 0, reps = l.reps ?? 0;
          if (b == null || kg > (b.kg ?? 0) || (kg == (b.kg ?? 0) && reps > (b.reps ?? 0))) best = l.carried;
        }
      }
    }
    return best;
  }

  /// The lifter sets the coming first set of [id]: a value given is typed.
  void setNextSetLog(String id, {double? kg, int? reps}) {
    final old = nextSetLog(id);
    _next[id] = SetLog(
      kg: kg ?? old.kg,
      reps: reps ?? old.reps,
      kgTyped: old.kgTyped || kg != null,
      repsTyped: old.repsTyped || reps != null,
    );
    notifyListeners();
  }

  /// The lifter sets set [index] (0 = the first) of exercise [id] today: a
  /// value given is saved as typed. Log only: XP does not change, and the
  /// session's last mark stays. [persist] false: in memory until
  /// [saveOpenSession] (a dial drag).
  void setSetLog(String id, int index, {double? kg, int? reps, bool persist = true}) {
    final n = setsToday(id);
    if (index < 0 || index >= n) return;
    final log = _logPadded(id, n);
    final old = log[index];
    log[index] = SetLog(
      kg: kg ?? old.kg,
      reps: reps ?? old.reps,
      kgTyped: old.kgTyped || kg != null,
      repsTyped: old.repsTyped || reps != null,
    );
    _edit((l) {
      final i = l.indexWhere((e) => e.exerciseId == id);
      return l..[i] = l[i].copyWith(log: log);
    }, mark: false, persist: persist);
  }

  // ------------------------------------------------------------------- XP

  /// Set XP of a session (docs/rules.md §1, set by set), only for card
  /// [key] or only for exercise [id] when given. Sets count per card: all
  /// the exercises of one move share the 10-set cap and the set numbers
  /// (D55), also when they are separate Today cards (D82).
  static int _setsXp(Session s, [String? key, String? id]) {
    final n = <String, int>{};
    var xp = 0;
    for (final e in s.exercises) {
      final g = exerciseCatalog.groupKeyOf(e.exerciseId);
      for (var i = 0; i < e.sets; i++) {
        final k = n[g] = (n[g] ?? 0) + 1;
        if ((key == null || key == g) && (id == null || id == e.exerciseId)) xp += xpForSet(setNumber: k, critical: isCritical(s.id, g, k));
      }
    }
    return xp;
  }

  /// All XP events: the saved ones (legacy, and the old streak and
  /// achievement XP) and the computed ones of every session, the open one
  /// too (sets, and session = its first-set bonus, D160). See
  /// lib/game/model.dart.
  List<XpEvent> get xpEvents {
    final out = [..._events];
    // A session frozen by D54 already holds its first-set bonus.
    final frozen = {for (final e in _events) if (e.source == 'workout') e.ref};
    for (final s in [..._sessions.values, ?_open]) {
      if (s.legacy || s.totalSets == 0) continue;
      final at = s.lastMarkAt ?? '${s.date}T00:00:00';
      out.add(XpEvent(at: at, source: 'sets', amount: _setsXp(s), ref: s.id));
      if (!frozen.contains(s.id)) {
        out.add(XpEvent(at: s.firstMarkAt ?? at, source: 'session', amount: xpFirstSetOfSession, ref: s.id));
      }
    }
    return out;
  }

  int get totalXp => xpEvents.fold(0, (a, e) => a + e.amount);

  /// Saved XP events that belong to one session (by its id: an old date).
  static const _sessionSources = {'legacy', 'streak', 'workout'};

  /// XP a session brought: sets and the first-set bonus, plus its saved
  /// events (legacy: the old-app day; old streak bonus; old workout, D54).
  int xpOfSession(Session s) {
    final saved = _events
        .where((e) => e.ref == s.id && _sessionSources.contains(e.source))
        .fold(0, (a, e) => a + e.amount);
    if (s.legacy || s.totalSets == 0) return saved;
    final day = _events.any((e) => e.ref == s.id && e.source == 'workout') ? 0 : xpFirstSetOfSession;
    return _setsXp(s) + day + saved;
  }

  /// XP of card [key] in the open session so far (with criticals).
  int groupXpToday(String key) {
    final s = _open;
    return s == null ? 0 : _setsXp(s, key);
  }

  /// XP of the sets of exercise [id] in the open session so far (with criticals; the set
  /// numbers and the cap are its move's, D55).
  int xpToday(String id) {
    final s = _open;
    return s == null ? 0 : _setsXp(s, exerciseCatalog.groupKeyOf(id), id);
  }

  /// Whether the last set of exercise [id] in the open session was a critical set. Its
  /// number on the move is the one [_setsXp] gives it.
  bool lastSetCritical(String id) {
    final g = exerciseCatalog.groupKeyOf(id);
    var n = 0;
    for (final e in _open?.exercises ?? const <SessionExercise>[]) {
      if (exerciseCatalog.groupKeyOf(e.exerciseId) == g) n += e.sets;
      if (e.exerciseId == id) break;
    }
    return setsToday(id) > 0 && n <= xpSetsPerExercise && isCritical(_open!.id, g, n);
  }

  /// What the last set of exercise [id] in the open session earned (D95), for the burst:
  /// the same numbers as [_setsXp]. [critical] only within the set cap.
  /// [firstOfSession]: the only set of the session; [xp] then holds the session bonus
  /// too, when it is really given. [moveSet] is the set number on the move.
  ({int xp, bool critical, bool firstOfSession, int moveSet}) lastSetReward(String id) {
    final s = _open;
    final g = exerciseCatalog.groupKeyOf(id);
    var n = 0;
    SessionExercise? entry;
    for (final e in s?.exercises ?? const <SessionExercise>[]) {
      if (exerciseCatalog.groupKeyOf(e.exerciseId) == g) n += e.sets;
      if (e.exerciseId == id) {
        entry = e;
        break;
      }
    }
    if (s == null || entry == null || entry.sets == 0) return (xp: 0, critical: false, firstOfSession: false, moveSet: 0);
    final crit = n <= xpSetsPerExercise && isCritical(s.id, g, n);
    var xp = xpForSet(setNumber: n, critical: crit);
    final first = s.totalSets == 1;
    if (first && !_events.any((e) => e.ref == s.id && e.source == 'workout')) xp += xpFirstSetOfSession;
    return (xp: xp, critical: crit, firstOfSession: first, moveSet: n);
  }

  // ----------------------------------------------------------------- backup

  /// 4: no achievements, and the old streak XP is in the XP events (D34).
  /// 5: no gear (D38).
  /// 6: favorites; exercise ids from the exercise list (D50, D53).
  /// 7: my gear (D89).
  /// 8: the sessions as a list with ids (D150, `sessions_v4`), the open
  /// session and the picked moves; no quest history keys.
  static const backupVersion = 8;

  /// The backup file versions LOAD BACKUP reads.
  static const backupVersions = [2, 3, 4, 5, 6, 7, 8];

  /// A parsed backup file of version 3 or later with no profile: loading
  /// it keeps the profile, body, favorites and my gear ([importBackup]).
  static bool backupKeepsProfile(Map data) =>
      data['version'] is int && (data['version'] as int) >= 3 && data[_profileKey] is! Map;

  /// Backup file contents: every key of docs/data-schema.md §4 and §7.6.
  String backupJson() => const JsonEncoder.withIndent(' ').convert({
        'app': 'pumplex',
        'version': backupVersion,
        if (_profile != null) _profileKey: _profile!.toJson(),
        _bodyKey: [for (final b in _body) b.toJson()],
        sessionsKey: _recordsJson(_sessions.values),
        if (_open != null) openSessionKey: _open!.toJson(),
        if (_pickedMoves.isNotEmpty) pickedMovesKey: {'exercises': _pickedMoves},
        _xpKey: [for (final e in _events) e.toJson()],
        _favoritesKey: _favorites.toList(),
        myGearKey: _gear.toJson(),
        // The forged moves (D78): sessions point to them by id.
        forgedKey: [for (final f in _forged) f.toJson()],
        // The made-up variants (R3): sessions point to them by id.
        madeKey: [for (final m in _made) m.toJson()],
        // The plan (TODAY IS NEVER EMPTY); the sessions hold its history.
        if (_plan != null) planKey: _plan!.toJson(),
        if (planAsked) planAskedKey: true,
      });

  /// The workout state on the phone that a load clears first (D157, §7.6).
  static const _workoutStateKeys = [todayKey, endedKey, openSessionKey, pickedMovesKey, pickedCardKey];

  /// Replaces everything with a backup file. Version 8 is [backupJson].
  /// Version 7 has the sessions as a date map (`sessions_v3`) and the quest
  /// history; version 6 is the same with no my gear (the class gear only).
  /// Versions 3 to 5 have no favorites, and their old exercise lists are
  /// frozen on import (D54). Versions 3 and 4 may hold achievements or gear (ignored); version 3
  /// has no saved streak XP (worked out again on import). Version 2 (the old app) goes through the same migration: its workout
  /// days become legacy sessions with legacy XP; there is no profile, so
  /// the setup runs again. Versions 2 to 7 then become sessions with ids
  /// ([_migrateSessions]); they hold no open session and nothing picked.
  ///
  /// Every load first clears the workout on the phone (D157): no card from
  /// before the load stays. The app is STARTED only when the file holds an
  /// open session.
  ///
  /// A file of version 3 or later with no profile (for example one made by
  /// tools/import_original.mjs) replaces only the sessions and XP: the
  /// profile, body, favorites and my gear on the phone stay. Its sessions
  /// with no class, mode or area take the current profile's.
  Future<void> importBackup(String raw) async {
    final data = jsonDecode(raw);
    if (data is! Map || data['app'] != 'pumplex' || !backupVersions.contains(data['version'])) {
      throw const FormatException('Not a PUMPLEX backup');
    }
    final v8 = data['version'] == 8;
    final sessKey = v8 ? sessionsKey : _sessionsKey;
    final keep = backupKeepsProfile(data);
    if (keep && _profile != null) {
      final now = _profile!.toJson();
      final all = switch (data[sessKey]) {
        final Map m => m.values,
        final List l => l,
        _ => const [],
      };
      for (final s in [...all, if (v8) data[openSessionKey]]) {
        if (s is! Map) continue;
        for (final k in ['classId', 'difficultyId', 'areaId']) {
          if ((s[k] as String? ?? '').isEmpty) s[k] = now[k];
        }
      }
    }
    // Parse everything before touching current data.
    final Map<String, String> out;
    if (data['version'] == 2) {
      final (sessions, events) = _convertOld(data['sessions'] as List? ?? const []);
      out = {
        _sessionsKey: jsonEncode(_sessionsJson(sessions)),
        _xpKey: jsonEncode([for (final e in events) e.toJson()]),
      };
    } else {
      final p = data[_profileKey];
      if (p is Map) Profile.fromJson(Map<String, dynamic>.from(p));
      if (v8) {
        for (final j in data[sessionsKey] as List? ?? const []) {
          Session.fromRecord(Map<String, dynamic>.from(j as Map));
        }
        if (data[openSessionKey] case final Map j) Session.fromRecord(Map<String, dynamic>.from(j));
      } else {
        for (final e in (data[_sessionsKey] as Map? ?? const {}).entries) {
          Session.fromJson(e.key as String, Map<String, dynamic>.from(e.value as Map));
        }
      }
      for (final e in data[_xpKey] as List? ?? const []) {
        XpEvent.fromJson(Map<String, dynamic>.from(e as Map));
      }
      for (final b in data[_bodyKey] as List? ?? const []) {
        BodyChange.fromJson(Map<String, dynamic>.from(b as Map));
      }
      // The forged moves as _load reads them: a broken one stops the load here.
      if (data[forgedKey] case final List l) {
        for (final j in l) {
          if (j is Map && j['id'] is String) ForgedMove.fromJson(Map<String, dynamic>.from(j));
        }
      }
      out = {
        if (p is Map) _profileKey: jsonEncode(p),
        _bodyKey: jsonEncode(data[_bodyKey] ?? const []),
        sessKey: jsonEncode(data[sessKey] ?? (v8 ? const [] : const {})),
        if (v8 && data[openSessionKey] is Map) openSessionKey: jsonEncode(data[openSessionKey]),
        if (data[pickedMovesKey] case final Map m when v8 && m['exercises'] is List)
          pickedMovesKey: jsonEncode({'exercises': [for (final id in m['exercises'] as List) if (id is String) id]}),
        _xpKey: jsonEncode(data[_xpKey] ?? const []),
        if (data[_favoritesKey] is List) _favoritesKey: jsonEncode(data[_favoritesKey]),
        if (data[myGearKey] is Map) myGearKey: jsonEncode(MyGear.fromJson(data[myGearKey]).toJson()),
        if (data[forgedKey] is List) forgedKey: jsonEncode(data[forgedKey]),
        if (data[madeKey] is List) madeKey: jsonEncode([for (final j in data[madeKey] as List) ?MadeVariant.tryParse(j)].map((m) => m.toJson()).toList()),
        if (data[planKey] is Map && Plan.fromJson(Map<String, dynamic>.from(data[planKey] as Map)).days.isNotEmpty)
          planKey: jsonEncode(Plan.fromJson(Map<String, dynamic>.from(data[planKey] as Map)).toJson()),
        // A broken value (wrong types) counts as missing.
        if (!v8)
          if (data[questDaysKey] case final Map m when m.entries.every((e) => e.key is String && e.value is String))
            questDaysKey: jsonEncode(m),
        if (!v8)
          if (data[questDoneKey] case final List l when l.every((d) => d is String)) questDoneKey: jsonEncode(l),
      };
    }
    // D157: the workout on the phone goes first; only the file's stays.
    for (final k in _workoutStateKeys) {
      await _prefs.remove(k);
    }
    _preview = null;
    _swapTarget = null;
    _next.clear();
    // The sessions of the other format go: the file's are the only ones.
    await _prefs.remove(v8 ? _sessionsKey : sessionsKey);
    for (final k in [questDaysKey, questDoneKey]) {
      await _prefs.remove(k);
    }
    for (final k in keep ? [sessKey, _xpKey] : [_profileKey, _bodyKey, sessKey, _xpKey, _favoritesKey, myGearKey]) {
      out.containsKey(k) ? await _prefs.setString(k, out[k]!) : await _prefs.remove(k);
    }
    // A file with forged moves (D78) puts them back; an older file has none,
    // and the forged moves on the phone stay.
    if (out.containsKey(forgedKey)) await _prefs.setString(forgedKey, out[forgedKey]!);
    // The same for the made-up variants (R3).
    if (out.containsKey(madeKey)) await _prefs.setString(madeKey, out[madeKey]!);
    // The plan and the plan question (D118 rule): a file without them keeps
    // the phone's. The open session, the picked moves and the old quest
    // history are the file's only.
    for (final k in [planKey, openSessionKey, pickedMovesKey, questDaysKey, questDoneKey]) {
      if (out.containsKey(k)) await _prefs.setString(k, out[k]!);
    }
    if (data[planAskedKey] == true) await _prefs.setBool(planAskedKey, true);
    await _prefs.setBool(streakFrozenKey, (data['version'] as int) >= 4);
    // Old-app keys on this phone are left alone: only the migration deletes
    // them, after its own backup file.
    _load();
    _migrateIds();
    _freezeStreakXp();
    _freezeOldWorkouts();
    _migrateSessions(backup: false); // the user still has the file
    _pruneMade();
    notifyListeners();
  }

  /// DELETE CHARACTER (D139): wipes everything on the phone, like a new
  /// install. Only the language pick and the SOUND switch (D188) stay. The
  /// app then opens the setup.
  Future<void> deleteEverything() async {
    final language = _prefs.getString(I18n.prefsKey);
    final sound = _prefs.getBool(Sfx.prefsKey);
    await _prefs.clear();
    if (language != null) await _prefs.setString(I18n.prefsKey, language);
    if (sound != null) await _prefs.setBool(Sfx.prefsKey, sound);
    _preview = null;
    _swapTarget = null;
    _next.clear();
    _load();
    notifyListeners();
  }

  /// The id of the session of the last recap card shown (phone-only UI
  /// state, not in the backup). An old value is a date: the id of a session
  /// from before D150.
  static const recapSeenKey = 'recap_seen_v1';
  String? get recapSeen => _prefs.getString(recapSeenKey);
  void setRecapSeen(String sessionId) => _prefs.setString(recapSeenKey, sessionId);

  /// The session the recap card is about (D97, Q42): none while a set was
  /// done today (in the open session or a session started today); else the
  /// newest finished session with sets started before today, when it was
  /// not shown yet.
  Session? get recapSession {
    if ((_open?.totalSets ?? 0) > 0) return null;
    for (final s in history) {
      if (s.legacy || s.totalSets == 0) continue;
      if (s.date.compareTo(_today) >= 0) return null;
      return s.id == recapSeen ? null : s;
    }
    return null;
  }
}

/// A saved session read straight from the JSON, with the old target field.
typedef _RawSession = ({
  String date,
  String difficultyId,
  bool legacy,
  String? lastMarkAt,
  List<({String id, int target, int sets})> exercises,
});

/// One card of the workout carousel (D82): a Today exercise (or the CHALK
/// preview) and the card whose chips pick its variation.
class TodayEntry {
  const TodayEntry(this.exercise, this.card);

  final CatalogExercise exercise;
  final ExerciseGroup card;

  String get id => exercise.id;
}
