# Answer: the set-aside moves, and what the equipment costs

Date: 9 Dec 2026. Thinking only. No model, no move, no app file changed. No commit.
Read: `ENGINE-PROPOSAL.md`, `assets/exercises/exercises.json` (533 lifts, read-only), `gear.py`, `light_render.py`, `make_*.py`.

How sure this is:
- **Counts: exact.** Counted from the file with a throwaway script (rules by `base`, `mods`, `pattern`).
- **Which lift needs a bench or a box: by rule.** Good to about +-5 lifts per row.
- **Sizes: estimates.** Scaled to M04: 112 px tall, torso 52 px wide, barbell 116 px long, plates 21 px across, dumbbell 28 px long.
- **Hours: estimates.** Worker hours to build one prop, check it on M04 and put it on a review page. Not measured. Base for the guess: `gear.py` holds three implements in 60 lines, and all the part scripts in this folder were written in one morning.

## The answer, first

1. **38 lifts were set aside. That is 7 % of the 533.** 5 cardio machines, 23 other dynamic lifts, 10 odd ones.
2. **The big equipment question is not those 38.** It is the 36 strength machines, the 67 cable lifts, the 19 Smith lifts and the 116 bench lifts.
3. **Small things are cheap.** A kettlebell, a ball, a box, a bench: a quarter of an hour to 2.5 hours each.
4. **Machines are the cost.** 20 different strength machines and 5 cardio machines. Drawn one by one: about 55 hours, and they hide the lifter.
5. **Three options: about 15, 40 or 100 worker hours.** I recommend the middle one, about 40 hours (5 working days).

---

## 1. The set-aside moves, by name

### 1a. Cardio machines: 5 lifts, 1 move

| Lift | Machine |
|---|---|
| Treadmill | treadmill |
| Stationary Bike | bike |
| Rowing Machine | rower |
| Elliptical Trainer | elliptical |
| Stair Climber | stair climber |

In the data they are one move (`Cardio Machine`) with 5 types. The cardio category has a 6th lift, Jump Rope. It needs a rope, not a machine.

### 1b. Dynamic moves: 28 lifts, 14 moves (the 5 above are inside this count)

| Move | Lifts | Names | Needs |
|---|---|---|---|
| Cardio Machine | 5 | see 1a | a machine each |
| Jump | 5 | Box Jump, Tuck Jump, Lateral Bound, Rocket Jump, Star Jump | box (1 of 5) |
| Running Drill | 4 | Carioca, Butt Kick, One-Leg Butt Kick, Skipping | nothing |
| Jump Squat | 2 | Jump Squat, Barbell Jump Squat | barbell (1) |
| Jumping Lunge | 2 | Jumping Lunge, Dumbbell Jumping Lunge | dumbbells (1) |
| Farmer's Walk | 2 | Dumbbell, Kettlebell | dumbbells, kettlebells |
| Burpee | 1 | | nothing |
| Mountain Climber | 1 | | nothing |
| Long Jump | 1 | | nothing |
| Pogo Hops | 1 | | nothing |
| Jump Rope | 1 | | rope |
| Power Clean | 1 | | barbell |
| Turkish Get-Up | 1 | | kettlebell |
| Ball Slam | 1 | | small ball |

Without the cardio machines: 23 lifts. 14 of them need no equipment at all. The work there is the motion, not the drawing.

### 1c. The odd ones: 10 lifts, 6 moves

| Move | Lifts | Names | Needs |
|---|---|---|---|
| Front Lever | 4 | Front Lever, Tuck Front Lever, Ring Front Lever, Ring Tuck Front Lever | pull-up bar, rings |
| Muscle-Up | 2 | Muscle-Up, Ring Muscle-Up | pull-up bar, rings |
| Wall Walk | 1 | | wall |
| Clock Push-Up | 1 | | nothing |
| Push-Up to Side Plank | 1 | | nothing |
| Doorframe Curl | 1 | | a door frame (the wall prop, as an edge) |

The proposal also named the Turkish get-up as odd. It is counted in 1b.

Borderline lifts, not set aside but with more than one part: Plyo Push-Up (2), Medicine Ball Chest Pass, Kettlebell Swing (3), Thruster (3), Push Press (5), Renegade Row (2), Halo. About 17. They fit normal families with one extra key pose.

### 1d. Total

