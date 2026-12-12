// Splits each exercise name into a base move and normalized modifiers (D55)
// and writes them into assets/exercises/exercises.json. Run it again after
// editing the list: node tools/exercise_variants.mjs <in.json> --write <out.json> [--report]
// The full list is tools/exercise_db.json; tools/exercise_select.mjs then cuts
// it down into assets/exercises/exercises.json (D67).
import fs from 'node:fs';
import { AXIS_ORDER, checkFrozen, variationId } from './exercise_names.mjs';

const args = process.argv.slice(2);
// The grid variations (D80, `grid: true`) are made again on every run.
const all = JSON.parse(fs.readFileSync(args[0], 'utf8')).filter((e) => !e.grid);

// Merged and removed exercises (D90 step 1): old id -> the id that replaces
// it. The old row stays in the full list with `alias` (no move, no
// modifiers); tools/exercise_select.mjs leaves it out of the app list and
// writes the old id into the `aliases` of the kept exercise, so saved sets,
// favorites and Today still find it (lib/game/exercises.dart resolveId).
const ALIAS = {
  // The same lift under two names.
  'Standing_Bent-Over_Two-Arm_Dumbbell_Triceps_Extension': 'Tricep_Dumbbell_Kickback', // a kickback
  Lying_Triceps_Press: 'EZ-Bar_Skullcrusher', // a lying EZ bar triceps extension
  Parallel_Bar_Dip: 'Dips_-_Triceps_Version', // the upright dip on parallel bars
  'Floor_Glute-Ham_Raise': 'Natural_Glute_Ham_Raise', // both: kneel, feet held, lower the body
  'Full_Range-Of-Motion_Lat_Pulldown': 'lat pulldown|cable|medium grip', // a lat pulldown
  'Close-Grip_Push-Up_off_of_a_Dumbbell': 'Push-Ups_-_Close_Triceps_Position', // a close-grip push-up
  'Bent-Knee_Hip_Raise': 'Reverse_Crunch', // lying, knees bent, hips curl up
  Scissors_Jump: 'Split_Jump', // a jumping lunge with a leg switch
  Rope_Crunch: 'Cable_Crunch', // the kneeling cable crunch uses the rope too
  // Olympic lifts (D56): only the Power Clean stays (the owner's choice, 23 Nov 2026).
  Dumbbell_Clean: 'Power_Clean',
  'One-Arm_Kettlebell_Clean': 'Power_Clean',
  'Two-Arm_Kettlebell_Clean': 'Power_Clean',
  Clean_and_Press: 'Barbell_Push_Press',
  Kettlebell_Sumo_High_Pull: 'sumo deadlift|kettlebell',
  // D90 step 2: Bands and Chains stay only on Bench Press, Squat and
  // Deadlift. The other powerlifting band and chain rows go to their plain lift.
  Box_Squat_with_Bands: 'Box_Squat',
  Box_Squat_with_Chains: 'Box_Squat',
  Floor_Press_with_Chains: 'Floor_Press',
  Rack_Pull_with_Bands: 'Rack_Pulls',
  Sumo_Deadlift_with_Bands: 'Sumo_Deadlift',
  Sumo_Deadlift_with_Chains: 'Sumo_Deadlift',
  // The owner's delete ticks of 22 Nov 2026 (D90 step 3 part B): rows still
  // in the app list go to the closest kept lift. A card's plain lift and the
  // rows a later decision keeps stay (docs/exercise-list-plan.md).
  'V-Bar_Pullup': 'Pullups', // a pull-up with a V handle over the bar
  Hyperextensions_With_No_Hyperextension_Bench: 'Hyperextensions_Back_Extensions', // a floor back extension
  // The owner's cut of 28 Nov 2026: 5 rare one-lift cards go to the closest kept lift.
  Finger_Curls: 'Seated_Palm-Up_Barbell_Wrist_Curl', // a barbell wrist curl
  Drag_Curl: 'Barbell_Curl', // a barbell curl with the bar close to the body
  'Exercise_Ball_Pull-In': 'Leg_Pull-In', // the same knee tuck, on the floor
  Leverage_High_Row: 'seated cable row|machine|medium grip', // a machine row
  Monster_Walk: 'hip abduction|bands', // a band hip abduction
  // The variation fixes (docs/variation-fixes-plan.md, 3 Dec 2026).
  // R3: Plate-Loaded is a gear detail of the machine.
  Leverage_Chest_Press: 'Machine_Bench_Press',
  Leverage_Shoulder_Press: 'Machine_Shoulder_Military_Press',
  // The two old duplicate rows of the press (were kept as OBSCURE rows).
  Barbell_Shoulder_Press: 'Standing_Military_Press',
  Dumbbell_Shoulder_Press: 'Seated_Dumbbell_Press',
  // R3 and B3: all 5 towel rows go.
  Towel_Bicep_Curl: 'Dumbbell_Bicep_Curl',
  Towel_Hang: 'Dead_Hang',
  Towel_Row: 'Inverted_Row',
  Standing_Towel_Triceps_Extension: 'Bench_Dips',
  // R7: Stiff-Legged -> Romanian Deadlift (owner, Q3), same tool.
  'Stiff-Legged_Barbell_Deadlift': 'Romanian_Deadlift',
  'Stiff-Legged_Dumbbell_Deadlift': 'Dumbbell_Romanian_Deadlift',
  'Smith_Machine_Stiff-Legged_Deadlift': 'romanian deadlift|smith machine',
  // R7 leftovers (B3).
  Knee_Hip_Raise_On_Parallel_Bars: 'Hanging_Knee_Raise', // the captain's chair knee raise
  'Barbell_Ab_Rollout_-_On_Knees': 'Barbell_Ab_Rollout', // a barbell rollout is always kneeling
  Bent_Over_Dumbbell_Rear_Delt_Raise_With_Head_On_Bench: 'Dumbbell_Lying_Rear_Lateral_Raise', // B3
  // Q7: Crossover -> Fly (B3: high to low is the decline fly).
  Cable_Crossover: 'Decline_Cable_Fly',
  Low_Cable_Crossover: 'Incline_Cable_Flye',
  // Q7: the floor bridge is a Glute Bridge; Hip Thrust keeps the bench lifts.
  Bodyweight_Hip_Thrust: 'Butt_Lift_Bridge',
  'Single-Leg_Hip_Thrust': 'Single_Leg_Glute_Bridge',
  // Q7: the Calf Raise on a Dumbbell card goes.
  Calf_Raise_On_A_Dumbbell: 'Standing_Dumbbell_Calf_Raise',
  // Q8: odd tools (B3: an arm lift keeps an arm target).
  Cable_Deadlifts: 'Pull_Through',
  Leverage_Deadlift: 'Barbell_Deadlift',
  Inverted_Bicep_Curl: 'Dumbbell_Bicep_Curl',
  // The nonsense list.
  'Smith_Machine_One-Arm_Upright_Row': 'Smith_Machine_Upright_Row',
  Barbell_Side_Bend: 'Dumbbell_Side_Bend',
  Standing_Concentration_Curl: 'Concentration_Curls',
  Smith_Machine_Leg_Press: 'Leg_Press',
  // R8: a variant lives on the card of its own lift.
  'Seated_Close-Grip_Concentration_Barbell_Curl': 'Close-Grip_Standing_Barbell_Curl', // a close-grip barbell curl
  Bodyweight_Rear_Delt_Row: 'Inverted_Row', // a bodyweight row is an inverted row
  Body_Tricep_Press: 'Bench_Dips', // not a skullcrusher; the closest bodyweight triceps lift
  // R5: Lying is not a curl position (Standing, Seated, Incline Bench).
  Lying_Cable_Curl: 'Standing_Biceps_Cable_Curl',
};

// Old ids of grid variations (D80) that a new modifier value renamed (D90
// step 2): old id -> the id that replaces it. The tool writes each as an
// alias row (`grid: true`, so it is made again on every run).
const GRID_ALIAS = {
  // The two balls are one tool, Ball.
  'russian twist|medicine ball': 'russian twist|ball',
  // The variation fixes (docs/variation-fixes-plan.md). Removed grid rows.
  'leg curl|bodyweight|towel': 'Ball_Leg_Curl', // B3
  'lat pulldown|machine|medium grip': 'lat pulldown|cable|medium grip', // R7: one station
  'reverse fly|dumbbell|incline': 'Dumbbell_Lying_Rear_Lateral_Raise', // Q7
  // R7: the Split Squat card is the Lunge card (Static = Split Squat).
  'split squat|barbell': 'lunge|barbell|split squat',
  'split squat|barbell|bulgarian': 'lunge|barbell|bulgarian split squat',
  'split squat|smith machine': 'lunge|smith machine|split squat',
  // R2: a tool's default value is null in the data (S3): the old ids with it.
  'calf raise|dumbbell|one leg|standing': 'calf raise|dumbbell|one leg',
  'shoulder press|dumbbell|alternating|seated': 'shoulder press|dumbbell|alternating',
  'shoulder press|dumbbell|neutral grip|seated': 'shoulder press|dumbbell|neutral grip',
};

// Each axis: [label, regex]. Axis order matters (stance before width).
const AXES = {
  stance: [
    ['Narrow Stance', /\bnarrow[- ]stance\b/i],
    ['Wide Stance', /\bwide[- ]stance\b/i],
  ],
  angle: [
    ['Incline', /\bincline\b/i],
    ['Decline', /\bdecline\b/i],
  ],
  width: [
    ['Close Grip', /\b(close|narrow)[- ]grip\b|\bclose triceps position\b/i],
    ['Medium Grip', /\bmedium[- ]grip\b|\bmedium\b/i],
    ['Wide Grip', /\bwide[- ]grip\b|\bwide\b/i],
  ],
  hand: [
    ['Reverse Grip', /\breverse[- ]grip\b|\bunderhand\b|\bpalms?[- ]up\b|\bsupinated\b/i],
    ['Neutral Grip', /\bneutral[- ]grip\b|\bwith palms[- ]in\b|\bpalms?[- ]in\b|\bhammer[- ]grip\b/i],
    ['Overhand Grip', /\boverhand\b|\bpalms?[- ]down\b|\bpronated\b/i],
    ['Mixed Grip', /\bmixed[- ]grip\b/i],
  ],
  side: [
    ['One Arm', /\b(one|single)[- ]arm(ed)?\b/i],
    ['One Leg', /\b(one|single)[- ]leg(ged)?\b/i],
    ['Alternating', /\balternat(e|ing)\b/i],
    ['Two Arms', /\bdouble\b|\btwo[- ]arms?\b/i],
  ],
  position: [
    ['Standing', /\bstanding\b/i],
    ['Seated', /\bseated\b/i],
    ['Lying', /\blying\b/i],
    ['Kneeling', /\bkneeling\b/i],
  ],
  attach: [
    ['Rope', /\brope attachment\b/i],
    ['V-Bar', /\bv-bar attachment\b/i],
  ],
  // Bands and Chains are values of the Load chip (R3, owner Q2): Plain
  // (no value), Bands, Chains; the old `bands` and `chains` axes are gone.
  load: [
    ['Band Assisted', /\bband assisted\b/i],
    ['Reverse Bands', /\breverse bands?\b/i],
    ['Bands', /\bwith bands?\b|\bbands?\b/i],
    ['Chains', /\bwith chains\b|\bchains?\b/i],
  ],
};

// Equipment words in names (the equipment row comes from the data).
const EQUIP_WORDS = /\b(two[- ]dumbbells?|flat bench|flat|barbell|dumbbells?|kettlebells?|cable|smith machine|machine|ez[- ]bar|e-z bar|leverage|bodyweight|db)\b/gi;

// Plural and spelling forms -> one form.
const NORMAL = [
  [/\bpush[- ]?ups?\b/gi, 'Push-Up'], [/\bpull[- ]?ups?\b/gi, 'Pull-Up'], [/\bchin[- ]?ups?\b/gi, 'Chin-Up'],
  [/\bsit[- ]?ups?\b/gi, 'Sit-Up'], [/\bstep[- ]?ups?\b/gi, 'Step-Up'],
  [/\bcurls\b/gi, 'Curl'], [/\brows\b/gi, 'Row'], [/\bsquats\b/gi, 'Squat'], [/\bfly(e|es)?\b|\bflies\b/gi, 'Fly'],
  [/\braises\b/gi, 'Raise'], [/\blunges\b/gi, 'Lunge'], [/\bdips\b/gi, 'Dip'], [/\bcrunches\b/gi, 'Crunch'],
  [/\bextensions\b/gi, 'Extension'], [/\bpresses\b/gi, 'Press'], [/\bdeadlifts\b/gi, 'Deadlift'], [/\bshrugs\b/gi, 'Shrug'],
  [/\bkickbacks\b/gi, 'Kickback'], [/\bswings\b/gi, 'Swing'], [/\bthrusters\b/gi, 'Thruster'], [/\bpulldowns\b/gi, 'Pulldown'],
  [/\bskull ?crushers?\b/gi, 'Skullcrusher'], [/\bgood mornings\b/gi, 'Good Morning'], [/\bhyperextensions\b/gi, 'Hyperextension'],
  [/\btriceps?\b/gi, 'Triceps'], [/\bbiceps?\b/gi, 'Bicep'], [/\bcross over\b/gi, 'Crossover'],
];

// Exercises that belong to another move than their name says.
const OVERRIDE = {
  'Incline Dumbbell Press': 'Bench Press', 'Smith Machine Decline Press': 'Bench Press',
  'Close-Grip EZ-Bar Press': 'Bench Press', 'Seated Cable Rows': 'Seated Cable Row',
};
// Exercises whose names the parser cannot split: move name and modifiers by hand.
// The axes split out of `type` (D90 step 1): `load` (Weighted, Band
// Assisted) and `setup` (the station or extra gear: a bench, rings, a
// towel, a trap bar, a plate-loaded machine, a cardio machine ...). `type`
// keeps only the ways of doing the move (Knee, Plyo, Walking, Bulgarian ...).
const EXPLICIT = {
  'Dips - Chest Version': ['Dip', { type: 'Chest' }],
  'Dips - Triceps Version': ['Dip', {}], // the standard dip (upright, parallel bars)
  'Bench Dips': ['Dip', { type: 'Bench' }], // a type of dip (S4), not a setup
  'Weighted Bench Dip': ['Dip', { type: 'Bench', load: 'Weighted' }],
  'Ring Dips': ['Dip', {}], // the Rings/TRX tool (D90 step 2), no longer a setup
  'Dip Machine': ['Dip', {}],
  // Dumbbells have no grip width: pressed together, it is a squeeze press.
  'Close-Grip Dumbbell Press': ['Bench Press', { type: 'Squeeze' }],
};

