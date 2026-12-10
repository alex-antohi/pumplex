# Lifter in 3D, "Minecraft style": analysis

Date: 9 Dec 2026. Analysis only. No app code, no commit, nothing in `assets/` or `lib/` touched.
Files read: `assets/body/parts-new/parts.png` + `parts.json`, `assets/body/anim/*`, `shaders/palette.frag`, `MOVES-PLAN.md`, `NEW-PLAN.md`.

## 1. The answer, first

**Yes, it can be done. Do it as a tool that makes frames, not as 3D in the app.**

- **The model**: each body part becomes a **box with the drawn part on its front** (the part's own outline pushed back into depth). This is "Minecraft style", but the box keeps the drawn shape, so it is not a plain brick.
- **The picture**: the tool looks straight at the model (no perspective), one art pixel at a time, and writes **palette codes** (group, shade), never colours. The app's shader colours it as today. Skins, hair and outfits keep working.
- **The animation**: the tool makes the 8 frames per move per body **on the PC**. The app plays them exactly as today (`arms_N.png`, same player, same size on disk).
- **Use it only where 2D turning can't do the move.** Keep today's 2D moves (curl, press, raise, shrug, upright row, hammer) as they are. 3D is the tool for: front raise, arm twist in a flex, later legs and a turned body.
- **Python is not on this PC.** `python` and `py` are not installed (only the Windows Store stub answers). numpy and Pillow are therefore not there either. Blender is not installed. Node 22 is, and all art tools are node with no packages. **So: write it in node, in the same style as `lifter_moves.mjs`.** Nothing to install. Python would do the same job and give no better picture (see 4).
- **A proof exists** (made for this analysis, 15 minutes, node, throwaway): `M04` and `F22`, straight arm, front raise toward the viewer, 8 frames. See `proof_M04_preview.png`, `proof_F22_preview.png` in this folder; the script is `proof3d.mjs`. Result: only codes the rest arm already has (0 new), 0 skin pixels open to empty space, each arm one piece, 3 seconds per body. Its weak spots are real and listed in 5.

## 2. What "Minecraft style" can mean here

| | what it is | 50 body shapes | palette codes | look | verdict |
|---|---|---|---|---|---|
| **(a) plain box per part** | a brick per part, the art stretched over 6 faces, like a Minecraft skin | bad: a brick has no shape; thin and fat bodies need the outline, which a brick throws away | fine | not ours: the drawn curves (shoulder, forearm taper, hand) go | no |
| **(b) every art px a cube, depth guessed** | the sprite pushed back into depth, pixel by pixel | good: made by rule from `parts.png`, all 50 at once | fine: every cube keeps its code | at rest it is the drawn art, pixel for pixel | **yes, with (c)** |
| **(c) "shaped box": (b) with one depth per part** | the part's outline is the front; one flat depth per part (arm: 0.7 x its width), flat sides | good: one number per part kind, measured per body | fine | boxy from the side, which fits the NEW boxy bodies (D207-D209) | **recommended** |
| (d) rounded parts (tubes, ellipses) | depth follows a curve across the part | good | fine | smoother, but needs real lighting to read, and that fights the drawn shading | later, only if (c) looks too flat |
| (e) a real 3D model made in Blender | someone models the lifter | bad: 50 shapes by hand, or sliders that will not match the drawn bodies | hard: textures must be code maps, no filtering anywhere | a different character | no |

Why (c) fits a front-facing lifter: the front face **is** today's art. Nobody has to draw or model anything for the front. Only the faces we never drew (sides, top, the end of the fist, the back) need a rule.

## 3. Keeping the pixel art

**How the picture is made** (this is what the proof does):

1. Each part is a block of small cubes: x, y from the art, z from the part's depth. Each cube holds a code (group, shade column), not a colour.
2. Turn the block about its pivot (the pivots of `parts.json`, plus a depth for each pivot).
3. For each pixel of the 168 x 144 frame cell, go straight into the screen and take the first cube hit. No perspective, no smoothing, no mixing. One pixel = one code.
4. Draw the ink again: 1 px round the outside, as `lifter_moves.mjs` does after a turn. Plus an ink line where one part lies in front of another (a jump in depth).
5. Write red = group, green = column, as today.

**Shading**: no real lighting. A lit 3D picture would need colours between the palette columns, and those don't exist.
- A front face keeps the drawn shades (the drawn light from the upper left stays).
- A face that was never drawn gets the nearest drawn code, moved **one column lighter or darker** by where it faces (up = lighter, down = darker). Skin has 5 columns (0-4), so there is room for one step each way, not more.
- Shifts are small whole steps. As with `relight` today, never a sudden swap.

**The checks** (V-1 .. V-7 of `MOVES-PLAN.md`):

| check | 3D frames |
|---|---|
| V-2 no holes | passes by construction: the block is solid, every pixel hits a cube or nothing. Proof: 0 open skin px in all 16 frames. |
| V-3 no stray pixels, one piece | passed in the proof. Small bits can appear at steep angles (a 1 px sliver of a side face); the same clean-up as today removes them. |
| V-6 only known codes | passes: codes are copied or moved inside the same group's ramp. Proof: 0 new codes. Same bytes on every run (plain arithmetic, no graphics card). |
| V-4 symmetric | passes: the right arm is the mirror of the left. |
| V-1 frame 0 = the rest picture | **only if frame 0 is copied from the art, not rendered.** Rendered, the proof's frame 0 differs by 12 px (`M04`) and 52 px (`F22`) from the rest arm, because the fresh outline is not the drawn outline. Rule: 0 degrees = the drawn part, always. |
| V-5 steady (pixel count changes at most 12 % a frame) | **fails as written**, and must: an arm coming toward the viewer really gets shorter. Proof: 917 px down to 303 px. This check needs its own numbers for 3D moves. |
| closed outline | passes for the outside. Inner lines (arm in front of chest) come from the depth jump; this is new and must be looked at. |

## 4. Animating: where and with what

**Offline frames, as today. Not live 3D on the phone.** The owner's earlier reasons all still hold, and 3D adds more:
- palette codes can't be blended, so a normal 3D engine (filtering, lighting, anti-aliasing) is the wrong tool;
- Flutter has no ready 3D for this; it would be a second renderer to write, test and keep fast on the phone;
- frames can be checked and looked at before they ship; live 3D can't;
- cost on disk stays as today: about 0.2-0.3 MB per move for 50 bodies.
- **When live would make sense**: only if the lifter must turn freely under the finger (a spinning character viewer), or the number of moves grows past about 100 (25 MB+). Neither is planned.

**The stack:**

| stack | install | control of each pixel | same result every run | verdict |
|---|---|---|---|---|
| **node, own small renderer** (what the proof is) | nothing: node 22 is here, `tools/moodboard/png.mjs` reads and writes PNG | full: we write the rule for every pixel | yes, byte for byte | **recommended** |
| Python + numpy + Pillow, own renderer | Python (about 30 MB) + 2 packages (about 30 MB). None is on the PC. | full, same as node | yes | fine, but a second language beside 14 node art tools, and no gain. Would be faster per frame; node already takes 3 s per body. |
| Python + moderngl / pyrender | Python + OpenGL packages + a graphics driver | weak: the graphics card decides edge pixels; must switch off every filter; codes in textures are fragile | no: can differ between cards and drivers | no |
| Blender + its Python | about 350 MB, a big program to learn | weak for our need: made for lit, smooth pictures; getting exact codes out takes many switches | mostly | no. Only worth it if someone wants to pose by hand in a 3D window. |

The renderer is small: the proof is 90 lines. The work is in the rules (depths, joints, shading, checks), not in the 3D maths.

## 5. What it buys, what it costs

**Buys** (moves 2D turning can't do):
- front raise: the arm comes toward the viewer (the proof);
- arm twist: the forearm turns in a flex, palm in or out;
- curl seen properly: today's curl squashes the forearm's rows by a rule; 3D gives the same from one model, and the hammer/tuck variants become angles, not new code;
- later: legs (squat, lunge, the knee coming forward), a body turned a little (3/4 view), seated and lying moves (bench press, rows).

**Costs:**

| thing | how it becomes 3D | effort / risk |
|---|---|---|
| the 50 bodies | by rule from `parts.png`: depth per part kind as a share of its width. No hand work per body. | low for arms. Torso and belly depth must follow fat and muscle: medium. |
| pivots in depth | `parts.json` gets a z per pivot (0 = middle for arms) | low |
| faces nobody drew: sides, top of the shoulder, end of the fist, **the back** | by rule (nearest drawn code, one shade step). The back of the head, hair from behind, a back view of the torso: **must be drawn**, no rule makes them. | arms: low. Turned body or back view: high, real drawing work x 50 bodies + all hair styles. |
| head, hair, beards | stay 2D layers, as today, while the head faces front. For a turned head they need side art. | none for front-facing moves; high for a turned body |
| outfits | 4 outfits as layers. On arms: 0 outfit px lie on shown arm px today, so arm moves are free. On torso and legs the outfit must go onto the same blocks (same rule, it is the same cell format). | none for arms; medium for legs and torso |
| the moves themselves | a move = angles per frame for each joint, now 3 angles per joint instead of 1 | low, same table style as `lifter_moves_data.mjs` |

**The risk to the look** (seen in the proof, not guessed):
1. **A foreshortened arm loses its drawing.** At 60-88 degrees the arm is a short block; the drawn muscle lines are gone because few rows are left. At 88 degrees the arm is a square fist-sized stub. It reads as "arm toward me", but it is plain.
2. **"One shade lighter" washes the arm out.** In frames 2-3 of the proof the whole front face went to the lightest column and the drawn shading vanished. The shade rule needs care (shift only the middle columns, keep the dark edge).
3. **The end of the fist is a flat patch** of the hand's last row. A front raise ends looking at the fist; it needs a small drawn "fist from the front" (one per hand size, a few sizes in all), not a rule.
4. **Hand-fixed 2D moves stay better where they work.** The curl, press and raise were tuned with the owner's marks. 3D versions of them would look different and lose those fixes. So: don't replace them.
5. Big 3/4 turns of the whole body would show how little the model knows (flat sides, no back). Small turns (10-20 degrees) are safe; a real 3/4 view is a drawing job.

## 6. Step plan

One step at a time; each ends at a stop where the owner looks. Efforts are for one worker with the plan in hand.

| step | what | done when | effort |
|---|---|---|---|
| **3D-1 proof on the moves page** | `tools/art/lifter_3d.mjs` (node): `M04` and `F44`, arms only, **front raise**, 8 frames, written as `arms_N.png` + json in the format of `assets/body/anim/raise/` but into `docs/moodboard/lifter-3d/` only. Frame 0 = the drawn arm. The shade rule fixed (risk 2), a drawn fist end (risk 3). Shown on `moves.html` beside today's lateral raise, with all looks (skins, outfits, hair). Checks V-2, V-3, V-4, V-6 as today, V-5 with new numbers. | the owner looks at 2 bodies and says go or stop | **about half a day** (the renderer exists as `proof3d.mjs`; the work is the rules, the page and the checks) |
| 3D-2 elbow and twist | two joints (shoulder, elbow), 3 angles each; the flex with a turning forearm, `M04` + `F44`, variants on the page with switches | the owner picks a variant | 1 day |
| 3D-3 all 50 | run on all 50, the all-50 page, the wonky list | checks pass on 50, owner OK (then app + phone, as for the other moves) | half a day + fixes |
| 3D-4 app | nothing new if the frame format is the same: the move is added to the player's list like the others | phone check | 1-2 hours per move |
| 3D-5 legs | depth for thigh, shin, shoe, shorts; outfits on the blocks; a squat on 2 bodies | owner looks | 2-3 days; outfits are the hard part |
| 3D-6 torso turn, seated, lying | needs side and back art; plan only after 3D-5 | | open, drawing work |

**Stop rule for 3D-1**: if the owner finds the front raise uglier than a simple 2D trick (the arm drawn shorter with a hand-drawn fist), stop there. The cost so far is half a day, and no app file has changed.

## 7. About the proof files in this folder

- `proof3d.mjs`: the throwaway script (run: `node docs/moodboard/lifter-3d/proof3d.mjs M04`, writes into the current folder). Reads `parts.png`, `parts.json`, `palette.png`; writes nothing else.
- `proof_M04_preview.png`, `proof_F22_preview.png`: 6 of the 8 frames (0, 30, 45, 60, 72, 88 degrees), coloured with the first skin row, 3x. No outfit, no hair, no dumbbells.
- `proof_M04_index.png`: the 8 frames as palette codes (red = group, green = column), the app's format.
- Not done in the proof: elbow, shoulder cap, hidden closing pixels, outfits, hair, gear, the shade fix, the fist end. Frame 0 is rendered, not copied (so it differs from the rest arm by 12 px).