| Group | Lifts | Moves |
|---|---|---|
| Cardio machines | 5 | 1 |
| Other dynamic | 23 | 13 |
| Odd | 10 | 6 |
| **Set aside** | **38** | **20** |

---

## 2. Every piece of equipment the catalogue needs

### 2a. Things the hands hold (implements)

| Implement | Lifts | Have it? |
|---|---|---|
| Dumbbell | 118 | yes |
| Barbell (long, plates) | 73 | yes |
| Short bar (no plates) | cable bar handle, upright row | yes |
| Kettlebell | 28 | no |
| Band (a line) | 27: 18 band lifts, 6 band-assisted, 3 bands on a barbell | no |
| Rings | 13 | no |
| EZ bar | 12 | no |
| Plate (the "weighted" lifts) | 10 | the disc exists inside the barbell |
| Exercise ball (big) | 4 | no |
| Medicine ball (small) | 3 | no |
| Chains on a barbell | 3 | no |
| Trap bar | 1 | no |
| Ab wheel | 1 | no |
| Jump rope | 1 | no |
| Cable handles: rope 5, V-bar 3, ankle cuff 3, long pulldown bar 7, single grip about 25, short bar the rest | 67 | short bar only |

### 2b. Things the body rests on, hangs from or pulls against (props)

| Prop | Lifts | Note |
|---|---|---|
| Floor only, no equipment at all | 67 | |
| Bench | 116 | flat or upright seat 75, incline 26, decline 15. Machine seats not counted here. |
| Preacher pad (bench add-on) | 6 | |
| Cable column | 67 | one column 44, two columns 12, pulldown station 7, low row station 4 |
| Pull-up bar, high | 25 | |
| Low bar (inverted row) | 4 | |
| Dip bars | 7 | |
| Smith rails | 19 | |
| Rack | 1 needed (Rack Pull), 36 as scenery only | the lifter never touches it in the rep |
| Box | 19 | step-ups, feet-up and hands-up push-ups, box squat, box jump |
| Wall | 5 | |
| Landmine pivot (bar end on the floor) | 4 | T-bar rows, landmine press |
| Foot anchor or pad | 3 | Nordic curl 2, glute-ham raise 1 |
| Rings hang from the posts | 13 | same lifts as "Rings" above |

### 2c. Machines: 41 lifts

| Machine | Lifts | Names |
|---|---|---|
| Leg press sled | 5 | Leg Press, Narrow, Wide, One-Leg, Leg Press Calf Raise |
| Hack squat sled | 2 | Machine Hack Squat, Narrow Stance |
| Assisted pull-up | 3 | Pull-Up, Neutral-Grip, Chin-Up |
| Chest press | 3 | flat, incline, decline |
| Leg extension | 2 | Leg Extension, One-Leg |
| Leg curl, lying | 1 | |
| Leg curl, seated | 1 | |
| Leg curl, standing | 1 | |
| Hip in / out (one machine) | 2 | Hip Abduction, Hip Adduction |
| Fly / reverse fly (one machine) | 2 | Machine Fly, Machine Reverse Fly |
| Curl (one machine) | 2 | Machine Bicep Curl, Machine Preacher Curl |
| Shoulder press | 1 | |
| Lateral raise | 1 | |
| Triceps extension | 1 | |
| Dip machine | 1 | |
| Shrug | 1 | |
| Seated row | 1 | |
| T-bar row, chest pad | 1 | |
| Crunch | 1 | |
| Back extension (a pad, no moving part) | 1 | |
| Reverse hyperextension | 1 | |
| Calf, standing | 1 | |
| Calf, seated | 1 | |
| **Strength machines** | **36 lifts, 23 different machines** | 20 lever machines, 2 sleds, 1 assisted pull-up |
| Treadmill, bike, rower, elliptical, stair climber | 5 | 5 different machines |

Most machines serve one lift. That is why drawing each one is poor value.

### 2d. How far each step gets

| With this equipment | Lifts fully equipped | Running % |
|---|---|---|
| Today: barbell, dumbbell, floor | 165 | 31 |
| + small hand things (kettlebell, EZ bar, band, ball, rings, plate...) | 241 | 45 |
| + bench, box, wall, pads | 369 | 69 |
| + bars and posts (pull-up, dip, low bar, Smith rails) | 425 | 80 |
| + cable column and handles | 492 | 92 |
| + strength machines | 528 | 99 |
| + cardio machines | 533 | 100 |

---

## 3. Cost per piece