// Database fields that are wrong for the move (D57). The key is a name or an id.
const FIX = {
  'Bench Press - With Bands': { equipment: 'barbell' }, // a barbell bench press with bands
  'Rope Jumping': { equipment: 'body only' }, // a jump rope is cheap home gear (D69 clean-up)
  // Gear `other` that is body only (D50): dip bars, a pull-up bar,
  // an ab wheel, a captain's chair, a box. All other `other` gear stays hidden.
  // Rings are their own tool since D90 step 2 (equipment `rings`).
  'Dips_-_Chest_Version': { equipment: 'body only' }, Parallel_Bar_Dip: { equipment: 'body only' },
  Ring_Dips: { equipment: 'rings' }, Weighted_Bench_Dip: { equipment: 'body only' },
  'Band_Assisted_Pull-Up': { equipment: 'body only' }, Weighted_Pull_Ups: { equipment: 'body only' },
  Ab_Roller: { equipment: 'body only' }, Knee_Hip_Raise_On_Parallel_Bars: { equipment: 'body only' },
  Muscle_Up: { equipment: 'body only' }, Front_Box_Jump: { equipment: 'body only' },
  // A trap bar is a barbell; a back extension bench is gym gear (a machine).
  Trap_Bar_Deadlift: { equipment: 'barbell' }, Hyperextensions_Back_Extensions: { equipment: 'machine' },
  One_Arm_Floor_Press: { equipment: 'dumbbell' }, Cable_Hip_Adduction: { primaryMuscles: ['adductors'] },
  // A squeeze press is a chest move (round 6, Q7), not the old Close-Grip triceps press.
  'Close-Grip_Dumbbell_Press': { primaryMuscles: ['chest'] },
  // A glute-ham bench is gym gear, not only powerlifting. The lift is a
  // bodyweight lift on the GHD (owner, Q6: its own card).
  Glute_Ham_Raise: { category: 'strength', equipment: 'body only' },
};

// The clean-up of the list (D69): the move (`base`) of an exercise, by id,
// where the name does not give a clean gym name or the right move. A
// string: the move, the modifiers come from the name. An array: the move
// and all its modifiers but the equipment (the name is not used).
const MOVE = {
  // Bench Press is barbell, dumbbell and Smith; a machine is a Chest Press.
  // A "Leverage" machine is plate-loaded: the plain one is an alias (R3).
  Machine_Bench_Press: ['Chest Press', {}],
  Leverage_Decline_Chest_Press: ['Chest Press', { angle: 'Decline' }],
  Leverage_Incline_Chest_Press: ['Chest Press', { angle: 'Incline' }],
  Machine_Shoulder_Military_Press: ['Shoulder Press', {}],
  Smith_Machine_Overhead_Shoulder_Press: ['Shoulder Press', {}],
  // Rows: the ways a lifter names them.
  Bent_Over_Barbell_Row: ['Bent-Over Row', {}],
  'Bent_Over_Two-Dumbbell_Row': ['Bent-Over Row', {}],
  'Bent_Over_Two-Dumbbell_Row_With_Palms_In': ['Bent-Over Row', { hand: 'Neutral Grip' }],
  Smith_Machine_Bent_Over_Row: ['Bent-Over Row', {}],
  'Two-Arm_Kettlebell_Row': ['Bent-Over Row', {}],
  Alternating_Kettlebell_Row: ['Bent-Over Row', { side: 'Alternating' }],
  'One-Arm_Dumbbell_Row': ['One-Arm Row', {}],
  'One-Arm_Kettlebell_Row': ['One-Arm Row', {}],
  Dumbbell_Incline_Row: ['Chest-Supported Row', {}],
  Seated_Cable_Rows: ['Seated Cable Row', {}],
  'Seated_One-arm_Cable_Pulley_Rows': ['Seated Cable Row', { side: 'One Arm' }],
  'T-Bar_Row_with_Handle': ['T-Bar Row', { attach: 'V-Bar' }],
  'Bent_Over_Two-Arm_Long_Bar_Row': ['T-Bar Row', {}],
  'Bent_Over_One-Arm_Long_Bar_Row': ['T-Bar Row', { side: 'One Arm' }],
  'Lying_T-Bar_Row': ['T-Bar Row', { position: 'Lying' }],
  Alternating_Renegade_Row: ['Renegade Row', {}],
  Inverted_Row: ['Inverted Row', {}],
  // The inverted row family is one card (variation audit); the custom
  // rows are in EXTRA.
  Barbell_Rear_Delt_Row: ['Rear Delt Row', {}],
  'Cable_Rope_Rear-Delt_Rows': ['Rear Delt Row', { attach: 'Rope' }],
  // Vertical pulls: pulldown and pull-up grips are chips.
  'V-Bar_Pulldown': ['Lat Pulldown', { attach: 'V-Bar' }],
  Underhand_Cable_Pulldowns: ['Lat Pulldown', { hand: 'Reverse Grip' }],
  'Wide-Grip_Rear_Pull-Up': ['Pull-Up', { width: 'Wide Grip' }],
  Pullups: ['Pull-Up', {}],
  'Chin-Up': ['Pull-Up', { hand: 'Reverse Grip' }],
  // Band Assisted and Weighted are one Load row (D80: never both).
  'Band_Assisted_Pull-Up': ['Pull-Up', { load: 'Band Assisted' }],
  Weighted_Pull_Ups: ['Pull-Up', { load: 'Weighted' }],
  Muscle_Up: ['Muscle-Up', {}],
  'Straight-Arm_Pulldown': ['Straight-Arm Pulldown', {}],
  'Rope_Straight-Arm_Pulldown': ['Straight-Arm Pulldown', { attach: 'Rope' }],
  'Scapular_Pull-Up': ['Scapular Pull-Up', {}],
  // Triceps: lying extensions are Skullcrushers, overhead ones their own move.
  'EZ-Bar_Skullcrusher': ['Skullcrusher', {}],
  Band_Skull_Crusher: ['Skullcrusher', {}],
  Lying_Dumbbell_Tricep_Extension: ['Skullcrusher', {}],
  Decline_Dumbbell_Triceps_Extension: ['Skullcrusher', { angle: 'Decline' }],
  Decline_EZ_Bar_Triceps_Extension: ['Skullcrusher', { angle: 'Decline' }],
  Incline_Barbell_Triceps_Extension: ['Skullcrusher', { angle: 'Incline' }],
  Cable_Lying_Triceps_Extension: ['Skullcrusher', {}],
  Cable_Incline_Triceps_Extension: ['Skullcrusher', { angle: 'Incline' }],
  One_Arm_Pronated_Dumbbell_Triceps_Extension: ['Skullcrusher', { side: 'One Arm', hand: 'Overhand Grip' }],
  One_Arm_Supinated_Dumbbell_Triceps_Extension: ['Skullcrusher', { side: 'One Arm', hand: 'Reverse Grip' }],
  Kettlebell_Overhead_Triceps_Extension: ['Overhead Triceps Extension', {}],
  Standing_Overhead_Barbell_Triceps_Extension: ['Overhead Triceps Extension', {}],
  Standing_Dumbbell_Triceps_Extension: ['Overhead Triceps Extension', { position: 'Standing' }],
  'Standing_One-Arm_Dumbbell_Triceps_Extension': ['Overhead Triceps Extension', { side: 'One Arm', position: 'Standing' }],
  Seated_Triceps_Press: ['Overhead Triceps Extension', { position: 'Seated' }],
  'Dumbbell_One-Arm_Triceps_Extension': ['Overhead Triceps Extension', { side: 'One Arm', position: 'Seated' }],
  Cable_Rope_Overhead_Triceps_Extension: ['Overhead Triceps Extension', { attach: 'Rope' }],
  Kneeling_Cable_Triceps_Extension: ['Overhead Triceps Extension', { position: 'Kneeling' }],
  Cable_One_Arm_Tricep_Extension: ['Triceps Pushdown', { side: 'One Arm' }],
  Machine_Triceps_Extension: ['Triceps Extension', {}],
  Tricep_Dumbbell_Kickback: ['Triceps Kickback', {}],
  // A bent-over dumbbell triceps extension is a kickback (D90 step 1).
  'Standing_Bent-Over_One-Arm_Dumbbell_Triceps_Extension': ['Triceps Kickback', { side: 'One Arm' }],
  'Seated_Bent-Over_Two-Arm_Dumbbell_Triceps_Extension': ['Triceps Kickback', { position: 'Seated' }],
  'Seated_Bent-Over_One-Arm_Dumbbell_Triceps_Extension': ['Triceps Kickback', { side: 'One Arm', position: 'Seated' }],
  // Rear delts: a rear delt raise is a reverse fly.
  Cable_Rear_Delt_Fly: ['Reverse Fly', {}],
  Dumbbell_Lying_Rear_Lateral_Raise: ['Reverse Fly', { position: 'Lying' }],
  'Dumbbell_Lying_One-Arm_Rear_Lateral_Raise': ['Reverse Fly', { position: 'Lying', side: 'One Arm' }],
  'Seated_Bent-Over_Rear_Delt_Raise': ['Reverse Fly', { position: 'Seated' }],
  Face_Pull: ['Face Pull', {}],
  Band_Pull_Apart: ['Band Pull-Apart', {}],
  // Legs.
  Butt_Lift_Bridge: ['Glute Bridge', {}],
  Physioball_Hip_Bridge: ['Glute Bridge', {}],
  Barbell_Hip_Thrust: ['Hip Thrust', {}],
  Romanian_Deadlift: ['Romanian Deadlift', {}],
  'Kettlebell_One-Legged_Deadlift': ['Romanian Deadlift', { side: 'One Leg' }],
  // A trap bar deadlift is a type of deadlift (S4), not a setup.
  Trap_Bar_Deadlift: ['Deadlift', { type: 'Trap Bar' }],
  Goblet_Squat: ['Goblet Squat', {}],
  Front_Squat_Clean_Grip: ['Front Squat', {}],
  Front_Barbell_Squat: ['Front Squat', { hand: 'Cross-Arm' }], // a grip
  Front_Squats_With_Two_Kettlebells: ['Front Squat', {}],
  Plie_Dumbbell_Squat: ['Squat', { stance: 'Wide Stance' }],
  Dumbbell_Rear_Lunge: ['Lunge', { type: 'Reverse' }],
  Barbell_Walking_Lunge: ['Lunge', { type: 'Walking' }],
  Bodyweight_Walking_Lunge: ['Lunge', { type: 'Walking' }],
  'Step-up_with_Knee_Raise': ['Step-Up', { type: 'Knee Raise' }],
  // The Split Squat card is the Lunge card (R7, owner Q5): Static is the
  // split squat (B4: the type values say "Split Squat" and "Bulgarian Split Squat").
  Split_Squat_with_Dumbbells: ['Lunge', { type: 'Split Squat' }],
  'Smith_Single-Leg_Split_Squat': ['Lunge', { type: 'Bulgarian Split Squat' }],
  Glute_Kickback: ['Glute Kickback', {}],
  'One-Legged_Cable_Kickback': ['Glute Kickback', {}],
  Pull_Through: ['Pull-Through', {}],
  Rack_Pulls: ['Rack Pull', {}],
  Hyperextensions_Back_Extensions: ['Back Extension', {}],
  Weighted_Ball_Hyperextension: ['Back Extension', {}],
  Kneeling_Arm_Drill: ['Kneeling Arm Drill', {}],
  // The one-variation jump cards fold into 4 cards (D90 step 2): Jump Squat
  // (both feet, up), Jumping Lunge (split stance), Long Jump (forward or
  // sideways) and Running Drill. Burpee and Mountain Climber stay cards.
  // The owner's Q6 (variation fixes): the jumps that are not a jump squat
  // or a long jump are the Jump card (Box Jump is its normal).
  Standing_Long_Jump: ['Long Jump', {}],
  Lateral_Bound: ['Jump', { type: 'Lateral' }],
  Front_Box_Jump: ['Jump', { type: 'Box' }],
  Knee_Tuck_Jump: ['Jump', { type: 'Tuck' }],
  Star_Jump: ['Jump', { type: 'Star' }],
  Rocket_Jump: ['Jump', { type: 'Rocket' }],
  Split_Jump: ['Jumping Lunge', {}], // a split jump is the jumping lunge
  Fast_Skipping: ['Running Drill', { type: 'Skipping' }],
  Carioca_Quick_Step: ['Running Drill', { type: 'Carioca' }],
  Double_Leg_Butt_Kick: ['Running Drill', { type: 'Butt Kick' }],
  Single_Leg_Butt_Kick: ['Running Drill', { type: 'Butt Kick', side: 'One Leg' }],
  // One Swing card, kettlebell first (owner, Q7).
  'One-Arm_Kettlebell_Swings': ['Swing', { side: 'One Arm' }],
  Vertical_Swing: ['Swing', {}],
  // A standing band hip extension is a band glute kickback (D90 step 1).
  Hip_Extension_with_Bands: ['Glute Kickback', {}],
  Ball_Leg_Curl: ['Leg Curl', {}],
  Natural_Glute_Ham_Raise: ['Nordic Curl', {}],
  Glute_Ham_Raise: ['Glute-Ham Raise', {}], // its own card (owner, Q6): a different lift
  Thigh_Abductor: ['Hip Abduction', {}],
  Thigh_Adductor: ['Hip Adduction', {}],
  Band_Hip_Adductions: ['Hip Adduction', {}],
  // Calf raises: a position everywhere (variation audit).
  Smith_Machine_Calf_Raise: ['Calf Raise', { position: 'Standing' }],
  'Calf_Raises_-_With_Bands': ['Calf Raise', { position: 'Standing' }],
  Calf_Press_On_The_Leg_Press_Machine: ['Calf Raise', { type: 'Leg Press' }], // a type (S4)
  Rocking_Standing_Calf_Raise: ['Calf Raise', { type: 'Rocking' }],
  Freehand_Jump_Squat: ['Jump Squat', {}],
  Weighted_Jump_Squat: ['Jump Squat', {}],
  // Core.
  Ab_Crunch_Machine: ['Crunch', {}],
  // The cable crunch is the rope crunch (D90 step 1): kneeling or standing.
  Cable_Crunch: ['Crunch', { position: 'Kneeling' }],
  Standing_Rope_Crunch: ['Crunch', { position: 'Standing' }],
  Exercise_Ball_Crunch: ['Crunch', {}],
  Standing_Cable_Wood_Chop: ['Wood Chop', {}],
  Cable_Russian_Twists: ['Russian Twist', {}],
  Alternate_Heel_Touchers: ['Heel Touch', {}],
  Air_Bike: ['Bicycle Crunch', {}],
  Flat_Bench_Lying_Leg_Raise: ['Lying Leg Raise', {}],
  Hanging_Pike: ['Hanging Leg Raise', { type: 'Pike' }],
  Side_Bridge: ['Side Plank', {}],
  Barbell_Ab_Rollout: ['Ab Rollout', {}],
  Ab_Roller: ['Ab Rollout', { type: 'Ab Wheel' }], // a type and the normal (S4)
  Mountain_Climbers: ['Mountain Climber', {}],
  Overhead_Slam: ['Ball Slam', {}],
  Rope_Jumping: ['Jump Rope', {}],
  Isometric_Chest_Squeezes: ['Isometric Chest Squeeze', {}],
  'Handstand_Push-Ups': ['Handstand Push-Up', {}],
  Push_Up_to_Side_Plank: ['Push-Up to Side Plank', {}],
  'Plyo_Push-up': ['Push-Up', { type: 'Plyo' }],
  // Chest, arms and shoulders (variation audit).
  Butterfly: ['Fly', {}],
  // The Crossover card goes into Fly (owner, Q7).
  'Single-Arm_Cable_Crossover': ['Fly', { side: 'One Arm' }],
  'Cross_Over_-_With_Bands': ['Fly', {}],
  'Straight-Arm_Dumbbell_Pullover': ['Pullover', { type: 'Straight-Arm' }],
  'Bent-Arm_Barbell_Pullover': ['Pullover', { type: 'Bent-Arm' }],
  'Bent-Arm_Dumbbell_Pullover': ['Pullover', { type: 'Bent-Arm' }],
  // Rare ones stay out of the new moves (not candidates, so not in the list).
  'Wide-Grip_Decline_Barbell_Pullover': ['Decline Pullover', {}],
  Dumbbell_Seated_Box_Jump: ['Seated Box Jump', {}],
  Cable_Chest_Press: ['Chest Press', { position: 'Seated' }],
  'Close-Grip_Standing_Barbell_Curl': ['Bicep Curl', { width: 'Close Grip' }],
  'Wide-Grip_Standing_Barbell_Curl': ['Bicep Curl', { width: 'Wide Grip' }],
  Standing_Biceps_Cable_Curl: ['Bicep Curl', {}],
  'Standing_One-Arm_Cable_Curl': ['Bicep Curl', { side: 'One Arm' }],
  Concentration_Curls: ['Concentration Curl', {}], // always seated
  Cross_Body_Hammer_Curl: ['Hammer Curl', { type: 'Cross-Body' }],
  High_Cable_Curls: ['High Cable Curl', {}],
  Standing_Dumbbell_Reverse_Curl: ['Reverse Curl', {}],
  Standing_Dumbbell_Upright_Row: ['Upright Row', {}],
  // Standing (the dumbbell press default is seated, R2).
  'Dumbbell_One-Arm_Shoulder_Press': ['Shoulder Press', { side: 'One Arm', position: 'Standing' }],
  Alternating_Deltoid_Raise: ['Lateral Raise', { side: 'Alternating' }],
  'Standing_Low-Pulley_Deltoid_Raise': ['Lateral Raise', { side: 'One Arm' }],
  Side_Laterals_to_Front_Raise: ['Lateral to Front Raise', {}],
  Power_Clean: ['Power Clean', {}], // the only olympic lift (D56; the owner kept it)
  Landmine_Linear_Jammer: ['Landmine Press', {}],
  JM_Press: ['JM Press', {}],
  'Kettlebell_Turkish_Get-Up_Squat_style': ['Turkish Get-Up', {}],
  // One cardio machine card: the machine is the type (R3; S4: a collection card).
  Running_Treadmill: ['Cardio Machine', { type: 'Treadmill' }],
  Bicycling_Stationary: ['Cardio Machine', { type: 'Bike' }],
  Rowing_Stationary: ['Cardio Machine', { type: 'Rower' }],
  Elliptical_Trainer: ['Cardio Machine', { type: 'Elliptical' }],
  Stairmaster: ['Cardio Machine', { type: 'Stairs' }],
};

