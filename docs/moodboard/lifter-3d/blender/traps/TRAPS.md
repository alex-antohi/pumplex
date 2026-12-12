# TRAPS: the trapezius as its own part that follows the scapula (lifter_base4)

Mockup work, nothing in the app. Files (all new): `lifter_base4.blend`, `lifter_base4_joints.json`, this folder.
`lifter_base3.blend`, `engine/` are untouched. `traps.html` = BASE3 vs BASE4 in five poses.

## What the part is

`trap_L` and `trap_R`: the top of `torso_chest`, cut out as two closed voxel blocks, parented to `j_chest` like the chest.
In the chest's picture lattice (torso picture col 0 / row 0 = frame 58 / 47):

| | L | R |
|---|---|---|
| columns x | 1 .. 17 (outer wall = the shoulder cap's inner face) | 34 .. 50 |
| rows y | 1 .. 9 (the top of the chest down to the bottom of row 9) | same |
| cut planes | x = 18 / 34 (the neck socket's edge) and the bottom of row 9 | |

World rest coordinates (incl. the +16 length lift): neck-side edge X = -8 (R: +8), shoulder-side edge X = -25 (R: +25), bottom Z = -41, top Z = -32.
`torso_chest` keeps everything else. The drawn detail lines, the normals and the colours of the faces moved with their voxels (each face went to the part its voxel is in);
the cut planes got closing faces on BOTH sides (mid cloth, plain normals): both pieces are closed bodies.
No hidden overlap was needed: the skin weight is 0 on both cut planes (below), so trap and chest move as one there. Rest pose: base4 renders pixel-identical to base3 (0 differing px at 0 / 45 / 90 / 135, LIGHT + DETAILS, engine settings).

## How it is driven (traps/trap_fk.py, plain numpy, no bpy: fk.py can import it)

A trap is a two-bone skinned mesh. Bone 1 = the chest (`fk` part `chest`, matrix M_chest). Bone 2 = the trap's shoulder bone M_trap (below). Per vertex, rest world position p, weight w:

```
s = clip((X - xn) / (xs - xn), 0, 1)            0 at the neck-side edge, 1 at the shoulder-side edge      (xn, xs from the part: -8 / -25, R: 8 / 25)
t = clip((Z - zb) / (zt - zb), 0, 1)            0 at the bottom of the part (the hidden base in the chest), 1 at the top   (zb = -41, zt = -32)
w = s * t
hump = BUNCH * max(elevation, 0) / 6 * 4 s (1 - s) * t        BUNCH = 1.5 px: the middle of the top edge swells toward the ear at the top of a shrug (0 at rest and on the cut planes)
p'  = (1 - w) * M_chest * (p + (0, 0, hump)) + w * M_trap * (p + (0, 0, hump))
```

Normals: n' = normalize(J^-T n), J = the local Jacobian of p -> p' (central differences), so the slope lights correctly when the part is stretched.

The shoulder bone, from the scapula joint values of that side (same as fk.fk's `M[scapula]`, but with a SHARE of the upward rotation):

```
M_trap = M_chest . piv( Ry(UR_SHARE * upward_rotation) about J_scapula, slide = (0, -protraction_retraction, +elevation_depression) )      UR_SHARE = 0.4
```

(`trap_fk.trap_bone(M_chest, side, elevation, protraction, upward_rotation, J_scapula)`; R side uses the mirrored rotation S R S, as fk.py.)
Why a share: the shoulder block turns about the shoulder joint, so its INNER top corner (where the trap ends) dips as the outer end rises. With the full rotation the trap sagged by 3 px
at the arms overhead (a deeper notch than base3 had). With 0.4 it follows the lift and the slide and only part of the turn.

What it does:
- elevation up (shrug): the shoulder end of the trap rises with the cap, the neck end stays: the part gets taller and its top becomes a slope from the neck to the shoulder; the hump bunches the middle toward the ear.
- elevation down: the shoulder end drops: the slope flattens.
- retraction / protraction: the shoulder end slides back / forward (Y), fading out toward the neck and the bottom.
- upward rotation (press): 0.4 of the turn at the shoulder end.

How `fk.py` would drive it (later, not done here): in `fk()` after the scapula matrices, for each side `Mt = trap_bone(M['j_chest'], s, G(sc,'elevation_depression'), G(sc,'protraction_retraction'), G(sc,'upward_rotation'), J[sc])`;
`parts['trap_' + s] = (M['j_chest'], Mt)` (a pair, not one matrix); the renderer deforms the part's rest world vertices with `trap_fk.deform(v, n, params, M_chest, Mt, elevation)`.
The part params are stored on the object (`trap_params` = xn, xs, zb, zt) and in `lifter_base4_joints.json` (`traps`). `checks.py` partmap('base4') needs `trap_L`, `trap_R` added; the chest-in-body checks should use the deformed part.

## Checks (traps/crack_test.py, run over elevation -2 .. 6 x protraction -3 .. 3 x upward rotation -5 .. 60, both sides, 8 turntable angles)

Result (traps + blades, 48 scapula combos x angles 0 / 90 / 180 = 144 views): seam distance trap <-> chest on the cut planes 0.000 px; see-through holes: 12 views / 60 px in base3 AND the same 12 views / 60 px in base4 (both at the neck centre, X 0, Z -46 and -40: the head / neck join at upward rotation 60 or elevation 6 with upward rotation -5), so the trap and blade parts add 0 cracks. Rest pose: 0 differing px at 0 / 45 / 90 / 135. (Edge-parity check: the cut pieces report some 3-face edges where hidden faces sit between two cells of the same piece; nothing visible.)

## Known limits

- The gap between the shoulder block's inner face and the chest side under upward rotation (rows below the trap) is the arm rig's own and was in base3 already. The trap does not cover it.
- The trap is stretched voxel geometry, so the drawn lines on it are stretched with it (up to 1.7 x at the shoulder end at the top of a shrug).
- The render grid snaps the stretched edge to whole pixels (as every other part).

## Shoulder blades and the spine crease (added: blade_L, blade_R)

Seen from the back a squeeze must show the blades sliding toward the spine and the crease deepening. Retraction only moves the shoulders along the view direction, so the back needed parts of its own.
`blade_L` / `blade_R` = the BACK SHELL of the chest (3 voxels deep from the back surface) in lattice columns 7..25 (R: 26..44), rows 10..20 (the lobes of the drawn blades, rows 6.5..17.5, plus the rows below).
Cut like the traps (both sides get closing faces on the cut planes, drawn lines / colours / normals travel with their voxels). The traps own the rows above (1..9); the blades start at row 10, both have weight 0 on that seam.

Static per-vertex attributes on the part (computed in `build_base4.py`, no analytic function needed at run time):
- `blade_w` = wx * wy * wz: wx = sin(pi * |X| / 19) (0 at the spine and at the outer edge, 1 at the middle of the blade), wy = sin(pi * (rows 10..20)), wz = 1 at the back surface falling to 0 at the inner face of the shell (the hidden side).
- `blade_g` = the crease profile: (1 - |X| / 5) * wy * wz (1 on the spine, 0 beyond 5 px).

Drive (traps/trap_fk.py `blade_bone`, `blade_deform`; scapula values of that side; the same values for L and R in a symmetric pose):
```
bone   Mb = M_chest . [ Ry(BLADE_UR * upward_rotation) about the blade centre (|X| 11.5, Z -43.5) , then slide t ]
t      = ( toward the spine: MEDIAL * (-protraction_retraction) , back: -protraction_retraction , up: BLADE_LIFT * elevation )     MEDIAL 1.0, BLADE_LIFT 0.6, BLADE_UR 0.3
c      = clip(-protraction_retraction / 3, -1, 1)       1 = full retraction
p'     = (1 - w) M_chest p + w Mb p   +   (M_chest y axis) * (-(CREASE * c  for c >= 0,  0.5 * CREASE * c  for c < 0)) * g        CREASE 2.5 px
```
Squeeze (retraction 3): each blade slides 3 px toward the spine and 3 px back (so it stands out), and the spine crease is 2.5 px deeper. Spread (protraction 3): the blades slide 3 px apart, the crease flattens to a 1 px bump. Elevation: the blades follow 0.6 of it. Normals of the blades stay as at rest (slide plus a small tilt).
The traps keep following the scapula as above. fk.py hook: the same call as for the traps, `parts['blade_' + s] = (M['j_chest'], Mb, c)`.