All in the house style: voxel boxes, rods and discs as in `gear.py`, one mid tone per material, LIGHT + DETAILS makes the tones. Every prop is built from numbers (seat height, handle distance), so it fits the 50 bodies: shoulder width runs from 36 to 79 px.

Hours = build + fit on M04 + one review page. Not in the hours: the motion itself (the engine phases), the owner's looking time, the app side.

### 3a. Implements

| Implement | Size, art px | Moving parts | Body contact | Animates? | Hours | Shared by |
|---|---|---|---|---|---|---|
| Kettlebell | 13 wide, 17 tall | none | one or two hands on the loop; hangs below the hand | swings with the hand | 0.75 | 28 lifts |
| EZ bar | 80 long, 4 thick, zigzag grip | none | two hands, turned in | no | 0.5 | 12 lifts |
| Plate | 21 across, 4 thick | none | on the lap, chest, back, or at the hips | no | 0.25 | 10 lifts |
| Line (band, cable, ring strap) | 1 to 2 px thick, any length | its length | ends tied to a hand, foot, bar or anchor | yes: redrawn each frame | 1.0 | 27 band + 67 cable + 13 ring lifts |
| Rings | 13 across each | swing on their straps | hands | yes, a little | 0.75 | 13 lifts |
| Handles: rope, V-bar, single grip, long bar, ankle cuff | 8 to 100 long | none | hands or ankle | follow the hand | 1.75 for all five | 67 cable lifts |
| Medicine ball | 14 across | none | two hands | flies (slam, pass) | 0.25 | 3 lifts |
| Exercise ball | 40 across | none (no squash) | back, shins or belly lie on it | rolls a little | 1.0 | 4 lifts |
| Ab wheel | wheel 14, handle 30 | wheel turns | two hands | rolls | 0.5 | 1 lift |
| Jump rope | 1 px line, arc about 150 tall | the whole arc turns | two hands | yes: one arc per frame | 1.0 | 1 lift |
| Chains | 2 px, 30 long, each bar end | pile up on the floor | none | yes | 0.5 | 3 lifts. Can be skipped: show the plain bar. |
| Trap bar | 110 long, frame 60 x 40 | none | two hands at the sides | no | 0.5 | 1 lift. Can be skipped: two dumbbells look the same from the front. |
| **All implements** | | | | | **about 9** | |

None of these hides the lifter. The exercise ball is the only big one, and the body lies on top of it.

### 3b. Shared props

| Prop | Size, art px | Moving parts | Body contact | Animates? | Hours | Shared by | Hides the lifter? |
|---|---|---|---|---|---|---|---|
| Floor line + mat | mat 100 x 30 | none | feet, back, knees | no | 0.25 | all | no |
| Bench | 80 long, 24 wide, 18 high | back angle (set per lift, still in the rep) | hips, back, head; one knee and one hand (one-arm row); rear foot (Bulgarian) | no | 1.5 | 116 lifts, plus every machine seat | No from the side. From the front you see the bench end and two feet: use the side or 3/4 camera. |
| Decline foot roller + preacher pad (add-ons) | 24 x 20 each | none | shins; upper arms | no | 1.0 | 15 + 6 lifts | The preacher pad hides the upper arms from the front. Side camera. |
| Box | 36 x 36, height 8, 18 or 30 | none | feet or hands | no | 0.25 | 19 lifts | no |
| Wall | an edge line 150 tall | none | hands, back or feet | no | 0.25 | 5 lifts | A full wall behind the lifter is only a flat colour. Draw the edge and the floor corner only. |
| Posts frame: pull-up bar, low bar, dip bars, rack hooks, Smith rails | 2 posts 4 thick, 150 tall, 84 to 100 apart; bar at 145; dip bars at 75, 70 apart | Smith: the bar slides on the rails | hands | Smith only | 2.5 | 25 + 4 + 7 + 19 + 13 ring lifts, rack scenery 36 | From the side the near post crosses the body. Draw the far post only, or cut the near post off at the floor and the top (partial frame). |
| Landmine pivot | a 6 px block | the bar tilts about it | none | with the bar | 0.25 | 4 lifts | no |
| Foot anchor pad | 2 rollers, 10 across | none | ankles | no | 0.5 | 3 lifts | no |
| Cable column | 12 x 12, 150 tall; weight stack 10 x 30 | pulley height (set per lift); the line; the stack goes up and down with the handle | none (the hands hold the handle) | yes: line and stack | 2.0 | 67 cable lifts; band lifts that need an anchor | It stands 60 to 90 px from the body, so the picture gets wide. Fix: cut it at the frame edge. Show the pulley and the line; the stack only when there is room. |
| Pulldown and low-row add-ons | seat 18 high, thigh pad, foot plate | none | hips, thighs, feet | no | 1.5 | 7 + 4 lifts | The thigh pad covers the lap from the side. Small. |
| **All shared props** | | | | | **about 10** | | |

