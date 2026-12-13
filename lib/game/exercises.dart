// The exercise list, its moves with modifiers, and the class filter
// (D50-D53, D55, D67).
//
// The list is assets/exercises/exercises.json: free-exercise-db
// (github.com/yuhonas/free-exercise-db, Unlicense), cut down to the fields
// the filters use and to the most common exercises
// (tools/exercise_select.mjs, D67). Ids are the database ids; saved sets
// point to them. Since D80 a move's grid of axes adds the variations the
// database lacks (tools/exercise_variants.mjs GRID); their ids are the move
// and its modifier values (`push-up|bodyweight|knee|close grip`), and their
// names are composed from translated parts (composeName), not translated
// one by one.
//
// Aliases (D90): a merged or removed exercise keeps its old id as an alias
// of the exercise that replaces it (`aliases` in the list). The app reads
// saved sets, favorites, Today and the picks through [ExerciseCatalog.resolveId],
// so no old id is lost (tools/frozen_ids.txt; the data tools check it).
//
// Commonness (D67): each card has a `rank` (1 = the most common) and a
// movement pattern (`pattern`, D69: a push, a pull, a squat, a hinge and so
// on). There is no `unlock` and no class filter (D89): no lift is hidden by
// class or mode. The class lights its gear (lib/game/chalk.dart).
//
// Moves (D55): exercises that are one move with different equipment,
// angle, grip, stance and so on share a `base` name and list their
// `mods` (tools/exercise_variants.mjs writes both). The workout shows one
// card per move, with modifier chips that pick the exercise.

import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// One exercise of the list.
class CatalogExercise {
  const CatalogExercise({
    required this.id,
    required this.name,
    required this.category,
    required this.equipment,
    this.score,
    required this.force,
    required this.mechanic,
    required this.muscle,
    String? base,
    this.mods = const {},
    this.rank = 1 << 20,
    this.pattern,
    this.nick,
    this.aliases = const [],
    this.madeFrom,
    this.toolRank,
    this.normal = false,
    this.none = const {},
  })  : isMove = base != null,
        base = base ?? name;

  final String id, name, category;

  /// The database value; null in the database is 'body only'.
  final String equipment;

  /// The difficulty score (D91): 1 Sofa .. 6 Nightmare, one per mode. It
  /// replaces the 3 database levels in the app. A forged move has 2 (D92).
  /// Null: not scored: no HARD badge. No XP effect (D406).
  final int? score;

  /// push, pull, static, or null.
  final String? force;

  /// compound, isolation, or null.
  final String? mechanic;

  /// The first primary muscle (all but one exercise have exactly one).
  final String muscle;

  /// The move's name (D55); the exercise's own name when it has no variations.
  final String base;

  /// Modifier axis id -> value (see [modifierAxes]); empty without variations.
  final Map<String, String> mods;

  /// Part of a move (the list has a `base`), also when the move has only
  /// this one exercise left (D67), so its card key stays `move:<name>`.
  final bool isMove;

  /// Commonness of the card (D67): 1 = the most common card. The same for
  /// all exercises of a move.
  final int rank;

  /// The movement pattern of the card (D69), for example `hpush`
  /// (horizontal push); see [corePatterns]. The same for all exercises of
  /// a move.
  final String? pattern;

  /// A forged move's nickname (D72, lib/game/forge.dart): the big name.
  final String? nick;

  /// Old ids that now mean this exercise (merged or removed, D90).
  final List<String> aliases;

  /// A made-up variant (a combination the list lacks, see [madeUpVariant]):
  /// the id of the nearest real variant it was copied from. Null: a real one.
  final String? madeFrom;

  bool get made => madeFrom != null;

  /// The place of this variant's tool in its card's tool rank (R1 of the
  /// variation fixes): 0 is the most typical tool. Null: no rank (a forged
  /// move, an old list).
  final int? toolRank;

  /// The normal variant of its tool on its card (R1): one per tool. A
  /// made-up variant is never normal.
  final bool normal;

  /// The chip word of "no value" per axis for this variant's tool (R2), as
  /// an English value (`mod.<word>` translates it): `angle: Flat`,
  /// `position: Seated`. An axis without a word: the global one (axisNone),
  /// or the move's name for `type`.
  final Map<String, String> none;

