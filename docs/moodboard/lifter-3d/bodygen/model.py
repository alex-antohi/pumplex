# bodygen/model.py: the model of spec 4.2 to 4.5, five inputs -> one body.json. Constants: params.json.
# run: uv run --with numpy --with scipy python model.py M 3 4 4 1.0      (sex, height 1..5, muscle 0..4, fat 0..4, exag 0..1)
#
# body.json, what a reader must know (mm, floor z = 0, faces -y, the body's left is +x):
#   sections: the +x side only for chains leg, arm, foot (mirror for the other side).
#   leg, trunk, arm: rings in x-y at height z; front = reach to -y, back = reach to +y. Arm sections HANG (not turned out):
#     turn the arm chain by rest_abduction_deg about the shoulder joint, in the x-z plane.
#   foot: rings in x-z at station cy along Y; z = ring centre, front = reach up, back = reach down.
#   joints: the rest pose, the arms already turned out.
#   leg cx(z) = max(axis_x(z), b / 2 + leg_gap_mm): apply it on every ring between the sections, not only at the sections.
#   axis_x(z) = hip x + tan(leg_spread_deg) * (hip z - z) below the hip (a shear; heights unchanged); knee, ankle joints and the foot cx sit on it.
#   leg_gap_mm in body.json is the gap actually used (params value at 1700 mm, scaled with H_eff).
import json, math, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ansur as A

P = A.P
M = P['model']
with open(os.path.join(A.HERE, 'fits.json'), encoding='utf-8') as fh: FITS = json.load(fh)

def pchip(x, y, xq):
    """monotone cubic (Fritsch-Carlson); x strictly increasing (from pilot/generator/gen_body.py)"""
    x = np.asarray(x, float); y = np.asarray(y, float); h = np.diff(x); d = np.diff(y) / h; n = len(x); m = np.zeros(n)
    for i in range(1, n - 1):
        if d[i - 1] * d[i] > 0: w1 = 2 * h[i] + h[i - 1]; w2 = h[i] + 2 * h[i - 1]; m[i] = (w1 + w2) / (w1 / d[i - 1] + w2 / d[i])
    def end(h0, h1, d0, d1):
        v = ((2 * h0 + h1) * d0 - h0 * d1) / (h0 + h1)
        if v * d0 <= 0: return 0.0
        if d0 * d1 <= 0 and abs(v) > 3 * abs(d0): return 3 * d0
        return v
    m[0] = end(h[0], h[1], d[0], d[1]) if n > 2 else d[0]; m[-1] = end(h[-1], h[-2], d[-1], d[-2]) if n > 2 else d[-1]
    q = np.asarray(xq, float); i = np.clip(np.searchsorted(x, q) - 1, 0, n - 2); t = (q - x[i]) / h[i]
    return (2 * t ** 3 - 3 * t ** 2 + 1) * y[i] + (t ** 3 - 2 * t ** 2 + t) * h[i] * m[i] + (-2 * t ** 3 + 3 * t ** 2) * y[i + 1] + (t ** 3 - t ** 2) * h[i] * m[i + 1]

def ring(b, front, back, n, points=M['ring_points']):
    """superellipse ring around (0, 0): points x 2 array, front to -y, back to +y"""
    t = np.arange(points) * 2 * math.pi / points
    c, s = np.cos(t), np.sin(t)
    x = b / 2 * np.sign(c) * np.abs(c) ** (2 / n)
    u = np.sign(s) * np.abs(s) ** (2 / n)
    return np.column_stack((x, u * np.where(u < 0, front, back)))

def perimeter(b, front, back, n):
    p = ring(b, front, back, n)
    return float(np.linalg.norm(p - np.roll(p, 1, axis=0), axis=1).sum())

def solve_n(b, front, back, girth, hi=None):
    """exponent whose ring has this perimeter; clamped to the allowed range (hi: a lower top of the range, round 2: hips)"""
    return solve_up(lambda n: perimeter(b, front, back, n), M['n_solve'][0], hi or M['n_solve'][1], girth)

def solve_up(fn, lo, hi, girth):
    """the value in lo..hi at which fn(value), a rising perimeter, equals the girth"""
    for _ in range(40):
        mid = (lo + hi) / 2
        if fn(mid) < girth: lo = mid
        else: hi = mid
    return (lo + hi) / 2

