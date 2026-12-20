// PUMPLEX saved data (docs/data-schema.md; smaller since D416-D424).
//
// Keys (shared_preferences, JSON strings):
//   profile_v1        Profile + Character (current values)
//   body_history_v1   List of BodyChange
//   sessions_v4       List of the finished Sessions
//   open_session_v1   The open Session, or missing
//
// Choices made here, where the schema leaves room:
// - Times are local ISO-8601 strings without a zone ("2026-11-21T18:02:11").
// - BodyChange also stores `sex`, so a history entry is a full body.
// - XP is not saved: it is always computed from the sets (D416).
// - A session lists only the exercises with sets that day, in the order
//   of the first set. Exercise ids are free-exercise-db ids (D50).

import 'reward_ladder.dart';
import 'rules.dart';

String isoNow(DateTime t) => t.toIso8601String().split('.').first;

class Character {
  const Character({
    this.sex = 'male',
    this.height = defaultHeight,
    this.muscle = defaultMuscle,
    this.fat = defaultFat,
    this.bodyKg,
    this.skin = defaultSkin,
    this.hair = defaultHair,
    this.hairStyle = defaultHairStyle,
    this.facialHair = defaultFacialHair,
    this.beardColour = defaultHair,
    this.name,
  });

  /// 'male' or 'female'.
  final String sex;

  /// Slider values 0..100. The creator shows height in metres and fat as
  /// body weight in kg (rules.dart); the saved value stays 0..100.
  final int height, muscle, fat;

  /// The body weight picked on the WEIGHT slider, in 1 kg steps (D224); [fat]
  /// follows it for the picture. Null for older saves: the weight comes from [fat].
  final int? bodyKg;

  /// The body weight shown, in kg.
  int get weight => bodyKg ?? weightKg(fat);

  /// Head looks (ids in rules.dart: skinIds, hairIds, hairStyleIds, facialHairIds).
  final String skin, hair, hairStyle, facialHair;

  /// The beard's colour, a hair colour id. Its own pick: it never follows the
  /// hair (D215). A new lifter and an old save start with the hair colour.
  final String beardColour;
  final String? name;

  bool get female => sex == 'female';

  Character copyWith({String? sex, int? height, int? muscle, int? fat, int? bodyKg, String? skin, String? hair, String? hairStyle, String? facialHair, String? beardColour}) =>
      Character(
        sex: sex ?? this.sex,
        height: height ?? this.height,
        muscle: muscle ?? this.muscle,
        fat: bodyKg != null ? fatFor(bodyKg) : fat ?? this.fat,
        // A new fat without a weight drops the old weight.
        bodyKg: bodyKg ?? (fat != null ? null : this.bodyKg),
        skin: skin ?? this.skin,
        hair: hair ?? this.hair,
        hairStyle: hairStyle ?? this.hairStyle,
        facialHair: facialHair ?? this.facialHair,
        beardColour: beardColour ?? this.beardColour,
        name: name,
      );

  /// Same body and looks (the name does not count).
  bool sameBody(Character o) =>
      o.sex == sex &&
      o.height == height &&
      o.muscle == muscle &&
      o.fat == fat &&
      o.bodyKg == bodyKg &&
      o.skin == skin &&
      o.hair == hair &&
      o.hairStyle == hairStyle &&
      o.facialHair == facialHair &&
      o.beardColour == beardColour;

  Map<String, dynamic> toJson() => {
        'sex': sex,
        'height': height,
        'muscle': muscle,
        'fat': fat,
        if (bodyKg != null) 'kg': bodyKg,
        'skin': skin,
        'hair': hair,
        'hairStyle': hairStyle,
        'facialHair': facialHair,
        'beardColour': beardColour,
        if (name != null) 'name': name,
      };

  /// Saved data from before the head looks gets the default looks; from
  /// before D209 it keeps the hair the atlas drew and its beard ('beard' is 'full').
  factory Character.fromJson(Map<String, dynamic> j) {
    final sex = j['sex'] == 'female' ? 'female' : 'male';
    final hair = _id(_brown(j['hair']), hairIds, defaultHair);
    final kg = j['kg'] is num ? (j['kg'] as num).round().clamp(minWeightKg, maxWeightKg) : null;
    return Character(
        sex: sex,
        height: _pct(j['height'], defaultHeight),
        muscle: _stop(j['muscle'], defaultMuscle),
        fat: kg != null ? fatFor(kg) : _pct(j['fat'], defaultFat),
        bodyKg: kg,
        skin: _id(_keptSkin(j['skin']), skinIds, defaultSkin),
        hair: hair,
        hairStyle: _id(j['hairStyle'], hairStyleIds, oldHairStyle(sex)),
        facialHair: j['facialHair'] == 'beard' ? 'full' : _id(j['facialHair'], facialHairIds, defaultFacialHair),
        // Saved before D215: the beard was drawn in the hair colour.
        beardColour: _id(_brown(j['beardColour']), hairIds, hair),
        name: j['name'] as String?,
      );
  }