// Exercises the database lacks but a gym has (D57, D69): [id, name, fields,
// move, modifiers]. Fields: the id of an exercise to copy them from, or a
// bodyweight exercise as [category, level, force, mechanic, muscle].
const gear = (equipment, category, level, force, mechanic, muscle) => ({
  category, equipment, level, force, mechanic, primaryMuscles: [muscle],
});
const bw = (...a) => gear('body only', ...a);
const EXTRA = [
  ['Incline_Close-Grip_Barbell_Bench_Press', 'Incline Close-Grip Barbell Bench Press', 'Barbell_Incline_Bench_Press_-_Medium_Grip',
    'Bench Press', { angle: 'Incline', width: 'Close Grip' }],
  ['Incline_Wide-Grip_Barbell_Bench_Press', 'Incline Wide-Grip Barbell Bench Press', 'Barbell_Incline_Bench_Press_-_Medium_Grip',
    'Bench Press', { angle: 'Incline', width: 'Wide Grip' }],
  ['Decline_Close-Grip_Barbell_Bench_Press', 'Decline Close-Grip Barbell Bench Press', 'Decline_Barbell_Bench_Press',
    'Bench Press', { angle: 'Decline', width: 'Close Grip' }],
  // Bodyweight exercises for the Scrapper (D69). The database has no
  // copies of them (side plank = Side_Bridge, nordic curl =
  // Natural_Glute_Ham_Raise, australian pull-up = Inverted_Row).
  ['Pike_Push-Up', 'Pike Push-Up', bw('strength', 'beginner', 'push', 'compound', 'shoulders'), 'Pike Push-Up', {}],
  ['Elevated_Pike_Push-Up', 'Elevated Pike Push-Up', bw('strength', 'intermediate', 'push', 'compound', 'shoulders'),
    'Pike Push-Up', { angle: 'Decline' }], // feet up, like the feet-elevated row
  ['Wall_Walk', 'Wall Walk', bw('strength', 'intermediate', 'push', 'compound', 'shoulders'), 'Wall Walk', {}],
  ['Wall_Handstand_Hold', 'Wall Handstand Hold', bw('strength', 'intermediate', 'static', 'compound', 'shoulders'),
    'Wall Handstand Hold', {}],
  ['Prone_Y-T-W_Raise', 'Prone Y-T-W Raise', bw('strength', 'beginner', 'pull', 'isolation', 'shoulders'), 'Prone Y-T-W Raise', {}],
  ['Bodyweight_Calf_Raise', 'Bodyweight Calf Raise', bw('strength', 'beginner', 'push', 'isolation', 'calves'), 'Calf Raise',
    { position: 'Standing' }],
  ['Single-Leg_Calf_Raise', 'Single-Leg Calf Raise', bw('strength', 'intermediate', 'push', 'isolation', 'calves'),
    'Calf Raise', { side: 'One Leg', position: 'Standing' }],
  ['Pogo_Hops', 'Pogo Hops', bw('plyometrics', 'beginner', 'push', 'compound', 'calves'), 'Pogo Hops', {}],
  ['Towel_Bicep_Curl', 'Towel Bicep Curl', bw('strength', 'beginner', 'pull', 'isolation', 'biceps'), 'Bicep Curl', {}],
  ['Inverted_Bicep_Curl', 'Inverted Bicep Curl', bw('strength', 'intermediate', 'pull', 'isolation', 'biceps'),
    'Bicep Curl', { type: 'Inverted' }],
  ['Dead_Hang', 'Dead Hang', bw('strength', 'beginner', 'static', 'isolation', 'forearms'), 'Dead Hang', {}],
  ['Towel_Hang', 'Towel Hang', bw('strength', 'intermediate', 'static', 'isolation', 'forearms'), 'Dead Hang', {}],
  ['Superman', 'Superman', bw('strength', 'beginner', 'static', 'isolation', 'lower back'), 'Superman', {}],
  ['Bodyweight_Bulgarian_Split_Squat', 'Bodyweight Bulgarian Split Squat', bw('strength', 'intermediate', 'push', 'compound', 'quadriceps'),
    'Lunge', { type: 'Bulgarian Split Squat' }],
  ['Pistol_Squat', 'Pistol Squat', bw('strength', 'expert', 'push', 'compound', 'quadriceps'), 'Pistol Squat', {}],
  ['Wall_Sit', 'Wall Sit', bw('strength', 'beginner', 'static', 'compound', 'quadriceps'), 'Wall Sit', {}],
  ['Cossack_Squat', 'Cossack Squat', bw('strength', 'intermediate', 'push', 'compound', 'adductors'), 'Cossack Squat', {}],
  ['Reverse_Lunge', 'Reverse Lunge', bw('strength', 'beginner', 'push', 'compound', 'quadriceps'), 'Lunge', { type: 'Reverse' }],
  ['Hollow_Body_Hold', 'Hollow Body Hold', bw('strength', 'beginner', 'static', 'compound', 'abdominals'), 'Hollow Body Hold', {}],
  ['Bird_Dog', 'Bird Dog', bw('strength', 'beginner', 'static', 'compound', 'abdominals'), 'Bird Dog', {}],
  ['L-Sit', 'L-Sit', bw('strength', 'expert', 'static', 'compound', 'abdominals'), 'L-Sit', {}],
  ['Hanging_Knee_Raise', 'Hanging Knee Raise', bw('strength', 'beginner', 'pull', 'isolation', 'abdominals'),
    'Hanging Leg Raise', { type: 'Knee' }],
  ['Burpee', 'Burpee', bw('plyometrics', 'intermediate', 'push', 'compound', 'quadriceps'), 'Burpee', {}],
  // More bodyweight exercises for the thin Scrapper slots (D69): horizontal
  // pull, biceps and rear delt. The rows are chips of Inverted Row
  // (variation audit); the curl and the hold stay their own cards.
  ['Towel_Row', 'Towel Row', bw('strength', 'beginner', 'pull', 'compound', 'middle back'), 'Inverted Row', {}],
  ['Feet-Elevated_Inverted_Row', 'Feet-Elevated Inverted Row', bw('strength', 'intermediate', 'pull', 'compound', 'middle back'),
    'Inverted Row', { angle: 'Decline' }],
  ['One-Arm_Inverted_Row', 'One-Arm Inverted Row', bw('strength', 'expert', 'pull', 'compound', 'middle back'),
    'Inverted Row', { side: 'One Arm' }],
  ['Chin-Up_Hold', 'Chin-Up Hold', bw('strength', 'beginner', 'static', 'isolation', 'biceps'), 'Chin-Up Hold', {}],
  ['Doorframe_Curl', 'Doorframe Curl', bw('strength', 'beginner', 'pull', 'isolation', 'biceps'), 'Doorframe Curl', {}],
  ['Reverse_Snow_Angel', 'Reverse Snow Angel', bw('strength', 'beginner', 'pull', 'isolation', 'shoulders'), 'Reverse Snow Angel', {}],
  ['Bodyweight_Rear_Delt_Row', 'Bodyweight Rear Delt Row', bw('strength', 'intermediate', 'pull', 'compound', 'shoulders'),
    'Bodyweight Rear Delt Row', {}],
  // Common moves the database lacks (the list clean-up, D69). A loaded
  // carry is its own pattern (`carry`).
  ['Dumbbell_Farmers_Walk', "Dumbbell Farmer's Walk", gear('dumbbell', 'strength', 'beginner', 'static', 'compound', 'forearms'),
    "Farmer's Walk", {}],
  ['Kettlebell_Farmers_Walk', "Kettlebell Farmer's Walk", gear('kettlebells', 'strength', 'beginner', 'static', 'compound', 'forearms'),
    "Farmer's Walk", {}],
  ['Dumbbell_Romanian_Deadlift', 'Dumbbell Romanian Deadlift', gear('dumbbell', 'strength', 'beginner', 'pull', 'compound', 'hamstrings'),
    'Romanian Deadlift', {}],
  ['Dumbbell_Goblet_Squat', 'Dumbbell Goblet Squat', gear('dumbbell', 'strength', 'beginner', 'push', 'compound', 'quadriceps'),
    'Goblet Squat', {}],
  ['Dumbbell_Hip_Thrust', 'Dumbbell Hip Thrust', gear('dumbbell', 'strength', 'beginner', 'push', 'compound', 'glutes'),
    'Hip Thrust', {}],
  ['Bodyweight_Hip_Thrust', 'Bodyweight Hip Thrust', bw('strength', 'beginner', 'push', 'compound', 'glutes'), 'Hip Thrust', {}],
  ['Kettlebell_Swing', 'Kettlebell Swing', gear('kettlebells', 'strength', 'beginner', 'push', 'compound', 'hamstrings'),
    'Swing', {}],
  // Common variations the database lacks (variation audit).
  ['Bodyweight_Lunge', 'Bodyweight Lunge', bw('strength', 'beginner', 'push', 'compound', 'quadriceps'), 'Lunge', {}],
  ['Barbell_Reverse_Lunge', 'Barbell Reverse Lunge', gear('barbell', 'strength', 'intermediate', 'push', 'compound', 'quadriceps'),
    'Lunge', { type: 'Reverse' }],
  ['Dumbbell_Walking_Lunge', 'Dumbbell Walking Lunge', gear('dumbbell', 'strength', 'beginner', 'push', 'compound', 'quadriceps'),
    'Lunge', { type: 'Walking' }],
  ['Bodyweight_Step-Up', 'Bodyweight Step-Up', bw('strength', 'beginner', 'push', 'compound', 'quadriceps'), 'Step-Up', {}],
  ['Single-Leg_Hip_Thrust', 'Single-Leg Hip Thrust', bw('strength', 'intermediate', 'push', 'compound', 'glutes'),
    'Hip Thrust', { side: 'One Leg' }],
  ['Bodyweight_Split_Squat', 'Bodyweight Split Squat', bw('strength', 'beginner', 'push', 'compound', 'quadriceps'), 'Lunge', { type: 'Split Squat' }],
  ['Dumbbell_Bulgarian_Split_Squat', 'Dumbbell Bulgarian Split Squat',
    gear('dumbbell', 'strength', 'intermediate', 'push', 'compound', 'quadriceps'), 'Lunge', { type: 'Bulgarian Split Squat' }],
  ['Single-Leg_Leg_Press', 'Single-Leg Leg Press', gear('machine', 'strength', 'beginner', 'push', 'compound', 'quadriceps'),
    'Leg Press', { side: 'One Leg' }],
  ['Wide_Stance_Leg_Press', 'Wide Stance Leg Press', gear('machine', 'strength', 'beginner', 'push', 'compound', 'quadriceps'),
    'Leg Press', { stance: 'Wide Stance' }],
  ['Bodyweight_Wide_Stance_Squat', 'Bodyweight Wide Stance Squat', bw('strength', 'beginner', 'push', 'compound', 'quadriceps'),
    'Squat', { stance: 'Wide Stance' }],
  ['Dumbbell_Deadlift', 'Dumbbell Deadlift', gear('dumbbell', 'strength', 'beginner', 'pull', 'compound', 'lower back'), 'Deadlift', {}],
  ['Dumbbell_Single-Leg_Romanian_Deadlift', 'Dumbbell Single-Leg Romanian Deadlift',
    gear('dumbbell', 'strength', 'intermediate', 'pull', 'compound', 'hamstrings'), 'Romanian Deadlift', { side: 'One Leg' }],
  ['Knee_Push-Up', 'Knee Push-Up', bw('strength', 'beginner', 'push', 'compound', 'chest'), 'Push-Up', { type: 'Knee' }],
  ['Barbell_Push_Press', 'Barbell Push Press', gear('barbell', 'strength', 'intermediate', 'push', 'compound', 'shoulders'),
    'Push Press', {}],
  ['Dumbbell_Push_Press', 'Dumbbell Push Press', gear('dumbbell', 'strength', 'intermediate', 'push', 'compound', 'shoulders'),
    'Push Press', {}],
  ['EZ_Bar_Preacher_Curl', 'EZ Bar Preacher Curl', gear('e-z curl bar', 'strength', 'beginner', 'pull', 'isolation', 'biceps'),
    'Preacher Curl', {}],
  ['EZ_Bar_Overhead_Triceps_Extension', 'EZ Bar Overhead Triceps Extension',
    gear('e-z curl bar', 'strength', 'beginner', 'push', 'isolation', 'triceps'), 'Overhead Triceps Extension', {}],
  ['EZ_Bar_Upright_Row', 'EZ Bar Upright Row', gear('e-z curl bar', 'strength', 'beginner', 'pull', 'compound', 'shoulders'),
    'Upright Row', {}],
  ['Barbell_Skullcrusher', 'Barbell Skullcrusher', gear('barbell', 'strength', 'beginner', 'push', 'isolation', 'triceps'),
    'Skullcrusher', {}],
  ['Cable_Side_Bend', 'Cable Side Bend', gear('cable', 'strength', 'beginner', 'pull', 'isolation', 'abdominals'), 'Side Bend', {}],
  ['Machine_Lateral_Raise', 'Machine Lateral Raise', gear('machine', 'strength', 'beginner', 'push', 'isolation', 'shoulders'),
    'Lateral Raise', {}],
  ['Cable_Triceps_Kickback', 'Cable Triceps Kickback', gear('cable', 'strength', 'beginner', 'push', 'isolation', 'triceps'),
    'Triceps Kickback', {}],
  ['Decline_Cable_Fly', 'Decline Cable Fly', gear('cable', 'strength', 'beginner', 'push', 'isolation', 'chest'),
    'Fly', { angle: 'Decline' }],
  ['Barbell_Front_Raise', 'Barbell Front Raise', gear('barbell', 'strength', 'beginner', 'push', 'isolation', 'shoulders'),
    'Front Raise', {}],
  ['One-Arm_Dumbbell_Curl', 'One-Arm Dumbbell Curl', gear('dumbbell', 'strength', 'beginner', 'pull', 'isolation', 'biceps'),
    'Bicep Curl', { side: 'One Arm' }],
  ['Cable_Hip_Abduction', 'Cable Hip Abduction', gear('cable', 'strength', 'beginner', 'push', 'isolation', 'abductors'),
    'Hip Abduction', {}],
  // New bases (D90 step 2, docs/exercise-list-plan.md "What to add"). New
  // ids are `base|values` (D80). The calisthenics skills: Shrimp Squat and
  // Support Hold (the BWF Recommended Routine), Back Bridge and Front Lever
  // (the owner's choice; no program in the sample uses them: a low rank).
  // Their Rings/TRX variations are in GRID.
  ['shrimp squat|bodyweight', 'Shrimp Squat', bw('strength', 'intermediate', 'push', 'compound', 'quadriceps'), 'Shrimp Squat', {}],
  ['support hold|bodyweight', 'Support Hold', bw('strength', 'beginner', 'static', 'compound', 'triceps'), 'Support Hold', {}],
  ['back bridge|bodyweight', 'Back Bridge', bw('strength', 'intermediate', 'static', 'compound', 'lower back'), 'Back Bridge', {}],
  ['front lever|bodyweight', 'Front Lever', bw('strength', 'expert', 'static', 'compound', 'lats'), 'Front Lever', {}],
];
for (const [id, name, from, base, mods] of EXTRA) {
  EXPLICIT[name] = [base, mods];
  if (all.some((e) => e.id === id)) continue;
  let fields = from;
  if (typeof from === 'string') {
    const src = all.find((e) => e.id === from);
    if (!src) throw new Error(`EXTRA ${id}: no source ${from}`);
    const { id: _i, name: _n, base: _b, mods: _m, ...f } = src;
    fields = f;
  }
  all.push({ id, name, ...fields, custom: true });
}

