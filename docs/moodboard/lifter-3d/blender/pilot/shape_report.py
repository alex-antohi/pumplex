# pilot/shape_report.py: ROUND 2 step 6 (rules R8-R10) + the numbers for the engine agents. Measures a built body (lifter_base4_<Body>.blend) and writes <dir>/shape_report.json, printing the check results.
# Frame: assembled world frame = the skeleton frame (X right, Y back, face -Y, Z up, cell row r = Z -(r) .. -(r+1)). Voxels = unit cubes; a part's cell set is filled from the faces facing +-X (parity scan along X).
# Checks (limits from SHAPE-RULE.md): R8 volume index vs expected (within 20 %), R9 mirror (L = mirror R) and overlaps (thigh/thigh, shin/shin, arm vs body at rest with the rest abduction), R10 side reads (>= 2 / 3 px), R2 ratios, R1 steepest step.
# Written for the engine agents: rest_abduction_deg, leg centre lines (knee / ankle centres), mass_share per part, part boxes, voxel counts, toe. M04 is reported too (and never fails the build).
# Run: blender -b -P pilot/shape_report.py -- <dir> <body> [variant]
import bpy, sys, os, json, math
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); import shape_rule as SR
a = sys.argv[sys.argv.index('--') + 1:]; D, BODY = a[0], a[1]; VAR = a[2] if len(a) > 2 else 'FLAT'
bpy.ops.wm.open_mainfile(filepath=os.path.join(D, 'lifter_base4_%s.blend' % BODY)); bpy.context.view_layer.update(); O = bpy.data.objects
def fill(ob):
    mw = ob.matrix_world; sc = {}
    for p in ob.data.polygons:
        n = mw.to_3x3() @ p.normal
        if abs(n.x) < 0.5: continue
        c = mw @ p.center; sc.setdefault((int(math.floor(c.y)), int(math.floor(c.z))), []).append(int(round(c.x)))
    S = set(); odd = 0
    for (iy, iz), xs in sc.items():
        xs.sort()
        if len(xs) % 2: odd += 1; xs = xs[:-1]
        for i in range(0, len(xs), 2):
            for x in range(xs[i], xs[i + 1]): S.add((x, iy, iz))
    return S, odd
PARTS = [n for n in O.keys() if O[n].type == 'MESH']
CELLS = {}; ODD = {}
for n in PARTS: CELLS[n], ODD[n] = fill(O[n])
row_of = lambda z: int(math.floor(-z - 1e-6))      # cell z index -> cell row: cell [z, z+1) is row -(z+1)
rowc = lambda iz: -(iz + 1)
BODYP = [n for n in PARTS if n not in ('M04_head', 'shoe_L', 'shoe_R')]
union = set()
for n in BODYP: union |= CELLS[n]
rep = {'body': BODY, 'variant': VAR, 'frame': 'skeleton frame, art px: X right, Y back (face -Y), Z up; cell row r = Z -(r+1) .. -r; leg centres are |X| of the leg centre line', 'parts': {}, 'checks': {}}
# parts: box, voxels, mass share (one density)
tot = sum(len(CELLS[n]) for n in PARTS)
for n in PARTS:
    S = CELLS[n]; xs = [c[0] for c in S]; ys = [c[1] for c in S]; zs = [c[2] for c in S]
    rep['parts'][n] = {'box': {'x': [min(xs), max(xs) + 1], 'y': [min(ys), max(ys) + 1], 'z': [min(zs), max(zs) + 1]}, 'voxels': len(S), 'mass_share': round(len(S) / tot, 5), 'open_scan_rows': ODD[n]}
rep['voxels_total_parts'] = tot; rep['voxels_body_union'] = len(union)
sh = [O['shoe_L'].matrix_world @ v.co for v in O['shoe_L'].data.vertices]
rep['toe'] = {'front_Y': round(min(p.y for p in sh), 2), 'tip_Z': round(min(p.z for p in sh), 2), 'heel_Y': round(max(p.y for p in sh), 2)}
rep['joints'] = {n: [round(t, 3) for t in O[n].matrix_world.translation] for n in O.keys() if n.startswith(('j_', 'hip_', 'shoulder_', 'fore_', 'hand_', 'shin_', 'shoe_'))}
# reach per cell row (front = -min y, back = max y + 1) per part group
def reach(names):
    R = {}
    for n in names:
        for (x, iy, iz) in CELLS[n]:
            r = rowc(iz); f, b = R.get(r, (-99, -99)); R[r] = (max(f, -iy), max(b, iy + 1))
    return R
