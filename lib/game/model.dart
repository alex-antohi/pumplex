// PUMPLEX saved data, built to docs/data-schema.md (draft v1, 21 Nov 2026).
//
// Keys (shared_preferences, JSON strings):
//   profile_v1        Profile + Character (current values)
//   body_history_v1   List of BodyChange
//   sessions_v3       Map date -> Session (with its SessionExercise list)
//   xp_events_v1      List of XpEvent (only the ones that cannot be computed)
//
// Choices made here, where the schema leaves room:
// - Times are local ISO-8601 strings without a zone ("2026-11-21T18:02:11").
// - BodyChange also stores `sex`, so a history entry is a full body.
// - XP: the schema says "total XP = sum of XP_EVENT, calculated, never
//   saved" and "change a rule, and the values update". So the XP events
//   for sets and training days are COMPUTED from the sessions with
//   rules.dart every time. Only events that cannot be computed again are
//   saved in xp_events_v1: `legacy` (old-app days), `streak` and
//   `achievement` (kept from before D34 and D35 removed them), and
//   `workout` (the XP of sessions from before the exercise list, D54).
//   The total is the sum of both.
// - A session lists only the exercises with sets that day, in the order
//   of the first set. Exercise ids are free-exercise-db ids (D50).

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
    required this.difficultyId,
    required this.areaId,
    this.schemaVersion = 1,
    this.createdAt = '',
    this.ink = 'natural',
  });

  final Character character;
  final String classId, difficultyId, areaId;

  /// The mark colour id the lifter picked (D110).
  final String ink;
  final int schemaVersion;
  final String createdAt;

  Profile copyWith({Character? character, String? classId, String? difficultyId, String? areaId, String? createdAt, String? ink}) =>
      Profile(
        character: character ?? this.character,
        classId: classId ?? this.classId,
        difficultyId: difficultyId ?? this.difficultyId,
        areaId: areaId ?? this.areaId,
        schemaVersion: schemaVersion,
        createdAt: createdAt ?? this.createdAt,
        ink: ink ?? this.ink,
      );

  Map<String, dynamic> toJson() => {
        'schemaVersion': schemaVersion,
        'classId': classId,
        'difficultyId': difficultyId,
        'areaId': areaId,
        'createdAt': createdAt,
        'ink': ink,
        'character': character.toJson(),
      };

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
        character: Character.fromJson(Map<String, dynamic>.from(j['character'] as Map? ?? {})),
        classId: newClassId(j['classId'] as String? ?? ''),
        difficultyId: j['difficultyId'] as String? ?? '',
        areaId: newAreaId(j['areaId'] as String? ?? ''),
        schemaVersion: (j['schemaVersion'] as num?)?.toInt() ?? 1,
        createdAt: j['createdAt'] as String? ?? '',
        ink: _knownInk(j['ink'] as String?),
      );
}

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
  const SessionExercise({required this.exerciseId, this.sets = 0, this.log = const [], this.score, this.loaded = false});

  final String exerciseId;

  /// Working sets done.
  final int sets;

  /// The weight and reps of the sets, in order (D84): one per set of a
  /// weighted exercise; shorter (or empty) for old sets and other moves.
  final List<SetLog> log;

  /// The exercise's difficulty score (D91) when its first set was done: it
  /// sets the XP tier of these sets, so a later list change never changes
  /// XP already earned. Null for entries from before D91 (and forged
  /// moves): the mode's rate, as before.
  final int? score;

  /// A loaded move (D93) when its first set was done: it pays the mode's
  /// full rate, with no score cap. False for entries saved before D93.
  final bool loaded;

  SessionExercise copyWith({int? sets, List<SetLog>? log}) =>
      SessionExercise(exerciseId: exerciseId, sets: sets ?? this.sets, log: log ?? this.log, score: score, loaded: loaded);

  Map<String, dynamic> toJson() => {
        'exerciseId': exerciseId,
        'sets': sets,
        // Only when a set has a value: an all-empty log is not saved.
        if (log.any((l) => !l.isEmpty)) 'log': [for (final l in log) l.toJson()],
        if (score != null) 'score': score,
        if (loaded) 'loaded': true,
      };

  /// Old entries also had position, originalExerciseId, targetSets, added
  /// and removed (before D50); those fields are ignored. Entries from before
  /// D84 have no log, from before D91 no score.
  factory SessionExercise.fromJson(Map<String, dynamic> j) {
    final sets = (j['sets'] as num?)?.toInt().clamp(0, 9999) ?? 0;
    return SessionExercise(
      exerciseId: newExerciseId(j['exerciseId'] as String),
      sets: sets,
      log: [
        for (final l in (j['log'] as List? ?? const []).take(sets))
          if (l is Map) SetLog.fromJson(Map<String, dynamic>.from(l)),
      ],
      score: (j['score'] as num?)?.toInt().clamp(1, 6),
      loaded: j['loaded'] == true,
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

/// SESSION: one workout (D150). It starts with START WORKOUT and ends with
/// FINISH or CANCEL; the calendar date does not end it. A day can have
/// several. The open session (not finished) also has its cards ([moves])
/// and the order of its sets ([setOrder]).
class Session {
  const Session({
    String? id,
    required this.date,
    required this.classId,
    required this.difficultyId,
    required this.areaId,
    this.firstMarkAt,
    this.lastMarkAt,
    this.legacy = false,
    this.exercises = const [],
    this.startedAt,
    this.endedAt,
    this.from,
    this.moves = const [],
    this.setOrder = const [],
  }) : id = id ?? date;

  /// Names the session for ever: XP events, the recap and the backup point
  /// to it. A new session: its start time (`2026-12-01T18:02:11`, `#2` when
  /// taken). A session from before D150: its old date.
  final String id;

  /// yyyy-MM-dd: the day the session was started (PAST SESSIONS lists it
  /// under it, also when it ran over midnight).
  final String date;
  String get day => date;
  final String classId, difficultyId, areaId;
  final String? firstMarkAt, lastMarkAt;

  /// START WORKOUT and FINISH (ISO times). [endedAt] is null only on the
  /// open session.
  final String? startedAt, endedAt;
  final SessionFrom? from;

  /// The open session only: its cards in order (also those with 0 sets),
  /// and one exercise id per set in the order the sets were logged (UNDO
  /// takes back the newest, D155).
  final List<String> moves, setOrder;

  /// From the old app (no exercises, XP from a legacy XP event).
  final bool legacy;
  final List<SessionExercise> exercises;

  int get totalSets => exercises.fold(0, (a, e) => a + e.sets);

  /// A training day: a legacy workout, or at least one working set.
  bool get trained => legacy || totalSets > 0;

  Duration? get duration => firstMarkAt == null || lastMarkAt == null
      ? null
      : DateTime.parse(lastMarkAt!).difference(DateTime.parse(firstMarkAt!));

  /// A copy. [lastMarkAt] also sets the first mark when there is none.
  /// [open] false drops the open-only fields ([moves], [setOrder]).
  Session copyWith({
    String? id,
    String? lastMarkAt,
    String? classId,
    String? difficultyId,
    String? areaId,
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
        classId: classId ?? this.classId,
        difficultyId: difficultyId ?? this.difficultyId,
        areaId: areaId ?? this.areaId,
        firstMarkAt: firstMarkAt ?? lastMarkAt,
        lastMarkAt: lastMarkAt ?? this.lastMarkAt,
        legacy: legacy,
        exercises: exercises ?? this.exercises,
        startedAt: startedAt,
        endedAt: endedAt ?? this.endedAt,
        from: from ?? this.from,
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
        out[id] = SessionExercise(exerciseId: id, sets: e.sets, log: e.log, score: e.score, loaded: e.loaded);
      } else {
        changed = true;
        // An old entry may have fewer logs than sets: pad, so each log stays on its set.
        final log = [...had.log, for (var i = had.log.length; i < had.sets; i++) const SetLog(), ...e.log];
        out[id] = SessionExercise(exerciseId: id, sets: had.sets + e.sets, log: log.any((l) => !l.isEmpty) ? log : const [], score: had.score, loaded: had.loaded);
      }
    }
    return changed ? copyWith(exercises: out.values.toList()) : this;
  }

  /// The old saved shape (`sessions_v3`, a date map: no id, day or times).
  Map<String, dynamic> toDayJson() => {
        'classId': classId,
        'difficultyId': difficultyId,
        'areaId': areaId,
        if (firstMarkAt != null) 'firstMarkAt': firstMarkAt,
        if (lastMarkAt != null) 'lastMarkAt': lastMarkAt,
        'legacy': legacy,
        'exercises': [for (final e in exercises) e.toJson()],
      };

  /// The saved record (`sessions_v4`, `open_session_v1`, docs/data-schema.md
  /// §7.2). The open session also keeps its cards and its set order.
  Map<String, dynamic> toJson() => {
        'id': id,
        'day': date,
        if (startedAt != null) 'startedAt': startedAt,
        if (endedAt != null) 'endedAt': endedAt,
        if (from != null) 'from': from!.toJson(),
        ...toDayJson(),
        if (endedAt == null) ...{'moves': moves, 'setOrder': setOrder},
      };

  /// A record of `sessions_v4` or `open_session_v1` ([toJson]).
  factory Session.fromRecord(Map<String, dynamic> j) {
    final day = j['day'] as String? ?? '';
    return Session.fromJson(day, j).copyWith(id: j['id'] as String? ?? day);
  }

  /// A saved session of the date map ([toDayJson]), or a record.
  factory Session.fromJson(String date, Map<String, dynamic> j) => Session(
        date: date,
        classId: newClassId(j['classId'] as String? ?? ''),
        difficultyId: j['difficultyId'] as String? ?? '',
        areaId: newAreaId(j['areaId'] as String? ?? ''),
        firstMarkAt: j['firstMarkAt'] as String?,
        lastMarkAt: j['lastMarkAt'] as String?,
        legacy: j['legacy'] as bool? ?? false,
        exercises: [
          for (final e in j['exercises'] as List? ?? const [])
            SessionExercise.fromJson(Map<String, dynamic>.from(e as Map)),
        ],
        startedAt: j['startedAt'] as String?,
        endedAt: j['endedAt'] as String?,
        from: SessionFrom.tryParse(j['from']),
        moves: [for (final id in j['moves'] as List? ?? const []) if (id is String) id],
        setOrder: [for (final id in j['setOrder'] as List? ?? const []) if (id is String) id],
      );
}

/// XP_EVENT.
class XpEvent {
  const XpEvent({required this.at, required this.source, required this.amount, required this.ref});

  final String at;

  /// sets | session | streak | achievement | legacy | workout. `sets` and
  /// `session` (the first-set bonus, D160) are computed, never saved.
  final String source;
  final int amount;

  /// Session id: a session from before D150 has its date as its id, so the
  /// saved events keep pointing to it (or, for an old achievement event,
  /// its id).
  final String ref;

  Map<String, dynamic> toJson() => {'at': at, 'source': source, 'amount': amount, 'ref': ref};

  factory XpEvent.fromJson(Map<String, dynamic> j) => XpEvent(
        at: j['at'] as String? ?? '',
        source: j['source'] as String? ?? '',
        amount: (j['amount'] as num?)?.toInt() ?? 0,
        ref: j['ref'] as String? ?? '',
      );
}

// ------------------------------------------------ class id migration (D31)

/// Old class ids (before 22 Nov 2026) and the design ids that replace them.
const oldClassIds = {'speedy': 'scrapper', 'rogue': 'bruiser', 'warrior': 'paladin', 'mage': 'cablemancer'};

/// The current class id for a saved one. Unknown ids pass through.
String newClassId(String id) => oldClassIds[id] ?? id;

/// Exercise ids start with the class id: `warrior.squat` becomes `paladin.squat`.
String newExerciseId(String id) {
  final dot = id.indexOf('.');
  if (dot < 0) return id;
  final to = oldClassIds[id.substring(0, dot)];
  return to == null ? id : '$to${id.substring(dot)}';
}

// ------------------------------------------------- area id migration (D36)

/// Old area ids (before 22 Nov 2026) and the design ids that replace them.
const oldAreaIds = {'beach': 'riptide', 'castle': 'gainsgard', 'summit': 'frostbite'};

/// The current area id for a saved one. Unknown ids pass through.
String newAreaId(String id) => oldAreaIds[id] ?? id;
