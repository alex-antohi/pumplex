# engine/skeleton.py: STEP 0.1 of the lift engine (ENGINE-PROPOSAL.md section 5). Mockup / tools only: reads the repo, writes only into engine/.
# Run: blender -b -P engine/skeleton.py        (Blender's Python has numpy; no system Python)
# Writes: engine/joints.json (the joint model, section 2a), engine/skeletons/<body>.json (50 bodies), engine/skeletons_table.md. Prints the checks.
# Coordinates = lifter_base3_joints.json: X right (the L side is -X), Y toward the back (the face looks to -Y), Z up, art px (1 px = 1 voxel).
#   cell x -> X = x - 52 (body axis x = 52).  cell y -> Z = -y for the upper body (the +16 length lift cancels the old -16 frame offset); the legs hang 16 px lower (L16).
# M04 is read from lifter_base3_joints.json + lifter_base3.blend (the final base). The other 49 are derived from assets/body/parts-new/parts.json (+ parts.png)
# with M04's rules; the same rules are also run on M04 and compared with its base file (printed as RULE CHECK).
import bpy, bmesh, json, os, math
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__)); BLD = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
WT = os.path.abspath(os.path.join(BLD, '..', '..', '..', '..'))            # repo / worktree root
PARTS_JSON = os.path.join(WT, 'assets', 'body', 'parts-new', 'parts.json'); PARTS_PNG = os.path.join(WT, 'assets', 'body', 'parts-new', 'parts.png')
AX = 52.0
# ---- M04's build rules as constants (make_arms.py --upper=4 --fore=2, make_legs2.py variant C, make_torso.py --split B --cut 25, make_lifter.py --length=16) ----
LEN = 16; EXT = round(LEN * 0.55); EXS = LEN - EXT                # legs L16: thigh +9 slices, shin +7, shoe shifted down 16
UPPER, FORE = 4, 2                                                # arms U4_F2: 4 slices into the upper arm, 2 into the forearm = the "+4 px" rule (+6 px wrist to shoulder... see notes)
CAP_ROWS = 14                                                     # make_arms CAP_END - 33: the shoulder cap rows (47 - 33)
HIP_C = 1.965625                                                  # legs C: the legs sit 2 px further out per side; M04 measured -12.465625 against the drawn thigh centre -10.5
KNEE_DX, ANKLE_DX, TOE_DX = -0.7927083333333336, 0.465625, -0.459375   # M04 legs C, L leg: knee / ankle / toe X minus hip X; scaled by thigh width / 23 on other bodies (est.)
TOE_Y = -20.5; M04_THIGH_W = 23.0; M04_SHOE_W = 26.0; SPINE_Y = 3.0
DEPTH = dict(head=0.8, torso=0.5, shorts=0.5, upper=0.7, fore=0.7, hand=0.7, cap=0.7, thigh=0.75, shin=0.75, shoe=1.0)   # lifter3d.mjs: box depth = share of the drawn width
NECK_ROWS = 6                                                     # head part = head (hair top .. chin) + 6 neck rows: head_px = h - 6 (M04: 31 - 6 = 25 = proportions.json head_px)
MIRROR_TOL = 0.5

BASE3 = json.load(open(os.path.join(BLD, 'lifter_base3_joints.json')))
PROP = json.load(open(os.path.join(BLD, 'proportions.json')))
J = json.load(open(PARTS_JSON))
PARTS = ('head', 'torso', 'shorts', 'upperL', 'upperR', 'foreL', 'foreR', 'handL', 'handR', 'thighL', 'thighR', 'shinL', 'shinR', 'shoeL', 'shoeR')

# parts.png -> numpy first (open_mainfile below resets bpy.data)
_img = bpy.data.images.load(PARTS_PNG); _w, _h = _img.size
ATLAS = (np.flipud(np.array(_img.pixels[:], dtype=np.float32).reshape(_h, _w, 4)) * 255 + 0.5).astype(np.int32); bpy.data.images.remove(_img)

# ================= M04 measured from lifter_base3.blend: voxels (mesh volume, cubes of 1) and world boxes =================
MESH_OF = {'head': 'M04_head', 'chest': 'torso_chest', 'belly': 'torso_belly', 'pelvis': 'shorts', 'shoulder_cap': 'shoulder_L', 'upper_arm': 'upper_L', 'forearm': 'fore_L',
           'hand': 'hand_L', 'thigh': 'thigh_L', 'shin': 'shin_L', 'shoe': 'shoe_L'}
M04_MEAS = {}; M04_EMPTIES = {}
bpy.ops.wm.open_mainfile(filepath=os.path.join(BLD, 'lifter_base3.blend'))
for _part, _nm in MESH_OF.items():
    _o = bpy.data.objects[_nm]; _bm = bmesh.new(); _bm.from_mesh(_o.data); _vol = _bm.calc_volume(signed=True); _bm.free()
    _p = np.array([tuple(_o.matrix_world @ v.co) for v in _o.data.vertices])
    M04_MEAS[_part] = {'voxels': int(round(abs(_vol))), 'box': {a: [float(_p[:, i].min()), float(_p[:, i].max())] for i, a in enumerate('xyz')}}
for _o in bpy.data.objects:
    if _o.type == 'EMPTY': M04_EMPTIES[_o.name] = [float(c) for c in _o.matrix_world.translation]