  factory CatalogExercise.fromJson(Map<String, dynamic> j) => CatalogExercise(
        id: j['id'] as String,
        name: j['name'] as String,
        category: j['category'] as String? ?? '',
        equipment: j['equipment'] as String? ?? 'body only',
        score: (j['score'] as num?)?.toInt().clamp(1, 6),
        force: j['force'] as String?,
        mechanic: j['mechanic'] as String?,
        muscle: ((j['primaryMuscles'] as List?) ?? const []).cast<String>().firstOrNull ?? '',
        base: j['base'] as String?,
        mods: Map<String, String>.from(j['mods'] as Map? ?? const {}),
        rank: j['rank'] as int? ?? 1 << 20,
        pattern: j['pattern'] as String?,
        aliases: ((j['aliases'] as List?) ?? const []).cast<String>(),
        toolRank: (j['toolRank'] as num?)?.toInt(),
        normal: j['normal'] == true,
        none: Map<String, String>.from(j['none'] as Map? ?? const {}),
      );
}

/// A modifier axis on a move's card (D55): its id in `mods`, its label,
/// and the label of "no value" (for example a flat bench).
class ModifierAxis {
  const ModifierAxis(this.id, this.label, this.none);

  final String id, label, none;
}

/// The axes, in the order the card shows them. The values are normalized
/// by tools/exercise_variants.mjs ("Close Grip", "Medium Grip", "Wide Grip").
/// The variation fixes took out `setup` (gear details are not chips, R3)
/// and `bands` and `chains` (values of Load now). No axis says "Standard"
/// (R2): each variant names its own "no value" word ([CatalogExercise.none]);
/// these are the fallbacks.
const modifierAxes = <ModifierAxis>[
  ModifierAxis('equip', 'Equipment', 'Any'),
  ModifierAxis('type', 'Type', 'Normal'),
  // Split out of Type (D90): Weighted, Band Assisted, Bands, Chains. Right
  // after Type, as in the generated ids (tools/exercise_names.mjs AXIS_ORDER).
  ModifierAxis('load', 'Load', 'Bodyweight'),
  ModifierAxis('angle', 'Angle', 'Flat'),
  ModifierAxis('width', 'Grip width', 'Medium Grip'),
  ModifierAxis('hand', 'Grip', 'Overhand Grip'),
  ModifierAxis('stance', 'Stance', 'Shoulder Width'),
  ModifierAxis('side', 'Arms / legs', 'Both Arms'),
  ModifierAxis('position', 'Position', 'Standing'),
  ModifierAxis('attach', 'Attachment', 'Straight Bar'),
];

/// One card of the workout: a move and its exercises (one, for an
/// exercise with no variations).
class ExerciseGroup {
  const ExerciseGroup(this.key, this.name, this.variants);

  /// `move:<name>`; every exercise of the list has a move (D69 clean-up).
  /// An exercise with no `base` (an old list) has its id. Favorites point
  /// to it.
  final String key;
  final String name;

  /// Simplest first: fewest modifiers (Rings/TRX counts as one more), then
  /// the shortest name.
  final List<CatalogExercise> variants;

  /// Commonness (D67): 1 = the most common card.
  int get rank => variants.first.rank;

  /// The movement pattern (D69).
  String? get pattern => variants.first.pattern;

  /// The axes where the variants differ, with the values in order of use.
  List<(ModifierAxis, List<String?>)> get axes => _axes(variants, modifierAxes);

  /// The rows the card shows for [current] (D57): equipment first, then
  /// only the ways the exercises with [current]'s equipment differ (so a
  /// dumbbell press has no grip width row).
  List<(ModifierAxis, List<String?>)> axesFor(CatalogExercise current) => [
        ..._axes(variants, modifierAxes.take(1)),
        ..._axes([for (final v in variants) if (v.mods['equip'] == current.mods['equip']) v], modifierAxes.skip(1)),
      ];

  static List<(ModifierAxis, List<String?>)> _axes(List<CatalogExercise> vs, Iterable<ModifierAxis> axes) => [
        for (final a in axes)
          if ({for (final v in vs) v.mods[a.id]}.length > 1) (a, {for (final v in vs) v.mods[a.id]}.toList()..sort(_noneFirst)),
      ];

  ExerciseGroup only(List<CatalogExercise> keep) => ExerciseGroup(key, name, keep);
}

