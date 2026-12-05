// Data for tools/art/lifter_fix.mjs (hand editable). See docs/moodboard/body-comp/FIX-PLAN.md, Step 1.

/** The cut rows between parts (cell rows). */
export const CUT = { elbow: 59, wrist: 76, knee: 95, shoe: 107 };

/** Pivot rows of the limb parts (same as PIVOT_ROWS of tools/art/lifter_parts.mjs). */
export const PIVOT_ROWS = { upper: 39, fore: 59, hand: 76, thigh: 85, shin: 95, shoe: 107 };

/** Fixed pivots [x, row] of the three middle parts. */
export const PIVOT_FIXED = { shorts: [51.5, 76], torso: [51.5, 67], head: [51.5, 31] };

/** Parent of each part (L / R is added to the limb parts). */
export const PARENT = { shorts: null, torso: 'shorts', head: 'torso', upper: 'torso', fore: 'upper', hand: 'fore', thigh: 'shorts', shin: 'thigh', shoe: 'shin' };

/** Draw order, back to front (one name per part kind; limbs have L and R). */
export const Z_ORDER = ['thigh', 'shin', 'shoe', 'shorts', 'torso', 'head', 'upper', 'fore', 'hand'];

/** Draw order of the bodies that have the rules (Step 1b): the shoulder caps lie between the torso / head and the upper arms. */
export const Z_ORDER_RULES = ['thigh', 'shin', 'shoe', 'shorts', 'torso', 'head', 'cap', 'upper', 'fore', 'hand'];

/** Which part wins where an ink pixel touches several (front first). */
export const INK_ORDER = ['hand', 'fore', 'upper', 'head', 'shoe', 'shin', 'thigh', 'shorts', 'torso'];

/**
 * Step 1b, the clean-arm rules (docs/moodboard/body-comp/FIX-PLAN.md). Every number of the rules is here.
 * All numbers are atlas px (2 px = 1 art px), cell 104 x 128, left side measured, right side = mirror (x -> 103 - x).
 */
export const RULES = {
  mirrorRows: [34, 83],           // rule M: rows of torso and shorts made symmetric
  armTop: 34,                     // first arm row (closed with an ink row)
  w0Rows: [39, 43],               // A1: today's arm skin width = median of these rows
  wFloor: 5,                      // A1: narrowest clean arm (skin px at the shoulder)
  taperFrom: 8,                   // A2: wTop up to 7 has no taper
  taperClamp: [2, 4],             // A2: T = clamp(wTop - (hand0 - 1), 2, 4)
  hand0Rows: [78, 82],            // A2: today's hand skin width = median of these rows
  taperRows: { 2: [49, 68], 3: [47, 58, 69], 4: [46, 55, 64, 72] }, // A2: the width drops by 1 from these rows on
  pivotMin: 39,                   // A4: shoulder pivot row = max(39, 33 + ceil((wTop + 2) / 2))
  pivotLookDown: 5,               // A3: the armpit line is the smallest lim(y) over rows armTop .. pivot + 5
  elbow: 59, wrist: 76,           // = CUT
  straightBelowDeg: 25,           // a shoulder turn under this many degrees is not a turn: the body is STRAIGHT (or V) and the arm hangs straight
  tStep: 0.001, tMax: 0.65,       // R1, R2
  snapGaps: [1, 2], maxGap: 12, pocketRows: 6, // R4, R-6
  hemClamp: [4, 16], hemRowsPerPx: 2, hemSlope: 0.5, // rule H
  ringThigh: { y0: 84, y1: 90, minDx: 20 },          // rule T: the thigh's outer ring
  limits: [ // R-2: by today's arm width w0
    { maxW0: 10, all: 850, outline: 320 }, { maxW0: 12, all: 1000, outline: 320 },
    { maxW0: 16, all: 1600, outline: 320 }, { maxW0: 99, all: 1900, outline: 320 }],
  limitExceptions: { M40: { all: 1100, outline: 450 },   F04: { outline: 450 } },
  rowsMustBeSame: [[0, 33], [91, 127]],
  raiseDeg: 90,
};