### 3c. Strength machines

Two ways to pay for them.

**One generic lever machine** (as the proposal says): a seat (the bench), one arm on one pivot, a pad or a handle at its end, a weight box.

| Piece | Size, art px | Moving parts | Body contact | Hours |
|---|---|---|---|---|
| The generic machine | about 80 x 60, 110 tall; arm 40 to 60 long; weight box 14 x 40 | the arm turns; the weight box rises | hips and back on the seat; hands on handles, or a roller pad on the shin, ankle, thigh, shoulder or forearm | 3.0 |
| Set-up per machine: pivot place, arm length, pad or handle, seat angle | | | | about 0.4 each, 20 machines = 8 |
| Sled on a rail (leg press, hack squat) | 130 long, 90 tall, 45 degree slope; foot plate 40 x 40 | the plate (leg press) or the back pad (hack squat) slides | back and hips on the pad, feet on the plate, shoulders under pads (hack) | 2.5 |
| Assisted pull-up: the posts frame + a knee pad on an arm | pad 24 x 10 | the pad rises with the body | hands on the bar, knees on the pad | 1.0 |
| **Generic way, all 36 lifts** | | | | **about 14.5** |

**Each machine drawn as itself**: its own frame, covers, pads, plate stack.

| Piece | Hours |
|---|---|
| 20 lever machines, 1.5 to 2.5 each | about 40 |
| 2 sleds with their frames | 5 |
| Assisted pull-up tower | 2 |
| Cutaway work, so each one shows the lifter (about 0.5 each) | 11 |
| **Each-machine way** | **about 58** |

Hiding is the real problem with true machines. A real leg press, pec deck or hip machine wraps the body in frames and covers. Rules that keep the lifter in view:
- **Partial frame.** Draw only the parts that touch the body (seat, pad, handle, arm) and one thin post to the floor. No covers.
- **Far side only.** Of two side rails or posts, draw the one behind the lifter.
- **Thin.** Frames are 3 to 4 px rods, not plates.
- **No see-through parts.** The palette has no half-clear colour, and the LIGHT + DETAILS look has hard tones. A "glass" machine would break the look. Cut parts away instead.
- The "visible" check of the proposal tests it: the working limb must not be covered at the chosen camera.

### 3d. Cardio machines

| Machine | Size, art px | Moving parts | Body contact | Hours, full machine | Hides the lifter? | Minimal version | Hours, minimal |
|---|---|---|---|---|---|---|---|
| Treadmill | deck 110 x 44, 8 high; rails to 70; console at 85 | the belt (two tones that scroll) | feet on the belt; hands free | 2.5 | The console covers the belly from the front. The near rail crosses the arm from the side. | only the deck and the belt | 0.5 |
| Bike | 60 long, 75 tall; crank circle 14 across; flywheel 24 | crank and pedals turn, flywheel turns | hips on the saddle, hands on the bars, feet on the pedals (each on a circle) | 3.0 | Little. The frame sits between the legs. | saddle on a post + crank and pedals + handlebar | 1.0 |
| Rower | 150 long, rail 14 high; flywheel 30 | the seat slides, the handle goes out and back on a line, flywheel | hips on the seat, feet on the plate, hands on the handle | 3.0 | No, it is low. But it is the longest prop: wider than the card at this scale. | rail + seat + foot plate + handle on the line; the flywheel end cut off | 1.0 |
| Elliptical | 100 long, 115 tall | two pedals on oval paths, two handles that swing, flywheel | feet on the pedals, hands on the handles | 4.0 | The handles cross the arms. The body of the machine covers the shins. | two pedal blocks + two handle rods | 0.75 |
| Stair climber | 70 long, 140 tall; steps 30 wide | the steps go round like an escalator | feet on the steps, hands on the rails | 3.0 | Yes. Side panels cover the legs, which are the point of the move. Needs a cutaway. | 3 steps (the box prop, stacked), the lowest one scrolls away | 0.5 |
| **All five** | | | | **15.5** | | | **3.75** |