TRUNK = reach(['torso_chest', 'torso_belly', 'shorts', 'trap_L', 'trap_R', 'blade_L', 'blade_R']); THIGH = reach(['thigh_L']); SHIN = reach(['shin_L'])
def extent(names, r0, r1):
    out = {}
    for n in names:
        for (x, iy, iz) in CELLS[n]:
            r = rowc(iz)
            if r0 <= r <= r1: lo, hi = out.get(r, (999, -999)); out[r] = (min(lo, x), max(hi, x + 1))
    return out
rep['depth_rows'] = {str(r): {'front': TRUNK[r][0], 'back': TRUNK[r][1]} for r in sorted(TRUNK)}
rep['depth_rows_thigh_L'] = {str(r): {'front': THIGH[r][0], 'back': THIGH[r][1]} for r in sorted(THIGH)}
rep['depth_rows_shin_L'] = {str(r): {'front': SHIN[r][0], 'back': SHIN[r][1]} for r in sorted(SHIN)}
# rule numbers (the reference for expected values and the leg centre lines)
shp = SR.shape(BODY, 0.45)
# leg centre lines (engine agents: the knee / ankle X of fat bodies were an estimate): |X| of the centre of the built left leg per row, and the skeleton joint X
def centre_line(nm, rows):
    e = extent([nm], min(rows), max(rows)); return {str(r): round((e[r][0] + e[r][1]) / 2.0, 2) for r in rows if r in e}
rep['leg_centre_x_L'] = {'thigh': centre_line('thigh_L', range(84, 105, 4)), 'shin': centre_line('shin_L', range(105, 129, 4)), 'knee_row_104': centre_line('thigh_L', [104]), 'ankle_row_123': centre_line('shin_L', [123]),
                         'skeleton_knee_x': rep['joints']['shin_L'][0], 'skeleton_ankle_x': rep['joints']['shoe_L'][0]}
# ---- R8 volume
ref_path = os.path.join(os.path.dirname(D), 'M04', 'shape_report.json')
vox_body = len(union) - len(CELLS['M04_head'] & union)
m04v = vox_body if BODY == 'M04' else json.load(open(ref_path))['volume']['voxels_body']
idx = vox_body / float(m04v); exp = shp['volume_expected_index']
rep['volume'] = {'voxels_body': vox_body, 'index_vs_M04': round(idx, 3), 'expected_index': round(exp, 3), 'within_20pct': abs(idx - exp) <= 0.2 * exp, 'note': 'body without head and shoes (union of cells of every part)'}
# ---- R9 mirror + overlaps
mir = lambda S: {(-x - 1, y, z) for (x, y, z) in S}
pairs = [('thigh_L', 'thigh_R'), ('shin_L', 'shin_R'), ('shoe_L', 'shoe_R'), ('upper_L', 'upper_R'), ('fore_L', 'fore_R'), ('hand_L', 'hand_R'), ('shoulder_L', 'shoulder_R'), ('trap_L', 'trap_R'), ('blade_L', 'blade_R')]
mirror = {f'{l}|{r}': len(CELLS[l] ^ mir(CELLS[r])) for l, r in pairs}
for n in ('torso_chest', 'torso_belly', 'shorts'): mirror[n + ' (self)'] = len(CELLS[n] ^ mir(CELLS[n]))
rep['checks']['mirror_diff_cells'] = mirror
rep['checks']['thigh_thigh_shared_cells'] = len(CELLS['thigh_L'] & CELLS['thigh_R']); rep['checks']['shin_shin_shared_cells'] = len(CELLS['shin_L'] & CELLS['shin_R'])
BODYCELLS = set()
for n in ('torso_chest', 'torso_belly', 'trap_L', 'trap_R', 'blade_L', 'blade_R', 'shorts', 'thigh_L', 'thigh_R'): BODYCELLS |= CELLS[n]
piv = O['shoulder_L'].matrix_world.translation
def rotated(S, th):
    c, s = math.cos(math.radians(th)), math.sin(math.radians(th)); out = set()
    for (x, y, z) in S:
        dx = x + 0.5 - piv.x; dz = z + 0.5 - piv.z; out.add((int(math.floor(piv.x + dx * c + dz * s)), y, int(math.floor(piv.z - dx * s + dz * c))))
    return out
