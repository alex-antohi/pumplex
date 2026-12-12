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

/** Which part wins where an ink pixel touches several (front first). */
export const INK_ORDER = ['hand', 'fore', 'upper', 'head', 'shoe', 'shin', 'thigh', 'shorts', 'torso'];

/**
 * One entry per body, named sex, fat, muscle (M04 = male, fat 0, muscle 4).
 *   split:   true when the owner has seen the parts of this body and they are fine
 *   relabel: [[x0, y0, x1, y1, 'part'], ...] boxes of pixels (cell coordinates) that take the part (e.g. 'upperL')
 *   notes:   free text (an exception to a check needs a line here)
 */
export const BODIES = {};
for (const sex of ['M', 'F']) for (let fat = 0; fat < 5; fat++) for (let mus = 0; mus < 5; mus++)
  BODIES[`${sex}${fat}${mus}`] = { relabel: [], split: false, notes: '' };

// Batch 1.1: the five muscle-0 males
for (const n of ['M00', 'M10', 'M20', 'M30', 'M40']) BODIES[n].split = true;

for (const n of ['M30', 'F30']) BODIES[n].split = true;