/**
 * One entry per body, named sex, fat, muscle (M04 = male, fat 0, muscle 4).
 *   split:   true when the owner has seen the parts of this body and they are fine
 *   relabel: [[x0, y0, x1, y1, 'part'], ...] boxes of pixels (cell coordinates) that take the part (e.g. 'upperL')
 *   notes:   free text (an exception to a check needs a line here)
 *   rules:   true when the owner has seen the clean arm of this body and passed it (Step 1b)
 *   mirror:  'left' (default) or 'right': the side of torso and shorts that is kept in rule M
 *   hem:     null, or n = the px the shorts' hem flares (rule H override; needs a line in notes)
 *   arm:     null, or { w: [top, wrist], t: 0.4, foreIn: 6 } (override; needs a line in notes)
 */
export const BODIES = {};
for (const sex of ['M', 'F']) for (let fat = 0; fat < 5; fat++) for (let mus = 0; mus < 5; mus++)
  BODIES[`${sex}${fat}${mus}`] = { relabel: [], split: false, notes: '', rules: false, mirror: 'left', hem: null, arm: null };

// Batch 1.1: the five muscle-0 males
for (const n of ['M00', 'M10', 'M20', 'M30', 'M40']) BODIES[n].split = true;

// Step 1b, batch 1b.1: the clean-arm rules on the five muscle-0 males
for (const n of ['M00', 'M10', 'M20', 'M30', 'M40']) BODIES[n].rules = true;

/* ---------- the NEW bodies (docs/moodboard/body-comp/NEW-PLAN.md, Step N1) ---------- */

/** The two sources: today's bald bodies (default) and the generated NEW bodies (--src new). */
export const SOURCES = {
  today: { src: 'docs/moodboard/body-comp/grid/today/body.png', out: 'assets/body/parts' },
  new: { src: 'assets/body/lifter/body.png', out: 'assets/body/parts-new', palette: 'assets/body/lifter/palette.png' },
};

/** The numbers of the NEW bodies. Atlas px. */
export const RULES_NEW = {
  w0Rows: [39, 43],         // wTop = median skin width of the upper arm in these rows
  pivotMin: 39,             // shoulder pivot row = max(39, armTop + ceil((wTop + 2) / 2))
  elbow: 59, wrist: 76,     // = CUT
  hemClamp: [4, 16], hemRowsPerPx: 2, // the hem flare: clamp(2 x d, 4, 16) rows
  hipClamp: [10, 16], hipRowsPerPx: 3, // the hip line (bodies with hip: true): the shorts' side widens to the thigh over clamp(3 x d, 10, 16) rows, ending on the last shorts row
  waistRows: [58, 84], waistRowsPerPx: 2.5, // the waist line (bodies with waist: true): the side edge of torso + shorts widens at most 1 px per 2.5 rows
  neck: { rows: [28, 33], from: 0, to: 1, keepUnder: true, chinLine: { row: 28, clearTo: 31, collar: 33 }, lighten: false, spikes: [26, 31] }, // lighten false: owner 2026-12-05 'the dark neck was better' (shades as drawn; the lighten/chinLine settings stay for the record). spikes: the pointy outline tick beside the neck is removed. // chinLine (owner: the shadow under the chin must be symmetric): row 28 = one straight shadow row (shade 0) across the neck; rows 29-31 = shade 1 (the old diagonal shadow goes); rows 32-33 keep the collar shadow. // the neck: skin px (red 1) of shade 0 in these rows get the face's main shade 1, except 1 shadow px directly under the chin (the px above it is skin of shade >= 1). All 50 bodies (owner: the neck was too dark).
  jaw: 'a',                 // the jaw where face meets neck: a as drawn (shipped) | b straight | c smooth | d wider neck (variants are built with --jaw x --out dir for docs/moodboard/body-comp/neck.html only)
  raiseDeg: 90,
  raiseMargin: 48,          // px around the cell of the raised test picture; the chosen frame margin is in NEW-PLAN.md
  frameMargin: { left: 32, right: 32, top: 16, bottom: 0 }, // the bigger frame of the moving bodies, set from the measurements of all 50: a raised arm leaves the cell by up to 29 px at the side, a straight-up arm reaches row -7
};