def conflicts(S):
    n = 0
    for (x, y, z) in S:
        if (x, y, z) in BODYCELLS or (x - 1, y, z) in BODYCELLS or (x + 1, y, z) in BODYCELLS or (x, y, z - 1) in BODYCELLS or (x, y, z + 1) in BODYCELLS: n += 1
    return n
FH = CELLS['fore_L'] | CELLS['hand_L']; th = 0.0; c0 = conflicts(rotated(FH, 0.0))
while th <= 30.0 and conflicts(rotated(FH, th)) > 0: th += 0.5
rep['rest_abduction_deg'] = th if th <= 30.0 else None; rep['forearm_hand_in_or_touching_body_at_0deg_cells'] = c0
ru = rotated(CELLS['upper_L'], th if th <= 30.0 else 0.0); pen = {}
for (x, y, z) in ru:
    if (x, y, z) in BODYCELLS: pen[(y, z)] = pen.get((y, z), 0) + 1
rep['checks']['upper_arm_max_overlap_px'] = max(pen.values()) if pen else 0
# ---- R10 reads (built voxels)
Tf = lambda r: TRUNK[r][0]; Tb = lambda r: TRUNK[r][1]
mxr = lambda f, a0, a1: max(f(r) for r in range(a0, a1 + 1) if r in TRUNK); mnr = lambda f, a0, a1: min(f(r) for r in range(a0, a1 + 1) if r in TRUNK)
fat = SR.BODIES[BODY][1]; fem = SR.BODIES[BODY][0] == 'F'
Bpeak = max(TRUNK[r][1] for r in range(68, 84) if r in TRUNK)
read = {'chest_over_waist': (mxr(Tf, 42, 50) - mnr(Tf, 59, 65)) if fat < 2 else None, 'belly_over_chest': (mxr(Tf, 55, 66) - Tf(40)) if fat >= 2 and not fem else None, 'belly_over_hips': (mxr(Tf, 55, 66) - Tf(78)) if fat >= 2 else None,
        'glute_over_waist_back': Bpeak - mnr(Tb, 59, 65), 'glute_over_thigh': Bpeak - THIGH[92][1], 'bust_over_underbust': (mxr(Tf, 40, 47) - mnr(Tf, 48, 53)) if fem else None, 'back_hollow': mxr(Tb, 44, 54) - mnr(Tb, 59, 65)}
LIM = {'chest_over_waist': 2, 'belly_over_chest': 2, 'belly_over_hips': 3, 'glute_over_waist_back': 3, 'glute_over_thigh': 2, 'bust_over_underbust': 2, 'back_hollow': 1.5}
rep['checks']['read_px'] = read; rep['checks']['read_limits'] = LIM
# ---- R2 ratios (depth / core width), regions as the doc; R1 steepest step
def ratio_range(names, r0, r1, R):
    e = extent(names, r0, r1); v = [(R[r][0] + R[r][1]) / float(e[r][1] - e[r][0]) for r in e if r in R and e[r][1] > e[r][0]]; return (round(min(v), 2), round(max(v), 2)) if v else None
sho = shp['joints']['sho_row']
RANGE_R = {'chest': (.48, .72), 'waist': (.50, .68), 'hips': (.45, .68), 'thigh': (.78, .95), 'calf': (.85, .98)}
RT = {'chest 43-50': (ratio_range(['torso_chest'], 43, 50, TRUNK), (.48, .72)), 'waist 57-64': (ratio_range(['torso_chest', 'torso_belly'], 57, 64, TRUNK), (.50, .68)), 'hips 72-80': (ratio_range(['shorts'], 72, 80, TRUNK), (.45, .68)),
      'thigh 86-98': (ratio_range(['thigh_L'], 86, 98, THIGH), (.78, .95)), 'knee 102-106': (ratio_range(['thigh_L', 'shin_L'], 102, 106, {r: THIGH.get(r, SHIN.get(r)) for r in range(102, 107)}), (.80, .92)), 'calf 110-117': (ratio_range(['shin_L'], 110, 117, SHIN), (.85, .98))}