// Grip width exists for bars, cables, machines and the body; not for
// dumbbells or kettlebells. Where a move has a width row, no width means
// Medium Grip (D57).
const WIDTH_EQUIP = new Set(['Barbell', 'EZ Bar', 'Smith Machine', 'Machine', 'Cable', 'Bodyweight']);
// Whole groups that are the same move.
const MERGE = {
  'press': 'Shoulder Press', 'military press': 'Shoulder Press', 'curl': 'Bicep Curl', 'wrist curl over a bench': 'Wrist Curl',
  'side lateral raise': 'Lateral Raise', 'front lat pulldown': 'Lat Pulldown', 'glute': 'Glute Stretch', 'hamstring': 'Hamstring Stretch',
  'power squat': 'Squat', 'back fly': 'Reverse Fly', 'hamstring curl': 'Leg Curl', 'weighted sit-up': 'Sit-Up',
};
// The tools (D90 step 2): Bodyweight, Dumbbell, Barbell, EZ Bar, Kettlebell,
// Cable, Machine, Smith Machine, Bands, Ball, Rings/TRX. The two database
// balls (exercise ball, medicine ball) are one tool, Ball (equipment `ball`).
const BALLS = new Set(['exercise ball', 'medicine ball']);
const EQUIP_LABEL = {
  'body only': 'Bodyweight', barbell: 'Barbell', dumbbell: 'Dumbbell', kettlebells: 'Kettlebell', cable: 'Cable', machine: 'Machine',
  bands: 'Bands', 'e-z curl bar': 'EZ Bar', ball: 'Ball', rings: 'Rings', 'foam roll': 'Foam Roll',
  other: 'Other',
};
function equipLabel(e) {
  if (/\bsmith\b/i.test(e.name)) return 'Smith Machine';
  if (/\bez[- ]bar\b|e-z bar/i.test(e.name)) return 'EZ Bar';
  return EQUIP_LABEL[e.equipment ?? 'body only'] ?? 'Other';
}

const cap = (w) => (w ? w[0].toUpperCase() + w.slice(1).toLowerCase() : w);
const SMALL = new Set(['a', 'an', 'and', 'of', 'on', 'the', 'to', 'with', 'in', 'off', 'from', 'over']);
const title = (s) => s.replace(/\s+/g, ' ').trim().split(' ')
  .map((w, i) => (i > 0 && SMALL.has(w.toLowerCase()) ? w.toLowerCase()
    : w.includes('-') ? w.split('-').map(cap).join('-') : cap(w)))
  .join(' ');

function parse(name) {
  let rest = ` ${name} `;
  const mods = {};
  for (const [axis, list] of Object.entries(AXES)) {
    for (const [label, re] of list) {
      if (re.test(rest)) {
        mods[axis] = label;
        rest = rest.replace(new RegExp(re.source, 'gi'), ' ');
        break;
      }
    }
  }
  rest = rest.replace(EQUIP_WORDS, ' ');
  for (const [re, to] of NORMAL) rest = rest.replace(re, to);
  rest = rest.replace(/\(\s*\)/g, ' ').replace(/\s-\s/g, ' ').replace(/^\s*-|-\s*$/g, ' ')
    .replace(/\b(on|with|from)\s*$/i, ' ').replace(/\s+/g, ' ').trim();
  return { base: title(rest || name), mods };
}

// Grips the name parser reads the wrong way round on one move (D90 step 1).
// A wrist curl is palms up (no grip value); palms down is the reverse wrist curl.
const FLIP_HAND = { 'Wrist Curl': { 'Reverse Grip': null, 'Overhand Grip': 'Reverse Grip' } };

// Old base, mods and alias fields are dropped first, so the tool can run on its own output.
const rows = all.map(({ base: _oldBase, mods: _oldMods, alias: _oldAlias, toolRank: _r, normal: _n, none: _x, ...raw }) => {
  const e = { ...raw, ...FIX[raw.name], ...FIX[raw.id] };
  if (BALLS.has(e.equipment)) e.equipment = 'ball';
  // No equipment in the database is Bodyweight (D90 step 3 part B: Decline
  // Push-Up, Inverted Row and a few more had null).
  if (e.equipment == null) e.equipment = 'body only';
  const p = EXPLICIT[e.name] ? { base: EXPLICIT[e.name][0], mods: { ...EXPLICIT[e.name][1] } } : parse(e.name);
  let base = OVERRIDE[e.name] ?? p.base;
  base = MERGE[base.toLowerCase()] ?? base;
  const move = MOVE[e.id];
  if (typeof move === 'string') base = move;
  else if (move) [base, p.mods] = [move[0], { ...move[1] }];
  const mods = { equip: equipLabel(e), ...p.mods };
  if (mods.load === 'Bands' && mods.equip === 'Bands') delete mods.load;
  // Two arms is the default, not a value (D90 step 1): "Double" and
  // "Two-Arm" only leave the name.
  if (mods.side === 'Two Arms') delete mods.side;
  const flip = FLIP_HAND[base]?.[mods.hand];
  if (flip !== undefined) {
    if (flip) mods.hand = flip;
    else delete mods.hand;
  }
  if (!WIDTH_EQUIP.has(mods.equip)) delete mods.width;
  return { e, base, mods };
});

for (const id of Object.keys(ALIAS)) if (!rows.some((r) => r.e.id === id)) throw new Error(`ALIAS: no exercise ${id}`);
const groups = new Map();
// An aliased exercise is in no move (its id points to another exercise).
for (const r of rows.filter((x) => !ALIAS[x.e.id])) {
  const k = r.base.toLowerCase();
  if (!groups.has(k)) groups.set(k, []);
  groups.get(k).push(r);
}

// The variation grids (D80): a move's axes and their values, per
// equipment. Every combination a gym or home lifter does is a variation;
// `not` lists the combinations that make no sense (a partial set of
// modifiers; a list = any of these values). `add` lists single extra
// variations. A new variation copies its fields from the closest one of the
// move with the same equipment; its level is `level` (else the closest
// one's) plus the largest raise and the largest cut of `adj`; `set` replaces
// copied fields (for example the category). Its id is
// variationId (tools/exercise_names.mjs): stable, never renamed.
const GRID = [
  // Every card of the app list has a full grid in CARDS (D90 step 3). The
  // build pushes its tools here.
];