# ================= 2D part data helpers =================
def part(b, pid): return next(q for q in b['parts'] if q['id'] == pid)
def tex(p): r = p['rect']; return ATLAS[r['y']:r['y'] + r['h'], r['x']:r['x'] + r['w']]
def rows_px(p): return [int((row[:, 3] > 0).sum()) for row in tex(p)]
def row_centre(p, y_abs):                                          # centre x (cell) of the drawn pixels of a part on cell row y_abs
    y = y_abs - p['y0']; xs = np.where(tex(p)[y][:, 3] > 0)[0]
    return p['x0'] + (xs.min() + xs.max() + 1) / 2.0

def torso_cut(b):
    """ANSWERS-TORSO 2b: the cut is the top of the narrowest band below the chest; a drawn level line within 2 rows -> cut right under it;
    no narrow band (big bellies) -> 2/3 of the torso height. Returns (last chest row, torso-local; text; flags; drawn line rows)."""
    p = part(b, 'torso'); t = tex(p); h = p['h']; flags = []
    wid = [int((r[:, 3] > 0).sum()) for r in t]
    c13 = [int(((r[:, 3] > 0) & (r[:, 0] * 256 + r[:, 1] == 13)).sum()) for r in t]            # code 13 = the line colour of the abs / vest / hem lines
    lines = [y for y in range(4, h - 8) if wid[y] > 0 and c13[y] >= 0.5 * wid[y]]
    start, hi = int(h / 3), h - 3                                       # search below the chest, above belt + outline row
    wmin = min(wid[start:hi + 1]); top = next(y for y in range(start, hi + 1) if wid[y] == wmin); chest_w = max(wid[3:start + 1]); fall = int(2 * h / 3)
    c0 = top - 1; how = 'band top row %d (width %d, chest %d)' % (top, wmin, chest_w)
    if wmin > chest_w - 4: c0 = fall; how = 'no narrow band (min %d, chest %d): 2/3 rule' % (wmin, chest_w); flags.append('cut: no narrow band, 2/3 rule')
    elif not (0.4 * h <= c0 + 1 <= 0.8 * h): c0 = fall; how = 'band top %d outside 40-80%% of the torso: 2/3 rule' % top; flags.append('cut: band outside 40-80%, 2/3 rule')
    near = [y for y in lines if abs(y - c0) <= 2]
    if near:
        y = min(near, key=lambda v: (abs(v - c0), v)); how += '; drawn line row %d within 2: cut under it' % y
        if y != c0: flags.append('cut: moved %+d to sit under the drawn line' % (y - c0))
        c0 = y
    return c0, how, flags, lines

# ================= the rules: one body -> its L-side joints (the R side is the mirror) =================
def derive(bid):
    b = J['bodies'][bid]; P = {k: part(b, k) for k in PARTS}; flags = []
    asym = 0.0
    for k in ('upper', 'fore', 'hand', 'thigh', 'shin', 'shoe'):
        L, R = P[k + 'L'], P[k + 'R']
        asym = max(asym, abs(L['pivot'][0] + R['pivot'][0] - (2 * AX - 1.0)), abs(L['pivot'][1] - R['pivot'][1]), abs(L['w'] - R['w']))
    if asym > MIRROR_TOL: flags.append('drawn art L/R differ by %.1f px: right side taken as the mirror of the left' % asym)
    t = P['torso']; cut, cut_how, cf, lines = torso_cut(b); flags += cf
    sho_y = P['upperL']['pivot'][1]
    shx = P['upperL']['pivot'][0] + 0.5 - AX; elx = P['foreL']['pivot'][0] + 0.5 - AX; wrx = P['handL']['pivot'][0] + 0.5 - AX
    hand_end = P['handL']['y0'] + P['handL']['h'] + 1                  # M04: 73 + 13 + 1 = 87 = make_arms END
    th = P['thighL']; so = P['shoeL']; sc = th['w'] / M04_THIGH_W
    hip_x = -((AX - row_centre(th, th['pivot'][1] - 1)) + HIP_C)       # drawn thigh centre on the hip row, then legs C: 2 px further out (M04: row 84, centre 41.5 -> -12.47)
    hip_z = -(th['pivot'][1] + 0.5)
    j = {'pelvis': [0.0, 0.0, hip_z], 'j_belt': [0.0, SPINE_Y, -(t['pivot'][1] + 0.5)], 'j_chest': [0.0, SPINE_Y, -float(t['y0'] + cut + 1)],
         'neck': [0.0, 0.5, -float(t['y0'] + 3)], 'arms_root': [0.0, 0.0, -(sho_y + 0.5)],
         'shoulder_L': [shx, 0.0, -float(sho_y)], 'elbow_L': [elx, 0.0, -float(P['foreL']['pivot'][1] + UPPER)], 'wrist_L': [wrx, 0.0, -float(P['handL']['pivot'][1] + UPPER + FORE)],
         'hip_L': [hip_x, 0.0, hip_z], 'knee_L': [hip_x + KNEE_DX * sc + (1.4 * sc if bid[0] == 'F' else 0.0), 0.0, -(P['shinL']['pivot'][1] + 0.5 + EXT)], 'ankle_L': [hip_x + ANKLE_DX * sc, 0.0, -(so['pivot'][1] + 0.5 + LEN)]}
    lm = {'toe_L': [hip_x + TOE_DX * sc, TOE_Y, -float(so['y0'] + so['h'] + LEN - 1)], 'fingertip_L': [wrx, 0.0, -float(hand_end + UPPER + FORE - 2)],
          'head_top': [0.0, 0.5, -float(P['head']['y0'] + 1)]}
    return dict(b=b, P=P, j=j, lm=lm, cut=cut, cut_how=cut_how, lines=lines, flags=flags, asym=asym)