def measures(sex, ffmi_nat, ffmi_x, fmi, h_eff):
    """two dicts of ANSUR column -> mm: frame (natural muscle) and muscle (exaggerated on the muscle columns)"""
    F = FITS[sex]
    size = lambda k, ffmi: (F['fits'][k]['a'] + F['fits'][k]['b'] * fmi + F['fits'][k]['c'] * ffmi) * h_eff
    frame = {k: (F['ratios'][k] * h_eff if k in F['ratios'] else size(k, ffmi_nat)) for k in F['fits']}
    muscle = dict(frame, **{k: size(k, ffmi_x) for k in M['muscle_columns']})
    return frame, muscle

def make(sex, height, muscle, fat, exag):
    St = P['steps']
    H = St['height_mm'][str(height)]
    ffmi_nat = St['ffmi'][sex][muscle]
    ffmi_0 = St['ffmi'][sex][0]
    ffmi_x = ffmi_0 + (ffmi_nat - ffmi_0) * (1 + St['exag_gain'] * exag)
    bf = St['bf'][sex][fat]
    fmi = ffmi_nat * bf / (1 - bf)
    body = build(sex, H, ffmi_nat, ffmi_x, fmi, fat / (len(St['bf'][sex]) - 1))
    short = '%s%d%d' % (sex, muscle, fat)
    code = '%s_h%d_e%03d' % (short, height, round(exag * 100))
    body['inputs'] = dict(sex=sex, height=height, muscle=muscle, fat=fat, exag=exag, code=code, short=short + (' max' if exag == 1 else ''))
    return body