def cells_ok(names, r0, r1, R, rg):      # round 3c: whole cells, one cell of room: lo x W - 1 <= D <= hi x W + 1
    e = extent(names, r0, r1); rows = [r for r in e if r in R and e[r][1] > e[r][0]]
    if not rows: return []
    dev = lambda r: max(rg[0] * (e[r][1] - e[r][0]) - (R[r][0] + R[r][1]), (R[r][0] + R[r][1]) - rg[1] * (e[r][1] - e[r][0]), 0.0)      # cells outside the strict range at one row
    Dm = sum(R[r][0] + R[r][1] for r in rows) / float(len(rows)); Wm = sum(e[r][1] - e[r][0] for r in rows) / float(len(rows))
    bad = [r for r in rows if dev(r) > 2.0]      # round 4b T5: a single row may be 2 cells out; the region MEAN gets one cell of room
    if not (rg[0] * Wm - 1 <= Dm <= rg[1] * Wm + 1): bad.append('mean')
    return bad
rep['checks']['limb_ratio_cells_bad_rows'] = {'chest 43-50': cells_ok(['torso_chest'], 43, 50, TRUNK, RANGE_R['chest']), 'waist 57-64': cells_ok(['torso_chest', 'torso_belly'], 57, 64, TRUNK, RANGE_R['waist']), 'hips 72-80': cells_ok(['shorts'], 72, 80, TRUNK, RANGE_R['hips']), 'thigh 86-98': cells_ok(['thigh_L'], 86, 98, THIGH, RANGE_R['thigh']), 'calf 110-117': cells_ok(['shin_L'], 110, 117, SHIN, RANGE_R['calf'])}
rr = lambda tb, a0, a1: [round((tb[y][0] + tb[y][1]) / tb[y][2], 3) for y in range(a0, a1 + 1)]
rep['checks']['rule_rows_ratio'] = {'calf 110-117 (strict .85-.98)': rr(shp['shin'], 110, 117), 'thigh 86-98 (.78-.95)': rr(shp['thigh'], 86, 98)}
rep['checks']['ratio_depth_over_width'] = {k: {'built': v[0], 'range': v[1], 'inside_pm0.05': bool(v[0]) and v[0][0] >= v[1][0] - 0.05 and v[0][1] <= v[1][1] + 0.05} for k, v in RT.items()}
def steepest(R, r0, r1): return max(max(abs(R[r][i] - R[r - 1][i]) for i in (0, 1)) for r in range(r0, r1) if r in R and r - 1 in R)
rep['checks']['steepest_step_px_per_row_built'] = {'torso': steepest(TRUNK, 37, 68), 'shorts': steepest(TRUNK, 69, 83), 'thigh': steepest(THIGH, 85, 104), 'shin': steepest(SHIN, 98, 125)}
# ---- ROUND 3: legs, hips, stance, feet, traps / scapula (step 2, 3, 7, 8 numbers and the engine hand-off)
sk3 = SR.skeleton(BODY); SJ = sk3['joints']; ext_th = extent(['thigh_L'], 74, 130); ext_sh = extent(['shin_L'], 97, 130)
def wid(e, r): return (e[r][1] - e[r][0]) if r in e else None
cx_of = lambda e, r: abs((e[r][0] + e[r][1]) / 2.0)
centre_err = {'hip_row_84': round(cx_of(ext_th, 84) - abs(SJ['hip_L'][0]), 2), 'knee_row_104': round(cx_of(ext_th, 104) - abs(SJ['knee_L'][0]), 2), 'ankle_row_123': round(cx_of(ext_sh, 123) - abs(SJ['ankle_L'][0]), 2)}
Wl = {r: (wid(ext_th, r) if r <= 104 else wid(ext_sh, r)) for r in range(84, 124)}
rise = max(Wl[r] - Wl[r - 1] for r in range(85, 124)); calf_bulge = Wl[113] - (Wl[104] + (Wl[123] - Wl[104]) * 9 / 19.0)
rep['checks']['legs_round3'] = {'centre_minus_skeleton_px': centre_err, 'centre_shift_rule_px': {'hip_row_84': -shp['thigh'][84][3], 'knee_row_104': -shp['thigh'][104][3], 'ankle_row_123': -shp['shin'][123][3]}, 'centre_within_0.5': all(abs(centre_err[k] + sp) <= 0.5 for k, sp in (('hip_row_84', shp['thigh'][84][3]), ('knee_row_104', shp['thigh'][104][3]), ('ankle_row_123', shp['shin'][123][3]))), 'width_rows_84_96_104_113_123': [Wl[r] for r in (84, 96, 104, 113, 123)], 'max_width_rise_px_going_down': rise, 'calf_bulge_px': round(calf_bulge, 2)}
shr = extent(['shorts'], 66, 86); sleeve = {r: ext_th[r][1] for r in ext_th}
outside = {r: max(0, max(abs(ext_th[r][0]), abs(ext_th[r][1] - 0)) - max(abs(shr[r][0]), abs(shr[r][1]))) for r in range(74, 85) if r in ext_th and r in shr}
steps = [max(abs(shr[r][1] - shr[r - 1][1]), abs(shr[r][0] - shr[r - 1][0])) for r in range(69, 83) if r in shr and r - 1 in shr]
full74 = [shr[r] for r in range(74, 84) if r in shr]
rep['checks']['hips_round3'] = {'thigh_outside_shorts_px_rows_74_84': outside, 'shorts_half_width_row_67_to_83': {str(r): [shr[r][0], shr[r][1]] for r in range(67, 84) if r in shr}, 'max_width_step_px_per_row_per_side': max(steps) if steps else None, 'full_width_from_row_74': bool(full74) and all(f == full74[0] for f in full74[:8]), 'rule_hips': shp.get('hips')}
hipX = abs(SJ['hip_L'][0]); ankX = abs(SJ['ankle_L'][0])
fe = {}
for s in 'LR':
    sc = CELLS['shoe_' + s]; xs = [c[0] for c in sc]; ys = [c[1] for c in sc]; zs = [c[2] for c in sc]; zb = max(zs); sole = [c for c in sc if c[2] == zb]
    fe[s] = {'ankle': [round(t, 3) for t in sk3['joints']['ankle_' + s]], 'shoe_box': {'x': [min(xs), max(xs) + 1], 'y': [min(ys), max(ys) + 1], 'z': [min(zs), max(zs) + 1]}, 'sole_centre': [round(sum(c[0] + 0.5 for c in sole) / len(sole), 2), round(sum(c[1] + 0.5 for c in sole) / len(sole), 2)]}
