import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'backup.dart';
import 'dates.dart';
import 'game/content.dart';
import 'game/chalk.dart';
import 'game/exercises.dart';
import 'game/forge.dart';
import 'game/model.dart';
import 'game/plan.dart';
import 'game/reward_ladder.dart';
import 'game/rules.dart';
import 'i18n.dart' show I18n;
import 'labels.dart' show planDayLabel, planKindLabel;
import 'sound.dart';

/// Everything the app remembers, on the phone only (shared_preferences).
/// The keys and formats are in lib/game/model.dart (docs/data-schema.md).
class LogStore extends ChangeNotifier {
  LogStore(this._prefs, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now {
    _finishRestore();
    _load();
    _pruneMade(); // a record with no Today place and no sets is not kept
    Sfx.load(_prefs); // the SOUND switch (D188)
  }

  /// The keys of the phone store; the backup file uses the same names (D424).
  static const profileKey = 'profile_v1';
  static const bodyKey = 'body_history_v1';

  /// The finished sessions (D150, docs/data-schema.md §7.2): a list of
  /// session records, oldest start first. A day can have several.
  static const sessionsKey = 'sessions_v4';

  /// The open session (the workout running now), or missing: STARTED is
  /// "this key exists" (D150). Its cards and set order are in it.
  static const openSessionKey = 'open_session_v1';

  static const favoritesKey = 'favorites_v1';

  /// "My gear" (D89): the lifter's adds to and removes from the class gear
  /// ([MyGear]).
  static const myGearKey = 'my_gear_v1';

  final SharedPreferences _prefs;
  final DateTime Function() _clock;

  Profile? _profile;
  final List<BodyChange> _body = [];

  /// The finished sessions, by id.
  final Map<String, Session> _sessions = {};

  /// The open card of HOME (D422): a draft workout in memory (no sets), or,
  /// from its first set, the open session. Null: not built yet ([_shown]).
  /// Every change goes through [_put].
  Session? _card;

  /// The day page the draft was built from; null: the opening one.
  String? _rowKey;

  /// The open session (STARTED: the card has a set, D374), or null.
  Session? get _open => (_card?.totalSets ?? 0) > 0 ? _card : null;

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

  void _load() {
    final p = _json(profileKey, const {}) as Map;
    _profile = p.isEmpty ? null : Profile.fromJson(Map<String, dynamic>.from(p));
    _body
      ..clear()
      ..addAll([
        for (final b in _json(bodyKey, const []) as List) BodyChange.fromJson(Map<String, dynamic>.from(b as Map)),
      ]);
    _sessions.clear();
    _card = null;
    _rowKey = null;
    _planned.clear();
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
    _favorites
      ..clear()
      ..addAll([for (final id in _json(favoritesKey, const []) as List) if (id is String) exerciseCatalog.resolveId(id)]);
    try {
      _gear = MyGear.fromJson(_json(myGearKey, const {}));
    } on FormatException {
      _gear = MyGear.none; // a broken value: the class gear only
    }
    _picked.clear();
    _forged
      ..clear()
      ..addAll([
        for (final j in _uiList(forgedKey))
          if (j is Map && j['id'] is String) ForgedMove.fromJson(Map<String, dynamic>.from(j)),
      ]);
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
    _syncHighest();
    final area = _prefs.getString(newAreaKey);
    _newArea = area != null && areaOpenLevel(area) != null ? area : null;
    _areaLine = null;
  }

  String get _now => isoNow(_clock());
  String get _today => dateKey(_clock());

  /// Today's date key (yyyy-MM-dd), by the store's clock.
  String get today => _today;

  /// Sessions in their saved order: the oldest start first.
  static List<Session> _byStart(Iterable<Session> sessions) => sessions.toList()
    ..sort((a, b) {
      final c = a.date.compareTo(b.date);
      if (c != 0) return c;
      final t = (a.startedAt ?? '').compareTo(b.startedAt ?? '');
      return t != 0 ? t : a.id.compareTo(b.id);
    });

  static List<Object?> _recordsJson(Iterable<Session> sessions) => [for (final s in _byStart(sessions)) s.toJson()];

  void _saveSessions() => _prefs.setString(sessionsKey, jsonEncode(_recordsJson(_sessions.values)));

  /// The open session is saved from its first set (D374). A draft is not.
  void _saveCard() {
    final s = _card;
    if (s != null && s.totalSets > 0) {
      _prefs.setString(openSessionKey, jsonEncode(s.toJson()));
      return;
    }
    _prefs.remove(openSessionKey);
  }
  // -------------------------------------------------------------- profile

  /// Null until the initial setup is done.
  Profile? get profile => _profile;

  GameClass get gameClass => classById(_profile?.classId);
  /// Every lifter plans at Sweat (index 2): a day has 4 moves, and moves with a
  /// score above 3 are HARD. `Profile.difficultyId` does nothing.
  int get difficulty => 2;

  /// Every saved body change, oldest first (for charts later).
  List<BodyChange> get bodyHistory => List.unmodifiable(_body);

  /// Saves the setup. A changed body goes into [bodyHistory].
  ///
  /// Class, difficulty and area can change any time (XP does not depend on
  /// them, D406).
  void setProfile(Profile p) {
    final first = _profile;
    // The editor's draft does not know the ink, the Highest level or the kept
    // area: keep the saved ones. A new character starts at 1 (D556).
    final saved = p.copyWith(
        createdAt: first?.createdAt.isNotEmpty == true ? first!.createdAt : _now,
        ink: first != null && p.ink == 'natural' ? first.ink : p.ink,
        highestLevel: first != null ? first.highestLevel ?? p.highestLevel : p.highestLevel ?? 1,
        keptAreaId: first?.keptAreaId ?? p.keptAreaId);
    _profile = saved;
    _prefs.setString(profileKey, jsonEncode(saved.toJson()));
    if (_body.isEmpty || !_body.last.character.sameBody(p.character)) {
      _body.add(BodyChange(at: _now, character: p.character));
      _prefs.setString(bodyKey, jsonEncode([for (final b in _body) b.toJson()]));
    }
    _syncHighest();
    notifyListeners();
  }

  /// The level now, from the sets that are left (XP is never saved).
  int get levelNow => levelFor(totalXp).level;

  /// The Highest level (D556): the larger of the saved one and the level now.
  /// It never goes down: removing sets, UNDO, DISCARD, MELT and a rule change
  /// only lower the level now. 1 before the setup.
  int get highestLevel => max(_profile?.highestLevel ?? 1, levelNow);

  /// Saves the Highest level when it is new (D556): on load and after every
  /// change of the sets. Quiet: it makes no unlock moment, only a set does
  /// (D559). A profile with no field is an old character (D558): it gets the
  /// level now, and an area above it is kept for good (D572).
  void _syncHighest() {
    final p = _profile;
    if (p == null) return;
    final now = levelNow;
    final stored = p.highestLevel;
    if (stored != null && stored >= now) return;
    final area = areaOpenLevel(p.areaId);
    _profile = p.copyWith(
      highestLevel: now,
      keptAreaId: stored == null && p.keptAreaId == null && area != null && area > now ? p.areaId : p.keptAreaId,
    );
    _prefs.setString(profileKey, jsonEncode(_profile!.toJson()));
  }

  // ----------------------------------------------- the new area (D567, D576, D577)

  /// The phone key of the new-area dot: the id of the area a set opened and the
  /// lifter has not looked at yet. LOAD BACKUP and DELETE CHARACTER clear it.
  static const newAreaKey = 'new_area_v1';

  String? _newArea;

  /// The area behind the lime dot on the level button; null: no dot.
  String? get newArea => _newArea;

  /// The coach line waits for this area (memory only): after the LEVEL burst
  /// and until the next set or a Buddy tap.
  String? _areaLine;
  String? get areaLine => _areaLine;

  /// A set opened area [id] (the higher one, when two): the dot and the coach
  /// line wait for the lifter (D567, D576).
  void announceNewArea(String id) {
    if (areaOpenLevel(id) == null) return;
    _newArea = id;
    _areaLine = id;
    _prefs.setString(newAreaKey, id);
    notifyListeners();
  }

  /// The Level menu opened: the dot goes (D567).
  void clearNewAreaDot() {
    if (_newArea == null) return;
    _newArea = null;
    _prefs.remove(newAreaKey);
    notifyListeners();
  }

  /// The next set or a Buddy tap: the coach line goes.
  void clearAreaLine() {
    if (_areaLine == null) return;
    _areaLine = null;
    notifyListeners();
  }

  /// The areas that are open: the ones the Highest level opens on the Reward
  /// ladder, and the kept area of an old character (D570, D572).
  Set<String> get openAreaIds => {...openAt(highestLevel).areas, ?_profile?.keptAreaId};

  /// The mark colour (D110): only one the Highest level opens. A saved ink
  /// stays if the level later drops.
  void setInk(String id) {
    final p = _profile;
    if (p == null || p.ink == id || !inkOpen(id, highestLevel)) return;
    _profile = p.copyWith(ink: id);
    _prefs.setString(profileKey, jsonEncode(_profile!.toJson()));
    notifyListeners();
  }

  // --------------------------------------------------- favorites and picks

  /// Favorite exercises (D53, D72): the star saves the exact exercise (the
  /// variant), not the card.
  Set<String> get favorites => Set.unmodifiable(_favorites);

  bool isFavorite(String exerciseId) => _favorites.contains(exerciseId);

  void toggleFavorite(String exerciseId) {
    if (!_favorites.remove(exerciseId)) _favorites.add(exerciseId);
    _prefs.setString(favoritesKey, jsonEncode(_favorites.toList()));
    notifyListeners();
  }

  /// The exercises picked on each card, the last one first: group key ->
  /// ids. Kept on the phone, so the exercise picked is still there after
  /// leaving the workout or the app. In the backup (D419).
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


  /// FOCUS (D170): the body parts (ids of [bodyParts]) the lifter trains,
  /// one value for the whole app, not per day. Empty: all six parts. Kept
  /// on the phone only: not in the backup.
  static const planFocusKey = 'plan_focus_v1';
  /// The body parts only; a saved JUMP, CARRY or CARDIO (an older focus) is dropped.
  static final _focusIds = [for (final b in bodyParts) b.id];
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

  /// The forged moves (D72, lib/game/forge.dart), kept on the phone and in
  /// the backup file.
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
    // FORGE IT adds it to the card as CHALK's "+" does (D79); a plan day's
    // CHALK picks it itself.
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

  /// The sets logged in the app: of every saved session and the open one
  /// (D512). Below 3, a newly opened set nudges.
  int get setsInApp => [..._sessions.values, ?_open].fold(0, (a, s) => a + s.totalSets);

  /// How many workouts are saved: it changes when a workout ends.
  int get savedCount => _sessions.length;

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
    if (_favorites.remove(id)) _prefs.setString(favoritesKey, jsonEncode(_favorites.toList()));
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
    // LAST TIME and the plan day are read again. The empty card keeps its picks:
    // they are not saved anywhere else (D455).
    if (cardKey != freeKey) _dropDraft();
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

  /// STARTED (D374): the open card has a set. Nothing else decides it: not
  /// the cards, not the date.
  bool get started => _open != null;

  /// The open session (the workout running now), or null.
  Session? get openSession => _open;

  // ------------------------------------------------- the open card (D422)

  /// The day pages that are no plan day: LAST TIME, the empty card (no plan,
  /// no history) and + NEW WORKOUT.
  static const lastKey = 'last', freeKey = 'free', newKey = 'new';

  /// The card shown: the open session, else the draft (made on first use).
  Session get _shown => _card ??= _draftFor(_rowKey);

  /// The done set left open for edit on each day page (day -> exercise, sets
  /// today, set index), kept in memory for the app session so it is still open
  /// when you come back to the day. Not saved. A set logged or deleted changes
  /// the sets count, so its entry no longer fits and is dropped on read.
  final Map<String, ({String id, int sets, int at})> _openEdits = {};

  /// Keeps (or with null, drops) the open done set of day [day].
  void keepOpenEdit(String day, ({String id, int sets, int at})? edit) {
    if (edit == null) {
      _openEdits.remove(day);
    } else {
      _openEdits[day] = edit;
    }
  }

  /// The open done set kept for day [day], if it still fits the sets today.
  ({String id, int sets, int at})? openEditOf(String day) {
    final e = _openEdits[day];
    if (e == null) return null;
    if (setsToday(e.id) != e.sets || e.at >= e.sets) {
      _openEdits.remove(day);
      return null;
    }
    return e;
  }

  /// The page of the card shown: a plan day id, [lastKey], [freeKey] or
  /// [newKey].
  String get cardKey {
    if (_rowKey == newKey && !started) return newKey;
    final from = _shown.from;
    return from?.planDayId ?? (from?.kind == 'last' ? lastKey : freeKey);
  }

  /// The day pages before the first set, left to right (D448, D485): the plan
  /// days in plan order, or LAST TIME with no plan (D450), then + NEW WORKOUT.
  /// With no plan and no history only the empty card. The Home opens on
  /// today's page ([nextPlanDay]).
  List<String> get dayPages => _plan != null
      ? [for (final d in _plan!.days) d.id, newKey]
      : lastDayQuest != null
          ? const [lastKey, newKey]
          : const [freeKey];

  /// The page HOME opens on: today's plan day, else LAST TIME (no plan),
  /// else the empty card.
  String get _openingKey => nextPlanDay?.id ?? (_plan == null && lastDayQuest != null ? lastKey : freeKey);

  /// A draft of page [key] (null: the opening one). A page that is gone
  /// gives the opening one.
  Session _draftFor(String? key) {
    final k = key ?? _openingKey;
    final day = _plan?.dayById(k);
    final last = k == lastKey && _plan == null ? lastDayQuest : null; // D450
    if (day == null && last == null && k != freeKey && k != newKey) return _draftFor(null);
    final (from, moves) = day != null
        ? (SessionFrom.plan(day.id), questTemplate(day))
        : last != null
            ? (SessionFrom.last(last.id), [for (final m in last.moves) m.id])
            : (const SessionFrom.picked(), const <String>[]);
    return Session(id: '', date: _today, from: from, moves: moves);
  }

  /// The cards of day page [key] as it opens, without opening it (D482): the
  /// neighbour pages of the swipe and the row of days. The page shown gives its
  /// own cards. A page that is gone has none.
  List<TodayEntry> cardsOf(String key) {
    if (key == cardKey) return _entriesOf(todayIds);
    if (key != lastKey && _plan?.dayById(key) == null) return const [];
    final draft = _draftFor(key);
    return _entriesOf(draft.from?.planDayId == key || draft.from?.kind == 'last' ? draft.moves : const []);
  }

  /// + NEW WORKOUT with its first pick (D483): a new plan day at the end (a
  /// plan is made when there is none) with exercise [id], opened. Null when a workout is open or
  /// the list has no such exercise.
  PlanDay? addPlanDayWith(String id) =>
      started || !exerciseCatalog.byId.containsKey(id) ? null : _appendDay(id);

  PlanDay _appendDay(String id) {
    final d = PlanDay(id: freshPlanDayId(), exercises: [id]);
    _plan = Plan([...?_plan?.days, d]);
    _savePlan();
    openCard(d.id);
    return d;
  }

  /// Plan day [id] goes to place [index] (0 = the first; past an end: that
  /// end).
  void moveDayTo(String id, int index) {
    final days = [...?_plan?.days];
    final i = days.indexWhere((d) => d.id == id);
    if (i < 0) return;
    final k = index.clamp(0, days.length - 1);
    if (k == i) return;
    // The page shown stays (read before today moves). Today is a place, not
    // a day (D620): the day that lands on today's place is today.
    if (!started) _rowKey = cardKey;
    final todayAt = days.indexWhere((d) => d.id == nextPlanDay?.id);
    days.insert(k, days.removeAt(i));
    if (todayAt >= 0) {
      _prefs.setString(todayPinKey, jsonEncode({'day': days[todayAt].id, 'after': _lastPlanSession?.id}));
    }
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

  /// Page [key]: its draft takes the place of the one shown (D422).
  /// Nothing happens in a workout.
  void openCard(String key) {
    if (started) return;
    _rowKey = key;
    _card = null;
    _planned.clear();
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
    final was0 = _card?.totalSets ?? 0;
    _card = !was && next.totalSets > 0 ? _stamp(next) : next;
    if (!was && started) _rowKey = null;
    if (was && !started) {
      _rowKey = cardKey;
      // Its plan day was removed in the workout: today's page opens.
      final day = _card!.from?.planDayId;
      if (day != null && _plan?.dayById(day) == null) {
        _card = null;
        _rowKey = null;
      }
    }
    if (persist) _saveCard();
    if (persist && next.totalSets != was0) _syncHighest();
  }

  /// The draft [s] with its first set: it starts now. A card whose only set was taken back today keeps
  /// its id, so UNDO and LOG SET do not roll CRITICAL again.
  Session _stamp(Session s) {
    final at = _now;
    return Session(
      id: s.id.isNotEmpty && s.date == _today ? s.id : _newSessionId(at),
      date: _today,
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

  /// The cards of the workout, in order (D79): [_editable], then every
  /// exercise with sets that is not in it, so that no set is without a card
  /// (D493). Two variations of one move can both be there; each one is its
  /// own card (D490). Only exercises the list has.
  List<String> get todayIds {
    final ids = _editable;
    return [
      ...ids,
      for (final e in _shown.exercises)
        if (e.sets > 0 && !ids.contains(e.exerciseId) && exerciseCatalog.byId.containsKey(e.exerciseId)) e.exerciseId,
    ];
  }

  /// A plan day's card takes no more exercises ([maxDayMoves]).
  bool get dayFull => _cardDay != null && _editable.length >= maxDayMoves;

  /// Whether CHALK shows [id] as added: an exercise taken out of the plan
  /// can be added again.
  bool isAdded(String id) => _editable.contains(id);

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
    _closeCard();
    return true;
  }

  /// DISCARD of FINISH (D376): the open session goes with its sets, so their XP
  /// goes too (and the level follows, it is never saved).
  void cancelWorkout() {
    if (_open != null) _closeCard();
  }

  /// The workout is over: HOME opens on its first row again.
  void _closeCard() {
    _card = null;
    _rowKey = null;
    _planned.clear();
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

  /// The trash (D479): exercise [id] leaves the plan day and the workout with
  /// its logged sets, so their XP goes too. With no set left the workout is a
  /// draft again (D457). True when it was the only card: a plan day goes with
  /// it and + NEW WORKOUT opens (with the last day the plan goes too); a
  /// one-off's workout ends.
  bool removeExercise(String id) {
    final before = todayIds;
    if (!before.contains(id)) return false;
    final only = before.length == 1;
    final day = _cardDay;
    _next.remove(id);
    _rowPlan.remove(id);
    _planned.remove(id);
    if (only && day != null) {
      cancelWorkout(); // the open sets are all of this exercise
      removePlanDay(day.id);
      openCard(_plan == null ? _openingKey : newKey);
    } else if (only && started) {
      cancelWorkout();
    } else {
      if (day != null) _saveToday(_editable..remove(id));
      _put(_shown.copyWith(
        moves: [for (final x in _shown.moves) if (x != id) x],
        exercises: [for (final e in _shown.exercises) if (e.exerciseId != id) e],
        setOrder: [for (final x in _shown.setOrder) if (x != id) x],
      ));
      _pickNeighbour(id, before);
      notifyListeners();
    }
    _pruneMade();
    return only;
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

  /// Exercise [id] leaves the open card with its sets (MELT). When the last card of a workout goes, the session ends like
  /// DISCARD with no confirm (D151).
  void _dropFromCard(String id) {
    final list = todayIds;
    if (!list.contains(id)) return;
    final rest = [...list]..remove(id);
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
  /// (D79). No workout starts; the first set does that. On + NEW WORKOUT the
  /// first one makes the plan day (D483).
  void addToToday(String id) {
    if (cardKey == newKey) {
      addPlanDayWith(id);
      return;
    }
    _addToToday([id]);
    _pruneMade();
    // Before the first set the open set stays on the first card (D500): the
    // new card takes the pick only in a workout, or as the only card.
    if (started || todayIds.length == 1) setPickedCard(id);
    notifyListeners();
  }

  /// Exercise [id] goes to place [index] of the cards an edit changes (0 = the
  /// first; past an end: that end). The open row stays on its exercise (D443, D444).
  void moveInTodayTo(String id, int index) {
    final list = _editable;
    final i = list.indexOf(id);
    if (i < 0) return;
    final j = index.clamp(0, list.length - 1);
    if (j == i) return;
    list
      ..removeAt(i)
      ..insert(j, id);
    final open = openSet?.id;
    _saveToday(list);
    if (open != null) setPickedCard(open);
    notifyListeners();
  }

  /// The exercises (variations) a finished session trained, each one once,
  /// in its order. Exercises the list no longer has are left out.
  List<CatalogExercise> sessionMoves(Session s) {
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

  /// Today's day after a move of the plan days (D620): `{"day": id, "after":
  /// session id or null}`. It counts while the last plan workout is still
  /// `after`; a new plan workout makes the cycle count from it again.
  static const todayPinKey = 'plan_today_pin_v1';

  /// Set once the plan setup question was answered (yes or no).
  static const planAskedKey = 'plan_asked_v1';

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
        _plan = p.days.isEmpty ? null : p;
      }
    } on FormatException {
      // A broken value: no plan.
    }
    _placeStraySets();
  }

  /// Old data (D493): an exercise with sets in the open workout that its plan
  /// day does not have (the old NOT IN THE PLAN) joins the end of the day. It
  /// runs after each read of the phone, so after LOAD BACKUP too; once an
  /// exercise is in the day there is nothing left to do.
  void _placeStraySets() {
    final s = _open;
    final day = switch (s?.from?.planDayId) { final id? => _plan?.dayById(id), _ => null };
    if (s == null || day == null) return;
    final ids = questTemplate(day);
    final stray = [
      for (final e in s.exercises)
        if (e.sets > 0 && !ids.contains(e.exerciseId) && exerciseCatalog.byId.containsKey(e.exerciseId)) e.exerciseId,
    ];
    if (stray.isEmpty) return;
    _plan = _plan!.withDay(day.copyWith(exercises: [...ids, ...stray]));
    _savePlan();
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
    _prefs.remove(todayPinKey);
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
    final last = _lastPlanSession;
    // A move of the days set today's day (D620) and no plan workout came since.
    if (_todayPin case {'day': final String day, 'after': final after} when after == last?.id) {
      if (p.dayById(day) case final d?) return d;
    }
    if (last == null) return p.days.first;
    final i = p.days.indexWhere((x) => x.id == last.from!.planDayId);
    return p.days[(i + 1) % p.days.length];
  }

  /// The last workout with sets on a day of the plan now.
  Session? get _lastPlanSession {
    final p = _plan;
    if (p == null) return null;
    for (final s in history) {
      if (s.totalSets == 0) continue;
      final id = s.from?.planDayId;
      if (id != null && p.dayById(id) != null) return s;
    }
    return null;
  }

  Map<String, Object?>? get _todayPin {
    final raw = _prefs.getString(todayPinKey);
    if (raw == null) return null;
    try {
      return (jsonDecode(raw) as Map).cast<String, Object?>();
    } catch (_) {
      return null;
    }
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
  /// it, else the new day's card opens. Null when the card is
  /// empty.
  PlanDay? saveTodayAsDay(String? kind, {String? name}) {
    if (todayIds.isEmpty) return null;
    final d = PlanDay(id: freshPlanDayId(), kind: kind, name: name, exercises: todayIds);
    _plan = Plan([...?_plan?.days, d]);
    _savePlan();
    if (_open != null) {
      _put(_open!.copyWith(from: SessionFrom.plan(d.id)));
      notifyListeners();
    } else {
      openCard(d.id);
    }
    return d;
  }

  /// Every card of the workout has at least one set in this session.
  bool get allTodayCardsHaveSets {
    final ids = todayIds;
    return ids.isNotEmpty && ids.every((id) => setsToday(id) > 0);
  }

  /// The cards of the list (D82): one per Today exercise. No catalog after
  /// them: CHALK is the way to the other exercises.
  List<TodayEntry> get carousel => _entriesOf(todayIds);

  List<TodayEntry> _entriesOf(List<String> ids) {
    final out = <TodayEntry>[];
    for (final id in ids) {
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

  /// Every finished session, by id. The open session is not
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
  /// first one starts the workout (D374). On a one-off card the exercise
  /// becomes a card (D79, D82). It never writes the plan: on a plan day's card
  /// an exercise the day does not have takes no set (D493).
  void addSet(String id) {
    if (_cardDay == null) _addToToday([id]);
    if (inToday(id)) _addSet(id);
  }

  void _addSet(String id) {
    _areaLine = null; // the next set ends the new-area line (D567)
    // A weighted move logs the set's weight and reps (D84), carried from
    // the set before (this session, else the last session with this exercise).
    // The first set takes what the strip set before it (D85).
    // After the last set goes, the next one takes its values (D193).
    final first = _next.remove(id) ?? _rowPlan[id]?.remove(setsToday(id));
    _rowPlan[id]?.remove(setsToday(id));
    final log = isWeighted(id) ? [..._logPadded(id, setsToday(id)), first ?? _defaultLog(id, setsToday(id))] : null;
    _edit((l) {
      final i = l.indexWhere((e) => e.exerciseId == id);
      return i < 0
          ? (l..add(SessionExercise(exerciseId: id, sets: 1, log: log ?? const [])))
          : (l..[i] = l[i].copyWith(sets: l[i].sets + 1, log: log));
    }, order: [..._shown.setOrder, id]);
  }

  /// One working set less, with its weight and reps (D84): set [at] (0 = the
  /// first; the trash, D446), else the last. After the last, the next set
  /// starts with its values (D193). An exercise with no
  /// sets left keeps its card and its entry, with 0 sets.
  void removeSet(String id, [int? at]) {
    final n = setsToday(id);
    final k = at ?? n - 1;
    if (k < 0 || k >= n) return;
    if (k == n - 1) {
      final gone = _logPadded(id, n).last;
      if (isWeighted(id) && !gone.isEmpty) {
        _next[id] = gone;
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
    // A card that was there only for its sets goes with its last one.
    _pickNeighbour(id, before);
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
  List<Session> get _pastNewestFirst => _sessions.values.toList()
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
  /// or by a delete (D193, the last set gone). In memory only.
  final Map<String, SetLog> _next = {};

  /// The values the first set of [id] in this session will get: the
  /// strip's, else the last session's last set (carried), else empty weight
  /// and [startReps].
  SetLog nextSetLog(String id) => _rowPlan[id]?[setsToday(id)] ?? _next[id] ?? _defaultLog(id, setsToday(id));

  /// The planned values the lifter typed on an unlogged row of [id], by row
  /// (0 = the first). Each row keeps its own (owner, 20 Dec 2026). In memory
  /// only.
  final Map<String, Map<int, SetLog>> _rowPlan = {};

  /// The lifter types a value on unlogged row [k] of [id]: only that row
  /// changes. A value given is typed.
  void setPlannedSetLog(String id, int k, {double? kg, int? reps}) {
    final old = plannedSetLog(id, k);
    (_rowPlan[id] ??= {})[k] = SetLog(
      kg: kg ?? old.kg,
      reps: reps ?? old.reps,
      kgTyped: old.kgTyped || kg != null,
      repsTyped: old.repsTyped || reps != null,
    );
    notifyListeners();
  }

  /// A tap on the check of unlogged row [k] of [id], before [addSet]: the next
  /// set takes that row's planned values. A row past the first unlogged one is
  /// logged in its place (sets are kept in order).
  void stagePlannedSet(String id, int k) {
    if (k == setsToday(id) || !isWeighted(id)) return; // its own values are taken by addSet
    _next[id] = plannedSetLog(id, k);
    _rowPlan[id]?.remove(k);
  }

  /// A tap on a lit check: logged set [at] of [id] goes (its XP too) and its
  /// values stay on the first unlogged row, typed.
  void uncheckSet(String id, int at) {
    final n = setsToday(id);
    if (at < 0 || at >= n) return;
    final gone = setLogs(id)[at];
    removeSet(id, at);
    if (isWeighted(id) && !gone.isEmpty) {
      (_rowPlan[id] ??= {})[n - 1] = SetLog(kg: gone.kg, reps: gone.reps, kgTyped: true, repsTyped: true);
      notifyListeners();
    }
  }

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
  /// carried. A move with a reps input never starts with no reps (D471).
  SetLog _defaultLog(String id, int k) {
    final log = _carriedLog(id, k);
    if (log.reps != null || !isWeighted(id)) return log;
    return SetLog(kg: log.kg, reps: lastSetLog(id)?.reps ?? startReps);
  }

  /// The reps of an exercise with no logged reps (D471).
  static const startReps = 8;

  SetLog _carriedLog(String id, int k) {
    if (isWeighted(id)) {
      final last = lastDaySets(id);
      if (last != null && k < last.log.length && !last.log[k].isEmpty) return last.log[k].carried;
    }
    final carried = lastSetLog(id)?.carried ?? const SetLog();
    // A move with no load: the weight starts at 0 kg.
    return carried.kg == null && !isLoadedMove(id) ? SetLog(kg: 0, reps: carried.reps) : carried;
  }

  // ------------------------------------------------ the card's set rows (D235)

  /// The planned sets of a move with no last day: one row (D505).
  static const defaultTargetSets = 1;

  /// The target of exercise [id]: the set count of its last day (D111),
  /// else [defaultTargetSets].
  int targetSets(String id) => lastDaySets(id, sameMove: true)?.sets ?? defaultTargetSets;

  /// ONE MORE SET (D230): the planned rows of each card of the open card.
  /// In memory only: no set, no XP.
  final Map<String, int> _planned = {};

  /// The rows the card of [id] plans: the target, or more after ONE MORE SET.
  int plannedSets(String id) => _planned[id] ?? targetSets(id);

  /// ONE MORE SET: one planned row past the target, and past the sets done.
  void addPlannedSet(String id) {
    _planned[id] = max(plannedSets(id), setsToday(id)) + 1;
    notifyListeners();
  }

  /// The one open set of the list (D443): the first unlogged row (D453) of
  /// the picked card, else of the next card below that has one, then from the
  /// top (D454). Null: every planned row is logged.
  ({String id, int at})? get openSet {
    final ids = [for (final e in carousel) e.id];
    final from = max(0, ids.indexOf(pickedCard ?? ''));
    for (var i = 0; i < ids.length; i++) {
      final id = ids[(from + i) % ids.length];
      final done = setsToday(id);
      if (done < plannedSets(id)) return (id: id, at: done);
    }
    return null;
  }

  /// The values a ghost row [k] (0 = set 1, at or past the sets done) of
  /// [id] shows: the coming set's, else set k of the last day, else the
  /// coming set's again. Weighted moves only have values.
  SetLog plannedSetLog(String id, int k) {
    final own = _rowPlan[id]?[k];
    if (own != null && k >= setsToday(id)) return own;
    final n = setsToday(id);
    // A row past the coming one does not follow what the lifter typed on the
    // rows above it: each row keeps its own value.
    final next = k <= n ? nextSetLog(id) : (_next[id] ?? _defaultLog(id, n));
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
  /// [key] or only for exercise [id] when given. Every set earns (D491). Set
  /// numbers count per move: all the exercises of one move share them (D55),
  /// for the CRITICAL! roll, also when they are separate cards (D82).
  static int _setsXp(Session s, [String? key, String? id]) {
    final n = <String, int>{};
    var xp = 0;
    for (final e in s.exercises) {
      final g = exerciseCatalog.groupKeyOf(e.exerciseId);
      for (var i = 0; i < e.sets; i++) {
        final k = n[g] = (n[g] ?? 0) + 1;
        if ((key == null || key == g) && (id == null || id == e.exerciseId)) xp += xpForSet(critical: isCritical(s.id, g, k));
      }
    }
    return xp;
  }

  /// XP is never saved: it is counted from the sets that are left (D416,
  /// D428), the open session's too.
  int get totalXp => [..._sessions.values, ?_open].fold(0, (a, s) => a + xpOfSession(s));

  /// XP a session brought: its sets and the first-set bonus (D160).
  int xpOfSession(Session s) => s.totalSets == 0 ? 0 : _setsXp(s) + xpFirstSetOfSession;

  /// XP of card [key] in the open session so far (with criticals).
  int groupXpToday(String key) {
    final s = _open;
    return s == null ? 0 : _setsXp(s, key);
  }

  /// XP of the sets of exercise [id] in the open session so far (with criticals; the set
  /// numbers are its move's, D55).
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
    return setsToday(id) > 0 && isCritical(_open!.id, g, n);
  }

  /// What the last set of exercise [id] in the open session earned (D95), for the burst:
  /// the same numbers as [_setsXp].
  /// [firstOfSession]: the only set of the session; [xp] then holds the session bonus
  /// too, when it is really given.
  ({int xp, bool critical, bool firstOfSession}) lastSetReward(String id) {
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
    if (s == null || entry == null || entry.sets == 0) return (xp: 0, critical: false, firstOfSession: false);
    final crit = isCritical(s.id, g, n);
    var xp = xpForSet(critical: crit);
    final first = s.totalSets == 1;
    if (first) xp += xpFirstSetOfSession;
    return (xp: xp, critical: crit, firstOfSession: first);
  }

  // ----------------------------------------------------------------- backup

  /// Backup file contents: what the player made (D419), by the key names of
  /// the phone store ([readBackup] reads it).
  String backupJson() => const JsonEncoder.withIndent(' ').convert({
        'app': 'pumplex',
        'version': backupVersion,
        if (_profile != null) profileKey: _profile!.toJson(),
        bodyKey: [for (final b in _body) b.toJson()],
        sessionsKey: _recordsJson(_sessions.values),
        if (_open != null) openSessionKey: _open!.toJson(),
        favoritesKey: _favorites.toList(),
        myGearKey: _gear.toJson(),
        // The forged moves (D78) and the made-up variants (R3): sessions
        // point to them by id.
        forgedKey: [for (final f in _forged) f.toJson()],
        madeKey: [for (final m in _made) m.toJson()],
        if (_plan != null) planKey: _plan!.toJson(),
        pickedVariantsKey: _picked,
      });

  /// What a load replaces: the backup's keys, and the phone's picks that
  /// belong to the data that goes.
  static const _restoredKeys = [
    profileKey, bodyKey, sessionsKey, openSessionKey, favoritesKey, myGearKey, forgedKey, madeKey, planKey, todayPinKey,
    pickedVariantsKey, pickedCardKey, newAreaKey,
  ];

  /// Puts checked [values] in place of the data. Every write starts before
  /// the first wait, so no tap can write between them; the pending mark goes
  /// last.
  Future<void> _restore(Map<String, String> values) {
    final writes = [
      for (final k in _restoredKeys) values[k] == null ? _prefs.remove(k) : _prefs.setString(k, values[k]!),
      _prefs.remove(restorePendingKey),
    ];
    return Future.wait(writes);
  }

  /// A load the app did not finish (it was closed half way) is written now.
  void _finishRestore() {
    try {
      final j = _json(restorePendingKey, const {});
      if (j is Map && j.isNotEmpty) _restore(Map<String, String>.from(j));
    } on FormatException {
      _prefs.remove(restorePendingKey); // the mark itself was not written
    }
  }

  /// LOAD BACKUP (D421): the whole file replaces the data, or nothing
  /// changes. Throws a [FormatException] for a file [readBackup] refuses.
  Future<void> importBackup(String raw) async {
    final values = readBackup(raw);
    if (values == null) throw const FormatException('Not a PUMPLEX backup');
    // The checked file first, in one write ([_finishRestore]).
    await _prefs.setString(restorePendingKey, jsonEncode(values));
    final written = _restore(values);
    _forgetCard();
    _load();
    _pruneMade();
    notifyListeners();
    await written;
  }

  /// Memory-only card state of the data that goes.
  void _forgetCard() {
    _next.clear();
    _rowPlan.clear();
    _chalk.clear();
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
    _forgetCard();
    _load();
    notifyListeners();
  }
}

/// One card of the list (D82): a Today exercise and the move it is a variation
/// of.
class TodayEntry {
  const TodayEntry(this.exercise, this.card);

  final CatalogExercise exercise;
  final ExerciseGroup card;

  String get id => exercise.id;
}
