// PUMPLEX arm moves, the data only (docs/moodboard/lifter-anim/MOVES-PLAN.md, Step N2).
// The tool is tools/art/lifter_moves.mjs. Angles are degrees of the LEFT arm, from straight down, positive = outward
// (90 = level to the side, 180 = straight up). U = upper arm, F = forearm, both absolute. Wrist = 0 on every frame.

// One loop (press, raise, curl): 22 ticks at 10 fps, one arm frame per tick.
export const LOOP_TICKS = [0, 0, 0, 0, 0, 1, 2, 3, 4, 5, 6, 7, 7, 7, 7, 6, 5, 4, 3, 2, 1, 0];
// Flex, one shot. Three speeds (the owner picks on the page); 14 ticks (1.4 s) is the plan.
export const FLEX_SPEEDS = {
  "1.0": [0, 3, 6, 7, 7, 7, 7, 5, 2, 0],
  "1.4": [0, 2, 4, 6, 7, 7, 7, 7, 7, 7, 5, 3, 1, 0],
  "2.0": [0, 1, 2, 3, 4, 5, 6, 7, 7, 7, 7, 7, 7, 7, 7, 6, 5, 3, 1, 0],
};
export const FLEX_REST_TICKS = 6;           // the mockup loops the flex with this many rest ticks after it
export const PRESS_DIP = [3, 4, 21];        // ticks that dip (the knees give)
export const PRESS_LAG = [11];              // tick where the plates are 1 px late

const RAISE_84 = { U: [0, 7, 21, 38, 55, 69, 79, 84], F: [0, 6, 19, 34, 49, 62, 71, 76] };
// the other heights: the same curve scaled, so the soft elbow (8 degrees under at 84) scales too
const raiseAt = (h) => ({ U: RAISE_84.U.map((v) => Math.round(v * h / 84)), F: RAISE_84.F.map((v) => Math.round(v * h / 84)) });

export const MOVES = {
  curl: {
    kind: "fold", gear: ["bar", "dumbbell"], loop: true,
    bend: [0, 12, 37, 68, 98, 123, 141, 150],
    cards: { bar: ["Barbell_Curl"], dumbbell: ["Dumbbell_Bicep_Curl"] },
    close: ["Reverse_Barbell_Curl", "EZ-Bar_Curl", "Close-Grip_Standing_Barbell_Curl", "Wide-Grip_Standing_Barbell_Curl", "Hammer_Curls", "Standing_Dumbbell_Reverse_Curl"],
  },
  raise: { kind: "fk", gear: ["dumbbell_end"], loop: true, ...RAISE_84, cards: { dumbbell_end: ["Side_Lateral_Raise"] }, close: [] },
  flex: { kind: "fk", gear: [], loop: false, U: [0, 8, 24, 43, 62, 78, 89, 95], F: [0, 25, 65, 105, 145, 175, 195, 205], cards: {}, close: [] },
  press: { kind: "ik", gear: ["bar", "dumbbell"], loop: true, cards: { bar: ["Standing_Military_Press"], dumbbell: ["Standing_Dumbbell_Press"] }, close: ["Barbell_Push_Press"] },
};

// Every picture variant that is built (the owner compares them on the page). `id` = the folder under docs/moodboard/lifter-anim/moves/.
// cap: the skin cap at the shoulder is drawn (frames with U >= 20) or not.
export const VARIANTS = [
  { id: "curl", move: "curl", how: "fold" },
  { id: "curl_side", move: "curl", how: "side" },
  ...[84, 70, 90].flatMap((h) => [true, false].map((cap) => ({ id: "raise" + (h === 84 ? "" : "_" + h) + (cap ? "" : "_nocap"), move: "raise", how: "fk", height: h, cap, table: raiseAt(h) }))),
  ...[84, 70, 90].map((h) => ({ id: "raise" + (h === 84 ? "" : "_" + h) + "_behind", move: "raise", how: "fk", height: h, cap: false, behind: true, table: raiseAt(h) })),
  // elbow variants (owner note): the bent elbow shows a square block of the upper arm. round = diagonal cut of the corner, tuck = upper arm ends at the elbow
  ...["round", "tuck"].flatMap((el) => [
    { id: "flex_" + el, move: "flex", how: "fk", cap: true, elbow: el },
    ...["P1", "P2", "P3"].map((pv) => ({ id: "press" + (pv === "P1" ? "" : "_" + pv.toLowerCase()) + "_" + el, move: "press", how: "ik", press: pv, cap: true, elbow: el })),
  ]),
  // flex paths (owner note): the forearm never points outward on the way up
  ...[true, false].flatMap((behind) => [
    { id: "flex_a" + (behind ? "_behind" : ""), move: "flex", how: "hybrid", cap: !behind, behind, path: "a", table: { U: [0, 0, 0, 0, 20, 45, 70, 95], F: [0, 0, 0, 0, 180, 185, 195, 205] }, bend: [0, 60, 110, 140, 0, 0, 0, 0] },
    { id: "flex_b" + (behind ? "_behind" : ""), move: "flex", how: "fk", cap: !behind, behind, path: "b", table: { U: [0, 6, 16, 30, 48, 66, 82, 95], F: [0, 100, 135, 155, 168, 178, 190, 205] } },
  ]),
  ...[true, false].map((cap) => ({ id: "flex" + (cap ? "" : "_nocap"), move: "flex", how: "fk", cap })),
  ...["P1", "P2", "P3"].flatMap((pv) => [true, false].map((cap) => ({ id: "press" + (pv === "P1" ? "" : "_" + pv.toLowerCase()) + (cap ? "" : "_nocap"), move: "press", how: "ik", press: pv, cap }))),
];

// Press reach variants. grip = how far outside the shoulder pivot the hand is (index px). maxExtra = most the arm may stretch.
// P1 short stretch (default); P2 the prototype's rule (stretch as much as needed, wide grip); P3 a narrower grip, same stretch limit as P1.
export const PRESS_VARIANTS = {
  P1: { name: "P1 short stretch", grip: (wTop) => Math.floor(wTop / 2) + 3, maxExtra: 6 },
  P2: { name: "P2 prototype rule", grip: (wTop, shoulderX) => Math.min(shoulderX + 12, wTop + 2), maxExtra: Infinity },
  P3: { name: "P3 narrow grip", grip: (wTop) => Math.max(2, Math.floor(wTop / 2) - 3), maxExtra: 6 },
};

// Which bodies the tool builds by default. notes: free text per body.
export const BODIES_MOVES = { M04: { trial: true, notes: "male, fat 0, muscle 4: the widest arm of the trial" }, F44: { trial: true, notes: "female, fat 4, muscle 4" } };
export const TRIAL = Object.keys(BODIES_MOVES).filter((k) => BODIES_MOVES[k].trial);