int _noneFirst(String? a, String? b) => a == null ? -1 : b == null ? 1 : a.compareTo(b);

/// The movement patterns that every class and mode shows from Sofa on,
/// where the class has the gear (D69): pushes, pulls, legs, arms, rear
/// delts and core. tools/exercise_select.mjs fills them first.
const corePatterns = [
  'hpush', 'vpush', 'hpull', 'vpull', 'squat', 'hinge', 'single', 'calves', 'biceps', 'triceps', 'rear', 'flex', 'antiext',
];

/// The HARD badge (D89, D91): the score of exercise [e] is above difficulty
/// mode [difficulty] (index 0 Sofa .. 5 Nightmare, so score > index + 1).
/// Nothing is hidden or locked. An unscored move is never HARD.
bool isHardFor(CatalogExercise e, int difficulty) => (e.score ?? 0) > difficulty.clamp(0, 5) + 1;

/// The exercise list, loaded once at start (main.dart).
class ExerciseCatalog {
  ExerciseCatalog(this.all)
      : byId = {for (final e in all) e.id: e},
        aliasOf = {for (final e in all) for (final a in e.aliases) a: e.id} {
    final byBase = <String, List<CatalogExercise>>{};
    for (final e in all) {
      (byBase[e.base.toLowerCase()] ??= []).add(e);
    }
    for (final list in byBase.values) {
      // Rings/TRX counts as one modifier more (D90 step 2): a ring lift is
      // the bodyweight lift made harder, never the card's first.
      int plain(CatalogExercise e) => e.mods.length + (e.mods['equip'] == 'Rings' ? 1 : 0);
      // A made-up variant never comes first: the card's default is a real one.
      list.sort((a, b) => a.made != b.made
          ? (a.made ? 1 : -1)
          : plain(a) != plain(b)
              ? plain(a) - plain(b)
              : a.name.length - b.name.length);
      final g = list.length == 1 && !list.single.isMove
          ?ExerciseGroup(list.single.id, list.single.name, list)
          : ExerciseGroup('move:${list.first.base.toLowerCase()}', list.first.base, list);
      groups.add(g);
      for (final e in list) {
        _groupOf[e.id] = g;
      }
    }
    byKey.addAll({for (final g in groups) g.key: g});
  }

  static final empty = ExerciseCatalog(const []);

  final List<CatalogExercise> all;
  final Map<String, CatalogExercise> byId;

  /// Old id of a merged or removed exercise -> the id that replaces it (D90).
  final Map<String, String> aliasOf;

  /// The id to use for a saved id: an alias goes to the exercise that
  /// replaces it; any other id stays (also an unknown one).
  String resolveId(String id) => byId.containsKey(id) ? id : aliasOf[id] ?? id;

  /// One per card (D55).
  final List<ExerciseGroup> groups = [];
  final Map<String, ExerciseGroup> byKey = {};
  final Map<String, ExerciseGroup> _groupOf = {};

  /// The move an exercise belongs to.
  ExerciseGroup? groupOf(String id) => _groupOf[id];

  /// The group key of an exercise id (the id itself if it is unknown). An
  /// old move key whose move was renamed or split (D69 clean-up) points to
  /// the move of its main exercise, so saved favorites follow ([resolveKey]).
  String groupKeyOf(String id) => _groupOf[resolveId(id)]?.key ?? resolveKey(id);

  /// The card key to use for a saved card key: an old key of a merged card
  /// goes to the card that holds it now ([movedCards], [movedMoves], whose
  /// targets go through [resolveId]); any other key stays.
  String resolveKey(String key) {
    if (byKey.containsKey(key)) return key;
    final card = movedCards[key];
    if (card != null) return card;
    final id = movedMoves[key];
    return (id == null ? null : _groupOf[resolveId(id)]?.key) ?? key;
  }

  /// Card-key aliases (B1 of the variation fixes): old card keys -> the card
  /// that took the card over. Exercise aliases work on ids only.
  static const movedCards = {
    'move:split squat': 'move:lunge',
    'move:kettlebell swing': 'move:swing',
    'move:dumbbell swing': 'move:swing',
    'move:crossover': 'move:fly',
    'move:calf raise on a dumbbell': 'move:calf raise',
    'move:towel triceps extension': 'move:dip',
  };

