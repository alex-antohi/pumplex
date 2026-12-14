# Inputs -> MakeHuman sliders

MakeHuman's own macro targets only. No fitting to measurements, no per-section scaling. Code: `mhm.py` (sliders), `build.py` (table, pose, joints).

| our input | MakeHuman slider | values |
|---|---|---|
| sex | gender | F = 0, M = 1 |
| age (fixed) | age | 25 ("young" targets) |
| (fixed) | race | a third each, african / asian / caucasian |
| (fixed) | proportions | neutral (no target) |
| height step 1-5 (150/160/170/180/190 cm) | height | solved per body so that the mesh stands exactly that tall (table below) |
| muscle step 0-4 | muscle | M 0, 0.25, 0.50, 0.75, 1.00; F 0, 0.35, 0.70, 1.00, 1.30 (past MakeHuman's max) |
| muscle step 0-4, men only | part sliders: V shape, chest, back, shoulders, arms, legs, shoulder width, waist | grow from 0 to 1.2 with the step (`PARTS` in build.py) |
| fat step 0-4 | weight | read on the untrained body: M 0.40, 0.51, 0.625, 0.74, 0.85; F 0.20, 0.35, 0.50, 0.65, 0.80 (see below) |
| exaggeration 0..1 | - | not built: the owner dropped the superhero versions |

## Height slider

Solved at average muscle and weight; it moves by under 0.005 with the other sliders.

| cm | 150 | 160 | 170 | 180 | 190 |
|---|---|---|---|---|---|
| M | 0.186 | 0.322 | 0.459 | 0.548 | 0.617 |
| F | 0.378 | 0.507 | 0.576 | 0.646 | 0.715 |

## Muscle and fat together

MakeHuman's weight slider changes an untrained body a lot (man, waist about 82 to 124 cm) and a muscular one very little (77 to 83 cm), so five fat steps would have looked alike.
So a body is:

    body = lean body at its muscle value  +  (untrained body at the fat step's weight - untrained body at fat step 0)

- The lean body's weight slider rises with muscle: M 0.40 to 0.75, F 0.20 to 0.65, so that muscle also brings size.
- All shapes are MakeHuman's own targets. Adding them together this way goes beyond its sliders, but nothing is fitted or scaled per section.
- At muscle 0 it is exactly the weight slider.

Body fat targets (M 10/16/22/28/35 %, F 18/24/31/38/45 %) were not solved for: the values are even steps picked by eye. The tape equation read off each mesh is in out/checks.md and runs high for women.

## Pose and skeleton

- Arms: each arm turns about its shoulder joint in the front plane, by the angle times a smooth skin weight. Target 12 deg from vertical, opened up only where the forearm or hand would come within 8 mm of the body. No shape change.
- Mesh: MakeHuman "body" group only (eyes, teeth, tongue, helpers gone), one level of Catmull-Clark.
- 17 joints from MakeHuman's joint helper vertices: pelvis = pelvis, j_belt = spine-4, j_chest = spine-3, neck = neck, head = head,
  shoulder = shoulder, elbow = elbow, wrist = hand, hip = upper-leg, knee = knee, ankle = ankle (l- and r-). Names and parents as in `bodygen/blend_body.py`.