// Full grids (D90 step 3, docs/exercise-list-plan.md "The model"): a card
// lists its tools; each tool lists its axes and values and the `not` rules
// (and `add` for single extra combinations, `from` for a tool with no row
// yet). The build makes every combination the rules allow. Every other row
// of the card must be in `keep` with a reason (an old id that no rule makes
// stays: ids are frozen). A row that matches a combination keeps its old id.
// `score` is the base score (D91) of the card's plain lift; `change` is the
// level change of a value (an axis-qualified key like `load.Bands` first,
// then the value; a tool's own `change` first). A new row's database
// level comes from its score (1-2 beginner, 3-4 intermediate, 5-6 expert).
// The variation fixes (docs/variation-fixes-plan.md, 3 Dec 2026) add:
// - the tool rank (R1): the order of `tools` is the card's rank of its
//   tools, most typical first; Rings is always last. The app opens a card on
//   the normal variant of the first tool that is lit in the CHALK rack.
// - `normal` (R1): the normal variant of a tool (its modifiers; default {}).
// - `fold` (R2): a value that is the tool's default; in the data it is null
//   (S3), and its word is the chip of "no value" (a card's `fold` is every tool's).
// - `none` (R2): the chip word of "no value" per axis (a tool's first, then
//   the card's, then NONE_WORD). Never "Standard".
// - `remap` (R5): a value that moves to another axis on this card.
const CARDS = {
  'Bench Press': {
    score: 3, // the barbell bench press: a staple, but a loaded bar over the chest
    change: { 'Smith Machine': -1, 'One Arm': 1, 'load.Bands': 1, Chains: 1 },
    none: { load: 'Straight Weight' },
    tools: {
      Barbell: {
        axes: { angle: [null, 'Incline', 'Decline'], width: ['Close Grip', 'Medium Grip', 'Wide Grip'], load: [null, 'Bands', 'Chains'] },
        // Bands and Chains only flat with a medium grip (one Load value: never both).
        not: [{ load: ['Bands', 'Chains'], angle: ['Incline', 'Decline'] }, { load: ['Bands', 'Chains'], width: ['Close Grip', 'Wide Grip'] }],
      },
      // Dumbbells: squeeze, neutral grip, one arm. No squeeze with a neutral
      // grip or one arm; no decline squeeze, decline neutral or decline one arm.
      Dumbbell: {
        axes: { type: [null, 'Squeeze'], angle: [null, 'Incline', 'Decline'], hand: [null, 'Neutral Grip'], side: [null, 'One Arm'] },
        not: [{ type: 'Squeeze', hand: 'Neutral Grip' }, { type: 'Squeeze', side: 'One Arm' }, { angle: 'Decline', type: 'Squeeze' },
          { angle: 'Decline', hand: 'Neutral Grip' }, { angle: 'Decline', side: 'One Arm' }, { hand: 'Neutral Grip', side: 'One Arm' }],
      },
      // A decline Smith press stays medium grip.
      'Smith Machine': {
        axes: { angle: [null, 'Incline', 'Decline'], width: ['Close Grip', 'Medium Grip', 'Wide Grip'] },
        not: [{ angle: 'Decline', width: ['Close Grip', 'Wide Grip'] }],
      },
      // The one EZ bar row is close grip: its width default (S4).
      'EZ Bar': { axes: { width: ['Close Grip'] }, normal: { width: 'Close Grip' } },
    },
    keep: {
      Reverse_Band_Bench_Press: 'reverse bands: a rare powerlifting row (OBSCURE, not in the app list)',
    },
  },
  'Push-Up': {
    score: 2, // the floor push-up: most beginners do a few
    none: { angle: 'Floor' }, // D203: no value of the angle is the floor, not Flat
    change: { Knee: -1, Incline: -1, Decline: 1, 'Close Grip': 1, 'Reverse Grip': 1, Plyo: 2, Archer: 2, 'Pseudo Planche': 2,
      'One Arm': 4, Rings: 1 },
    tools: {
      Bodyweight: {
        axes: { type: [null, 'Knee', 'Plyo', 'Archer', 'Pseudo Planche'], angle: [null, 'Incline', 'Decline'],
          width: ['Close Grip', 'Medium Grip', 'Wide Grip'], side: [null, 'One Arm'] },
        // A knee push-up is flat. Plyo, archer and pseudo planche have their
        // own hand place (medium); plyo is not done on a decline, archer and
        // pseudo planche only flat. One arm: medium, flat or incline, no type.
        not: [{ type: 'Knee', angle: ['Incline', 'Decline'] }, { type: ['Plyo', 'Archer', 'Pseudo Planche'], width: ['Close Grip', 'Wide Grip'] },
          { type: 'Plyo', angle: 'Decline' }, { type: ['Archer', 'Pseudo Planche'], angle: ['Incline', 'Decline'] },
          { side: 'One Arm', type: ['Knee', 'Plyo', 'Archer', 'Pseudo Planche'] }, { side: 'One Arm', width: ['Close Grip', 'Wide Grip'] },
          { side: 'One Arm', angle: 'Decline' }],
      },
      // Rings: flat, or feet up (decline). Rings have no grip width.
      Rings: { from: 'Bodyweight', axes: { angle: [null, 'Decline'] } },
    },
    keep: { 'Incline_Push-Up_Reverse_Grip': 'an odd old row (OBSCURE, not in the app list)' },
  },
  'Pull-Up': {
    score: 4, // a strict pull-up: many lifters cannot do one
    change: { 'Band Assisted': -2, Negative: -1, Weighted: 1, Machine: -3, Rings: 0 },
    tools: {
      // Grips: overhand, chin-up (reverse) and neutral. No wide chin-up or
      // wide neutral grip, no close neutral grip. Band-assisted and weighted
      // with a medium grip, or wide overhand.
      Bodyweight: {
        axes: { load: [null, 'Band Assisted', 'Weighted'], width: ['Close Grip', 'Medium Grip', 'Wide Grip'],
          hand: [null, 'Reverse Grip', 'Neutral Grip'] },
        not: [{ width: 'Wide Grip', hand: ['Reverse Grip', 'Neutral Grip'] }, { width: 'Close Grip', hand: 'Neutral Grip' },
          { load: ['Band Assisted', 'Weighted'], width: 'Close Grip' }],
        // The negative (jump up, lower slowly): a step before the first
        // pull-up. A type (tempo), not a load (S4).
        add: [{ type: 'Negative', width: 'Medium Grip' }],
      },
      // The assisted pull-up machine: its three handles.
      Machine: { from: 'Bodyweight', axes: { width: ['Medium Grip'], hand: [null, 'Reverse Grip', 'Neutral Grip'] } },
      Rings: { from: 'Bodyweight', axes: {} },
    },
  },
  Squat: {
    score: 3, // the barbell back squat
    change: { Bodyweight: -2, Dumbbell: -1, 'Smith Machine': -1, 'equip.Bands': -2, Machine: -1, 'load.Bands': 1, Chains: 1,
      'One Leg': 2 },
    none: { load: 'Straight Weight' },
    tools: {
      // Bands and Chains only with the normal stance (one Load value: never both).
      Barbell: {
        axes: { stance: [null, 'Narrow Stance', 'Wide Stance'], load: [null, 'Bands', 'Chains'] },
        not: [{ load: ['Bands', 'Chains'], stance: ['Narrow Stance', 'Wide Stance'] }],
      },
      Dumbbell: { axes: { stance: [null, 'Wide Stance'] } }, // a narrow dumbbell squat is not a gym lift
      'Smith Machine': { axes: { stance: [null, 'Narrow Stance', 'Wide Stance'] } },
      Bodyweight: { axes: { stance: [null, 'Wide Stance'] } }, // a narrow one is named like the barbell one, and rare
      Bands: { axes: {} },
    },
    keep: {
      Kneeling_Squat: 'a partial old row (OBSCURE)', Lying_Machine_Squat: 'the one machine row (OBSCURE)',
      One_Leg_Barbell_Squat: 'an old row (OBSCURE); one-leg squats are Pistol Squat and Lunge',
      Reverse_Band_Power_Squat: 'reverse bands: a rare powerlifting row (OBSCURE)',
    },
  },
  'Bent-Over Row': {
    score: 3, // the barbell row: a held hinge and a heavy pull
    change: { Dumbbell: -1, Kettlebell: -1, 'Smith Machine': -1, Pendlay: 1 },
    tools: {
      // The Pendlay row is overhand (from the floor, each rep).
      Barbell: { axes: { type: [null, 'Pendlay'], hand: [null, 'Reverse Grip'] }, not: [{ type: 'Pendlay', hand: 'Reverse Grip' }] },
      Dumbbell: {
        axes: { hand: [null, 'Neutral Grip', 'Reverse Grip'], side: [null, 'Alternating'] },
        not: [{ side: 'Alternating', hand: 'Reverse Grip' }],
      },
      'Smith Machine': { axes: { hand: [null, 'Reverse Grip'] } },
      Kettlebell: { axes: { side: [null, 'Alternating'] } },
    },
  },
  // Part B (D90 step 3): every other card of the app list, in rank order.
  // The scoring rule (the owner, 27 Nov 2026): 1 only for the easiest lifts
  // (assisted, knee, incline push-up, bodyweight squat and lifts of that
  // kind); isolation and machine lifts start at 2; the main free-weight
  // lifts are 3 or 4; hard skills 5-6. One arm on an isolation lift is not
  // harder (0). A tool with no row of its own copies one (`from`).
  'Shoulder Press': {
    score: 3, // the standing barbell press
    change: { Machine: -1, 'Smith Machine': -1, Cable: -1, 'equip.Bands': -1, 'One Arm': 1 },
    tools: {
      // The barbell press is standing; the dumbbell press is seated (R1, R2).
      Barbell: { axes: { position: [null, 'Seated'] }, fold: { position: 'Standing' } },
      // Alternating, one arm (standing) or a neutral grip. No alternating
      // neutral press; no seated one-arm press.
      Dumbbell: {
        axes: { position: [null, 'Standing'], side: [null, 'Alternating', 'One Arm'], hand: [null, 'Neutral Grip'] },
        not: [{ side: 'Alternating', hand: 'Neutral Grip' }, { side: 'One Arm', position: null }],
        fold: { position: 'Seated' },
      },
      Machine: { none: { position: 'Seated' } },
      'Smith Machine': { none: { position: 'Seated' } },
      Cable: {
        axes: { position: [null, 'Seated'], side: [null, 'Alternating'] }, not: [{ position: 'Seated', side: 'Alternating' }],
        none: { position: 'Standing' },
      },
      Kettlebell: {
        axes: { side: [null, 'Alternating', 'One Arm'], position: [null, 'Seated'] },
        not: [{ position: 'Seated', side: ['Alternating', 'One Arm'] }],
        none: { position: 'Standing' },
      },
      Bands: { none: { position: 'Standing' } },
    },
    keep: {
      Chain_Press: 'chains stay only on Bench Press, Squat and Deadlift (D90); gear other, not in the app list',
    },
  },
  'Romanian Deadlift': {
    score: 3, // the barbell Romanian deadlift
    change: { Dumbbell: -1, Kettlebell: -1, 'Smith Machine': -1, Bodyweight: -2, 'One Leg': 1 },
    // No Type: Stiff-Legged is the same lift (R7, owner Q3: aliases).
    tools: {
      Barbell: {},
      Dumbbell: { axes: { side: [null, 'One Leg'] } },
      'Smith Machine': { from: 'Barbell' },
      Kettlebell: { from: 'Dumbbell', axes: { side: [null, 'One Leg'] } },
      // A two-leg one is only a warm-up: the one-leg lift is the normal.
      Bodyweight: { from: 'Dumbbell', add: [{ side: 'One Leg' }], normal: { side: 'One Leg' } },
    },
  },
  'Bicep Curl': {
    score: 2, // an isolation lift
    change: { 'One Arm': 0 },
    // R5: a bench on a curl is a position (Standing, Seated, Incline Bench).
    remap: { angle: { Incline: ['position', 'Incline Bench'] } },
    tools: {
      'EZ Bar': { axes: { width: ['Close Grip', 'Medium Grip', 'Wide Grip'] } },
      // No incline or seated one-arm curl (the bench is the seat).
      Dumbbell: {
        axes: { position: [null, 'Seated', 'Incline Bench'], side: [null, 'Alternating', 'One Arm'] },
        not: [{ position: ['Seated', 'Incline Bench'], side: 'One Arm' }],
        none: { position: 'Standing' },
      },
      Barbell: { axes: { width: ['Close Grip', 'Medium Grip', 'Wide Grip'] } },
      Cable: { axes: { side: [null, 'One Arm'] } },
      Machine: {},
    },
    keep: { 'Close-Grip_EZ-Bar_Curl_with_Band': 'a band on an EZ bar: rare (OBSCURE)' },
  },
  Deadlift: {
    score: 4, // the barbell deadlift: the heaviest pull from the floor
    change: { Dumbbell: -2, Kettlebell: -2, 'Trap Bar': -1, 'load.Bands': 1, Chains: 1 },
    none: { type: 'Conventional', load: 'Straight Weight' },
    tools: {
      // The trap bar deadlift is a type (S4); Bands and Chains are Load values.
      Barbell: { axes: { type: [null, 'Trap Bar'], load: [null, 'Bands', 'Chains'] }, not: [{ type: 'Trap Bar', load: ['Bands', 'Chains'] }] },
      Dumbbell: {},
      Kettlebell: { from: 'Dumbbell' },
    },
    keep: { Reverse_Band_Deadlift: 'reverse bands: a rare powerlifting row (OBSCURE)' },
  },
  'Lat Pulldown': {
    score: 2, // a machine lift
    none: { attach: 'Straight Bar' },
    tools: {
      // The machine lat pulldown is the same station (R7: an alias).
      Cable: {
        axes: { width: ['Close Grip', 'Medium Grip', 'Wide Grip'], hand: [null, 'Reverse Grip'] },
        not: [{ width: 'Wide Grip', hand: 'Reverse Grip' }],
        add: [{ side: 'One Arm', width: 'Medium Grip' }, { attach: 'V-Bar', width: 'Medium Grip' }],
      },
    },
  },
  Crunch: {
    score: 2, // the floor crunch
    none: { angle: 'Floor' }, // D203
    change: { Decline: 1 },
    tools: {
      Bodyweight: { axes: { angle: [null, 'Decline'] } }, // the typical crunch (S4: Bodyweight first)
      Machine: {},
      Cable: { axes: { position: [null, 'Seated', 'Standing'] }, fold: { position: 'Kneeling' } },
      Ball: {},
    },
  },
  'One-Arm Row': { score: 2, tools: { Dumbbell: {}, Kettlebell: {} } }, // a supported row
  Plank: {
    score: 2,
    change: { Weighted: 1, Rings: 1 },
    tools: { Bodyweight: { axes: { load: [null, 'Weighted'] } }, Rings: { from: 'Bodyweight' } },
  },
  'Calf Raise': {
    score: 2,
    change: { 'One Leg': 1 },
    fold: { position: 'Standing' }, // a calf raise is standing unless it says seated
    tools: {
      Machine: { axes: { position: [null, 'Seated'] }, add: [{ type: 'Leg Press' }] },
      Barbell: { axes: { position: [null, 'Seated'] }, add: [{ type: 'Rocking' }] },
      Dumbbell: { axes: { position: [null, 'Seated'], side: [null, 'One Leg'] } },
      'Smith Machine': {},
      Bodyweight: { axes: { side: [null, 'One Leg'] } },
      Bands: {},
    },
  },
  Fly: {
    score: 2,
    tools: {
      Dumbbell: { axes: { angle: [null, 'Incline', 'Decline'], side: [null, 'One Arm'] }, not: [{ side: 'One Arm', angle: ['Incline', 'Decline'] }] },
      // The cable crossover is a cable fly (owner, Q7): one arm comes with it.
      // D203: the cable and band fly are standing: the angle's "no value" is Standing, not Flat.
      Cable: {
        axes: { angle: [null, 'Incline', 'Decline'], side: [null, 'One Arm'] }, not: [{ side: 'One Arm', angle: ['Incline', 'Decline'] }],
        none: { angle: 'Standing' },
      },
      Machine: {},
      Bands: { none: { angle: 'Standing' } }, // the band crossover
    },
    keep: { Bodyweight_Flyes: 'an odd old row on an EZ bar (OBSCURE)' },
  },
  // The Split Squat card is a Lunge type (R7, owner Q5; B4 words).
  Lunge: {
    score: 2, // the dumbbell lunge
    change: { Barbell: 1, 'Bulgarian Split Squat': 1 },
    none: { type: 'Forward' },
    tools: {
      Barbell: { axes: { type: [null, 'Walking', 'Reverse', 'Split Squat', 'Bulgarian Split Squat'] } },
      Dumbbell: { axes: { type: [null, 'Walking', 'Reverse', 'Lateral', 'Split Squat', 'Bulgarian Split Squat'] } },
      Bodyweight: { axes: { type: [null, 'Walking', 'Reverse', 'Lateral', 'Split Squat', 'Bulgarian Split Squat'] } },
      'Smith Machine': { axes: { type: ['Split Squat', 'Bulgarian Split Squat'] }, normal: { type: 'Split Squat' } },
    },
  },
  'Lateral Raise': {
    score: 2,
    // D203: a bench on a raise is a position (Standing, Incline Bench), like the curls (R5).
    remap: { angle: { Incline: ['position', 'Incline Bench'] } },
    none: { position: 'Standing' },
    tools: {
      Dumbbell: {
        axes: { position: [null, 'Seated'], side: [null, 'Alternating', 'One Arm'] },
        not: [{ position: 'Seated', side: 'One Arm' }],
        add: [{ side: 'One Arm', position: 'Lying' }, { position: 'Incline Bench', side: 'One Arm' }], // the incline one: on a bench
      },
      Cable: { axes: { position: [null, 'Seated'], side: [null, 'One Arm'] }, not: [{ position: 'Seated', side: 'One Arm' }] },
      Machine: {},
      Bands: {},
    },
  },
  Dip: {
    score: 4, // the parallel bar dip
    change: { Machine: -3, Bench: -2, 'Band Assisted': -1, Weighted: 1, Rings: 1 },
    tools: {
      // The bench dip is a type (S4). No band-assisted chest or bench dip.
      Bodyweight: {
        axes: { type: [null, 'Chest', 'Bench'], load: [null, 'Band Assisted', 'Weighted'] },
        not: [{ type: ['Chest', 'Bench'], load: 'Band Assisted' }],
      },
      Machine: {}, // the assisted dip machine
      Rings: {},
    },
  },
  'Triceps Pushdown': {
    score: 2,
    none: { attach: 'Straight Bar' },
    tools: {
      Cable: { axes: { hand: [null, 'Reverse Grip'], side: [null, 'One Arm'] }, add: [{ attach: 'Rope' }, { attach: 'V-Bar' }] },
      Bands: { from: 'Cable' }, // a band over a door or a bar
    },
  },
  // A Smith machine leg press is not a leg press (the nonsense list).
  'Leg Press': { score: 2, tools: { Machine: { axes: { stance: [null, 'Narrow Stance', 'Wide Stance'] }, add: [{ side: 'One Leg' }] } } },
  'Seated Cable Row': {
    score: 2,
    none: { hand: 'Neutral Grip' }, // the row handle (S1)
    tools: {
      Cable: {
        axes: { width: ['Medium Grip', 'Wide Grip'], hand: [null, 'Reverse Grip'] },
        not: [{ width: 'Wide Grip', hand: 'Reverse Grip' }],
        add: [{ side: 'One Arm', width: 'Medium Grip' }],
      },
      Machine: { from: 'Cable', axes: { width: ['Medium Grip'] } },
    },
  },
  'Leg Curl': {
    score: 2,
    tools: {
      Machine: { axes: { position: [null, 'Seated', 'Standing'] }, fold: { position: 'Lying' } },
      Ball: {},
    },
    keep: { Seated_Band_Hamstring_Curl: 'gear other in the database (not in the app list)' },
  },
  'Leg Extension': { score: 2, tools: { Machine: { axes: { side: [null, 'One Leg'] } } } },
  Skullcrusher: {
    score: 2,
    none: { hand: 'Neutral Grip' }, // a lying dumbbell extension: palms in
    tools: {
      'EZ Bar': { axes: { angle: [null, 'Incline', 'Decline'] } },
      Dumbbell: {
        axes: { angle: [null, 'Incline', 'Decline'] },
        // Both one-arm rows are lying on a bench (S4 checked): they stay here.
        add: [{ side: 'One Arm', hand: 'Overhand Grip' }, { side: 'One Arm', hand: 'Reverse Grip' }],
      },
      Barbell: { axes: { angle: [null, 'Incline', 'Decline'] } },
      Cable: { axes: { angle: [null, 'Incline'] } },
      Bands: {},
    },
  },
  'Overhead Triceps Extension': {
    score: 2,
    none: { attach: 'Straight Bar' },
    tools: {
      Dumbbell: { axes: { position: [null, 'Standing'], side: [null, 'One Arm'] }, fold: { position: 'Seated' } },
      Cable: { add: [{ attach: 'Rope' }, { position: 'Kneeling' }], normal: { attach: 'Rope' }, none: { position: 'Standing' } },
      'EZ Bar': {},
      Barbell: {},
      Kettlebell: {},
    },
  },
  'Hammer Curl': {
    score: 2,
    remap: { angle: { Incline: ['position', 'Incline Bench'] } }, // R5
    tools: {
      Dumbbell: {
        axes: { position: [null, 'Seated'], side: [null, 'Alternating'] },
        add: [{ type: 'Cross-Body' }, { position: 'Incline Bench' }],
        none: { position: 'Standing' },
      },
      Cable: { add: [{ attach: 'Rope' }], normal: { attach: 'Rope' } },
    },
  },
  'Preacher Curl': {
    score: 2,
    tools: { 'EZ Bar': {}, Dumbbell: { axes: { side: [null, 'One Arm'] } }, Machine: {}, Cable: {}, Barbell: {} },
  },
  // On a bench: the floor ones are Glute Bridge rows (owner, Q7).
  'Hip Thrust': { score: 3, change: { Dumbbell: -1 }, tools: { Barbell: {}, Dumbbell: {} } }, // a main free-weight lift
  Shrug: {
    score: 2,
    tools: { Barbell: {}, Dumbbell: {}, 'Smith Machine': { from: 'Barbell' }, Machine: {}, Cable: {} },
  },
  'Hanging Leg Raise': {
    score: 4, // straight legs from a bar
    change: { Knee: -1, Pike: 1 },
    // The captain's chair knee raise is the hanging knee raise (an alias).
    tools: { Bodyweight: { axes: { type: [null, 'Knee', 'Pike'] } } },
  },
  'Sit-Up': {
    score: 2,
    none: { angle: 'Floor' }, // D203
    change: { Decline: 1, Weighted: 1 },
    tools: { Bodyweight: { axes: { angle: [null, 'Decline'], load: [null, 'Weighted'] } } },
    keep: { 'Weighted_Sit-Ups_-_With_Bands': 'gear other in the database (not in the app list)' },
  },
  'Goblet Squat': { score: 2, tools: { Dumbbell: {}, Kettlebell: {} } },
  'Face Pull': { score: 2, tools: { Cable: {}, Bands: { from: 'Cable' } } },
  'Reverse Fly': {
    score: 2,
    tools: {
      // Bent over (Standing), seated, or chest on a bench (Lying; the
      // head-supported and incline rows are aliases of it, Q7).
      Dumbbell: { axes: { position: [null, 'Seated', 'Lying'] }, add: [{ position: 'Lying', side: 'One Arm' }], none: { position: 'Standing' } },
      Cable: {},
      Machine: {},
      Bands: {},
    },
  },
  'Upright Row': {
    score: 2,
    // A Smith bar cannot go one-arm (the nonsense list).
    tools: { Barbell: {}, 'EZ Bar': {}, Dumbbell: { axes: { side: [null, 'One Arm'] } }, Cable: {}, 'Smith Machine': {}, Bands: {} },
  },
  'Chest Press': {
    score: 2,
    tools: {
      Machine: { axes: { angle: [null, 'Incline', 'Decline'] } }, // plate-loaded is an alias (R3)
      // D203: the cable press is standing: the angle's "no value" is Standing, not Flat.
      Cable: { axes: { position: [null, 'Seated'] }, add: [{ angle: 'Incline' }], fold: { position: 'Standing' }, none: { angle: 'Standing' } },
    },
  },
  'Inverted Row': {
    score: 2, // a bar at waist height, heels on the floor
    none: { angle: 'Floor' }, // D203
    change: { Decline: 1, 'One Arm': 3, Rings: 1 },
    tools: {
      Bodyweight: {
        axes: { hand: [null, 'Reverse Grip'], angle: [null, 'Decline'] },
        not: [{ hand: 'Reverse Grip', angle: 'Decline' }],
        add: [{ side: 'One Arm' }],
      },
      Rings: { from: 'Bodyweight', axes: { angle: [null, 'Decline'] } }, // feet up on a box
    },
  },
  'Front Raise': {
    score: 2,
    // D203: a bench on a raise is a position (Standing, Incline Bench), like the curls (R5).
    remap: { angle: { Incline: ['position', 'Incline Bench'] } },
    none: { position: 'Standing' },
    tools: {
      Dumbbell: { axes: { side: [null, 'Alternating'] }, add: [{ position: 'Incline Bench' }] }, // the incline one: on a bench
      Barbell: {},
      Cable: {},
      Bands: { from: 'Cable' },
    },
  },
  'Glute Bridge': {
    score: 2, // the loaded bridge
    change: { Bodyweight: -1, 'One Leg': 1 }, // the floor bridge is one of the easiest lifts
    tools: {
      Bodyweight: { axes: { side: [null, 'One Leg'] } }, Barbell: {}, Dumbbell: { from: 'Barbell' }, Ball: {},
    },
  },
  'Triceps Kickback': {
    score: 2,
    tools: {
      // The usual kickback is one arm (S4).
      Dumbbell: { axes: { position: [null, 'Seated'], side: [null, 'One Arm'] }, normal: { side: 'One Arm' }, none: { position: 'Standing' } },
      Cable: { axes: { side: [null, 'One Arm'] } },
    },
  },
  'Step-Up': {
    score: 2,
    change: { Barbell: 1 },
    tools: { Dumbbell: {}, Bodyweight: { axes: { type: [null, 'Knee Raise'] } }, Barbell: {} },
  },
  'Russian Twist': {
    score: 2,
    tools: { Ball: { from: 'Bodyweight' }, Dumbbell: { from: 'Bodyweight' }, Bodyweight: {}, Cable: {} },
  },
  'Hack Squat': {
    score: 2, // the machine
    change: { Barbell: 1 }, // the bar behind the legs: awkward
    tools: { Machine: { axes: { stance: [null, 'Narrow Stance'] } }, Barbell: {} },
  },
  'Back Extension': { score: 2, tools: { Machine: {}, Ball: {} } },
  // One Swing card (owner, Q7): the kettlebell swing first.
  Swing: {
    score: 3,
    change: { 'One Arm': 1, Dumbbell: -1 },
    tools: { Kettlebell: { axes: { side: [null, 'One Arm'] } }, Dumbbell: {} },
  },
  "Farmer's Walk": { score: 2, tools: { Dumbbell: {}, Kettlebell: {} } },
  'Bicycle Crunch': { score: 2, tools: { Bodyweight: {} } },
  'Mountain Climber': { score: 2, tools: { Bodyweight: {} } },
  'Wrist Curl': {
    score: 2,
    none: { hand: 'Palms Up' }, // the wrist curl is palms up; Reverse is palms down (S2)
    tools: {
      Barbell: { axes: { hand: [null, 'Reverse Grip'], position: ['Seated'] }, normal: { position: 'Seated' } },
      Dumbbell: { axes: { hand: [null, 'Reverse Grip'], side: [null, 'One Arm'], position: ['Seated'] }, normal: { position: 'Seated' } },
      Cable: {},
    },
    keep: {
      'Palms-Down_Dumbbell_Wrist_Curl_Over_A_Bench': 'the same as the seated palms-down curl (OBSCURE)',
      'Palms-Down_Wrist_Curl_Over_A_Bench': 'the same as the seated palms-down curl (OBSCURE)',
      'Palms-Up_Barbell_Wrist_Curl_Over_A_Bench': 'the same as the seated palms-up curl (OBSCURE)',
      'Palms-Up_Dumbbell_Wrist_Curl_Over_A_Bench': 'the same as the seated palms-up curl (OBSCURE)',
    },
  },
  'T-Bar Row': {
    score: 3,
    change: { Machine: -1 }, // the chest pad holds the body
    none: { attach: 'Straight Bar' },
    // The one-arm T-bar row (the Meadows row) is the one R4 exception (owner, Q9).
    tools: {
      Barbell: { add: [{}, { side: 'One Arm' }, { attach: 'V-Bar' }] },
      Machine: { axes: { position: ['Lying'] }, normal: { position: 'Lying' } },
    },
  },
  'Ab Rollout': {
    score: 3,
    change: { Rings: 1 },
    tools: {
      Bodyweight: { add: [{ type: 'Ab Wheel' }], normal: { type: 'Ab Wheel' } }, // the ab wheel (S4)
      Barbell: {}, // always kneeling: the kneeling row is an alias
      Rings: { from: 'Bodyweight' },
    },
  },
  'Reverse Crunch': { score: 2, change: { Decline: 1 }, none: { angle: 'Floor' }, tools: { Bodyweight: { axes: { angle: [null, 'Decline'] } }, Cable: {} } },
  // A concentration curl is seated, with a dumbbell (the nonsense list, R8).
  'Concentration Curl': { score: 2, tools: { Dumbbell: {} } },
  'Front Squat': {
    score: 4, // the bar on the front of the shoulders
    change: { Kettlebell: -1 },
    none: { hand: 'Clean Grip' },
    // The kettlebell one is the goblet hold (S4): "Double" is a count, not a chip.
    tools: { Barbell: { axes: { hand: [null, 'Cross-Arm'] } }, Kettlebell: {} },
  },
  'Hip Abduction': { score: 2, tools: { Machine: {}, Cable: {}, Bands: { from: 'Cable' } } },
  'Hip Adduction': { score: 2, tools: { Machine: {}, Cable: {}, Bands: {} } },
  Pullover: {
    score: 2,
    tools: {
      Dumbbell: { axes: { type: [null, 'Bent-Arm'] }, fold: { type: 'Straight-Arm' } },
      Barbell: { axes: { type: ['Bent-Arm'] }, normal: { type: 'Bent-Arm' } },
    },
  },
  'Good Morning': {
    score: 3,
    change: { 'equip.Bands': -1 },
    tools: { Barbell: { axes: { position: [null, 'Seated'] }, none: { position: 'Standing' } }, Bands: {} },
  },
  'Arnold Press': { score: 3, tools: { Dumbbell: {}, Kettlebell: {} } }, // a dumbbell shoulder press with a turn
  'Straight-Arm Pulldown': { score: 2, none: { attach: 'Straight Bar' }, tools: { Cable: { add: [{}, { attach: 'Rope' }] } } },
  'Pike Push-Up': { score: 3, change: { Decline: 1 }, none: { angle: 'Floor' }, tools: { Bodyweight: { axes: { angle: [null, 'Decline'] } } } },
  'Pistol Squat': {
    score: 5, // a full one-leg squat: a skill
    tools: { Bodyweight: {}, Kettlebell: {} },
    keep: { Smith_Machine_Pistol_Squat: 'a pistol squat on a Smith machine: odd (OBSCURE)' },
  },
  'Dead Bug': { score: 1, tools: { Bodyweight: {} } }, // lying on the back: one of the easiest core lifts
  'Side Plank': { score: 2, tools: { Bodyweight: {} } },
  'Lying Leg Raise': { score: 2, tools: { Bodyweight: {} } },
  'Wood Chop': { score: 2, tools: { Cable: {} } },
  'Band Pull-Apart': { score: 2, tools: { Bands: {} } },
  Burpee: { score: 3, tools: { Bodyweight: {} } },
  'Chest-Supported Row': { score: 2, tools: { Dumbbell: {} } },
  // Both feet, up; the other jumps are the Jump card (owner, Q6).
  'Jump Squat': { score: 3, change: { Barbell: 1 }, tools: { Bodyweight: {}, Barbell: {} } },
  // A collection card (owner, Q6): the type is the jump; Box Jump is the normal.
  Jump: {
    score: 3,
    change: { Tuck: 1, Star: -1 },
    tools: { Bodyweight: { axes: { type: ['Box', 'Star', 'Rocket', 'Tuck', 'Lateral'] }, normal: { type: 'Box' } } },
  },
  'Floor Press': {
    score: 3, // the barbell floor press
    change: { Dumbbell: -1, Kettlebell: -1, 'One Arm': 1 },
    tools: {
      Barbell: {},
      Dumbbell: { axes: { side: [null, 'One Arm'] } },
      Kettlebell: { axes: { side: [null, 'Alternating', 'One Arm'] } }, // two lifts (B3)
    },
  },
  // A collection card (S4): the type is the machine (R3).
  'Cardio Machine': {
    score: 2,
    tools: { Machine: { axes: { type: ['Treadmill', 'Bike', 'Rower', 'Elliptical', 'Stairs'] }, normal: { type: 'Treadmill' } } },
  },
  'Reverse Curl': { score: 2, tools: { 'EZ Bar': { from: 'Barbell' }, Barbell: {}, Dumbbell: {}, Cable: {} } },
  'Rear Delt Row': {
    score: 2,
    // The bodyweight one is an inverted row (R8: an alias).
    tools: { Dumbbell: { from: 'Barbell' }, Barbell: {}, Cable: { add: [{ attach: 'Rope' }], normal: { attach: 'Rope' } } },
  },
  'Glute Kickback': { score: 2, tools: { Cable: {}, Bodyweight: {}, Bands: {} } },
  // No barbell side bend: side load on the spine (the nonsense list).
  'Side Bend': { score: 2, tools: { Cable: {}, Dumbbell: {} } },
  'External Rotation': { score: 2, tools: { Cable: {}, Dumbbell: {}, Bands: {} } },
  'Sumo Deadlift': {
    score: 4,
    change: { Kettlebell: -2 },
    tools: { Barbell: {}, Kettlebell: { from: 'Barbell', set: { category: 'strength' } } },
    keep: { Reverse_Band_Sumo_Deadlift: 'reverse bands: a rare powerlifting row (OBSCURE)' },
  },
  'Pallof Press': { score: 2, tools: { Cable: {}, Bands: { from: 'Cable' } } },
  'Oblique Crunch': { score: 2, change: { Decline: 1 }, none: { angle: 'Floor' }, tools: { Bodyweight: { axes: { angle: [null, 'Decline'] } } } },
  'Leg Pull-In': { score: 2, tools: { Bodyweight: { axes: { position: [null, 'Seated'] }, none: { position: 'Lying' } } } },
  'Internal Rotation': { score: 2, tools: { Cable: {}, Bands: {} } },
  'Nordic Curl': {
    score: 5, // lower the body from the knees: few lifters can
    change: { 'Band Assisted': -1 },
    tools: { Bodyweight: { axes: { load: [null, 'Band Assisted'] } } },
  },
  // A different lift from the Nordic curl, on a GHD (owner, Q6).
  'Glute-Ham Raise': { score: 4, tools: { Bodyweight: {} } },
  'Dead Hang': {
    score: 2,
    change: { 'One Arm': 2 },
    tools: { Bodyweight: { axes: { side: [null, 'One Arm'] } } },
  },
  'Support Hold': { score: 2, change: { Rings: 2 }, tools: { Bodyweight: {}, Rings: { from: 'Bodyweight' } } },
  'Box Squat': {
    score: 3,
    tools: { Barbell: {} },
    keep: { Reverse_Band_Box_Squat: 'reverse bands: a rare powerlifting row (OBSCURE)' },
  },
  'Triceps Extension': { score: 2, tools: { Machine: {} } },
  'Rack Pull': { score: 3, tools: { Barbell: {} } },
  'Pull-Through': { score: 2, tools: { Cable: {} } },
  'Jump Rope': { score: 2, tools: { Bodyweight: {} } },
  'Power Clean': { score: 5, tools: { Barbell: {} } }, // a fast, technical lift
  Thruster: { score: 4, tools: { Barbell: { from: 'Kettlebell' }, Dumbbell: { from: 'Kettlebell' }, Kettlebell: {} } },
  'Landmine Press': { score: 2, tools: { Barbell: {} } }, // an easy angle for the shoulder
  'Muscle-Up': { score: 6, tools: { Bodyweight: {}, Rings: { from: 'Bodyweight' } } },
  'Handstand Push-Up': { score: 5, tools: { Bodyweight: {} } }, // against a wall; a free one would be 6
  'Scapular Pull-Up': { score: 2, tools: { Bodyweight: {} } },
  'Reverse Hyperextension': { score: 2, tools: { Machine: {} } },
  'Jackknife Sit-Up': { score: 3, tools: { Bodyweight: {} } },
  'Ball Slam': { score: 2, tools: { Ball: {} } },
  'Renegade Row': { score: 4, tools: { Dumbbell: { from: 'Kettlebell' }, Kettlebell: {} } }, // a row from a plank
  'Tuck Crunch': { score: 2, tools: { Bodyweight: {} } },
  'Cross-Body Crunch': { score: 2, tools: { Bodyweight: {} } },
  Superman: { score: 1, tools: { Bodyweight: {} } }, // lying face down: one of the easiest lifts
  'Wall Sit': { score: 2, tools: { Bodyweight: {} } },
  'Hollow Body Hold': { score: 3, tools: { Bodyweight: {} } },
  'Bird Dog': { score: 1, tools: { Bodyweight: {} } }, // on hands and knees: one of the easiest lifts
  'Prone Y-T-W Raise': { score: 2, tools: { Bodyweight: {} } },
  'Cossack Squat': { score: 3, tools: { Bodyweight: {} } },
  'Shrimp Squat': { score: 4, tools: { Bodyweight: {} } },
  'Push Press': { score: 4, tools: { Barbell: {}, Dumbbell: {}, Kettlebell: { add: [{}, { side: 'One Arm' }] } } },
  'High Pulley Row': {
    score: 2,
    tools: { Cable: { axes: { position: ['Kneeling'], side: [null, 'One Arm'] }, normal: { position: 'Kneeling' } } },
  },
  'Jumping Lunge': { score: 3, change: { Dumbbell: 1 }, tools: { Bodyweight: {}, Dumbbell: { from: 'Bodyweight' } } },
  'Long Jump': { score: 3, tools: { Bodyweight: {} } }, // the lateral bound is the Jump card (owner, Q6)
  'Heel Touch': { score: 2, tools: { Bodyweight: {} } },
  'Medicine Ball Chest Pass': { score: 2, tools: { Ball: {} } },
  'JM Press': { score: 4, tools: { Barbell: {} } },
  'Tate Press': { score: 3, tools: { Dumbbell: {} } },
  'Spider Curl': { score: 2, tools: { 'EZ Bar': {} } },
  'Zottman Curl': { score: 2, tools: { Dumbbell: {} } },
  'High Cable Curl': { score: 2, tools: { Cable: {} } },
  'Deficit Deadlift': { score: 5, tools: { Barbell: {} } },
  Halo: { score: 2, tools: { Kettlebell: {} } },
  'Turkish Get-Up': { score: 5, tools: { Kettlebell: {} } },
  'Lateral to Front Raise': { score: 2, tools: { Dumbbell: {} } },
  'Push-Up to Side Plank': { score: 3, tools: { Bodyweight: {} } },
  'Wall Walk': { score: 4, tools: { Bodyweight: {} } },
  'Wall Handstand Hold': { score: 4, tools: { Bodyweight: {} } },
  'Pogo Hops': { score: 2, tools: { Bodyweight: {} } },
  'L-Sit': { score: 5, tools: { Bodyweight: {}, Rings: { from: 'Bodyweight' } } },
  'Flutter Kicks': { score: 2, tools: { Bodyweight: {} } },
  'Reverse Snow Angel': { score: 2, tools: { Bodyweight: {} } },
  'Chin-Up Hold': { score: 3, tools: { Bodyweight: {} } },
  // A collection card (S4): the type is the drill.
  'Running Drill': {
    score: 2,
    change: { 'One Leg': 1 },
    tools: {
      Bodyweight: {
        axes: { type: ['Skipping', 'Carioca', 'Butt Kick'] }, add: [{ type: 'Butt Kick', side: 'One Leg' }], normal: { type: 'Skipping' },
      },
    },
  },
  'Front Lever': {
    score: 6, // the full lever: an elite skill
    change: { Tuck: -2, Rings: 0 }, // knees to the chest: the first step
    tools: { Bodyweight: { axes: { type: [null, 'Tuck'] } }, Rings: { from: 'Bodyweight', axes: { type: [null, 'Tuck'] } } },
  },
  'Kneeling Arm Drill': { score: 1, tools: { Bodyweight: {} } }, // arm swings on the knees
  'Clock Push-Up': { score: 4, tools: { Bodyweight: {} } },
  'Isometric Chest Squeeze': { score: 1, tools: { Bodyweight: {} } }, // press the palms together
  'Zercher Squat': { score: 4, tools: { Barbell: {} } },
  'Cuban Press': { score: 2, tools: { Dumbbell: {} } },
  Scaption: { score: 2, tools: { Dumbbell: {} } },
  'Doorframe Curl': { score: 2, tools: { Bodyweight: {} } },
  'Back Bridge': { score: 4, tools: { Bodyweight: {} } },
};

