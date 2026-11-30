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

/// Everything the app remembers, on the phone only (shared_preferences).
/// The keys and formats are in lib/game/model.dart (docs/data-schema.md).
class LogStore extends ChangeNotifier {
  LogStore(this._prefs, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now {
    _load();
    _migrateIds();
    _freezeStreakXp();
    _freezeOldWorkouts();
    removedKeys.forEach(_prefs.remove);
  }

  static const _profileKey = 'profile_v1';
  static const _bodyKey = 'body_history_v1';
  static const _sessionsKey = 'sessions_v3';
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
  final Map<String, Session> _sessions = {};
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
          amount: xp + xpFirstSetOfDay,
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
    _endedCache = null;
    final p = _json(_profileKey, const {}) as Map;
    _profile = p.isEmpty ? null : Profile.fromJson(Map<String, dynamic>.from(p));
    _body
      ..clear()
      ..addAll([
        for (final b in _json(_bodyKey, const []) as List) BodyChange.fromJson(Map<String, dynamic>.from(b as Map)),
      ]);
    _sessions
      ..clear()
      ..addAll({
        for (final e in (_json(_sessionsKey, const {}) as Map).entries)
          e.key as String: Session.fromJson(e.key as String, Map<String, dynamic>.from(e.value as Map))
              .withExerciseIds(exerciseCatalog.resolveId), // old ids of merged exercises (D90)
      });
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
            _picked[e.key as String] = [
              for (final id in {for (final id in e.value as List) if (id is String) exerciseCatalog.resolveId(id)}) id,
            ];
          }
        }
      }
    } on FormatException {
      // A broken value is only UI state: start without picks.
    }
    _loadPlan();
    _loadToday(); // after the picks: the old Today needs them (D82)
    _pruneMade(); // a record with no Today place and no sets is not kept
  }

  String get _now => isoNow(_clock());
  String get _today => dateKey(_clock());

  /// Sessions as saved: date -> session.
  static Map<String, Object?> _sessionsJson(Iterable<Session> sessions) =>
      {for (final s in sessions) s.date: s.toJson()};

  void _saveSessions() => _prefs.setString(_sessionsKey, jsonEncode(_sessionsJson(_sessions.values)));
  void _saveEvents() => _prefs.setString(_xpKey, jsonEncode([for (final e in _events) e.toJson()]));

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
      _sessions.putIfAbsent(s.date, () => s);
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
  /// Class, difficulty and area can change any time. Each session keeps
  /// the ones it was made with, so its XP never changes. Today's workout is
  /// made again with the new choices only while it has no sets.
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
    final t = _sessions[_today];
    if (t != null &&
        !t.legacy &&
        t.totalSets == 0 &&
        (t.classId != p.classId || t.difficultyId != p.difficultyId || t.areaId != p.areaId)) {
      _sessions.remove(_today);
      _saveSessions();
    } else if (t != null && !t.legacy && t.areaId != p.areaId) {
      // The area is only the look and the marks (no XP): a change shows on
      // today's workout at once, also after sets (D64).
      _sessions[_today] = t.copyWith(areaId: p.areaId);
      _saveSessions();
    }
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
  /// exercise picked on that card last, else its simplest exercise.
  void _favoritesToVariants() {
    final moved = {
      for (final f in _favorites)
        if (exerciseCatalog.byId.containsKey(f) || exerciseCatalog.byKey[f] == null)
          f
        else
          (_picked[f]?.firstOrNull ?? exerciseCatalog.byKey[f]!.variants.first.id),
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
  /// today, else the simplest.
  CatalogExercise variantFor(ExerciseGroup g) {
    final ids = {for (final v in g.variants) v.id};
    final picked = _picked[g.key]?.where(ids.contains).firstOrNull;
    if (picked != null) return exerciseCatalog.byId[picked]!;
    // A favorite exercise of the card (D72), when nothing was picked.
    final fav = g.variants.where((v) => _favorites.contains(v.id)).firstOrNull;
    if (fav != null) return fav;
    final used = todaySession?.exercises.lastWhere((e) => ids.contains(e.exerciseId) && e.sets > 0,
        orElse: () => const SessionExercise(exerciseId: ''));
    if (used != null && used.exerciseId.isNotEmpty) return exerciseCatalog.byId[used.exerciseId]!;
    return g.variants.first;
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
  String? get pickedCard {
    final id = _prefs.getString(pickedCardKey);
    return id == null ? null : exerciseCatalog.resolveId(id); // an old id of a merged exercise (D90)
  }
  void setPickedCard(String key) {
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
    if (toToday) setPickedCard(move.id);
    if (toToday) _addToToday([move.id]); // FORGE IT adds the move to Today (D79); a plan day picks it itself
    notifyListeners();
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

  /// All the working sets of exercise [id], on every day.
  int allSets(String id) => _sessions.values
      .expand((s) => s.exercises)
      .where((e) => e.exerciseId == id)
      .fold(0, (a, e) => a + e.sets);

  /// MELT on the FORGE card in edit mode (D78): forged move [id] is
  /// deleted. It leaves Today, the favorites and the list, and its sets on
  /// every day go too (so does their XP: XP is worked out from the sets).
  void meltForged(String id) {
    if (forgedById(id) == null) return;
    removeFromToday(id);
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
    final live = todayIds.toSet();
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

  /// TODAY (D79, D82): the exercises (variations) the lifter put in today's
  /// list, in order. Two variations of one move can both be there (a cable
  /// fly and a dumbbell fly); each one is its own carousel card. Kept on the
  /// phone with the day it belongs to: `{"date": "yyyy-MM-dd", "exercises":
  /// [ids]}`. A new day starts empty. UI data, not in the backup: the
  /// exercises with sets are in the day's session.
  static const todayKey = 'today_v2';

  /// The old Today (card keys), read once and changed to [todayKey].
  static const oldTodayKey = 'today_v1';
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
          final g = k is String ? exerciseCatalog.byKey[k] : null;
          if (g == null) continue;
          final of = {for (final v in g.variants) v.id};
          final done = [
            for (final e in s == null || s.legacy ? const <SessionExercise>[] : s.exercises)
              if (e.sets > 0 && of.contains(e.exerciseId)) e.exerciseId,
          ];
          final add = done.isNotEmpty ? done : [_picked[g.key]?.where(of.contains).firstOrNull ?? g.variants.first.id];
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

  /// Today's exercises, in order: the ones put in today (a set, a CHALK
  /// "+", FORGE IT, COPY), then any exercise with sets today not in the
  /// list. The day rule is the sessions' one (D6): the list of another day
  /// is gone, so an exercise with 0 sets does not stay past its day. Only
  /// exercises the list has.
  List<String> get todayIds {
    final out = <String>[if (_todayDate == _today) ..._todaySaved];
    final ended = _ended;
    for (final e in todaySession?.exercises ?? const <SessionExercise>[]) {
      // A finished workout's exercises (D140) do not come back on their own.
      if (e.sets > 0 && !out.contains(e.exerciseId) && !ended.contains(e.exerciseId)) out.add(e.exerciseId);
    }
    return [for (final id in out) if (exerciseCatalog.byId.containsKey(id)) id];
  }

  /// The exercises of today's finished workouts (FINISH, D140): phone-only
  /// UI state, not in the backup. Another day: none.
  static const endedKey = 'ended_today_v1';
  ({String date, Set<String> ids})? _endedCache;

  Set<String> get _ended {
    final c = _endedCache ??= _readEnded();
    return c.date == _today ? c.ids : const {};
  }

  ({String date, Set<String> ids}) _readEnded() {
    try {
      final j = _json(endedKey, const {});
      if (j is Map && j['date'] is String && j['ids'] is List) {
        return (date: j['date'] as String, ids: {for (final id in j['ids'] as List) if (id is String) id});
      }
    } on FormatException {
      // A broken value is only UI state: nothing ended.
    }
    return (date: '', ids: const <String>{});
  }

  /// FINISH (D140): the workout ends and the workout selection shows again.
  /// Today's cards leave Today; their sets stay in today's session (the
  /// history and the XP keep them) and the day stays marked done.
  void endWorkout() {
    final ids = todayIds;
    if (ids.isEmpty) return;
    final ended = {..._ended, ...ids};
    _endedCache = (date: _today, ids: ended);
    _prefs.setString(endedKey, jsonEncode({'date': _today, 'ids': ended.toList()}));
    _saveToday(const []);
    _preview = null;
    _prefs.remove(pickedCardKey);
    notifyListeners();
  }

  /// Whether exercise (variation) [id] is in Today.
  bool inToday(String id) => todayIds.contains(id);

  /// Puts exercises [ids] at the end of Today (each one once) and saves the
  /// list. No notify: the callers do it.
  void _addToToday(Iterable<String> ids) {
    final list = todayIds;
    final add = [for (final id in ids) if (exerciseCatalog.byId.containsKey(id) && !list.contains(id)) id];
    if (add.isEmpty && _todayDate == _today) return;
    _saveToday({...list, ...add}.toList());
    if (ids.contains(_preview)) _preview = null;
  }

  void _saveToday(List<String> ids) {
    _todayDate = _today;
    _todaySaved
      ..clear()
      ..addAll(ids);
    _prefs.setString(todayKey, jsonEncode({'date': _today, 'exercises': ids}));
  }

  /// The delete button on a Today card (D82): exercise [id] leaves Today,
  /// and today's sets of it go too (so does their XP: XP is worked out from
  /// the sets). Other variations of the same move keep theirs. The carousel
  /// goes to the card in its place, else the one before.
  void removeFromToday(String id) {
    final list = todayIds;
    final i = list.indexOf(id);
    if (i < 0) return;
    final rest = [...list]..removeAt(i);
    _saveToday(rest);
    if (_preview == id) _preview = null;
    if (pickedCard == id) {
      if (rest.isEmpty) {
        _prefs.remove(pickedCardKey);
      } else {
        setPickedCard(rest[min(i, rest.length - 1)]);
      }
    }
    if (setsToday(id) > 0) {
      _edit((l) => l..removeWhere((e) => e.exerciseId == id)); // notifies
    }
    if (rest.isEmpty) {
      _clearQuestDone();
      if ((todaySession?.totalSets ?? 0) == 0 && _questDays.remove(_today) != null) _saveQuestDays();
    }
    _pruneMade();
    notifyListeners();
  }

  /// The CHALK "+" (D81): exercise [id] joins Today and is shown (D79).
  void addToToday(String id) {
    final target = _swapTarget;
    _swapTarget = null;
    if (target != null && target != id && todayIds.contains(target) && exerciseCatalog.byId.containsKey(id)) {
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

  /// [id] takes the place of [target] in Today; the sets of [target] today go.
  void _swapIn(String target, String id) {
    final list = todayIds..remove(id);
    final i = list.indexOf(target);
    list[i] = id;
    _saveToday(list);
    if (_preview == id || _preview == target) _preview = null;
    if (setsToday(target) > 0) _edit((l) => l..removeWhere((e) => e.exerciseId == target));
  }

  /// MOVE EARLIER / MOVE LATER: exercise [id] moves [delta] places in the
  /// saved Today list (an exercise in Today only by its sets is saved into
  /// it). The carousel stays on it.
  void moveInToday(String id, int delta) {
    final list = todayIds;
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

  /// The starter Today (D98, TODAY IS NEVER EMPTY): the first setup gives
  /// an empty Today the plan's first day ([acceptQuest]), else a full-body
  /// day ([buildDay]) for the mode and the lit gear. Only when no session
  /// has sets and Today is empty. No notify without a plan: the caller does it.
  /// [fallback] false (the lifter's own plan): no full-body day when no plan
  /// day has moves, so Today starts empty (D138).
  void seedStarterToday({bool fallback = true}) {
    if (todayIds.isNotEmpty || _sessions.values.any((s) => s.exercises.any((e) => e.sets > 0))) return;
    // TODAY IS NEVER EMPTY: the plan's first day, else a full-body day
    // sized by the mode (lib/game/plan.dart).
    final first = _plan?.days.where(planDayHasMoves).firstOrNull;
    if (first != null) {
      acceptQuest(first.id);
      return;
    }
    if (fallback) _addToToday(buildDay('full', difficulty: difficulty, fits: fitsMyGear));
  }

  /// A modifier chip on the card of exercise [from] picked exercise [to]
  /// (D55). On a Today card the chip changes that card's variation: [to]
  /// takes the place of [from] in Today. When [to] is in Today already, the
  /// carousel goes there (no duplicates). When [from] has sets today, it
  /// stays (its sets are done) and [to] comes right after it. On the CHALK
  /// preview, the preview becomes [to].
  void changeVariant(String from, String to) {
    _remember(to);
    if (from != to) {
      final list = todayIds;
      final i = list.indexOf(from);
      if (i >= 0 && !list.contains(to)) {
        if (setsToday(from) > 0) {
          list.insert(i + 1, to);
        } else {
          list[i] = to;
        }
        _saveToday(list);
      } else if (i >= 0 && setsToday(from) == 0) {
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

  /// BACK TO TODAY on the CHALK sheet (D81): the words are wiped and the
  /// carousel goes to the first Today card, or to the start of the list
  /// when Today is empty (no card picked).
  void backToToday() {
    _chalk.clear();
    _preview = null;
    final first = todayIds.firstOrNull;
    if (first != null) {
      setPickedCard(first);
    } else {
      _prefs.remove(pickedCardKey);
    }
    notifyListeners();
  }

  /// The exercises (variations) a past day trained, each one once, in the
  /// order of the day, worked out from the saved session. Exercises the
  /// list no longer has are left out.
  List<CatalogExercise> dayMoves(String date) {
    final s = _sessions[date];
    if (s == null || s.legacy) return const [];
    final seen = <String>{};
    return [
      for (final e in s.exercises)
        if (e.sets > 0 && exerciseCatalog.byId[e.exerciseId] != null && seen.add(e.exerciseId))
          exerciseCatalog.byId[e.exerciseId]!,
    ];
  }

  /// The days before today with exercises to copy, newest first (COPY A
  /// PAST DAY, D79).
  List<String> get pastDays => [
        for (final s in _sessions.values)
          if (s.date.compareTo(_today) < 0 && dayMoves(s.date).isNotEmpty) s.date,
      ]..sort((a, b) => b.compareTo(a));

  /// COPY: the variations done on day [date] join Today; the sets do not (D79).
  void copyDay(String date) {
    final ids = [for (final e in dayMoves(date)) e.id];
    if (ids.isEmpty) return;
    _addToToday(ids);
    _clearQuestDone();
    setPickedCard(ids.first);
    notifyListeners();
  }

  // ------------------------------------------- plan and quests (never empty)

  /// The training plan (lib/game/plan.dart), kept on the phone and in the
  /// backup. Null: no plan.
  static const planKey = 'plan_v1';

  /// Set once the plan setup question was answered (yes or no).
  static const planAskedKey = 'plan_asked_v1';

  /// Which plan day was accepted as the quest of each date: date -> plan day id.
  static const questDaysKey = 'quest_days_v1';

  Plan? _plan;
  final Map<String, String> _questDays = {};

  void _loadPlan() {
    _plan = null;
    _questDays.clear();
    try {
      final j = _json(planKey, const {});
      if (j is Map && j['days'] is List) {
        final p = Plan.fromJson(Map<String, dynamic>.from(j));
        _plan = p.days.isEmpty ? null : _fillOldDays(p);
      }
    } on FormatException {
      // A broken value: no plan.
    }
    try {
      final j = _json(questDaysKey, const {});
      if (j is Map) {
        for (final e in j.entries) {
          if (e.key is String && e.value is String) _questDays[e.key as String] = e.value as String;
        }
      }
    } on FormatException {
      // A broken value: no quest history.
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

  /// Plan day [d] has moves (an empty day is never offered).
  bool planDayHasMoves(PlanDay d) => questTemplate(d).isNotEmpty;

  void _savePlan() =>
      _plan == null ? _prefs.remove(planKey) : _prefs.setString(planKey, jsonEncode(_plan!.toJson()));
  void _saveQuestDays() => _prefs.setString(questDaysKey, jsonEncode(_questDays));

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
        if (!keep.contains(d.id) && _questDays.containsValue(d.id)) {
          final id = freshPlanDayId(taken: taken);
          taken.add(id);
          days.add(PlanDay(id: id, kind: d.kind, name: d.name, exercises: d.exercises));
        } else {
          days.add(d);
        }
      }
      p = Plan(days);
    }
    _plan = p == null || p.days.isEmpty ? null : p;
    _savePlan();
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
      (_plan ?? Plan(const [])).newDayId(used: {..._questDays.values, ...taken});

  /// The quest history: date -> plan day id.
  Map<String, String> get questDays => Map.unmodifiable(_questDays);

  /// The next plan day: the one after the newest trained day (a session
  /// with sets) that had a quest, today left out; wrapping. It never moves
  /// by the calendar: a missed week is the same day. No history: the first
  /// day. An empty day (no moves) is skipped. Null when there is no plan
  /// or every day is empty.
  PlanDay? get nextPlanDay {
    final p = _plan;
    if (p == null) return null;
    PlanDay? from(int i) {
      for (var k = 0; k < p.days.length; k++) {
        final d = p.days[(i + k) % p.days.length];
        if (planDayHasMoves(d)) return d;
      }
      return null;
    }

    // Today counts once its workout is finished (D140): NEXT UP moves on.
    final done = questDoneToday;
    final dates = _questDays.keys.where((d) => d != _today || done).toList()..sort((a, b) => b.compareTo(a));
    for (final d in dates) {
      final s = _sessions[d];
      if (s == null || s.legacy || s.totalSets == 0) continue;
      final i = p.days.indexWhere((x) => x.id == _questDays[d]);
      if (i >= 0) return from(i + 1);
    }
    return from(0);
  }

  /// The quests to offer: [nextPlanDay] first, then the other plan days
  /// with moves in cycle order.
  List<PlanDay> get questOptions {
    final p = _plan, next = nextPlanDay;
    if (p == null || next == null) return const [];
    final i = p.days.indexOf(next);
    return [
      for (var k = 0; k < p.days.length; k++)
        if (planDayHasMoves(p.days[(i + k) % p.days.length])) p.days[(i + k) % p.days.length],
    ];
  }

  /// The plan day accepted today, or null.
  PlanDay? get questToday {
    final id = _questDays[_today];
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

  /// ACCEPT QUEST: plan day [planDayId]'s exercises join Today, and today
  /// is that day's quest. The carousel goes to the first card.
  void acceptQuest(String planDayId) {
    final d = _plan?.dayById(planDayId);
    if (d == null) return;
    final ids = questTemplate(d);
    _addToToday(ids);
    _clearQuestDone();
    _questDays[_today] = d.id;
    _saveQuestDays();
    if (ids.isNotEmpty) setPickedCard(ids.first);
    notifyListeners();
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

  /// ACCEPT the side quest: its exercises join Today (no plan day).
  void acceptSideQuest() {
    final ids = sideQuest;
    _addToToday(ids);
    _clearQuestDone();
    if (ids.isNotEmpty) setPickedCard(ids.first);
    notifyListeners();
  }

  /// LAST TIME: the newest past day with moves ([pastDays]), its label
  /// (its plan day's name or kind text when it had a quest, else the kind
  /// text of [dayKindOf]) and kind. Accepting it is [copyDay].
  ({String date, String label, String kind, List<CatalogExercise> moves})? get lastDayQuest {
    final date = pastDays.firstOrNull;
    if (date == null) return null;
    final moves = dayMoves(date);
    final q = _questDays[date] == null ? null : _plan?.dayById(_questDays[date]!);
    final kind = q?.kind ?? dayKindOf(moves);
    return (date: date, label: q != null ? planDayLabel(q, _plan) : planKindLabel(kind), kind: kind, moves: moves);
  }

  /// Today's list is not the quest day's template (KEEP / SAVE AS DAY).
  bool get todayDiffersFromQuest {
    final q = questToday;
    return q != null && !listEquals(todayIds, questTemplate(q));
  }

  /// KEEP: today's quest day gets today's list as its template.
  void keepTodayInQuest() {
    final q = questToday;
    if (q == null || todayIds.isEmpty) return;
    _plan = _plan!.withDay(q.copyWith(exercises: todayIds));
    _savePlan();
    notifyListeners();
  }

  /// SAVE AS DAY: a new plan day of [kind] with today's list (a plan is
  /// made when there is none); today is its quest. Null when the plan has
  /// [maxPlanDays] days already.
  PlanDay? saveTodayAsDay(String kind, {String? name}) {
    final p = _plan ?? Plan(const []);
    if (p.days.length >= maxPlanDays || todayIds.isEmpty) return null;
    final d = PlanDay(id: freshPlanDayId(), kind: kind, name: name, exercises: todayIds);
    _plan = Plan([...p.days, d]);
    _savePlan();
    _questDays[_today] = d.id;
    _saveQuestDays();
    notifyListeners();
    return d;
  }

  /// COMPLETE QUEST: the dates whose workout was marked done.
  static const questDoneKey = 'quest_done_v1';

  List<String> get _questDone {
    try {
      final j = _json(questDoneKey, const []);
      return j is List ? [for (final d in j) if (d is String) d] : [];
    } on FormatException {
      return [];
    }
  }

  /// Today's workout was marked done (COMPLETE QUEST).
  bool get questDoneToday => _questDone.contains(_today);

  /// Today is no longer marked done (a new quest, an empty Today, no sets).
  void _clearQuestDone() {
    final l = _questDone;
    if (l.remove(_today)) _prefs.setString(questDoneKey, jsonEncode(l));
  }

  /// Every Today card has at least one set today.
  bool get allTodayCardsHaveSets {
    final ids = todayIds;
    return ids.isNotEmpty && ids.every((id) => setsToday(id) > 0);
  }

  /// COMPLETE QUEST: marks today done, only when today has a set. No XP;
  /// the day stays open (D6).
  void completeQuest() {
    if ((todaySession?.totalSets ?? 0) == 0 || questDoneToday) return;
    _prefs.setString(questDoneKey, jsonEncode([..._questDone, _today]));
    notifyListeners();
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

  /// Every session (legacy too), by date.
  Map<String, Session> get sessions => Map.unmodifiable(_sessions);

  /// Training days, newest first (skipped days are not shown).
  List<Session> get history =>
      _sessions.values.where((s) => s.trained).toList()..sort((a, b) => b.date.compareTo(a.date));

  /// Today's session, once something was marked or changed today.
  Session? get todaySession {
    final s = _sessions[_today];
    return s == null || s.legacy ? null : s;
  }

  /// Today's working sets of exercise [id].
  int setsToday(String id) =>
      todaySession?.exercises.where((e) => e.exerciseId == id).firstOrNull?.sets ?? 0;

  /// Today's working sets of all the exercises of card [key] (D55).
  int groupSetsToday(String key) => (todaySession?.exercises ?? const <SessionExercise>[])
      .where((e) => exerciseCatalog.groupKeyOf(e.exerciseId) == key)
      .fold(0, (a, e) => a + e.sets);

  void _edit(List<SessionExercise> Function(List<SessionExercise> list) edit) {
    final s = todaySession ??
        Session(
          date: _today,
          classId: gameClass.id,
          difficultyId: difficulties[difficulty].id,
          areaId: areaById(_profile?.areaId).id,
        );
    _sessions[_today] = s.copyWith(lastMarkAt: _now, exercises: edit([...s.exercises]));
    _saveSessions();
    if (_sessions[_today]!.totalSets == 0) _clearQuestDone();
    notifyListeners();
  }

  /// Tap on the world: one more working set of exercise [id]. The first
  /// set on an exercise puts that variation in Today (D79, D82).
  void addSet(String id) {
    _addToToday([id]);
    _addSet(id);
  }

  void _addSet(String id) {
    // A weighted move logs the set's weight and reps (D84), carried from
    // the set before (today, else the last day with this exercise).
    // The first set takes what the strip set before it (D85).
    final first = setsToday(id) == 0 ? _next.remove(id) : null;
    final log = isWeighted(id) ? [..._logPadded(id, setsToday(id)), first ?? _defaultLog(id, setsToday(id))] : null;
    _edit((l) {
      final i = l.indexWhere((e) => e.exerciseId == id);
      return i < 0
          // The score now sets the XP tier of the day's sets (D91).
          ? (l..add(SessionExercise(exerciseId: id, sets: 1, log: log ?? const [], score: exerciseCatalog.byId[id]?.score, loaded: isLoadedMove(id) && !forgedMoves.containsKey(id))))
          : (l..[i] = l[i].copyWith(sets: l[i].sets + 1, log: log));
    });
  }

  /// Hold on the world: one working set less (for a wrong tap), with its
  /// weight and reps (D84). An exercise with no sets left leaves the session.
  void removeSet(String id) {
    if (setsToday(id) == 0) return;
    _edit((l) {
      final i = l.indexWhere((e) => e.exerciseId == id);
      final e = l[i];
      return e.sets == 1
          ? (l..removeAt(i))
          : (l..[i] = e.copyWith(sets: e.sets - 1, log: e.log.take(e.sets - 1).toList()));
    });
  }

  // -------------------------------------------------- weight and reps (D84)

  /// The tools that load a weight (D84, D93): barbell, dumbbell, kettlebell,
  /// cable, machine (and Smith machine), EZ bar. They pay the loaded XP rate.
  static const weightedEquipment = {'barbell', 'dumbbell', 'kettlebells', 'cable', 'machine', 'e-z curl bar'};

  /// Whether exercise [id] is a loaded move (D93). XP only, not the log.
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

  /// Today's set logs of exercise [id], one per set (empty for sets with none).
  List<SetLog> setLogs(String id) => _logPadded(id, setsToday(id));

  List<SetLog> _logPadded(String id, int n) {
    final log = todaySession?.exercises.where((e) => e.exerciseId == id).firstOrNull?.log ?? const <SetLog>[];
    return [for (var k = 0; k < n; k++) k < log.length ? log[k] : const SetLog()];
  }

  /// The last set log of exercise [id] with values: today's, else the last
  /// day's with that exercise. Null with no history.
  SetLog? lastSetLog(String id) {
    final today = setLogs(id).lastWhere((l) => !l.isEmpty, orElse: () => const SetLog());
    if (!today.isEmpty) return today;
    final days = _sessions.keys.where((d) => d.compareTo(_today) < 0).toList()..sort();
    for (final d in days.reversed) {
      final log = _sessions[d]!.exercises.where((e) => e.exerciseId == id).firstOrNull?.log ?? const <SetLog>[];
      final last = log.lastWhere((l) => !l.isEmpty, orElse: () => const SetLog());
      if (!last.isEmpty) return last;
    }
    return null;
  }

  /// The coming first set of exercise [id] (D85): what the strip shows
  /// before any set today. In memory only.
  final Map<String, SetLog> _next = {};

  /// The values the first set of [id] today will get: the strip's, else
  /// the last day's last set (carried), else empty.
  SetLog nextSetLog(String id) => _next[id] ?? _defaultLog(id, setsToday(id));

  /// The newest day before today with sets of exercise [id]: its date, the
  /// log of every set (empty logs for sets with no values) and its set count.
  /// Null with none. With no day of this variation and [sameMove], the
  /// newest day of another variation of the same move: [other] is its id.
  ({String date, List<SetLog> log, int sets, String? other})? lastDaySets(String id, {bool sameMove = false}) {
    final all = lastDaysSets(id, days: 1 << 30, sameMove: sameMove);
    // Own days first; with none, the newest day of another variation.
    return all.where((d) => d.other == null).firstOrNull ?? all.firstOrNull;
  }

  /// The newest days (newest first, at most [days]) before today with sets
  /// of [id], as [lastDaySets] returns them. With [sameMove] a day with no
  /// set of this variation counts when it has sets of another variation of
  /// the move ([other] is its id); per day this variation wins.
  List<({String date, List<SetLog> log, int sets, String? other})> lastDaysSets(String id, {int days = 3, bool sameMove = false}) {
    final keys = _sessions.keys.where((d) => d.compareTo(_today) < 0).toList()..sort();
    final move = sameMove ? exerciseCatalog.groupOf(id) : null;
    final out = <({String date, List<SetLog> log, int sets, String? other})>[];
    for (final d in keys.reversed) {
      if (out.length >= days) break;
      final es = _sessions[d]!.exercises.where((e) => e.sets > 0);
      final own = es.where((e) => e.exerciseId == id).firstOrNull;
      final e = own ?? (move == null ? null : es.where((e) => identical(exerciseCatalog.groupOf(e.exerciseId), move)).firstOrNull);
      if (e == null) continue;
      out.add((
        date: d,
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
  /// value given is saved as typed. Log only: XP does not change.
  void setSetLog(String id, int index, {double? kg, int? reps}) {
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
    });
  }

  // ------------------------------------------------------------------- XP

  /// Set XP of a session (docs/rules.md §1, set by set; the tier of each
  /// entry's saved score, D91), only for card
  /// [key] or only for exercise [id] when given. Sets count per card: all
  /// the exercises of one move share the 10-set cap and the set numbers
  /// (D55), also when they are separate Today cards (D82).
  static int _setsXp(Session s, [String? key, String? id]) {
    final d = difficultyIndex(s.difficultyId);
    final n = <String, int>{};
    var xp = 0;
    for (final e in s.exercises) {
      final g = exerciseCatalog.groupKeyOf(e.exerciseId);
      for (var i = 0; i < e.sets; i++) {
        final k = n[g] = (n[g] ?? 0) + 1;
        if ((key == null || key == g) && (id == null || id == e.exerciseId)) xp += xpForSet(setNumber: k, difficulty: d, score: e.score, loaded: e.loaded, critical: isCritical(s.date, g, k));
      }
    }
    return xp;
  }

  /// All XP events: the saved ones (legacy, and the old streak and
  /// achievement XP) and the computed ones (sets, day = first set of the
  /// day). See lib/game/model.dart.
  List<XpEvent> get xpEvents {
    final out = [..._events];
    // A day frozen by D54 already holds its first-set bonus.
    final frozen = {for (final e in _events) if (e.source == 'workout') e.ref};
    for (final s in _sessions.values) {
      if (s.legacy || s.totalSets == 0) continue;
      final at = s.lastMarkAt ?? '${s.date}T00:00:00';
      out.add(XpEvent(at: at, source: 'sets', amount: _setsXp(s), ref: s.date));
      if (!frozen.contains(s.date)) {
        out.add(XpEvent(at: s.firstMarkAt ?? at, source: 'day', amount: xpFirstSetOfDay, ref: s.date));
      }
    }
    return out;
  }

  int get totalXp => xpEvents.fold(0, (a, e) => a + e.amount);

  /// Saved XP events that belong to one day's session.
  static const _sessionSources = {'legacy', 'streak', 'workout'};

  /// XP a session brought: sets and the first-set bonus, plus its saved
  /// events (legacy: the old-app day; old streak bonus; old workout, D54).
  int xpOfSession(Session s) {
    final saved = _events
        .where((e) => e.ref == s.date && _sessionSources.contains(e.source))
        .fold(0, (a, e) => a + e.amount);
    if (s.legacy || s.totalSets == 0) return saved;
    final day = _events.any((e) => e.ref == s.date && e.source == 'workout') ? 0 : xpFirstSetOfDay;
    return _setsXp(s) + day + saved;
  }

  /// XP of card [key] today so far (with criticals).
  int groupXpToday(String key) {
    final s = todaySession;
    return s == null ? 0 : _setsXp(s, key);
  }

  /// XP of the sets of exercise [id] today so far (with criticals; the set
  /// numbers and the cap are its move's, D55).
  int xpToday(String id) {
    final s = todaySession;
    return s == null ? 0 : _setsXp(s, exerciseCatalog.groupKeyOf(id), id);
  }

  /// Whether the last set of exercise [id] today was a critical set. Its
  /// number on the move is the one [_setsXp] gives it.
  bool lastSetCritical(String id) {
    final g = exerciseCatalog.groupKeyOf(id);
    var n = 0;
    for (final e in todaySession?.exercises ?? const <SessionExercise>[]) {
      if (exerciseCatalog.groupKeyOf(e.exerciseId) == g) n += e.sets;
      if (e.exerciseId == id) break;
    }
    return setsToday(id) > 0 && n <= xpSetsPerExercise && isCritical(_today, g, n);
  }

  /// What the last set of exercise [id] today earned (D95), for the burst:
  /// the same numbers as [_setsXp]. [critical] only within the set cap.
  /// [firstOfDay]: the only set of the day; [xp] then holds the day bonus
  /// too, when it is really given. [moveSet] is the set number on the move.
  ({int xp, bool critical, bool firstOfDay, int moveSet}) lastSetReward(String id) {
    final s = todaySession;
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
    if (s == null || entry == null || entry.sets == 0) return (xp: 0, critical: false, firstOfDay: false, moveSet: 0);
    final crit = n <= xpSetsPerExercise && isCritical(_today, g, n);
    var xp = xpForSet(setNumber: n, difficulty: difficultyIndex(s.difficultyId), score: entry.score, loaded: entry.loaded, critical: crit);
    final first = s.totalSets == 1;
    if (first && !_events.any((e) => e.ref == s.date && e.source == 'workout')) xp += xpFirstSetOfDay;
    return (xp: xp, critical: crit, firstOfDay: first, moveSet: n);
  }

  // ----------------------------------------------------------------- backup

  /// 4: no achievements, and the old streak XP is in the XP events (D34).
  /// 5: no gear (D38).
  /// 6: favorites; exercise ids from the exercise list (D50, D53).
  /// 7: my gear (D89).
  static const backupVersion = 7;

  /// A parsed backup file of version 3 to 7 with no profile: loading it
  /// keeps the profile, body, favorites and my gear ([importBackup]).
  static bool backupKeepsProfile(Map data) =>
      data['version'] is int && (data['version'] as int) >= 3 && data[_profileKey] is! Map;

  /// Backup file contents: every key of docs/data-schema.md §4.
  String backupJson() => const JsonEncoder.withIndent(' ').convert({
        'app': 'pumplex',
        'version': backupVersion,
        if (_profile != null) _profileKey: _profile!.toJson(),
        _bodyKey: [for (final b in _body) b.toJson()],
        _sessionsKey: _sessionsJson(_sessions.values),
        _xpKey: [for (final e in _events) e.toJson()],
        _favoritesKey: _favorites.toList(),
        myGearKey: _gear.toJson(),
        // The forged moves (D78): sessions point to them by id.
        forgedKey: [for (final f in _forged) f.toJson()],
        // The made-up variants (R3): sessions point to them by id.
        madeKey: [for (final m in _made) m.toJson()],
        // The plan and the quest history (TODAY IS NEVER EMPTY).
        if (_plan != null) planKey: _plan!.toJson(),
        questDaysKey: _questDays,
        questDoneKey: _questDone,
        if (planAsked) planAskedKey: true,
      });

  /// Replaces everything with a backup file. Version 7 is [backupJson];
  /// version 6 is the same with no my gear (the class gear only).
  /// Versions 3 to 5 have no favorites, and their old exercise lists are
  /// frozen on import (D54). Versions 3 and 4 may hold achievements or gear (ignored); version 3
  /// has no saved streak XP (worked out again on import). Version 2 (the old app) goes through the same migration: its workout
  /// days become legacy sessions with legacy XP; there is no profile, so
  /// the setup runs again.
  ///
  /// A file of version 3 to 7 with no profile (for example one made by
  /// tools/import_original.mjs) replaces only the sessions and XP: the
  /// profile, body, favorites and my gear on the phone stay. Its sessions
  /// with no class, mode or area take the current profile's.
  Future<void> importBackup(String raw) async {
    final data = jsonDecode(raw);
    if (data is! Map || data['app'] != 'pumplex' || ![2, 3, 4, 5, 6, 7].contains(data['version'])) {
      throw const FormatException('Not a PUMPLEX backup');
    }
    final keep = backupKeepsProfile(data);
    if (keep && _profile != null && data[_sessionsKey] is Map) {
      final now = _profile!.toJson();
      for (final s in (data[_sessionsKey] as Map).values) {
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
      for (final e in (data[_sessionsKey] as Map? ?? const {}).entries) {
        Session.fromJson(e.key as String, Map<String, dynamic>.from(e.value as Map));
      }
      for (final e in data[_xpKey] as List? ?? const []) {
        XpEvent.fromJson(Map<String, dynamic>.from(e as Map));
      }
      for (final b in data[_bodyKey] as List? ?? const []) {
        BodyChange.fromJson(Map<String, dynamic>.from(b as Map));
      }
      out = {
        if (p is Map) _profileKey: jsonEncode(p),
        _bodyKey: jsonEncode(data[_bodyKey] ?? const []),
        _sessionsKey: jsonEncode(data[_sessionsKey] ?? const {}),
        _xpKey: jsonEncode(data[_xpKey] ?? const []),
        if (data[_favoritesKey] is List) _favoritesKey: jsonEncode(data[_favoritesKey]),
        if (data[myGearKey] is Map) myGearKey: jsonEncode(MyGear.fromJson(data[myGearKey]).toJson()),
        if (data[forgedKey] is List) forgedKey: jsonEncode(data[forgedKey]),
        if (data[madeKey] is List) madeKey: jsonEncode([for (final j in data[madeKey] as List) ?MadeVariant.tryParse(j)].map((m) => m.toJson()).toList()),
        if (data[planKey] is Map && Plan.fromJson(Map<String, dynamic>.from(data[planKey] as Map)).days.isNotEmpty)
          planKey: jsonEncode(Plan.fromJson(Map<String, dynamic>.from(data[planKey] as Map)).toJson()),
        // A broken value (wrong types) counts as missing: the phone's stays.
        if (data[questDaysKey] case final Map m when m.entries.every((e) => e.key is String && e.value is String))
          questDaysKey: jsonEncode(m),
        if (data[questDoneKey] case final List l when l.every((d) => d is String)) questDoneKey: jsonEncode(l),
      };
    }
    for (final k in keep ? [_sessionsKey, _xpKey] : [_profileKey, _bodyKey, _sessionsKey, _xpKey, _favoritesKey, myGearKey]) {
      out.containsKey(k) ? await _prefs.setString(k, out[k]!) : await _prefs.remove(k);
    }
    // A file with forged moves (D78) puts them back; an older file has none,
    // and the forged moves on the phone stay.
    if (out.containsKey(forgedKey)) await _prefs.setString(forgedKey, out[forgedKey]!);
    // The same for the made-up variants (R3).
    if (out.containsKey(madeKey)) await _prefs.setString(madeKey, out[madeKey]!);
    // The plan, the quest history and the plan question (D118 rule): a file
    // without them keeps the phone's.
    for (final k in [planKey, questDaysKey, questDoneKey]) {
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
    notifyListeners();
  }

  /// DELETE CHARACTER (D139): wipes everything on the phone, like a new
  /// install. Only the language pick stays. The app then opens the setup.
  Future<void> deleteEverything() async {
    final language = _prefs.getString(I18n.prefsKey);
    await _prefs.clear();
    if (language != null) await _prefs.setString(I18n.prefsKey, language);
    _load();
    notifyListeners();
  }

  /// The day of the last recap card shown (phone-only UI state, not in the backup).
  static const recapSeenKey = 'recap_seen_v1';
  String? get recapSeen => _prefs.getString(recapSeenKey);
  void setRecapSeen(String date) => _prefs.setString(recapSeenKey, date);

  /// The session the recap card is about: today has no sets, and the newest
  /// session with sets is from an earlier day that was not shown yet.
  Session? get recapSession {
    if ((todaySession?.totalSets ?? 0) > 0) return null;
    for (final s in history) {
      if (s.legacy || s.totalSets == 0 || s.date.compareTo(_today) >= 0) continue;
      return s.date == recapSeen ? null : s;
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