  /// Old move keys -> the exercise whose move now holds them (D69 clean-up
  /// and the variation audit). Cards that were one exercise had the
  /// exercise id as key, so they follow without an entry here. Favorites
  /// are per card; D72 makes them per variant later (not built yet).
  static const movedMoves = {
    'move:row': 'One-Arm_Dumbbell_Row',
    'move:bent over row': 'Bent_Over_Barbell_Row',
    'move:bent over long bar row': 'Bent_Over_Two-Arm_Long_Bar_Row',
    'move:rear lateral raise': 'Dumbbell_Lying_Rear_Lateral_Raise',
    // The variation audit: merged moves.
    'move:chin-up': 'Chin-Up',
    'move:butterfly': 'Butterfly',
    'move:low cable crossover': 'Low_Cable_Crossover',
    'move:sumo squat': 'Plie_Dumbbell_Squat',
    // ('move:power clean' is a card again since D90: the Power Clean is its only lift.)
    'move:leg press calf raise': 'Calf_Press_On_The_Leg_Press_Machine',
    'move:rocking calf raise': 'Rocking_Standing_Calf_Raise',
    'move:walking lunge': 'Barbell_Walking_Lunge',
    'move:stiff-legged deadlift': 'Stiff-Legged_Barbell_Deadlift',
    'move:bulgarian split squat': 'Bodyweight_Bulgarian_Split_Squat',
    'move:straight-arm pullover': 'Straight-Arm_Dumbbell_Pullover',
    'move:bent-arm pullover': 'Bent-Arm_Barbell_Pullover',
    'move:plyo push-up': 'Plyo_Push-up',
    'move:bodyweight triceps extension': 'Body_Tricep_Press',
    'move:towel row': 'Towel_Row',
    'move:feet-elevated inverted row': 'Feet-Elevated_Inverted_Row',
    'move:one-arm inverted row': 'One-Arm_Inverted_Row',
    // ('move:glute-ham raise' is a card again since the variation fixes, Q6.)
    // The list clean-up of D90 (step 1): merged and removed moves.
    'move:bent-over triceps extension': 'Tricep_Dumbbell_Kickback',
    'move:triceps press': 'EZ-Bar_Skullcrusher',
    'move:close-grip dumbbell push-up': 'Push-Ups_-_Close_Triceps_Position',
    'move:bent-knee hip raise': 'Reverse_Crunch',
    'move:scissors jump': 'Split_Jump',
    'move:rope crunch': 'Cable_Crunch',
    'move:hip extension': 'Hip_Extension_with_Bands',
    'move:clean': 'Power_Clean',
    'move:clean and press': 'Barbell_Push_Press',
    'move:kettlebell sumo high pull': 'sumo deadlift|kettlebell',
    // D90 step 2: the jump cards fold into Jump Squat, Jumping Lunge, Long
    // Jump and Running Drill; each old card goes to its lift there.
    'move:star jump': 'Star_Jump',
    'move:knee tuck jump': 'Knee_Tuck_Jump',
    'move:rocket jump': 'Rocket_Jump',
    'move:box jump': 'Front_Box_Jump',
    'move:split jump': 'Split_Jump',
    'move:standing long jump': 'Standing_Long_Jump',
    'move:lateral bound': 'Lateral_Bound',
    'move:fast skipping': 'Fast_Skipping',
    'move:carioca quick step': 'Carioca_Quick_Step',
    'move:butt kick': 'Double_Leg_Butt_Kick',
    // The owner's cut of 28 Nov 2026: 5 rare one-lift cards (aliases in
    // tools/exercise_variants.mjs ALIAS).
    'move:finger curl': 'Seated_Palm-Up_Barbell_Wrist_Curl',
    'move:drag curl': 'Barbell_Curl',
    'move:ball pull-in': 'Leg_Pull-In',
    'move:high row': 'seated cable row|machine|medium grip',
    'move:monster walk': 'hip abduction|bands',
  };

  static const asset = 'assets/exercises/exercises.json';

  factory ExerciseCatalog.parse(String json) => ExerciseCatalog([
        for (final e in jsonDecode(json) as List) CatalogExercise.fromJson(Map<String, dynamic>.from(e as Map)),
      ]);

  static Future<ExerciseCatalog> load() async => ExerciseCatalog.parse(await rootBundle.loadString(asset));
}

/// The app's exercise list (set in main.dart before the app starts).
ExerciseCatalog exerciseCatalog = ExerciseCatalog.empty;