# ================= weights (voxels) and boxes =================
def est_voxels(P, cut):
    """Estimated voxels of each part from the 2D art: drawn pixels x the lifter3d depth share x drawn width, stretched by the L16 / U4_F2 slices. Calibrated on M04 below."""
    t = P['torso']; rp = rows_px(t); tw = t['w']
    f = lambda p, k, extra=0: px_of(p) * DEPTH[k] * p['w'] * (p['h'] + extra) / p['h']
    px_of = lambda p: sum(rows_px(p))
    return {'head': f(P['head'], 'head'), 'chest': sum(rp[:cut + 1]) * DEPTH['torso'] * tw, 'belly': sum(rp[cut + 1:]) * DEPTH['torso'] * tw, 'pelvis': f(P['shorts'], 'shorts'),
            'shoulder_cap': float(P['upperL']['w']) ** 3, 'upper_arm': f(P['upperL'], 'upper', UPPER), 'forearm': f(P['foreL'], 'fore', FORE), 'hand': f(P['handL'], 'hand'),
            'thigh': f(P['thighL'], 'thigh', EXT), 'shin': f(P['shinL'], 'shin', EXS), 'shoe': f(P['shoeL'], 'shoe')}
CAL = {}
_d04 = derive('M04'); _e04 = est_voxels(_d04['P'], _d04['cut'])
for _k, _v in _e04.items(): CAL[_k] = M04_MEAS[_k]['voxels'] / _v           # measured / estimated on M04
WIDTH_OF = {'head': 'head', 'chest': 'torso', 'belly': 'torso', 'pelvis': 'shorts', 'shoulder_cap': 'upperL', 'upper_arm': 'upperL', 'forearm': 'foreL', 'hand': 'handL', 'thigh': 'thighL', 'shin': 'shinL', 'shoe': 'shoeL'}
def part_boxes(P, cut):
    """Part boxes (L side) in the base frame, from the drawn rect of each part + the stretches (arms U4_F2, legs L16). Depth (Y) = M04's measured Y centre and depth scaled by drawn width (est.)."""
    X = lambda p: [p['x0'] - AX, p['x0'] + p['w'] - AX]
    t = P['torso']; ty = t['y0']
    zr = lambda a, b_: [-float(b_), -float(a)]
    hd, up, fo, ha, th, sn, so = P['head'], P['upperL'], P['foreL'], P['handL'], P['thighL'], P['shinL'], P['shoeL']
    bx = {'head': (X(hd), zr(hd['y0'], hd['y0'] + hd['h'])), 'chest': (X(t), zr(ty, ty + cut + 1)), 'belly': (X(t), zr(ty + cut + 1, ty + t['h'])),
          'pelvis': (X(P['shorts']), zr(P['shorts']['y0'], P['shorts']['y0'] + P['shorts']['h'])),
          'shoulder_cap': (X(up), zr(up['y0'], up['y0'] + CAP_ROWS)), 'upper_arm': (X(up), zr(up['y0'], up['y0'] + up['h'] + UPPER)),
          'forearm': (X(fo), zr(fo['y0'] + UPPER, fo['y0'] + fo['h'] + UPPER + FORE)), 'hand': (X(ha), zr(ha['y0'] + UPPER + FORE, ha['y0'] + ha['h'] + UPPER + FORE)),
          'thigh': (X(th), zr(th['y0'], th['y0'] + th['h'] + EXT)), 'shin': (X(sn), zr(sn['y0'] + EXT, sn['y0'] + sn['h'] + LEN)), 'shoe': (X(so), zr(so['y0'] + LEN, so['y0'] + so['h'] + LEN))}
    out = {}
    for k, (x, z) in bx.items():
        m = M04_MEAS[k]['box']['y']; c04 = (m[0] + m[1]) / 2.0; d04 = m[1] - m[0]; w04 = J['bodies']['M04']['parts']; w04 = part(J['bodies']['M04'], WIDTH_OF[k])['w']
        d = d04 * P[WIDTH_OF[k]]['w'] / w04
        if k == 'shoe': d = d04                       # owner decision: every body has M04's shoe length (toe, heel): the height is the same for all
        out[k] = {'x': [round(x[0], 2), round(x[1], 2)], 'y': [round(c04 - d / 2, 2), round(c04 + d / 2, 2)], 'z': [round(z[0], 2), round(z[1], 2)]}
    return out