Without any machine, the five become: run on the spot (treadmill), high step (stairs), a glide step (elliptical). Bike and rower do not work with nothing: a lifter who pedals or rows while sitting in the air looks wrong. They need at least a seat. That is why "minimal" exists.

The motion is extra and the same in all three options: run, pedal, row, stride and step loops. Run and step are shared with the running drills and the step-up. This is inside phase 7 of the proposal (4 days for the 38 lifts).

---

## 4. Three options

Every option shows all 533 lifts. They differ in how true the equipment is.

| | Cheap | Medium | Full |
|---|---|---|---|
| Idea | hand things + what the body must rest on. No machines, no frames. | the shared props + one generic machine + minimal cardio parts | every machine drawn as itself |
| Implements (3a) | all, 9 h | all, 9 h | all, 9 h |
| Bench, box, wall, mat, pads, anchors | yes, 4 h | yes, 4 h | yes, 4 h |
| Pull-up bar, dip bars | bare bars that float, no posts, 0.5 h | posts frame, 2.5 h | posts frame + a real rack with plate pegs, 4 h |
| Smith (19 lifts) | a plain barbell, no rails | two rails | two rails, top beam |
| Cables (67 lifts) | the handle and a line that leaves the picture, 0 h extra | column with pulley, line and moving stack, cut at the frame edge, 3.5 h | full columns, crossover frame, pulldown and row stations, 6 h |
| Strength machines (36 lifts) | the lifter sits on the bench and does the motion with a loose handle or roller pad, 1 h | one generic machine, set up 23 ways, 14.5 h | 23 machines, 58 h |
| Cardio machines (5 lifts) | loops with no machine; bike and rower on a plain seat block, 0.5 h | minimal parts (belt, saddle + crank, rail + seat, pedals, steps), 3.75 h | 5 machines + cutaways, 18 h |
| **Worker hours, about** | **15** | **40** | **100** |
| **Working days, about** | **2** | **5** | **12 to 13** |
| Lifts with true equipment | 425 (80 %) | 533, but the 20 lever machines are one family look | 533 |
| Lifts with a stand-in | 108: 67 cable (line only), 36 machine, 5 cardio; the 19 Smith lifts look like barbell lifts | none; 5 cardio are part-machines | none |
| Lifter hidden? | never | rarely; the camera and the far-side rule solve it | often; each machine needs its own cutaway |
| Phone cost | small props, almost nothing | a column or a machine is about as many voxels as one body part group; est. a few ms more per frame on those cards | big machines can be bigger than the lifter; est. the draw time doubles on those cards |
| Owner's looking | about 20 objects | about 30 objects + 23 set-ups on one contact sheet | about 55 objects, each with its own hide problem |

Not in any total: the motions, the engine, the other 49 bodies, the app player. Those are in the proposal's plan.

## 5. Recommendation: medium

- **It is the proposal's 9 props, priced.** About 40 worker hours, spread over the phases that need them. No phase gets longer by more than a day.
- **Cheap is not a different road.** It is the first 15 hours of medium. The same objects. So build in this order and stop to look after each step:
  1. hand things (9 h): 241 lifts equipped;
  2. bench, box, wall, pads (4 h): 369 lifts;
  3. posts and Smith rails (2.5 h): 425 lifts;
  4. cable column (3.5 h): 492 lifts;
  5. generic machine and sled (14.5 h): 528 lifts;
  6. minimal cardio parts (3.75 h): 533 lifts.
- **Full is poor value.** The extra 60 hours go to 28 machines that serve 41 lifts, most of them one lift each. And true machines hide the lifter, which is the thing the card is for.
- **Cardio: minimal parts, not machines.** A belt under the runner, a saddle and crank under the cyclist, a rail and seat under the rower. The motion reads at once and nothing covers the body. 3.75 hours against 15.5.
- **If one machine is missed after seeing medium** (my guess: the leg press and the lat pulldown station, the two best known), draw only that one as itself: 2 to 3 hours each.

Open points for the owner (also for `open-questions.md` when this work starts):
1. Is one generic machine look for the 20 lever machines enough, as long as seat, pad and handle are in the right place?
2. Cable column: cut at the picture edge, or a wider card for cable lifts?
3. Chains and the trap bar (4 lifts): draw them, or show the plain bar?