/// Display name of an exercise id, in English. An id that is no longer in
/// the list (D67) shows as the id with spaces.
String exerciseName(String id) => exerciseCatalog.byId[exerciseCatalog.resolveId(id)]?.name ?? id.replaceAll('_', ' ');

/// The composed name of variation [e] of [group] (D80): the move's name and
/// the name parts of its modifiers, in the word order of the language that
/// [look] reads (key -> text, null when missing). The same rule as
/// tools/exercise_names.mjs, which writes the English names into the list:
/// - `name.order`: the slots in word order (`move` and the axis ids);
/// - `name.move.<base>.<tool>.<value>`: a gym name for that value with one
///   tool only ("Trap Bar Deadlift"); the value's part and the tool's part
///   are then left out;
/// - `name.move.<base>.<value>`: the move's word for the variations with
///   that value ("Chin-Up" for a reverse-grip Pull-Up); the value's own part
///   is then left out;
/// - else `name.move.<base>`, else `move.<base>`: the move's word;
/// - `name.form.<base>`: the grammatical form of the move's word, in a
///   language with agreement (Romanian): `ms` `fs` `ns` `mp` `fp` `np`
///   (masculine, feminine, neuter; singular, plural);
/// - `name.<base>.<value>`, else `name.<axis>.<value>`, else `name.<value>`,
///   else the value: a part; an empty part is left out (Medium Grip); a part
///   `a|b|c|d` agrees with the move: masculine singular, feminine singular,
///   masculine plural, feminine plural (nameForm);
/// - the equipment part only when the move has more than one equipment;
/// - no word twice: "Close-Grip Reverse-Grip" is "Close Reverse-Grip".
/// A special name (`exercise.<id>`) is not looked at here (exerciseLabel).
String composeName(CatalogExercise e, ExerciseGroup group, String? Function(String key) look) {
  final b = e.base.toLowerCase();
  final slots = (look('name.order') ?? '').split(' ').where((s) => s.isNotEmpty).toList();
  final tool = e.mods['equip'];
  String? moveSlot, move;
  var toolNamed = false;
  for (final slot in slots) {
    final v = e.mods[slot];
    if (v == null) continue;
    final byTool = tool == null ? null : look('name.move.$b.$tool.$v');
    final m = byTool ?? look('name.move.$b.$v');
    if (m != null) {
      (moveSlot, move, toolNamed) = (slot, m, byTool != null);
      break;
    }
  }
  move ??= look('name.move.$b') ?? look('move.$b') ?? e.base;
  final form = nameForm(look('name.form.$b'));
  final equipShown = {for (final v in group.variants) v.mods['equip']}.length > 1;
  final words = <String>[];
  for (final slot in slots) {
    if (slot == 'move') {
      words.add(move);
      continue;
    }
    final v = e.mods[slot];
    if (v == null || slot == moveSlot || (slot == 'equip' && (!equipShown || toolNamed))) continue;
    var p = look('name.$b.$v') ?? look('name.$slot.$v') ?? look('name.$v') ?? v;
    if (p.contains('|')) {
      final forms = p.split('|');
      p = forms[form.clamp(0, forms.length - 1)];
    }
    if (p.isNotEmpty) words.add(p);
  }
  return words.join(' ').replaceAllMapped(RegExp(r'(\S+)-Grip (\S+-Grip)'), (m) => '${m[1]} ${m[2]}');
}

/// The agreeing form of a name part (`a|b|c|d`) for a move's grammatical
/// [form] (`name.form.<base>`, D80): 0 masculine or neuter singular,
/// 1 feminine singular, 2 masculine plural, 3 feminine or neuter plural
/// (Romanian: "Împins înclinat", "Presă înclinată", "Îngeri înclinați",
/// "Flotări înclinate"). No form (English): 0.
int nameForm(String? form) => switch (form) {
      'fs' => 1,
      'mp' => 2,
      'fp' || 'np' => 3,
      _ => 0,
    };