# ================= assemble one skeleton =================
def mir(v): return [-v[0], v[1], v[2]]
def dist(a, b): return math.sqrt(sum((a[i] - b[i]) ** 2 for i in range(3)))
JOINT_ORDER = ['pelvis', 'j_belt', 'j_chest', 'neck', 'arms_root', 'scapula', 'shoulder', 'elbow', 'forearm_twist', 'wrist', 'hip', 'knee', 'ankle']
def assemble(bid):
    d = derive(bid); b = d['b']; P = d['P']; flags = list(d['flags']); src = 'rules from parts.json (M04 rules)'
    j = {k: list(v) for k, v in d['j'].items()}; lm = {k: list(v) for k, v in d['lm'].items()}
    j['scapula_L'] = list(j['shoulder_L']); j['forearm_twist_L'] = list(j['elbow_L'])
    rule_j = {k: list(v) for k, v in j.items()}
    if bid == 'M04':                                                       # the final base: read the joints from the base file, not from the rules
        W = BASE3['joint_world']; src = 'lifter_base3_joints.json + lifter_base3.blend (measured); rules compared as RULE CHECK'
        j.update({'pelvis': W['j_hips'], 'j_belt': W['j_belt'], 'j_chest': W['j_chest'], 'arms_root': W['j_arms'], 'shoulder_L': W['shoulder_L'], 'elbow_L': W['fore_L'], 'wrist_L': W['hand_L'],
                  'hip_L': W['hip_L'], 'knee_L': W['knee_L'], 'ankle_L': W['ankle_L']})
        j['scapula_L'] = list(j['shoulder_L']); j['forearm_twist_L'] = list(j['elbow_L'])
        lm['toe_L'] = W['toe_L']; lm['fingertip_L'] = [W['hand_L'][0], 0.0, BASE3['landmarks_z']['fingertips']]
        j = {k: [float(c) for c in v] for k, v in j.items()}
    J2 = {}
    for k, v in j.items():
        if k.endswith('_L'): J2[k] = v; J2[k[:-2] + '_R'] = mir(v)
        else: J2[k] = v
    L2 = {}
    for k, v in lm.items():
        if k.endswith('_L'): L2[k] = v; L2[k[:-2] + '_R'] = mir(v)
        else: L2[k] = v
    # ---- bones ----
    pairs = [('spine_belt', 'pelvis', 'j_belt'), ('spine_chest', 'j_belt', 'j_chest'), ('neck', 'j_chest', 'neck')]
    bones = {}
    for n, a, c in pairs: bones[n] = [a, c, dist(J2[a], J2[c])]
    bones['head'] = ['neck', 'head_top', dist(J2['neck'], L2['head_top'])]
    for s in 'LR':
        for n, a, c in [('pelvis_half', 'pelvis', 'hip_' + s), ('clavicle', 'j_chest', 'scapula_' + s), ('upper_arm', 'shoulder_' + s, 'elbow_' + s), ('forearm', 'elbow_' + s, 'wrist_' + s),
                        ('thigh', 'hip_' + s, 'knee_' + s), ('shin', 'knee_' + s, 'ankle_' + s)]:
            bones[n + '_' + s] = [a, c, dist(J2[a], J2[c])]
        bones['hand_' + s] = ['wrist_' + s, 'fingertip_' + s, dist(J2['wrist_' + s], L2['fingertip_' + s])]
        bones['foot_' + s] = ['ankle_' + s, 'toe_' + s, dist(J2['ankle_' + s], L2['toe_' + s])]
    # ---- parts: box, voxels ----
    boxes = part_boxes(P, d['cut']); est = est_voxels(P, d['cut']); parts = {}
    for k in MESH_OF:
        vox = M04_MEAS[k]['voxels'] if bid == 'M04' else int(round(est[k] * CAL[k]))
        parts[k] = {'box': boxes[k], 'voxels': vox, 'voxel_source': 'measured (lifter_base3.blend mesh volume)' if bid == 'M04' else 'est. (drawn px x depth share, calibrated on M04)',
                    'sides': 2 if k in ('shoulder_cap', 'upper_arm', 'forearm', 'hand', 'thigh', 'shin', 'shoe') else 1}
        if bid == 'M04': parts[k]['mesh_box'] = {a: [round(x, 2) for x in M04_MEAS[k]['box'][a]] for a in 'xyz'}
    parts['shoulder_cap']['note'] = 'ball shared with upper_arm: not counted in the total'
    tot = sum(p['voxels'] * p['sides'] for k, p in parts.items() if k != 'shoulder_cap')
    cx = [0.0, 0.0, 0.0]
    for a, ai in (('x', 0), ('y', 1), ('z', 2)):
        cx[ai] = sum(p['voxels'] * p['sides'] * (0.0 if a == 'x' else (sum(p['box'][a]) / 2.0)) for k, p in parts.items() if k != 'shoulder_cap') / tot
    sho_w = J2['shoulder_R'][0] - J2['shoulder_L'][0]
    height = L2["head_top"][2] - L2["toe_L"][2]                      # M04: -5 - (-141) = 136 (ANSWERS-ARMS: 136)
    metrics = {'height': round(height, 2), 'head_px': P['head']['h'] - NECK_ROWS, 'head_w': P['head']['w'], 'shoulder_joint_width': round(sho_w, 2),
               'upper_arm': round(bones['upper_arm_L'][2], 2), 'forearm': round(bones['forearm_L'][2], 2), 'hand': round(bones['hand_L'][2], 2),
               'hip_to_hip': round(J2['hip_R'][0] - J2['hip_L'][0], 2), 'thigh': round(bones['thigh_L'][2], 2), 'shin': round(bones['shin_L'][2], 2), 'foot': round(bones['foot_L'][2], 2),
               'arm_reach': round(dist(J2['shoulder_L'], L2['fingertip_L']), 2), 'arm_to_wrist': round(bones['upper_arm_L'][2] + bones['forearm_L'][2], 2),
               'torso_chest_rows': d['cut'] + 1, 'torso_belly_rows': P['torso']['h'] - d['cut'] - 1, 'cut_row': d['cut'], 'chest_width': P['torso']['w']}
    return {'id': bid, 'sex': b['sex'], 'fat': b['fat'], 'muscle': b['muscle'], 'cell': b['cell'], 'source': src, 'frame': 'X right (L = -X), Y back (face -Y), Z up, art px; lifter_base3_joints.json frame',
            'joints': {k: [round(c, 4) for c in v] for k, v in J2.items()}, 'landmarks': {k: [round(c, 4) for c in v] for k, v in L2.items()},
            'bones': {k: {'from': v[0], 'to': v[1], 'length': round(v[2], 4)} for k, v in bones.items()},
            'parts': parts, 'total_voxels': tot, 'com': [round(c, 2) for c in cx], 'metrics': metrics,
            'rules_used': {'cut_row_torso_local': d['cut'], 'cut_how': d['cut_how'], 'drawn_line_rows': d['lines'], 'arms': 'U%d F%d: elbow = fore pivot row + %d, wrist = hand pivot row + %d, fingertip = art hand bottom + 1 + %d - 2 (the 3D hand is 2 px shorter than the drawn one: 9 vs 11 on M04)' % (UPPER, FORE, UPPER, UPPER + FORE, UPPER + FORE),
                           'legs': 'L16 C: hip = drawn thigh centre on the hip row +- %.4f px out; knee Z = shin pivot + %d, ankle Z = shoe pivot + %d, sole + %d' % (HIP_C, EXT, LEN, LEN),
                           'shoulders': 'as drawn: upper-arm pivot x + 0.5, row = pivot row', 'art_lr_asymmetry_px': round(d['asym'], 2)},
            'flags': flags, '_rule_joints': rule_j}