fe['stance_px'] = round(2 * ankX, 3); fe['stance_over_hip'] = round(ankX / hipX, 4); fe['skeleton_ankle_x'] = round(ankX, 3); fe['skeleton_hip_x'] = round(hipX, 3)
rep['feet'] = fe
jj = {}
jp = os.path.join(D, 'lifter_base4_%s_joints.json' % BODY)
if os.path.exists(jp): jj = json.load(open(jp))
traps = {'params_xn_xs_zb_zt': {s: list(O['trap_' + s]['trap_params']) for s in 'LR' if 'trap_' + s in O}, 'J_scapula': {s: sk3['joints']['scapula_' + s] for s in 'LR'}, 'blade_centre_abs_x_y_z': jj.get('blades', {}).get('centre', [11.5, 0.0, -43.5]), 'blade_lattice': jj.get('blades', {}).get('lattice'), 'trap_lattice': jj.get('traps', {}).get('lattice')}
rep['traps'] = traps
cr = os.path.join(D, 'crack_report.json')
if os.path.exists(cr): rep['crack_round3'] = json.load(open(cr))
# ---- ROUND 4: glute checks (per body) and the leg extents for the female / male comparison (pilot/r4_summary.py)
back = {r: (TRUNK[r][1] if r <= 83 else max(TRUNK.get(r, (0, 0))[1], THIGH.get(r, (0, 0))[1])) for r in range(60, 91) if r in TRUNK or r in THIGH}
pk = max(back[r] for r in range(68, 84)); pk_rows = [r for r in range(68, 84) if back[r] == pk]
hip_depth = max(TRUNK[r][0] + TRUNK[r][1] for r in range(72, 81)); waist_back = TRUNK[62][1]
chord_b = lambda r: back[68] + (back[86] - back[68]) * (r - 68) / 18.0
bulge_chord = max(back[r] - chord_b(r) for r in range(69, 86))
bl65 = lambda r: back[65] + (back[90] - back[65]) * (r - 65) / 25.0; bulge_base = max(back[r] - bl65(r) for r in range(66, 90))
stp = [round(back[r] - back[r - 1], 3) for r in range(69, 87)]; run = best = 1
for i in range(1, len(stp)):
    run = run + 1 if stp[i] == stp[i - 1] and stp[i] != 0 else 1; best = max(best, run)