def build(sex, H, ffmi_nat, ffmi_x, fmi, fat_share):
    """the body at any FFMI, FMI and height (make() feeds it the step tables; checks may call it directly)"""
    F = FITS[sex]; C = F['const']; R = F['ratios']; flags = []
    r_ankle = R['lateralmalleolusheight']
    h_eff = (H - C['ankle_height'] - C['head_stack']) / (R['cervicaleheight'] - r_ankle)
    z = lambda k: C['ankle_height'] + (R[k] - r_ankle) * h_eff
    nat, mus = measures(sex, ffmi_nat, ffmi_x, fmi, h_eff)
    # SEC wants heights above the floor; lengths stay lengths
    heights = ['acromialheight', 'axillaheight', 'buttockheight', 'cervicaleheight', 'chestheight', 'crotchheight', 'iliocristaleheight', 'kneeheightmidpatella',
               'lateralmalleolusheight', 'tenthribheight', 'tibialheight', 'trochanterionheight', 'waistheightomphalion']
    for o in (nat, mus): o.update({k: z(k) for k in heights})
    sec = []

    def share(name):
        a, b = M['front_share'].get(name, [M['front_share_default']] * 2)
        return a + (b - a) * fat_share + (M['front_share_female_add'].get(name, 0) if sex == 'F' else 0)

    def add(name, chain, zz, cx, b, d, n=None, girth=None, cy=0.0, solve=False, grow=False, n_hi=None, back=None):
        front = d * share(name); back_ = d - front
        back = back_ if back is None else back   # round 3: thigh_top back set from the hips
        if n is None: n = M['n_default']['trunk' if chain == 'trunk' else 'limb']
        if solve:
            n_max = n_hi or M['n_solve'][1]
            n = solve_n(b, front, back, girth, n_max)
            if grow and perimeter(b, front, back, n_max) < girth:  # squarest ring still short: a deeper section
                d = solve_up(lambda dd: perimeter(b, dd * share(name), dd * (1 - share(name)), n_max), d, 2 * d, girth)
                front = d * share(name); back = d - front; n = n_max
        got = perimeter(b, front, back, n)
        if girth is not None and abs(got / girth - 1) > M['girth_flag_tol']:
            flags.append('girth %s: ring %.0f, target %.0f (%+.1f %%)' % (name, got, girth, 100 * (got / girth - 1)))
        sec.append(dict(name=name, chain=chain, z=zz, cx=cx, cy=cy, b=b, front=front, back=back, n=n, girth=got, girth_target=girth))

    def scaled(b, d, girth):
        k = girth / perimeter(b, d / 2, d / 2, 2.0)
        return b * k, d * k

    def trunk(name, o, girth=None, **kw):
        s = A.SEC[name](o)
        add(name, 'trunk', s['h'], 0.0, s['b'], s['d'], girth=girth, **kw)
    # round 3: the hips first, thigh_top takes its back from them
    trunk('hips', mus, mus['buttockcircumference'], solve=True, grow=True, n_hi=M['hips_n_max'])
    hips_back = next(x['back'] for x in sec if x['name'] == 'hips')

    # ---- leg
    hip_x = M['hip_x_of_heff'] * h_eff
    z_hip = z('trochanterionheight')
    h_ref = (M['leg_gap_ref_height_mm'] - C['ankle_height'] - C['head_stack']) / (R['cervicaleheight'] - r_ankle)
    gap = M['leg_gap_mm'] * h_eff / h_ref   # a share of H_eff, so that C5 holds
    hip_b = nat['hipbreadth']
    # round 2: elbow, knee, wrist and ankle follow the adjacent muscle girth by joint_follow (1 at exag 0, where mus == nat)
    follow = lambda *cols: 1 + M['joint_follow'] * (float(np.mean([mus[c] / nat[c] for c in cols])) - 1)
    f_ankle, f_knee = follow('calfcircumference'), follow('calfcircumference', 'lowerthighcircumference')
    f_elbow, f_wrist = follow('bicepscircumferenceflexed', 'forearmcircumferenceflexed'), follow('forearmcircumferenceflexed')
    knee_share = P['sec']['knee_calf_breadth']
    leg = [('ankle', nat, nat['anklecircumference'] * f_ankle), ('calf', mus, mus['calfcircumference']), ('knee', nat, knee_share * nat['calfcircumference'] * f_knee),
           ('thigh_low', mus, mus['lowerthighcircumference']), ('thigh_mid', mus, 0.5 * (mus['lowerthighcircumference'] + mus['thighcircumference'])),
           ('thigh_high', mus, mus['thighcircumference']), ('thigh_top', mus, mus['thighcircumference'])]
    legs = []
    for name, o, girth in leg:
        s = A.SEC[name](o)
        b, d = scaled(s['b'], s['d'], girth)
        max_b = M['thigh_max_b_of_hip_breadth'] * hip_b
        n = M['n_default']['limb']
        if name in ('thigh_mid', 'thigh_high', 'thigh_top') and b > max_b:
            # thighs meet on the midline: cap the breadth, then (a) deeper, (b) squarer, (c) both sides grow
            sh = share(name); per = lambda bb, dd, nn: perimeter(bb, dd * sh, dd * (1 - sh), nn)
            b = max_b; d_max = b * M['thigh_max_d_over_b']; n_max = M['thigh_max_n']
            if per(b, d_max, n) >= girth: d = solve_up(lambda dd: per(b, dd, n), b * 0.5, d_max, girth)
            elif per(b, d_max, n_max) >= girth: d = d_max; n = solve_up(lambda nn: per(b, d, nn), n, n_max, girth)
            else:
                n = n_max; k = girth / per(b, d_max, n); b, d = b * k, d_max * k
        if name == 'thigh_top': b = min(b, max_b - gap - M['thigh_top_cap_extra_mm'] * h_eff / h_ref)  # hidden end inside the pelvis; round 2: always capped, clear of the other thigh
        legs.append((name, s['h'], b, d, n, None if name == 'thigh_top' else girth))
    # stance: the smallest shear angle at which the bones need no pushing out (axis_x >= b / 2 + gap) on every ring below thigh_mid
    zl = [l[1] for l in legs]; zq = np.unique(np.append(np.arange(zl[0], zl[4], 5.0), zl[4]))
    need = pchip(zl, [l[2] for l in legs], zq) / 2 + gap
    spread = M['stance_max_deg']
    for a in np.arange(0, M['stance_max_deg'] + 1e-9, M['stance_step_deg']):
        if (hip_x + math.tan(math.radians(a)) * (z_hip - zq) >= need).all(): spread = float(a); break
    else: flags.append('legs: no stance up to %.1f deg frees the bones on every ring below thigh_mid' % spread)
    axis_x = lambda zz: hip_x + math.tan(math.radians(spread)) * max(z_hip - zz, 0.0)
    for name, h, b, d, n, girth in legs:
        add(name, 'leg', h, max(axis_x(h), b / 2 + gap), b, d, n=n, girth=girth,
            back=hips_back - M['thigh_top_back_below_hips_mm'] * h_eff / h_ref if name == 'thigh_top' else None)   # round 3: no plate of trunk behind the thigh

    # ---- trunk
    # shoulder joint and biceps breadth first: they limit the chest and axilla breadth (the arm hangs beside the trunk)
    sh_x = nat['biacromialbreadth'] / 2 - M['shoulder_in_of_heff'] * h_eff
    bic = A.SEC['biceps'](mus); bic_b = scaled(bic['b'], bic['d'], mus['bicepscircumferenceflexed'])[0]
    b_lim = 2 * sh_x + M['chest_b_over_arm'] * bic_b   # round 2: the lats may reach past the arm joints (the arm sinks into them)
    # the caliper breadth is the ribcage, the tape goes over the lats: widen chest and axilla until the tape fits (amended B15, chest ladder):
    # breadth solved but capped at b_lim, then the depth grows up to chest_depth_grow x, then n up to chest_n_max, then the girth flag
    ch = A.SEC['chest'](mus); sc = share('chest'); n_ch = M['chest_n']; girth_ch = mus['chestcircumference']
    b_ch = solve_up(lambda bb: perimeter(bb, ch['d'] * sc, ch['d'] * (1 - sc), n_ch), ch['b'], 3 * ch['b'], girth_ch); d_ch = ch['d']
    if b_ch > b_lim:
        b_ch = b_lim
        per = lambda dd, nn: perimeter(b_ch, dd * sc, dd * (1 - sc), nn)
        if per(d_ch, n_ch) < girth_ch:
            d_max = ch['d'] * M['chest_depth_grow']
            if per(d_max, n_ch) >= girth_ch: d_ch = solve_up(lambda dd: per(dd, n_ch), d_ch, d_max, girth_ch)
            else: d_ch = d_max; n_ch = solve_up(lambda nn: per(d_max, nn), n_ch, M['chest_n_max'], girth_ch)
    lats = dict(mus, chestbreadth=b_ch, chestdepth=d_ch)   # round 2: axilla and rib10 inherit the grown depth
    hips = A.SEC['hips'](mus)
    cc = M['crotch_cap']
    add('crotch', 'trunk', z('crotchheight') - M['crotch_below_mm'], 0.0, cc['b_of_hips'] * hips['b'], cc['d_of_hips'] * hips['d'])
    trunk('waist', nat, nat['waistcircumference'], solve=True)
    n_waist = next(x['n'] for x in sec if x['name'] == 'waist')
    trunk('rib10', lats, n=0.5 * (n_ch + n_waist))
    add('chest', 'trunk', ch['h'], 0.0, b_ch, d_ch, n=n_ch, girth=girth_ch)
    trunk('axilla', lats, n=n_ch - M['axilla_n_below_chest'])
    trunk('shoulder', mus)
    for name, zz in (('neck_base', z('cervicaleheight')), ('neck', z('cervicaleheight') + M['neck_above_base_of_head_stack'] * C['head_stack'])):
        s = A.SEC[name](mus); b, d = s['b'], s['d']
        girth = mus['neckcircumferencebase' if name == 'neck_base' else 'neckcircumference']
        if name == 'neck':   # round 2: no wider than 0.95 x the head, the depth keeps the girth
            b = min(b, M['neck_b_of_head_breadth'] * C['head_breadth']); neck_b = b
            if b < s['b']: d = solve_up(lambda dd: perimeter(b, dd * share(name), dd * (1 - share(name)), 2.0), s['d'], 3 * s['d'], girth)
            # round 3: no deeper than halfway between neck_base and jaw, then the ring squares up (n up to neck_n_max), then the girth flag
            jaw = M['head']['jaw']; nb = next(x for x in sec if x['name'] == 'neck_base')
            d = min(d, 0.5 * (nb['front'] + nb['back'] + jaw['d'] * C['head_length']))
            n_neck = solve_up(lambda nn: perimeter(b, d * share(name), d * (1 - share(name)), nn), 2.0, M['neck_n_max'], girth)
        else: n_neck = 2.0
        add(name, 'trunk', zz, 0.0, b, d, n=n_neck, girth=girth)
    hh = C['head_height']
    for name, k in M['head'].items():
        add(name, 'trunk', H - hh + k['h'] * hh, 0.0, max(k['b'] * C['head_breadth'], neck_b) if name == 'jaw' else k['b'] * C['head_breadth'], k['d'] * C['head_length'], n=2.0)

    # ---- arm (hanging)
    z_acr = z('acromialheight')
    sh_z = z_acr - M['shoulder_down_of_heff'] * h_eff
    upper, fore, hand_len = nat['acromionradialelength'], nat['radialestylionlength'], nat['handlength']
    delt = A.SEC['deltoid'](mus)
    delt_x = mus['bideltoidbreadth'] / 2 - delt['b'] / 2  # outer edge = shoulders across of the data
    add('cap', 'arm', z_acr, delt_x, M['arm_cap_of_deltoid'] * delt['b'], M['arm_cap_of_deltoid'] * delt['d'])
    add('deltoid', 'arm', z_acr - delt['h'], delt_x, delt['b'], delt['d'])
    arm = [('biceps', mus, mus['bicepscircumferenceflexed']), ('elbow', nat, P['sec']['elbow'] * nat['forearmcircumferenceflexed'] * f_elbow),
           ('forearm', mus, mus['forearmcircumferenceflexed']), ('wrist', nat, nat['wristcircumference'] * f_wrist)]
    for name, o, girth in arm:
        s = A.SEC[name](o)
        add(name, 'arm', z_acr - s['h'], sh_x, *scaled(s['b'], s['d'], girth), girth=girth)
    hand = A.SEC['hand'](nat)
    add('hand', 'arm', z_acr - hand['h'], sh_x, hand['b'], hand['d'])
    ft = M['fingertip_of_hand']
    add('fingertip', 'arm', z_acr - upper - fore - hand_len, sh_x, ft['b'] * hand['b'], ft['d'] * hand['d'])

    # ---- foot (a chain along -Y; the ankle joint is at y = 0)
    FT = M['foot']
    for name, k in FT['stations'].items():
        height = k['height'] * C['ankle_height']
        add(name, 'foot', height / 2, axis_x(C['ankle_height']), k['b'] * C['foot_breadth'], height, n=FT['n'], cy=(FT['heel_back'] - k['from_heel']) * C['foot_length'])

    leg_out = lambda zz, half: np.maximum(hip_x + math.tan(math.radians(spread)) * np.maximum(z_hip - zz, 0.0), half + gap) + half
    abd, touch_z = abduction(sec, sh_x, sh_z, z_acr - M['abduction']['clear_from_upperarm'] * upper, z('axillaheight'), leg_out, flags)

    # ---- joints and landmarks
    def turned(dist_below_shoulder):
        a = math.radians(abd)
        return sh_x + dist_below_shoulder * math.sin(a), sh_z - dist_below_shoulder * math.cos(a)
    tragion = R['tragiontopofhead'] * F['mean']['stature']  # a head measure: the same at every height
    joints = [('pelvis', None, 0, z('trochanterionheight')), ('j_belt', 'pelvis', 0, z('waistheightomphalion')), ('j_chest', 'j_belt', 0, z('tenthribheight')),
              ('neck', 'j_chest', 0, z('cervicaleheight')), ('head', 'neck', 0, H - tragion)]
    for side, sg in (('L', 1), ('R', -1)):
        ex, ez = turned(upper); wx, wz = turned(upper + fore)
        joints += [('shoulder_' + side, 'j_chest', sg * sh_x, sh_z), ('elbow_' + side, 'shoulder_' + side, sg * ex, ez), ('wrist_' + side, 'elbow_' + side, sg * wx, wz),
                   ('hip_' + side, 'pelvis', sg * hip_x, z('trochanterionheight')), ('knee_' + side, 'hip_' + side, sg * axis_x(z('kneeheightmidpatella')), z('kneeheightmidpatella')),
                   ('ankle_' + side, 'knee_' + side, sg * axis_x(C['ankle_height']), C['ankle_height'])]
    landmarks = dict(floor=0.0, ankle=C['ankle_height'], tibial=z('tibialheight'), knee=z('kneeheightmidpatella'), crotch=z('crotchheight'), trochanter=z('trochanterionheight'),
                     buttock=z('buttockheight'), waist=z('waistheightomphalion'), rib10=z('tenthribheight'), chest=z('chestheight'), axilla=z('axillaheight'),
                     acromion=z_acr, neck_base=z('cervicaleheight'), head=H - tragion, top=float(H))

    bmi = fmi + ffmi_x
    inside = all(F['range'][k][0] <= v <= F['range'][k][1] for k, v in (('fmi', fmi), ('ffmi', ffmi_x)))
    derived = dict(H=H, H_eff=h_eff, FFMI=ffmi_x, FFMI_natural=ffmi_nat, FMI=fmi, BF=fmi / bmi, BMI=bmi, weight_kg=bmi * (h_eff / 1000) ** 2,
                   inside_data=inside, data='inside' if inside else 'extrapolated')
    return dict(derived=derived, landmarks=landmarks, sections=sec, joints=[dict(name=n, parent=p, x=x, y=0.0, z=zz) for n, p, x, zz in joints],
                rest_abduction_deg=abd, arm_touch_z=touch_z, leg_spread_deg=spread, leg_gap_mm=gap, flags=flags)