# ================= joints.json: the joint model (ENGINE-PROPOSAL 2a, ANSWERS-TORSO 2c, ANSWERS-ARMS) =================
def ax(name, lo, hi, rest=0.0, unit='deg', pos='', src='proposal 2a', est=False, neg=''):
    return {'name': name, 'range': [lo, hi], 'rest': rest, 'unit': unit, 'positive': pos, 'negative': neg, 'source': src + (' (est.)' if est else '')}
def joints_model():
    S2A = 'ENGINE-PROPOSAL 2a'; TOR = 'ANSWERS-TORSO 2c'; ARM = 'ANSWERS-ARMS'
    jm = {
     'pelvis': {'parent': None, 'type': 'ball', 'dof': 6, 'sides': [], 'lock_default': False, 'free': True, 'about': 'root: placed by contacts and balance, never by hand; origin = j_hips',
                'axes': [ax('translate_x', -300, 300, 0, 'px', 'right', S2A + ': free'), ax('translate_y', -300, 300, 0, 'px', 'back', S2A + ': free'), ax('translate_z', -300, 300, 0, 'px', 'up', S2A + ': free'),
                         ax('flexion_extension', -180, 180, 0, 'deg', 'lean forward', S2A + ': free'), ax('side_bend', -180, 180, 0, 'deg', 'tilt toward R', S2A + ': free'), ax('twist', -180, 180, 0, 'deg', 'turn toward L', S2A + ': free')]},
     'j_belt': {'parent': 'pelvis', 'type': 'ball', 'sides': [], 'lock_default': True, 'about': 'lower spine: the belly block turns on the belt (torso split B25); LOCKED at 0 unless a lift opens it',
                'axes': [ax('flexion_extension', -10, 25, 0, 'deg', 'forward', TOR, neg='back'), ax('side_bend', -12, 12, 0, 'deg', 'toward R', TOR), ax('twist', -10, 10, 0, 'deg', 'toward L', TOR)]},
     'j_chest': {'parent': 'j_belt', 'type': 'ball', 'sides': [], 'lock_default': True, 'about': 'upper spine: the chest block turns on the cut under the lowest abs row; LOCKED at 0 unless a lift opens it',
                 'axes': [ax('flexion_extension', -15, 35, 0, 'deg', 'forward', TOR, neg='back'), ax('side_bend', -15, 15, 0, 'deg', 'toward R', TOR), ax('twist', -25, 25, 0, 'deg', 'toward L', TOR)]},
     'neck': {'parent': 'j_chest', 'type': 'ball', 'sides': [], 'lock_default': False, 'about': 'the head block in the neck socket (nod, tilt, turn); neck joint at chest top, torso row 3',
              'axes': [ax('flexion_extension', -45, 45, 0, 'deg', 'nod forward', S2A + ' table (45 / 45)', est=True, neg='look up'), ax('side_bend', -40, 40, 0, 'deg', 'tilt toward R', S2A + ' table (40)', est=True),
                       ax('twist', -70, 70, 0, 'deg', 'turn toward L', S2A + ' table (70)', est=True)]},
     'scapula': {'parent': 'j_chest', 'type': 'slide', 'sides': ['L', 'R'], 'lock_default': False, 'driven_by': 'coupling rule: blade follows the arm (about 1 : 2 above 30 deg)',
                 'about': 'shoulder block slides on the chest (today: lift only). Position = the shoulder joint at rest.',
                 'axes': [ax('elevation_depression', -2, 6, 0, 'px', 'up', S2A + ' table (6 up, 2 down)', neg='down'), ax('protraction_retraction', -3, 3, 0, 'px', 'forward', S2A + ' table (3 fwd, 3 back)', neg='back'),
                          ax('upward_rotation', -5, 60, 0, 'deg', 'glenoid turns up', 'scapulohumeral rhythm 2:1 on 120 deg of arm', est=True, neg='downward rotation')]},
     'shoulder': {'parent': 'scapula', 'type': 'ball', 'sides': ['L', 'R'], 'lock_default': False,
                  'about': 'upper arm on the shoulder ball (ball r = 7). Twist range shrinks with the arm raised (coupled). adduction 45 = ANSWERS-ARMS "upper arm 45 deg inward of straight ahead"; the old check in animate.py allowed only 20',
                  'axes': [ax('flexion_extension', -50, 180, 0, 'deg', 'arm forward', S2A + ' table (180 / 50)', neg='arm back'), ax('abduction_adduction', -45, 180, 0, 'deg', 'arm out', S2A + ' table (180); adduction ' + ARM, neg='arm across'),
                           ax('internal_external_rotation', -90, 90, 0, 'deg', 'internal (palm toward body)', S2A + ' table (90 in / 90 out)', neg='external')]},
     'elbow': {'parent': 'shoulder', 'type': 'hinge', 'sides': ['L', 'R'], 'lock_default': False, 'about': 'hinge, never past straight (stop at 0; min -2 is solver tolerance only). Carrying angle is a constant, not an axis.',
               'constants': {'carrying_angle_deg': {'M': 10.0, 'F': 13.0}, 'source': 'textbook, from memory (est.)'},
               'axes': [ax('flexion', -2, 150, 0, 'deg', 'forearm toward upper arm', S2A + ' table (0 to 150); -2 = tolerance (est.)')]},
     'forearm_twist': {'parent': 'elbow', 'type': 'hinge', 'sides': ['L', 'R'], 'lock_default': False, 'about': 'single axis along the forearm bone; engine splits it half on the forearm block, half on the hand (coupling rule). Zero = thumb forward.',
                       'axes': [ax('pronation_supination', -80, 85, 0, 'deg', 'supination (palm up)', S2A + ' table (85 / 80)', neg='pronation (palm down)')]},
     'wrist': {'parent': 'forearm_twist', 'type': 'saddle', 'sides': ['L', 'R'], 'lock_default': False, 'about': 'hand block on the wrist; straight under load by coupling rule',
               'axes': [ax('flexion_extension', -70, 70, 0, 'deg', 'flexion (palm toward forearm)', S2A + ' table (70 / 70)', neg='extension'), ax('radial_ulnar_deviation', -20, 30, 0, 'deg', 'ulnar (little finger side)', S2A + ' table (20 / 30)', neg='radial')]},
     'hip': {'parent': 'pelvis', 'type': 'ball', 'sides': ['L', 'R'], 'lock_default': False, 'about': 'thigh on the hip pivot (legs C: hips 24.9 px apart on M04)',
             'axes': [ax('flexion_extension', -20, 120, 0, 'deg', 'thigh forward', S2A + ' table (120 / 20)', neg='thigh back'), ax('abduction_adduction', -30, 45, 0, 'deg', 'leg out', S2A + ' table (45 / 30)', neg='leg across'),
                      ax('internal_external_rotation', -40, 40, 0, 'deg', 'internal', S2A + ' table (40 / 40)', neg='external')]},
     'knee': {'parent': 'hip', 'type': 'hinge', 'sides': ['L', 'R'], 'lock_default': False, 'about': 'shin on the knee, never past straight (stop at 0; min -2 is solver tolerance only)',
              'axes': [ax('flexion', -2, 150, 0, 'deg', 'heel toward buttock', S2A + ' table (0 to 150); -2 = tolerance (est.)')]},
     'ankle': {'parent': 'knee', 'type': 'hinge', 'sides': ['L', 'R'], 'lock_default': False, 'about': 'shoe on the ankle pivot. No toe joint: the shoe is one block (proposal 2a "Foot"). Toe = a contact landmark (toe_L / toe_R) in each skeleton.',
               'axes': [ax('dorsiflexion_plantarflexion', -50, 20, 0, 'deg', 'dorsiflexion (toes up)', S2A + ' table (20 up / 50 down)', neg='plantarflexion (toes down)')]}}
    return {'about': 'Lift engine layer 1: the joint model (ENGINE-PROPOSAL.md 2a). Ranges in degrees (px for slides), measured from the rest pose (all 0 = standing, arms hanging). '
                     'Values marked "(est.)" are textbook numbers from memory, not looked up. Spine joints are locked by default (lock_default); a lift opens them. '
                     'Frame: lifter_base3_joints.json (X right, Y back, Z up, art px). Joint POSITIONS live in skeletons/<body>.json (they differ per body).',
            'order': JOINT_ORDER, 'sides_note': 'joints with sides [L, R] exist twice: <name>_L, <name>_R; the R side is the mirror (same ranges; lateral axes mirror their sign)',
            'coupling_defaults': 'see ENGINE-PROPOSAL 2b (not part of this file)', 'joints': jm}