/// The exercise a modifier chip picks (R3: every combination is open).
/// [axis] gets [value] (null: no value) and every other modifier of
/// [current] stays as it is. When [g] has that combination, it is that
/// exercise; when not, it is a made-up variant ([madeUpVariant]). The name
/// is composed with [look] (key -> text, as [composeName]).
///
/// A new tool (B1 of the variation fixes) keeps the lift, not the data
/// value: a value that is the new tool's "no value" word becomes null
/// (Barbell Seated -> Dumbbell, where Seated is the default), a "no value"
/// whose old word is a value of the new tool becomes that value, and a
/// value the new tool lacks becomes the new tool's normal one. An axis the
/// old tool has no choice on (no chip row) takes the new tool's normal
/// value too. With no such variant, the made-up one copies the new tool's
/// normal.
CatalogExercise chipVariant(ExerciseGroup g, CatalogExercise current, String axis, String? value,
    {String? Function(String key)? look}) {
  final want = <String, String>{
    for (final a in modifierAxes)
      if ((a.id == axis ? value : current.mods[a.id]) case final v?) a.id: v,
  };
  CatalogExercise? nearest;
  if (axis == 'equip' && value != current.mods['equip']) {
    final tool = [for (final v in g.variants) if (!v.made && v.mods['equip'] == value) v];
    final was = [for (final v in g.variants) if (!v.made && v.mods['equip'] == current.mods['equip']) v];
    final normal = tool.where((v) => v.normal).firstOrNull ?? tool.firstOrNull;
    if (normal != null) {
      nearest = normal;
      for (final a in modifierAxes.skip(1)) {
        final values = {for (final v in tool) v.mods[a.id]};
        var x = want[a.id];
        final old = current.none[a.id];
        if ({for (final v in was) v.mods[a.id]}.length < 2) {
          x = normal.mods[a.id]; // no choice on the old tool
        } else if (x != null && normal.none[a.id] == x) {
          x = null;
        } else if (x == null && old != null && values.contains(old)) {
          x = old;
        }
        if (!values.contains(x)) x = normal.mods[a.id];
        if (x == null) {
          want.remove(a.id);
        } else {
          want[a.id] = x;
        }
      }
    }
  }
  for (final v in g.variants) {
    if (_sameMods(v.mods, want)) return v;
  }
  return madeUpVariant(g, want, look: look, nearest: nearest);
}

bool _sameMods(Map<String, String> a, Map<String, String> b) => modifierAxes.every((x) => a[x.id] == b[x.id]);

/// The id of a made-up variant: the move's base and the modifier values in
/// the catalog's axis order, lower case, joined by `|` (variationId in
/// tools/exercise_names.mjs).
String madeUpId(String base, Map<String, String> mods) =>
    [base, for (final a in modifierAxes) if (mods[a.id] != null) mods[a.id]!].join('|').toLowerCase();

/// A variant of [g] that the list lacks, with modifiers [want]: the fields
/// (muscle, category, pattern, score, rank ...) of the nearest real variant
/// (the most modifiers in common; the simplest first), the equipment of the
/// value of `equip`. The name is composed from the move and the modifier
/// labels like a real variant's ([composeName], with [look]). [nearest]
/// fixes the variant to copy (when a saved record is rebuilt).
CatalogExercise madeUpVariant(ExerciseGroup g, Map<String, String> want,
    {String? Function(String key)? look, CatalogExercise? nearest, ExerciseCatalog? catalog}) {
  final real = [for (final v in g.variants) if (!v.made && !v.id.startsWith('custom_')) v];
  final pool = real.isEmpty ? g.variants : real;
  var from = nearest ?? pool.first;
  if (nearest == null) {
    var best = -1;
    for (final v in pool) {
      final score = modifierAxes.where((a) => v.mods[a.id] == want[a.id]).length;
      if (score > best) {
        best = score;
        from = v;
      }
    }
  }
  final equip = want['equip'];
  // A real variant of the same tool: the tool's rank and "no value" words.
  final same = pool.where((v) => v.mods['equip'] == equip).firstOrNull;
  final equipment = [...g.variants, ...(catalog ?? exerciseCatalog).all]
          .where((v) => !v.made && v.mods['equip'] == equip && (equip != null || v.isMove))
          .map((v) => v.equipment)
          .firstOrNull ??
      (equip == null ? 'body only' : equip.toLowerCase());
  CatalogExercise build(String name) => CatalogExercise(
        id: madeUpId(from.base, want),
        name: name,
        category: from.category,
        equipment: equipment,
        score: from.score,
        force: from.force,
        mechanic: from.mechanic,
        muscle: from.muscle,
        base: from.base,
        mods: Map.unmodifiable(want),
        rank: from.rank,
        pattern: from.pattern,
        madeFrom: from.id,
        toolRank: same?.toolRank,
        none: same?.none ?? const {},
      );
  return build(composeName(build(from.base), g, look ?? (_) => null));
}