def abduction(sec, sh_x, sh_z, z_elbow, z_axilla, leg_out, flags):
    """round 2: the whole arm chain turns as one rigid piece about the shoulder joint. The smallest angle (min_deg..max_deg, step_deg) that leaves gap_mm between
    every ring from the elbow down (widths seen from the front) and the trunk or thigh; the upper arm may touch or enter the lats.
    Returns (angle, touch_z): touch_z = the lowest height at which a ring of the turned arm is within touch_mm of the trunk (the web must not reach more than 25 mm below it)."""
    B = M['abduction']
    chain = lambda c: sorted((s for s in sec if s['chain'] == c), key=lambda s: s['z'])
    arm = chain('arm'); az = [s['z'] for s in arm]
    zq = np.arange(min(az), z_axilla, B['ring_step_mm'])
    need = np.where(zq <= z_elbow, B['gap_mm'], -1e9)
    half = pchip(az, [s['b'] / 2 for s in arm], zq); cx = pchip(az, [s['cx'] for s in arm], zq)
    T_ = chain('trunk'); tz = [s['z'] for s in T_]; tb = [s['b'] / 2 for s in T_]
    L_ = chain('leg'); lz = [s['z'] for s in L_]; lb = [s['b'] / 2 for s in L_]
    z_body = np.arange(0, max(tz), 2.0)
    body = np.zeros_like(z_body)
    in_t = z_body >= tz[0]; body[in_t] = pchip(tz, tb, z_body[in_t])
    in_l = (z_body >= lz[0]) & (z_body <= lz[-1])
    h = pchip(lz, lb, z_body[in_l]); body[in_l] = np.maximum(body[in_l], leg_out(z_body[in_l], h))
    def clearance(a):
        r = math.radians(a)
        dx = cx - sh_x; dz = zq - sh_z
        x = sh_x + dx * math.cos(r) - dz * math.sin(r)
        zz = sh_z + dx * math.sin(r) + dz * math.cos(r)
        return zz, (x - half / math.cos(r)) - np.interp(zz, z_body, body)
    a = B['min_deg']
    while a <= B['max_deg'] + 1e-9:
        zz, free = clearance(a)
        if (free - need).min() >= 0: break
        a += B['step_deg']
    else:
        a = B['max_deg']; zz, free = clearance(a)
        flags.append('arm: no angle up to %d deg leaves the gap (%.0f mm short at the max)' % (B['max_deg'], -(free - need).min()))
    near = zz[free <= B['touch_mm']]
    return a, float(near.min()) if len(near) else float(z_axilla)

def rounded(v):
    if isinstance(v, float): return round(v, 4)
    if isinstance(v, dict): return {k: rounded(x) for k, x in v.items()}
    if isinstance(v, list): return [rounded(x) for x in v]
    return v

def write(body):
    d = os.path.join(A.HERE, 'out', body['inputs']['code'])
    os.makedirs(d, exist_ok=True)
    f = os.path.join(d, 'body.json')
    with open(f, 'w', encoding='utf-8') as fh: json.dump(rounded(body), fh, indent=1, default=float)
    return f

def main():
    if len(sys.argv) != 6: sys.exit('usage: model.py SEX(M|F) HEIGHT(1..5) MUSCLE(0..4) FAT(0..4) EXAG(0..1)')
    sex = sys.argv[1]; height, muscle, fat = map(int, sys.argv[2:5]); exag = float(sys.argv[5])
    if not (sex in ('M', 'F') and 1 <= height <= 5 and 0 <= muscle <= 4 and 0 <= fat <= 4 and 0 <= exag <= 1): sys.exit('input out of range')
    body = make(sex, height, muscle, fat, exag)
    print(write(body), 'abduction', body['rest_abduction_deg'], 'flags', body['flags'] or 'none')

if __name__ == '__main__': main()