const CARD_OF = new Map(Object.entries(CARDS).map(([k, c]) => [k.toLowerCase(), c]));
// R5 and R2: a value that moves to another axis on its card (remap), and a
// tool's default value, which is null in the data (fold; S3).
const foldOf = (card, equip) => ({ ...card.fold, ...card.tools[equip]?.fold });
for (const r of rows) {
  const card = CARD_OF.get(r.base.toLowerCase());
  if (!card || ALIAS[r.e.id]) continue;
  for (const [axis, map] of Object.entries(card.remap ?? {})) {
    const to = map[r.mods[axis]];
    if (to) {
      delete r.mods[axis];
      r.mods[to[0]] = to[1];
    }
  }
  for (const [axis, v] of Object.entries(foldOf(card, r.mods.equip))) if (r.mods[axis] === v) delete r.mods[axis];
}
/** The difficulty score 1-6 (D91) of variation [mods] of [base]; undefined for a card with no score. */
function scoreOf(base, mods) {
  const b = base.toLowerCase(), card = CARD_OF.get(b);
  const [score, change] = card ? [card.score, card.change ?? {}] : [];
  if (score === undefined) return undefined;
  const own = card?.tools[mods.equip]?.change ?? {};
  let s = score;
  for (const a of AXIS_ORDER) {
    const v = mods[a];
    if (v == null) continue;
    const q = `${a}.${v}`;
    s += own[q] ?? own[v] ?? change[q] ?? change[v] ?? 0;
  }
  return Math.max(1, Math.min(6, s));
}
const levelOfScore = (s) => (s <= 2 ? 'beginner' : s <= 4 ? 'intermediate' : 'expert');
// The cap (D90): at most this many variations per card.
const CAP = 30;
for (const [move, card] of Object.entries(CARDS)) {
  if (!Number.isInteger(card.score) || card.score < 1 || card.score > 6) throw new Error(`CARDS ${move}: score 1-6`);
  for (const [equip, t] of Object.entries(card.tools)) {
    // A tool with no axes and no `add` is its plain lift.
    GRID.push({ move, equip, axes: t.axes ?? (t.add ? undefined : {}), not: t.not, add: t.add, from: t.from, set: t.set, card: move });
  }
}
// The database equipment of an equipment modifier (for a new equipment on a move).
const EQUIP_DB = {
  Bodyweight: 'body only', Barbell: 'barbell', Dumbbell: 'dumbbell', Kettlebell: 'kettlebells', Cable: 'cable', Machine: 'machine',
  'Smith Machine': 'machine', Bands: 'bands', 'EZ Bar': 'e-z curl bar', Ball: 'ball', Rings: 'rings',
};
const matches = (mods, rule) => Object.entries(rule).every(([a, v]) => (Array.isArray(v) ? v : [v]).includes(mods[a] ?? null));
// Two modifier sets are the same variation (no width = Medium Grip, D57).
const sameMods = (a, b) => {
  const norm = (m) => ({ ...m, width: m.width ?? (WIDTH_EQUIP.has(m.equip) ? 'Medium Grip' : undefined) });
  const x = norm(a), y = norm(b);
  return AX_ALL.every((k) => (x[k] ?? null) === (y[k] ?? null));
};
const AX_ALL = AXIS_ORDER;
const combos = (axes) => Object.entries(axes).reduce((acc, [a, vs]) =>
  acc.flatMap((m) => vs.map((v) => (v == null ? { ...m } : { ...m, [a]: v }))), [{}]);