/** One entry per NEW body. split / hidden: true when the owner has seen the parts of this body. */
export const BODIES_NEW = {};
for (const sex of ['M', 'F']) for (let fat = 0; fat < 5; fat++) for (let mus = 0; mus < 5; mus++)
  BODIES_NEW[`${sex}${fat}${mus}`] = { relabel: [], split: false, hidden: false, hem: null, hip: false, waist: false, notes: '' };

// N1.0: the two trial bodies
for (const n of ['M04', 'F44']) { BODIES_NEW[n].split = true; BODIES_NEW[n].hidden = true; }

// Row 32, x 65-67: the NEW art has skin there on the right shoulder but ink on the left (36-38). The left ink goes to the torso (it touches the shirt below), so the right skin goes to the torso too: head and torso then mirror each other.
for (const n of ['M04', 'F44']) { BODIES_NEW[n].relabel.push([65, 32, 67, 32, 'torso']); BODIES_NEW[n].notes = 'row 32 x 65-67 right shoulder skin to the torso (the left side has ink there that follows the shirt)'; }

// N1.1: M00 M10 M20 M30 M40
for (const n of ['M00', 'M10', 'M20', 'M30', 'M40']) { BODIES_NEW[n].split = true; BODIES_NEW[n].hidden = true; }

// N1.2: F00 F10 F20 F30 F40, then M01 (N1.3, in order)
for (const n of ['F00', 'F10', 'F20', 'F30', 'F40', 'M01']) { BODIES_NEW[n].split = true; BODIES_NEW[n].hidden = true; }

// Hip line trial (owner, after N1.1): F40 and F41 only. F41 is a trial body that is not a finished body yet (see below).
BODIES_NEW.F40.hip = true;
BODIES_NEW.F41.hip = true; BODIES_NEW.F41.split = true; BODIES_NEW.F41.hidden = true;

// M11, shown to the owner only: N-6 raise 90 fails (2 px touching empty). NOT a done body: the hole is not fixed, the owner rules first.
BODIES_NEW.M11.split = true; BODIES_NEW.M11.hidden = true; BODIES_NEW.M11.hip = true;
BODIES_NEW.M11.notes = '';

// N1.3 to N1.10 (owner: go on through all 50). Hip line: every body with a thigh wider than the hem (all F, M11, M41); the others have none (d = 0).
for (const n of Object.keys(BODIES_NEW)) { BODIES_NEW[n].split = true; BODIES_NEW[n].hidden = true; if (n[0] === 'F' || n === 'M11' || n === 'M41') BODIES_NEW[n].hip = true; }

// Row 32 shoulder relabel (the same 3 px as M04 and F44; the x position varies): right skin to the torso, so head and torso mirror each other.
const R32 = { M14: 65, M24: 65, M33: 65, M43: 65, M34: 67, M44: 67, F04: 63, F14: 63, F24: 63, F33: 63, F43: 63, F34: 65 };
for (const [n, x] of Object.entries(R32)) { BODIES_NEW[n].relabel.push([x, 32, x + 2, 32, 'torso']); BODIES_NEW[n].notes = `row 32 x ${x}-${x + 2} right shoulder skin to the torso (the left side has ink there that follows the shirt)`; }
BODIES_NEW.F03.waist = BODIES_NEW.F04.waist = BODIES_NEW.F12.waist = 'rest'; // the waist line (the red-box line of the waist page, 1 px per 2.5 rows) shows at rest (owner)
BODIES_NEW.F02.waist = 'rest'; BODIES_NEW.F02.waistRowsPerPx = 3.5; BODIES_NEW.F02.waistFrom = 50; // F02: the same line, smoother (1 px per 3.5 rows, starting higher)