rep['checks']['glute_round4'] = {'peak_px': pk, 'peak_rows': [pk_rows[0], pk_rows[-1]], 'peak_row_centre': (pk_rows[0] + pk_rows[-1]) / 2.0, 'waist_back_row62': waist_back, 'relief_px': pk - waist_back, 'hip_depth': hip_depth, 'relief_over_depth': round((pk - waist_back) / float(hip_depth), 3),
                                'bulge_over_chord_68_86_px': round(bulge_chord, 2), 'bulge_over_base_65_90_px': round(bulge_base, 2), 'ledge_rule_px': round(shp['under_glute']['ledge'], 2), 'longest_equal_step_run_rows': best, 'ledge_px': pk - back[84], 'back_reach_rows_68_90': {str(r): back[r] for r in range(68, 91) if r in back}}
# ---- ROUND 4c: the replaced glute tests. Rule rows: second difference of the back reach rows 62..90 <= 0.35 (not at the waist crease row 65), the largest one-row drop on rows 78..90 <= 1.0. Built cells: the run of equal 1-steps <= max(4, relief - 2), no 2-step, at least 2 zero steps at the peak, the largest one-row drop <= 1 cell
rb = {y: (shp['torso'][y][1] if y < 68 else (shp['shorts'][y][1] if y < 84 else shp['thigh'][y][1])) for y in range(62, 91)}
rule_d2 = max(abs(rb[y - 1] + rb[y + 1] - 2 * rb[y]) for y in range(63, 90) if y != 65); rule_drop = max(rb[y - 1] - rb[y] for y in range(79, 91))
stc = [back[r] - back[r - 1] for r in range(69, 91) if r in back and r - 1 in back]; run1 = best1 = 0
for s_ in stc:
    run1 = run1 + 1 if s_ == 1 else 0; best1 = max(best1, run1)
zero_at_peak = sum(1 for r in range(pk_rows[0] + 1, pk_rows[-1] + 1) if r in back and r - 1 in back and back[r] == back[r - 1])
cell_drop = max(back[r - 1] - back[r] for r in range(79, 91) if r in back and r - 1 in back)
rep['checks']['glute_round4c'] = {'rule_second_diff_max': round(rule_d2, 3), 'ok_rule_d2': rule_d2 <= 0.35 + 1e-6, 'rule_drop_78_90': round(rule_drop, 3), 'ok_rule_drop': rule_drop <= 1.0 + 1e-6, 'cell_run_of_1_steps': best1, 'cell_run_limit': max(4, (pk - waist_back) - 2), 'ok_cell_run': best1 <= max(4, (pk - waist_back) - 2),
                                  'cell_has_2step': any(abs(s_) >= 2 for s_ in stc), 'ok_no_2step': not any(abs(s_) >= 2 for s_ in stc), 'cell_zero_steps_at_peak': zero_at_peak, 'ok_zero_steps': zero_at_peak >= 2, 'cell_drop_78_90': cell_drop, 'ok_cell_drop': cell_drop <= 1, 'g3': shp['glute'].get('g3') if BODY != 'M04' else None}