const wantedOf = (spec) =>
  [...(spec.axes ? combos(spec.axes).filter((m) => !(spec.not ?? []).some((r) => matches(m, r))) : []), ...(spec.add ?? [])]
    .map((m) => ({ equip: spec.equip, ...m }));
const modsText = (m) => AXIS_ORDER.map((a) => m[a]).filter(Boolean).join(', ');
// A full grid makes the card (CARDS): every row the rules do not make must
// be in `keep` with a reason, and a kept row must be one the rules do not make.
for (const [move, card] of Object.entries(CARDS)) {
  const g = groups.get(move.toLowerCase());
  if (!g) throw new Error(`CARDS: no move ${move}`);
  const wanted = GRID.filter((s) => s.card === move).flatMap(wantedOf);
  for (const r of g) {
    const made = wanted.some((m) => sameMods(r.mods, m));
    if (!made && !card.keep?.[r.e.id]) throw new Error(`CARDS ${move}: ${r.e.id} [${modsText(r.mods)}] is outside the grid (add a rule or keep it)`);
    if (made && card.keep?.[r.e.id]) throw new Error(`CARDS ${move}: keep ${r.e.id}: the grid makes it`);
  }
  for (const id of Object.keys(card.keep ?? {})) if (!g.some((r) => r.e.id === id)) throw new Error(`CARDS ${move}: keep ${id}: no such row`);
}
const generated = [];
for (const spec of GRID) {
  const g = groups.get(spec.move.toLowerCase());
  if (!g) throw new Error(`GRID: no move ${spec.move}`);
  const wanted = wantedOf(spec);
  for (const mods of wanted) {
    if (g.some((r) => sameMods(r.mods, mods))) continue;
    const from = g.filter((r) => r.mods.equip === (spec.from ?? spec.equip));
    if (!from.length) throw new Error(`GRID ${spec.move}: no ${spec.from ?? spec.equip} variation to copy`);
    const shared = (r) => AX_ALL.filter((a) => a !== 'equip' && r.mods[a] && r.mods[a] === mods[a]).length
      + (r.mods.width && r.mods.width === mods.width ? 0.5 : 0) + (r.mods.hand && r.mods.hand === mods.hand ? 0.5 : 0);
    const src = [...from].sort((a, b) => shared(b) - shared(a) || Object.keys(a.mods).length - Object.keys(b.mods).length)[0];
    const adj = Object.values(mods).map((v) => spec.adj?.[v] ?? 0);
    const L = ['beginner', 'intermediate', 'expert'];
    const lv = L.indexOf(spec.level ?? src.e.level) + Math.max(0, ...adj) + Math.min(0, ...adj);
    const id = variationId(spec.move, mods);
    if (all.some((e) => e.id === id) || generated.some((r) => r.e.id === id)) throw new Error(`GRID: id ${id} twice`);
    const { id: _i, name: _n, custom: _c, score: _s, ...fields } = src.e;
    // A full grid's new row: the database level of its score (D91).
    const level = spec.card ? levelOfScore(scoreOf(spec.move, mods)) : L[Math.max(0, Math.min(2, lv))];
    const e = { id, name: id, ...fields, ...spec.set, equipment: spec.from ? EQUIP_DB[spec.equip] : src.e.equipment,
      level, custom: true, grid: true };
    const r = { e, base: spec.move, mods: { ...mods } };
    if (!WIDTH_EQUIP.has(r.mods.equip)) delete r.mods.width;
    g.push(r);
    rows.push(r);
    generated.push(r);
  }
}
// A nonsense combination never comes back (D80).
for (const r of rows) {
  for (const spec of GRID) {
    if (spec.move.toLowerCase() === r.base.toLowerCase() && r.mods.equip === spec.equip && (spec.not ?? []).some((n) => matches(r.mods, n))) {
      throw new Error(`GRID ${spec.move}: ${r.e.id} is a combination the rules exclude`);
    }
  }
}

