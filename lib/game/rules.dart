// PUMPLEX game rules: EVERY number of the game lives here.
//
// Numbers from docs/rules.md (rules table draft v1, beta testing). Change
// them here and nowhere else. Not built yet (later in rules.md): embers,
// bounties, new game+. Mastery is removed (D121).

import 'dart:math';

// ------------------------------------------------------------------- XP

/// XP for one working set, the same in every mode (D406): a mode only shapes
/// the plan (D409).
const xpPerSet = 10;

/// Only the first this many sets of one exercise (move, D55) in one session
/// give XP (no farming, D160). There are no targets (D52), so this is the
/// only cap.
const xpSetsPerExercise = 10;

/// XP for the first working set of a session (D160: each session gets it).
const xpFirstSetOfSession = 50;

/// Critical set (D94): 8% chance, ×3 XP. The roll is repeatable (seed from the
/// session id, the move and the set number), so XP can be computed again.
const critChance = 0.08;
const critMultiplier = 3;

/// Beta: XP for each old-app workout day (legacy session).
const xpPerLegacySession = 150;

/// Repeatable 8% roll for set [setNumber] of [exerciseId] in the session
/// [seed] (its id; a migrated session's id is its old date, so its rolls stay).
bool isCritical(String seed, String exerciseId, int setNumber) {
  // FNV-1a, 32 bit: the same on every phone and every run.
  var h = 0x811c9dc5;
  for (final c in '$seed|$exerciseId|$setNumber'.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xffffffff;
  }
  return h % 10000 < (critChance * 10000).round();
}

/// XP of set number [setNumber] (from 1) of one exercise in a session: ×3 on
/// a critical, 0 past the cap.
int xpForSet({required int setNumber, bool critical = false}) {
  if (setNumber > xpSetsPerExercise) return 0;
  return critical ? xpPerSet * critMultiplier : xpPerSet;
}

/// Set XP by the rules before D52 (targets, ×1.5 over the target up to 2×
/// the target, and a rate per mode: 1.0 to 2.0). Only for the one-time freeze
/// of old sessions (store.dart).
double oldSetXp({required int setNumber, required int target, required int difficulty, bool critical = false}) {
  if (setNumber > target * 2) return 0;
  var xp = xpPerSet * (1 + difficulty.clamp(0, 5) / 5);
  if (setNumber > target) xp *= 1.5;
  if (critical) xp *= critMultiplier;
  return xp;
}

// ---------------------------------------------------------------- levels

/// XP needed to go from [level] to [level] + 1 (Habitica's curve, rules.md §2).
int xpToNext(int level) {
  if (level <= 4) return 25 * level;
  if (level == 5) return 150;
  return ((0.25 * level * level + 10 * level + 139.75) / 10).round() * 10;
}

/// Level (from 1), XP into that level, and XP the level needs.
({int level, int into, int need}) levelFor(int xp) {
  var level = 1;
  var left = max(0, xp);
  while (left >= xpToNext(level)) {
    left -= xpToNext(level);
    level++;
  }
  return (level: level, into: left, need: xpToNext(level));
}

// -------------------------------------------------------------- sessions

// THE SESSION RULE (D150, docs/data-schema.md §7): A SESSION IS A WORKOUT.
//
// - A session starts with its first set (D422). It ends with SAVE or DISCARD
//   of FINISH (D376), 4 h with no new set (saved, D377), UNDO of the only set, or removal of its last move. The calendar date
//   does not end it: it can run over midnight, and a day can have several.
// - Every set belongs to the open session. SAVE with no set saves nothing;
//   DISCARD deletes the session with its sets (and so their XP, D151).
// - Each session has its own first-set bonus and its own set cap (D160).
//
// No streak (D34) and no achievements (D35). The XP they gave before is
// kept as saved XP events (lib/store.dart).

// ------------------------------------------------------------- character

/// Slider stops that have drawn cells (docs/moodboard/creator/body_atlas.png).
const spriteStops = [0, 25, 50, 75, 100];

/// Nearest slider stop that has a drawn cell (0, 25, 50, 75 or 100).
int nearestStop(int v) =>
    spriteStops.reduce((a, b) => (v - a).abs() <= (v - b).abs() ? a : b);

/// Default slider values for a new character (0..100).
const defaultHeight = 50;
const defaultMuscle = 50;
const defaultFat = 50;