cb = lambda a, b_, c_: b_ - (a + (c_ - a) * 9 / 19.0)
rep['checks']['legs_round4b'] = {'knee_built_minus_rule_cells': Wl[104] - shp['thigh'][104][2], 'ankle_built_minus_rule_cells': Wl[123] - shp['shin'][123][2], 'calf_bulge_rule_px': round(cb(shp['shin'][104][2], shp['shin'][113][2], shp['shin'][123][2]), 3), 'calf_bulge_built_px': rep['checks']['legs_round3']['calf_bulge_px']}
rep['leg_extent_L'] = {'thigh': {str(r): [ext_th[r][0], ext_th[r][1]] for r in ext_th}, 'shin': {str(r): [ext_sh[r][0], ext_sh[r][1]] for r in ext_sh}}
# ---- verdicts
res = {}
res['R8'] = rep['volume']['within_20pct']
res['R9_mirror'] = all(v == 0 for v in mirror.values()); res['R9_legs_apart'] = rep['checks']['thigh_thigh_shared_cells'] == 0 and rep['checks']['shin_shin_shared_cells'] == 0
res['R9_arms_clear'] = rep['rest_abduction_deg'] is not None and rep['checks']['upper_arm_max_overlap_px'] <= 3
res['R10'] = all(v is None or v >= LIM[k] for k, v in read.items())
L3 = rep['checks']['legs_round3']; H3 = rep['checks']['hips_round3']; cr_ = rep['checks']['ratio_depth_over_width']['calf 110-117']['built']
res['R3_legs_centre_on_skeleton'] = L3['centre_within_0.5']; res['R3_legs_calf_bulge'] = L3['calf_bulge_px'] <= (1.9 if BODY in ('M04', 'F04') else 1.0)
res['R3_hips_thigh_inside_shorts'] = all(v == 0 for v in H3['thigh_outside_shorts_px_rows_74_84'].values()); res['R3_hips_steps_le_2'] = H3['max_width_step_px_per_row_per_side'] is not None and H3['max_width_step_px_per_row_per_side'] <= 2
res['R3_limb_ratio_cells'] = all(not v for v in rep['checks']['limb_ratio_cells_bad_rows'].values()); res['R3_calf_rule_rows_strict'] = all(.85 <= x <= .98 for x in rep['checks']['rule_rows_ratio']['calf 110-117 (strict .85-.98)'])
res['R3_stance'] = abs(rep['feet']['stance_px'] - 2 * abs(SR.skeleton(BODY)['joints']['ankle_L'][0])) < 0.01 and abs(rep['feet']['L']['sole_centre'][0] + rep['feet']['skeleton_ankle_x']) < 1.0
rep['verdict'] = res; rep['verdict_all_pass'] = all(res.values())
json.dump(rep, open(os.path.join(D, 'shape_report.json'), 'w'), indent=1)
print('STEP6R2 %s: volume index %.2f (expected %.2f) %s | abduction %s deg (in body at 0: %d cells), upper overlap %d px | mirror diff %s | thigh shared %d shin shared %d | reads %s | steepest %s | %s' % (BODY, idx, exp, 'ok' if res['R8'] else 'OUT', rep['rest_abduction_deg'], c0, rep['checks']['upper_arm_max_overlap_px'], {k: v for k, v in mirror.items() if v}, rep['checks']['thigh_thigh_shared_cells'], rep['checks']['shin_shin_shared_cells'], {k: v for k, v in read.items() if v is not None}, rep['checks']['steepest_step_px_per_row_built'], 'ALL PASS' if rep['verdict_all_pass'] else 'FAIL ' + str([k for k, v in res.items() if not v])))
print('STEP6R2 ratios', BODY, {k: (v['built'], v['inside_pm0.05']) for k, v in rep['checks']['ratio_depth_over_width'].items()})
print('STEP8R3 %s: legs %s | hips %s | feet stance %s over hip %s | verdict %s' % (BODY, rep['checks']['legs_round3'], {k: v for k, v in rep['checks']['hips_round3'].items() if k != 'shorts_half_width_row_67_to_83'}, rep['feet']['stance_px'], rep['feet']['stance_over_hip'], {k: v for k, v in res.items() if k.startswith('R3') or k == 'R8'}))