# ================= run =================
def main():
    os.makedirs(os.path.join(HERE, 'skeletons'), exist_ok=True)
    jm = joints_model(); json.dump(jm, open(os.path.join(HERE, 'joints.json'), 'w'), indent=1)
    print('MODEL calibration M04 measured / est.:', {k: round(v, 3) for k, v in CAL.items()})
    SK = {}
    for bid in J['bodies']:
        s = assemble(bid); SK[bid] = s
    # ---- CHECKS ----
    # 1. the rules on M04 against the base file
    W = BASE3['joint_world']; rj = SK['M04']['_rule_joints']
    cmp = {'pelvis': 'j_hips', 'j_belt': 'j_belt', 'j_chest': 'j_chest', 'arms_root': 'j_arms', 'shoulder_L': 'shoulder_L', 'elbow_L': 'fore_L', 'wrist_L': 'hand_L', 'hip_L': 'hip_L', 'knee_L': 'knee_L', 'ankle_L': 'ankle_L'}
    dev = {k: dist(rj[k], W[f]) for k, f in cmp.items()}
    d04 = derive('M04'); dev['toe_L'] = dist(d04['lm']['toe_L'], W['toe_L']); dev['fingertip_L'] = abs(d04['lm']['fingertip_L'][2] - BASE3['landmarks_z']['fingertips'])
    print('RULE CHECK  M04 joints derived by the rules vs lifter_base3_joints.json: max %.3f px  %s' % (max(dev.values()), 'PASS' if max(dev.values()) <= 0.5 else 'FAIL'))
    print('            per joint:', {k: round(v, 3) for k, v in dev.items()})
    # 2. the M04 skeleton file vs base file (all keys of joint_world) and vs the blend's empties
    m = SK['M04']['joints']; names = {'j_hips': 'pelvis', 'j_belt': 'j_belt', 'j_chest': 'j_chest', 'j_arms': 'arms_root', 'shoulder_L': 'shoulder_L', 'fore_L': 'elbow_L', 'hand_L': 'wrist_L', 'knee_L': 'knee_L', 'ankle_L': 'ankle_L',
                                      'hip_R': 'hip_R', 'knee_R': 'knee_R', 'ankle_R': 'ankle_R', 'shin_L': 'knee_L', 'hip_L': 'hip_L'}
    d2 = {f: dist(m[k], W[f]) for f, k in names.items()}
    d2['toe_L'] = dist(SK['M04']['landmarks']['toe_L'], W['toe_L']); d2['toe_R'] = dist(SK['M04']['landmarks']['toe_R'], W['toe_R'])
    d2.update({'blend:' + e: dist(m[names[e]], M04_EMPTIES[e]) for e in ('j_hips', 'j_belt', 'j_chest', 'j_arms', 'hip_L', 'hip_R') if e in M04_EMPTIES})
    print('M04 CHECK   skeleton vs lifter_base3_joints.json (%d joints) and blend empties: max %.3f px  %s' % (len(d2), max(d2.values()), 'PASS' if max(d2.values()) <= 0.5 else 'FAIL'))
    # 3. positive bones; 4. mirror
    badb = [(b_, k, v['length']) for b_, s in SK.items() for k, v in s['bones'].items() if v['length'] <= 0]
    print('BONES       %d bodies, %d bones each, all lengths > 0: %s %s' % (len(SK), len(SK['M04']['bones']), 'PASS' if not badb else 'FAIL', badb[:5]))
    mx = 0.0
    for b_, s in SK.items():
        for k, v in list(s['joints'].items()) + list(s['landmarks'].items()):
            if k.endswith('_L'):
                r = (s['joints'] if k in s['joints'] else s['landmarks'])[k[:-2] + '_R']; mx = max(mx, abs(v[0] + r[0]), abs(v[1] - r[1]), abs(v[2] - r[2]))
        for k, v in s['bones'].items():
            if k.endswith('_L'): mx = max(mx, abs(v['length'] - s['bones'][k[:-2] + '_R']['length']))
    asy = {b_: s['rules_used']['art_lr_asymmetry_px'] for b_, s in SK.items() if s['rules_used']['art_lr_asymmetry_px'] > MIRROR_TOL}
    print('MIRROR      L/R joints, landmarks, bone lengths of all 50 bodies: max difference %.3f px  %s;  drawn-art L/R asymmetry > 0.5 px: %s' % (mx, 'PASS' if mx <= MIRROR_TOL else 'FAIL', asy or 'none'))
    # 5. ranges
    bad = []
    for jn, jd in jm['joints'].items():
        for a in jd['axes']:
            if not (a['range'][0] < a['rest'] < a['range'][1]): bad.append((jn, a['name'], a['range'], a['rest']))
    print('RANGES      %d joints, %d axes, all min < rest < max: %s %s' % (len(jm['joints']), sum(len(j_['axes']) for j_ in jm['joints'].values()), 'PASS' if not bad else 'FAIL', bad))
    # ---- write per-body files + table ----
    for bid, s in SK.items():
        out = {k: v for k, v in s.items() if k != '_rule_joints'}; json.dump(out, open(os.path.join(HERE, 'skeletons', bid + '.json'), 'w'), indent=1)
    rows = [SK[b_] for b_ in J['bodies']]; keys = ['height', 'head_px', 'shoulder_joint_width', 'upper_arm', 'forearm', 'hand', 'hip_to_hip', 'thigh', 'shin', 'arm_reach']
    L = ['# Skeleton table: 50 bodies', '', 'Made by `engine/skeleton.py` (step 0.1). Art px (1 px = 1 voxel), base frame of `lifter_base3_joints.json`. M04 = measured base; the other 49 = M04\'s rules on `parts.json` (see flags and notes).', '',
         '| body | sex fat muscle | height | head | shoulder joint width | upper arm | forearm | hand | hip to hip | thigh | shin | arm reach | cut row | flags |', '|---|---|---|---|---|---|---|---|---|---|---|---|---|---|']
    def short(s):
        f = []
        for x in s['flags']: f.append('cut 2/3 (no narrow band)' if x.startswith('cut: no narrow') else 'cut 2/3 (band out of range)' if x.startswith('cut: band') else 'cut moved to drawn line' if x.startswith('cut: moved') else x[:40])
        return '; '.join(f)
    for s in rows:
        m_ = s['metrics']; L.append('| %s | %s %d %d | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %d | %s |' % (s['id'], s['sex'], s['fat'], s['muscle'], m_['height'], m_['head_px'], m_['shoulder_joint_width'], m_['upper_arm'], m_['forearm'], m_['hand'], m_['hip_to_hip'], m_['thigh'], m_['shin'], m_['arm_reach'], m_['cut_row'], short(s)))
    mn = {k: min(rows, key=lambda s: s['metrics'][k]) for k in keys}; mxx = {k: max(rows, key=lambda s: s['metrics'][k]) for k in keys}
    L += ['', '## Range over the 50 bodies', '', '| measure | min | at | max | at |', '|---|---|---|---|---|']
    for k in keys: L.append('| %s | %s | %s | %s | %s |' % (k.replace('_', ' '), mn[k]['metrics'][k], mn[k]['id'], mxx[k]['metrics'][k], mxx[k]['id']))
    L += ['', '## Notes', '',
          '- Heights: the 50 bodies differ in width and in head size, almost not in height: legs, torso rows, hip and ankle rows are the same drawn rows in all (parts.json). "Height" = head top to the toe contact, with the L16 legs.',
          '- Arms: the +4 rule (U4_F2) is added as the same absolute px to every body (4 slices into the upper arm, 2 into the forearm; wrist moves 6 px, elbow 4 px). Shoulder joint = the drawn upper-arm pivot (x + 0.5, its own row: 39 to 44), as drawn.',
          '- Hips: drawn thigh centre on the hip row, 1.97 px further out per side (legs C, measured on M04). Knee, ankle, toe X offsets are M04\'s scaled by thigh width (est. for the 49); toe Y and the shoe box depth are M04\'s for every body (owner decision: the same height, so the same shoe length). The C leg tables of make_legs2.py exist only for M04.',
          '- Torso cut: ANSWERS-TORSO rule run per body (top of the narrowest band below the chest if it is 4+ px narrower than the chest and lies at 40-80 % of the torso; a drawn line within 2 rows: cut under it; else 2/3 of the torso height). "cut row" = last chest row (torso-local); M04 = 25. "cut 2/3" is the rule fallback of the proposal, shown so it can be looked at on the contact sheet.',
          '- head px = head part height - 6 neck rows (est. for all but M04, where it equals proportions.json head_px 25). Neck joint = torso top + 3 rows (M04: neck_base of torso_joints.json).',
          '- Voxels: M04 = mesh volumes of lifter_base3.blend. Others = drawn px x depth share x width, with the L16 / U4_F2 stretch, scaled by M04\'s measured / estimated ratio per part: est. (light bodies are probably good to about 15 %).',
          '- Part boxes X / Z come from the drawn part rects plus the stretches; Y from M04\'s measured Y centre and depth scaled by drawn width (est.). M04 files also carry `mesh_box`, the measured world box.']
    open(os.path.join(HERE, 'skeletons_table.md'), 'w').write('\n'.join(L) + '\n')
    print('RANGE       shoulder joint width %s (%s) .. %s (%s);  arm reach (shoulder to fingertip) %s (%s) .. %s (%s);  arm to wrist %s .. %s' % (
        mn['shoulder_joint_width']['metrics']['shoulder_joint_width'], mn['shoulder_joint_width']['id'], mxx['shoulder_joint_width']['metrics']['shoulder_joint_width'], mxx['shoulder_joint_width']['id'],
        mn['arm_reach']['metrics']['arm_reach'], mn['arm_reach']['id'], mxx['arm_reach']['metrics']['arm_reach'], mxx['arm_reach']['id'],
        min(s['metrics']['arm_to_wrist'] for s in rows), max(s['metrics']['arm_to_wrist'] for s in rows)))
    for k in ('height', 'upper_arm', 'forearm', 'hip_to_hip', 'thigh', 'shin', 'head_px'): print('RANGE       %s %s .. %s' % (k, mn[k]['metrics'][k], mxx[k]['metrics'][k]))
    fl = {s['id']: s['flags'] for s in rows if s['flags']}
    print('FLAGS       %d bodies flagged' % len(fl)); [print('   ', k, v) for k, v in fl.items()]
    print('M04 cut', SK['M04']['rules_used']['cut_how'], '| total voxels M04', SK['M04']['total_voxels'])
main()