/// Head looks (D209): picked on docs/moodboard/lifter-looks, drawn by
/// tools/art/lifter_looks.mjs. The order of [paletteSkinIds] and [paletteHairIds]
/// is the row order of assets/body/lifter/palette.png (the tool's SKINS and
/// HAIRS; its neon1..neon4 are pink, violet, sky and lime).
/// The rows of palette.png, in its order: porcelain, olive and brown stay in the art, but are no longer picked (D222).
const paletteSkinIds = ['porcelain', 'fair', 'light', 'tan', 'olive', 'deep', 'brown', 'ebony'];
const skinIds = ['fair', 'light', 'tan', 'deep', 'ebony'];
/// The rows of palette.png, in its order: dark brown and auburn stay in the art, but are no longer picked (D219).
const paletteHairIds = ['black', 'darkbrown', 'brown', 'auburn', 'ginger', 'blonde', 'platinum', 'silver', 'pink', 'violet', 'sky', 'lime'];
const hairIds = ['black', 'brown', 'ginger', 'blonde', 'platinum', 'silver', 'pink', 'violet', 'sky', 'lime'];
/// The outfits (D221), one per class (the class id is the outfit id): the order of the clothes rows
/// of palette.png (OUTFITS in tools/art/lifter_outfits.mjs). Each outfit is a top, a bottom and shoes
/// layer ([outfitPieces]) whose colours are palette rows, like the skin and the hair.
const outfitIds = ['scrapper', 'bruiser', 'paladin', 'cablemancer'];
const outfitPieces = ['top', 'bottom', 'shoes'];
const defaultOutfit = 'scrapper';
const hairStyleIds = ['buzz', 'crop', 'mohawk', 'spikes', 'afro', 'long', 'bun', 'pigtails'];
const facialHairIds = ['none', 'stubble', 'moustache', 'goatee', 'full', 'long'];
const defaultSkin = 'light', defaultHair = 'brown', defaultHairStyle = 'crop', defaultFacialHair = 'none';

/// Hair styles with a layer behind the body (assets/body/lifter/hair_ID_back.png).
const hairStylesWithBack = ['long'];

/// Hair style for saved data from before D209: the hair the atlas drew
/// (a crop on the male bodies, swept hair on the female ones, now long).
String oldHairStyle(String sex) => sex == 'female' ? 'long' : 'crop';

/// Art rows above each cell of the hair and facial-hair layers: tall styles
/// (bun, spikes, mohawk, afro) rise above the body cell.
const headroomRows = 8;

/// Height slider 0..100 shown as 1.50 m .. 2.00 m.
const minHeightM = 1.5, maxHeightM = 2.0;
double heightMetres(int v) => minHeightM + (maxHeightM - minHeightM) * v / 100;

/// The fat slider 0..100 is shown as body weight, 50 kg .. 200 kg.
const minWeightKg = 50, maxWeightKg = 200;
int weightKg(int fat) => (minWeightKg + (maxWeightKg - minWeightKg) * fat / 100).round();

/// The fat value 0..100 that a body weight in kg draws (D224).
int fatFor(int kg) => ((kg.clamp(minWeightKg, maxWeightKg) - minWeightKg) * 100 / (maxWeightKg - minWeightKg)).round();

/// Height models (D64): five heights, one per slider stop. Each removes
/// (negative) or repeats (positive) pixel rows of the 52x64 body cell, the
/// same rows in every layer (body, looks, beard, outfit), so all of them
/// stay lined up. The rows are the ones that look most like the next row in
/// every cell (chest 19, hips 37, shins 48 and 50), so the seams do not show.
const heightSteps = [-4, -2, 0, 2, 4];
const heightRows2 = [37, 50];
const heightRows4 = [19, 37, 48, 50];

/// The tallest model, against the 64-row cell (to fit the sprite in a box).
const maxHeightScale = (64 + 4) / 64;

/// Native sprite size in pixels (docs/moodboard/README.md).
const spriteWidth = 52;
const spriteHeight = 64;

// ------------------------------------------------------- mark colours (D110)

/// The mark colours the level opens: id and the level that opens it, always a
/// title level (D410). The
/// colour is the one of the first lap of marks, in every area.
const inkLevels = <(String, int)>[
  ('natural', 1),
  ('sky', 6),
  ('orange', 10),
  ('violet', 15),
  ('pink', 20),
];

/// True when the ink [id] is open at [level] (an unknown id is not).
bool inkOpen(String id, int level) => inkLevels.any((e) => e.$1 == id && level >= e.$2);

/// The level of the next ink that is still locked, null when all are open.
int? nextInkLevel(int level) {
  for (final e in inkLevels) {
    if (e.$2 > level) return e.$2;
  }
  return null;
}

/// The ink that opens exactly at [level] (not the natural one), else null.
String? inkAtLevel(int level) {
  for (final e in inkLevels) {
    if (e.$2 == level && e.$2 > 1) return e.$1;
  }
  return null;
}