  @override
  bool operator ==(Object other) => other is Character && sameBody(other) && other.name == name;

  @override
  int get hashCode => Object.hash(sex, height, muscle, fat, bodyKg, skin, hair, hairStyle, facialHair, beardColour, name);
}

int _pct(Object? v, int fallback) => v is num ? v.toInt().clamp(0, 100) : fallback;

/// MUSCLE goes in the 5 art stops (D223): a saved in-between value takes the nearest stop.
int _stop(Object? v, int fallback) => nearestStop(_pct(v, fallback));

/// Dark brown and auburn were too close to brown: saved ones are brown now (D219).
Object? _brown(Object? v) => v == 'darkbrown' || v == 'auburn' ? 'brown' : v;

/// Porcelain, olive and brown were too close to a neighbour: saved ones take
/// the nearest kept skin (D222).
Object? _keptSkin(Object? v) => switch (v) { 'porcelain' => 'fair', 'olive' => 'light', 'brown' => 'deep', _ => v };

String _id(Object? v, List<String> ids, String fallback) => ids.contains(v) ? v as String : fallback;

/// BODY_CHANGE: the sliders at one moment.
class BodyChange {
  const BodyChange({required this.at, required this.character});

  final String at;
  final Character character;

  /// The body only: a history entry has no name.
  Map<String, dynamic> toJson() => {'at': at, ...character.toJson()..remove('name')};

  factory BodyChange.fromJson(Map<String, dynamic> j) =>
      BodyChange(at: j['at'] as String, character: Character.fromJson(j));
}

/// PROFILE + CHARACTER: the current choices.
class Profile {
  const Profile({
    required this.character,
    required this.classId,
    this.difficultyId = 'sweat',
    required this.areaId,
    this.schemaVersion = 1,
    this.createdAt = '',
    this.ink = 'natural',
    this.highestLevel,
    this.keptAreaId,
  });

  final Character character;
  final String classId, areaId;

  /// Kept in the data and the backup; it does nothing (every lifter plans at
  /// Sweat). New profiles write `sweat`.
  final String difficultyId;

  /// The highest level the lifter reached (D555); null for an old character
  /// that was never counted. The store keeps it (it never goes down, D556).
  final int? highestLevel;

  /// The area of an old character that is above its Highest level; it stays
  /// open for good (D572). Null: none.
  final String? keptAreaId;

  /// The mark colour id the lifter picked (D110).
  final String ink;
  final int schemaVersion;
  final String createdAt;

  Profile copyWith({Character? character, String? classId, String? difficultyId, String? areaId, String? createdAt, String? ink, int? highestLevel, String? keptAreaId}) =>
      Profile(
        character: character ?? this.character,
        classId: classId ?? this.classId,
        difficultyId: difficultyId ?? this.difficultyId,
        areaId: areaId ?? this.areaId,
        schemaVersion: schemaVersion,
        createdAt: createdAt ?? this.createdAt,
        ink: ink ?? this.ink,
        highestLevel: highestLevel ?? this.highestLevel,
        keptAreaId: keptAreaId ?? this.keptAreaId,
      );

  Map<String, dynamic> toJson() => {
        'schemaVersion': schemaVersion,
        'classId': classId,
        'difficultyId': difficultyId,
        'areaId': areaId,
        'createdAt': createdAt,
        'ink': ink,
        if (highestLevel != null) 'highestLevel': highestLevel,
        if (keptAreaId != null) 'keptAreaId': keptAreaId,
        'character': character.toJson(),
      };

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
        character: Character.fromJson(Map<String, dynamic>.from(j['character'] as Map? ?? {})),
        classId: j['classId'] as String? ?? '',
        difficultyId: j['difficultyId'] as String? ?? 'sweat',
        areaId: j['areaId'] as String? ?? '',
        schemaVersion: (j['schemaVersion'] as num?)?.toInt() ?? 1,
        createdAt: j['createdAt'] as String? ?? '',
        ink: _knownInk(j['ink'] as String?),
        highestLevel: _wholeFrom1(j['highestLevel']),
        keptAreaId: _knownArea(j['keptAreaId']),
      );
}

/// A whole number from 1 up, else null (a bad field is ignored, D571).
int? _wholeFrom1(Object? v) {
  // Above 9999 is a damaged value: it would open the whole ladder for good.
  if (v is! num || !v.isFinite || v != v.truncate() || v < 1 || v > 9999) return null;
  return v.toInt();
}