/// A made-up variant as kept on the phone (`made_variants_v1`): its id, the
/// id of the nearest real variant, and its modifiers.
class MadeVariant {
  const MadeVariant(this.id, this.from, this.mods);

  factory MadeVariant.of(CatalogExercise e) => MadeVariant(e.id, e.madeFrom!, Map.of(e.mods));

  final String id, from;
  final Map<String, String> mods;

  Map<String, Object?> toJson() => {'id': id, 'from': from, 'mods': mods};

  static MadeVariant? tryParse(Object? j) {
    if (j is! Map || j['id'] is! String || j['from'] is! String || j['mods'] is! Map) return null;
    return MadeVariant(j['id'] as String, j['from'] as String, {
      for (final e in (j['mods'] as Map).entries)
        if (e.key is String && e.value is String) e.key as String: e.value as String,
    });
  }
}

/// [base] with the made-up variants of [records] rebuilt (older ones taken
/// out first). A record whose id the real list has, or whose nearest
/// variant is gone, adds nothing.
ExerciseCatalog catalogWithMade(ExerciseCatalog base, List<MadeVariant> records, {String? Function(String key)? look}) {
  final real = [for (final e in base.all) if (!e.made) e];
  final cat = ExerciseCatalog(real);
  final out = <CatalogExercise>[];
  for (final r in records) {
    final from = cat.byId[cat.resolveId(r.from)];
    final g = from == null ? null : cat.groupOf(from.id);
    if (g == null || cat.byId.containsKey(r.id) || cat.aliasOf.containsKey(r.id) || out.any((o) => o.id == r.id)) continue;
    final m = madeUpVariant(g, r.mods, look: look, nearest: from, catalog: cat);
    out.add(CatalogExercise(
      id: r.id,
      name: m.name,
      category: m.category,
      equipment: m.equipment,
      score: m.score,
      force: m.force,
      mechanic: m.mechanic,
      muscle: m.muscle,
      base: m.base,
      mods: m.mods,
      rank: m.rank,
      pattern: m.pattern,
      madeFrom: from!.id,
      toolRank: m.toolRank,
      none: m.none,
    ));
  }
  return out.isEmpty ? cat : ExerciseCatalog([...real, ...out]);
}

// ---------------------------------------------------------------- class

/// The equipment each class trains with (D50): the gear it lights (D89),
/// never a filter. Every class also gets 'body only'. Since
/// D90 step 2 the two balls are one tool (`ball`) and rings are the
/// Scrapper's (`rings`); the same gear as TOOL words: chalk.dart's classGear.
const classEquipment = <String, Set<String>>{
  'scrapper': {'body only', 'rings'},
  'bruiser': {'body only', 'dumbbell', 'kettlebells', 'bands', 'ball'},
  'paladin': {'body only', 'barbell', 'e-z curl bar', 'dumbbell', 'kettlebells'},
  'cablemancer': {'body only', 'machine', 'cable'},
};

// ------------------------------------------------------------ body part

class BodyPart {
  const BodyPart(this.id, this.name, this.muscles);

  final String id, name;
  final List<String> muscles;
}

/// The database muscles in 6 groups (D52). Neck exercises are not in the
/// list (D56).
const bodyParts = <BodyPart>[
  BodyPart('chest', 'Chest', ['chest']),
  BodyPart('back', 'Back', ['lats', 'middle back', 'lower back', 'traps']),
  BodyPart('shoulders', 'Shoulders', ['shoulders']),
  BodyPart('arms', 'Arms', ['biceps', 'triceps', 'forearms']),
  BodyPart('legs', 'Legs', ['quadriceps', 'hamstrings', 'glutes', 'calves', 'abductors', 'adductors']),
  BodyPart('core', 'Core', ['abdominals']),
];

BodyPart? bodyPartById(String? id) => bodyParts.where((b) => b.id == id).firstOrNull;

/// The body part of a muscle.
BodyPart? bodyPartOf(String muscle) => bodyParts.where((b) => b.muscles.contains(muscle)).firstOrNull;