for (const g of groups.values()) {
  const withWidth = new Set(g.filter((r) => r.mods.width).map((r) => r.mods.equip));
  for (const r of g) if (!r.mods.width && withWidth.has(r.mods.equip)) r.mods.width = 'Medium Grip';
}
const AX = AXIS_ORDER;
const keyOf = (r) => AX.map((a) => r.mods[a] ?? '').join('|');
// Two exercises with the same modifiers in one group: the shorter name
// stays, the other becomes its own move.
const clashes = [];
for (const g of [...groups.values()]) {
  const seen = new Map();
  for (const r of [...g].sort((a, b) => a.e.name.length - b.e.name.length)) {
    if (seen.has(keyOf(r))) {
      clashes.push(`${r.e.name} (same as ${seen.get(keyOf(r)).e.name})`);
      g.splice(g.indexOf(r), 1);
      r.base = r.e.name;
      groups.set(r.e.name.toLowerCase(), [r]);
    } else seen.set(keyOf(r), r);
  }
}
// R1 and R2 (docs/variation-fixes-plan.md): the tool rank, the normal
// variant of each tool and the chip word of "no value" per tool and axis.
// The words are English values: the app shows `mod.<word>` (en and ro).
const NONE_WORD = { angle: 'Flat', width: 'Medium Grip', hand: 'Overhand Grip', stance: 'Shoulder Width', load: 'Bodyweight' };
// Axes whose "no value" has no word for every card: the card or tool must
// name it (position: Standing, Seated ...; attach: Straight Bar ...). A type
// with no word shows the move's name (B4).
const NONE_NEEDED = new Set(['position', 'attach']);
const toolInfo = new Map(); // row -> { toolRank, normal, none }
for (const [move, card] of Object.entries(CARDS)) {
  const g = groups.get(move.toLowerCase()).filter((r) => !ALIAS[r.e.id] && !card.keep?.[r.e.id]);
  const tools = Object.keys(card.tools);
  if (tools.includes('Rings') && tools.at(-1) !== 'Rings') throw new Error(`CARDS ${move}: Rings is always the last tool (R1)`);
  const legs = g.some((r) => r.mods.side === 'One Leg');
  for (const [i, equip] of tools.entries()) {
    const t = card.tools[equip], vs = g.filter((r) => r.mods.equip === equip);
    if (!vs.length) throw new Error(`CARDS ${move}: no ${equip} row`);
    const normals = vs.filter((r) => sameMods(r.mods, { equip, ...t.normal }));
    if (normals.length !== 1) throw new Error(`CARDS ${move} ${equip}: ${normals.length} normal rows (R1: one)`);
    const none = {};
    for (const a of AXIS_ORDER.filter((x) => x !== 'equip')) {
      const values = new Set(vs.map((r) => r.mods[a] ?? null));
      if (values.size < 2 || !values.has(null)) continue;
      const word = t.none?.[a] ?? foldOf(card, equip)[a] ?? card.none?.[a] ?? (a === 'side' ? (legs ? 'Both Legs' : 'Both Arms') : NONE_WORD[a]);
      if (word == null && NONE_NEEDED.has(a)) throw new Error(`CARDS ${move} ${equip}: no word for "no ${a}" (R2: add none)`);
      if (word === 'Standard') throw new Error(`CARDS ${move} ${equip}: "Standard" is not a word (R2)`);
      if (word != null) none[a] = word;
    }
    for (const r of vs) toolInfo.set(r, { toolRank: i, normal: r === normals[0], none });
  }
}
// R4: a short list of impossible mixes, checked on every card of the app list.
// The one-arm T-bar row is the one exception (owner, Q9), and the Landmine Press card.
const R4_ALLOWED = new Set(['Bent_Over_One-Arm_Long_Bar_Row']);
const R4_CARDS = new Set(['landmine press']);
// The cards with a bench or a body tilt: the only ones with an angle.
const ANGLE_CARDS = new Set(['bench press', 'push-up', 'crunch', 'fly', 'skullcrusher', 'chest press', 'inverted row', 'sit-up',
  'reverse crunch', 'oblique crunch', 'pike push-up', 'lateral raise', 'front raise']);
for (const r of rows) {
  const b = r.base.toLowerCase();
  if (ALIAS[r.e.id] || !CARD_OF.has(b) || CARD_OF.get(b).keep?.[r.e.id]) continue;
  const m = r.mods, bad = [];
  if (['One Arm', 'Alternating'].includes(m.side) && ['Barbell', 'Smith Machine', 'EZ Bar'].includes(m.equip)
    && !R4_ALLOWED.has(r.e.id) && !R4_CARDS.has(b)) bad.push('one arm on a bar');
  if (m.angle && !ANGLE_CARDS.has(b)) bad.push('an angle with no bench and no body tilt');
  // Medium Grip is the filled-in "no width" (D57); a one-hand cable has no other width.
  if (m.width && (['Dumbbell', 'Kettlebell'].includes(m.equip) || (m.equip === 'Cable' && m.side === 'One Arm' && m.width !== 'Medium Grip'))) {
    bad.push('a grip width on a one-hand tool');
  }
  if (bad.length) throw new Error(`R4: ${r.e.id} [${modsText(m)}]: ${bad.join(', ')}`);
}
for (const g of groups.values()) if (g.length > CAP) throw new Error(`${g[0].base}: ${g.length} variations, more than the cap of ${CAP} (D90)`);
// The difficulty score (D91) of every exercise of a card with a score.
for (const r of rows) {
  delete r.e.score;
  const s = ALIAS[r.e.id] ? undefined : scoreOf(r.base, r.mods);
  if (s !== undefined) r.e.score = s;
}
const multi = [...groups.values()].filter((g) => g.length > 1);
const inGroup = new Set(multi.flat());

if (args.includes('--report')) {
  console.log('groups with variations:', multi.length, 'exercises in them:', inGroup.size, 'split off:', clashes.length);
  console.log('split off:', clashes.join(' ; '));
  for (const g of multi.sort((a, b) => b.length - a.length)) {
    console.log(`${g[0].base} (${g.length}): ` + g.map((r) => `${r.e.name} [${AX.map((a) => r.mods[a]).filter(Boolean).join(', ')}]`).join(' ; '));
  }
}
for (const id of Object.keys(MOVE)) if (!all.some((e) => e.id === id)) throw new Error(`MOVE: no exercise ${id}`);
for (const id of Object.keys(MOVE)) if (ALIAS[id]) throw new Error(`MOVE: ${id} is an alias`);
// A Smith machine row is database equipment `machine` (the Cablemancer's
// gear, D50) with the tool Smith Machine: the app and CHALK read the tool
// from `mods.equip` (lib/game/chalk.dart chalkToolOfMod).
// Checked on the cards of CARDS (the app list); the other database rows are not shown.
for (const r of rows) {
  if (ALIAS[r.e.id] || !CARD_OF.has(r.base.toLowerCase())) continue;
  if (r.e.equipment == null) throw new Error(`${r.e.id}: no equipment (Bodyweight is "body only")`);
  if ((r.mods.equip === 'Smith Machine') !== /smith/i.test(r.e.id) || (r.mods.equip === 'Smith Machine' && r.e.equipment !== 'machine')) {
    throw new Error(`${r.e.id}: a Smith machine row needs the tool Smith Machine and equipment machine`);
  }
}
// No id of the app list is lost (D90): each one is a row here or an alias.
for (const id of Object.keys(GRID_ALIAS)) if (rows.some((r) => r.e.id === id)) throw new Error(`GRID_ALIAS: ${id} is still made`);
checkFrozen(rows.filter((r) => !ALIAS[r.e.id]).map((r) => r.e.id), { ...ALIAS, ...GRID_ALIAS }, 'exercise_variants');
// The tool rank, the normal mark and the "no value" words of a row (R1, R2).
function toolOut(t) {
  if (!t) return {};
  return { toolRank: t.toolRank, ...(t.normal ? { normal: true } : {}), ...(Object.keys(t.none).length ? { none: t.none } : {}) };
}
const wi = args.indexOf('--write');
if (wi >= 0) {
  // Every exercise gets its move (D69 clean-up): a card with one exercise
  // is a move too, so search finds a clean move name for every card. An
  // aliased one gets only its alias.
  const out = rows.map((r) => (ALIAS[r.e.id] ? { ...r.e, alias: ALIAS[r.e.id] }
    : { ...r.e, base: r.base, mods: r.mods, ...toolOut(toolInfo.get(r)) }));
  for (const [id, alias] of Object.entries(GRID_ALIAS)) out.push({ id, alias, grid: true });
  fs.writeFileSync(args[wi + 1], '[\n' + out.map((r) => JSON.stringify(r)).join(',\n') + '\n]\n');
  console.log('written', out.length, 'in groups:', inGroup.size);
}