String? _knownArea(Object? v) => v is String && areaOpenLevel(v) != null ? v : null;

String _knownInk(String? id) => id != null && inkLevels.any((e) => e.$1 == id) ? id : 'natural';

/// SESSION_EXERCISE: one exercise with sets on a day (no targets, D52).
/// The weight and reps of one set (D84, docs/moodboard/today-logging/
/// MINIMAL.md). Log only: they never change XP. Each value is typed (the
/// lifter set it) or carried (copied from the set before); only typed
/// values count as real numbers.
class SetLog {
  const SetLog({this.kg, this.reps, this.kgTyped = false, this.repsTyped = false});

  /// Weight in kg, in steps of 0.5; null: not known.
  final double? kg;

  /// Reps of the set; null: not known.
  final int? reps;
  final bool kgTyped, repsTyped;

  /// The next set starts with these values, carried (not typed).
  SetLog get carried => SetLog(kg: kg, reps: reps);

  bool get isEmpty => kg == null && reps == null;

  Map<String, dynamic> toJson() => {
        if (kg != null) 'kg': kg,
        if (reps != null) 'reps': reps,
        if (kgTyped) 'kgTyped': true,
        if (repsTyped) 'repsTyped': true,
      };

  factory SetLog.fromJson(Map<String, dynamic> j) {
    final kg = (j['kg'] as num?)?.toDouble();
    return SetLog(
      kg: kg == null ? null : (kg.clamp(0, 9999) * 2).round() / 2,
      reps: (j['reps'] as num?)?.toInt().clamp(0, 9999),
      kgTyped: j['kgTyped'] == true,
      repsTyped: j['repsTyped'] == true,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SetLog && other.kg == kg && other.reps == reps && other.kgTyped == kgTyped && other.repsTyped == repsTyped;

  @override
  int get hashCode => Object.hash(kg, reps, kgTyped, repsTyped);
}

class SessionExercise {
  const SessionExercise({required this.exerciseId, this.sets = 0, this.log = const []});

  final String exerciseId;

  /// Working sets done.
  final int sets;

  /// The weight and reps of the sets, in order (D84): one per set of a
  /// weighted exercise; shorter (or empty) for other moves.
  final List<SetLog> log;

  SessionExercise copyWith({int? sets, List<SetLog>? log}) =>
      SessionExercise(exerciseId: exerciseId, sets: sets ?? this.sets, log: log ?? this.log);

  Map<String, dynamic> toJson() => {
        'exerciseId': exerciseId,
        'sets': sets,
        // Only when a set has a value: an all-empty log is not saved.
        if (log.any((l) => !l.isEmpty)) 'log': [for (final l in log) l.toJson()],
      };

  factory SessionExercise.fromJson(Map<String, dynamic> j) {
    final sets = (j['sets'] as num?)?.toInt().clamp(0, 9999) ?? 0;
    return SessionExercise(
      exerciseId: j['exerciseId'] as String,
      sets: sets,
      log: [
        for (final l in (j['log'] as List? ?? const []).take(sets))
          if (l is Map) SetLog.fromJson(Map<String, dynamic>.from(l)),
      ],
    );
  }
}

/// What a session was started from (D151, docs/data-schema.md §7.2): a plan
/// day, the LAST TIME AGAIN card (a past session) or the picked moves.
/// CANCEL shows the same card again; NEXT UP, KEEP and SAVE AS read
/// [planDayId].
class SessionFrom {
  const SessionFrom.plan(String this.planDayId)
      : kind = 'plan',
        sessionId = null;
  const SessionFrom.last(String this.sessionId)
      : kind = 'last',
        planDayId = null;
  const SessionFrom.picked()
      : kind = 'picked',
        planDayId = null,
        sessionId = null;
  const SessionFrom._(this.kind, this.planDayId, this.sessionId);

  /// plan | last | picked
  final String kind;
  final String? planDayId, sessionId;

  Map<String, dynamic> toJson() => {
        'kind': kind,
        if (planDayId != null) 'planDayId': planDayId,
        if (sessionId != null) 'sessionId': sessionId,
      };

  /// Null for a value that is not a known kind.
  static SessionFrom? tryParse(Object? j) {
    if (j is! Map || j['kind'] is! String) return null;
    final kind = j['kind'] as String;
    if (!const {'plan', 'last', 'picked'}.contains(kind)) return null;
    return SessionFrom._(kind, j['planDayId'] as String?, j['sessionId'] as String?);
  }
}

/// SESSION: one workout (D150). It starts with its first set (D422) and ends
/// with FINISH; the calendar date does not end it. A day can have several.
/// A saved workout holds only id, day, times, source and sets (D418). The
/// open one also has the time of its last set, its cards ([moves]) and the
/// order of its sets ([setOrder]) (D427).
class Session {
  const Session({
    String? id,
    required this.date,
    this.startedAt,
    this.endedAt,
    this.lastMarkAt,
    this.from,
    this.exercises = const [],
    this.moves = const [],
    this.setOrder = const [],
  }) : id = id ?? date;

  /// Names the session for ever, and seeds its CRITICAL! roll (D416): its
  /// start time (`2026-12-01T18:02:11`, `#2` when taken).
  final String id;

  /// yyyy-MM-dd: the day the session was started (PAST WORKOUTS lists it
  /// under it, also when it ran over midnight).
  final String date;
  String get day => date;

  /// The first set and FINISH (ISO times). [endedAt] is null only on the
  /// open session.
  final String? startedAt, endedAt;

  /// The open session only: the time of its last set (auto-save, D377).
  final String? lastMarkAt;
  final SessionFrom? from;

  /// The open session only: its cards in order (also those with 0 sets),
  /// and one exercise id per set in the order the sets were logged (UNDO
  /// takes back the newest, D155).
  final List<String> moves, setOrder;

  final List<SessionExercise> exercises;

  int get totalSets => exercises.fold(0, (a, e) => a + e.sets);

  /// A training day: at least one working set.
  bool get trained => totalSets > 0;

  /// From the first set to FINISH; null while open.
  Duration? get duration {
    if (startedAt == null || endedAt == null) return null;
    final d = DateTime.parse(endedAt!).difference(DateTime.parse(startedAt!));
    return d.isNegative ? Duration.zero : d; // the phone's clock was set back
  }

  /// A copy. [open] false drops the open-only fields ([lastMarkAt], [moves],
  /// [setOrder]).
  Session copyWith({
    String? id,
    String? lastMarkAt,
    List<SessionExercise>? exercises,
    String? endedAt,
    SessionFrom? from,
    List<String>? moves,
    List<String>? setOrder,
    bool open = true,
  }) =>
      Session(
        id: id ?? this.id,
        date: date,
        startedAt: startedAt,
        endedAt: endedAt ?? this.endedAt,
        lastMarkAt: open ? lastMarkAt ?? this.lastMarkAt : null,
        from: from ?? this.from,
        exercises: exercises ?? this.exercises,
        moves: open ? moves ?? this.moves : const [],
        setOrder: open ? setOrder ?? this.setOrder : const [],
      );

  /// The session with each exercise id changed by [to] (an old id of a
  /// merged exercise goes to the one that replaces it, D90). Entries that
  /// get the same id become one: their sets add up, the logs follow in order.
  Session withExerciseIds(String Function(String id) to) {
    final out = <String, SessionExercise>{};
    var changed = false;
    for (final e in exercises) {
      final id = to(e.exerciseId);
      if (id != e.exerciseId) changed = true;
      final had = out[id];
      if (had == null) {
        out[id] = SessionExercise(exerciseId: id, sets: e.sets, log: e.log);
      } else {
        changed = true;
        // An entry may have fewer logs than sets: pad, so each log stays on its set.
        final log = [...had.log, for (var i = had.log.length; i < had.sets; i++) const SetLog(), ...e.log];
        out[id] = SessionExercise(exerciseId: id, sets: had.sets + e.sets, log: log.any((l) => !l.isEmpty) ? log : const []);
      }
    }
    return changed ? copyWith(exercises: out.values.toList()) : this;
  }

  /// The saved record (`sessions_v4`, `open_session_v1`).
  Map<String, dynamic> toJson() => {
        'id': id,
        'day': date,
        if (startedAt != null) 'startedAt': startedAt,
        if (endedAt != null) 'endedAt': endedAt,
        if (from != null) 'from': from!.toJson(),
        'exercises': [for (final e in exercises) e.toJson()],
        if (endedAt == null) ...{
          if (lastMarkAt != null) 'lastMarkAt': lastMarkAt,
          'moves': moves,
          'setOrder': setOrder,
        },
      };

  /// A record of `sessions_v4` or `open_session_v1` ([toJson]).
  factory Session.fromRecord(Map<String, dynamic> j) => Session(
        id: j['id'] as String?,
        date: j['day'] as String? ?? '',
        startedAt: j['startedAt'] as String?,
        endedAt: j['endedAt'] as String?,
        lastMarkAt: j['lastMarkAt'] as String?,
        from: SessionFrom.tryParse(j['from']),
        exercises: [
          for (final e in j['exercises'] as List? ?? const [])
            SessionExercise.fromJson(Map<String, dynamic>.from(e as Map)),
        ],
        moves: [for (final id in j['moves'] as List? ?? const []) if (id is String) id],
        setOrder: [for (final id in j['setOrder'] as List? ?? const []) if (id is String) id],
      );
}
