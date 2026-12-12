# plan/load_balance/lb_tech.py: PROTOTYPE round 4b, "technique": one default per family, a weighted multi-joint yield. The arm tracks (cache/) and the engine are read, never changed.
# Body posture of a frame = soft knees k (fixed per family) + leg lean t (the line ankle -> hip about the ankle, + forward) + hip hinge H (pelvis and everything above it about the hip joints, + forward)
#                           + lumbar Lb and thoracic Lt extension (deg back, never forward). Leg chain: shin = t + k/2 forward, thigh = t - k/2, so soft knees alone keep the hip over the ankle;
#                           hip joint flexion = H - t + k/2, ankle dorsiflexion = t + k/2 (shoe flat), pelvis translate so the ankle joint does not move (feet planted).
# Yield: the tracked point (press: the load, target = the mid-foot line + (1 - strict) x its upright distance; others: the centre of mass, target = rest value + (1 - hold) x its travel) needs a shift c.
#        Each joint takes its share w of c (angle = w c / lever, lever = px per deg measured on fk), shares for a BACK shift and for a FORWARD shift; soft caps; the hip hinge then closes the rest exactly (Newton). 2 smoothing passes round the loop.
# Run: run.sh lb_tech.py [detail]
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lblib import *
import checks
args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
TECH = {
 'press': dict(kind='load_line', g=0.75, knee=12.0, knee_top=8.0, back=dict(ankle=0.15, hip=0.40, lumbar=0.10, thoracic=0.35), fwd=dict(ankle=0.30, hip=0.70), caps=dict(lumbar=4.0, thoracic=9.0, ankle=3.0)),
 'curl':  dict(kind='com_hold', g=0.5, knee=10.0, back=dict(ankle=0.40, hip=0.60), fwd=dict(ankle=0.40, hip=0.60), caps=dict(ankle=3.0)),
 'arc':   dict(kind='com_hold', g=0.5, knee=10.0, back=dict(ankle=0.40, hip=0.60), fwd=dict(ankle=0.40, hip=0.60), caps=dict(ankle=3.0)),
 'row':   dict(kind='com_hold', g=0.5, knee=10.0, back=dict(ankle=0.40, hip=0.60), fwd=dict(ankle=0.40, hip=0.60), caps=dict(ankle=3.0)),
 'shrug': dict(kind='com_hold', g=0.5, knee=10.0, back=dict(ankle=0.40, hip=0.60), fwd=dict(ankle=0.40, hip=0.60), caps=dict(ankle=3.0))}
FAM = {'press_bar': 'press', 'press_db': 'press', 'curl_bar': 'curl', 'curl_db': 'curl', 'hammer': 'curl', 'raise': 'arc', 'front_raise': 'arc', 'upright': 'row', 'shrug': 'shrug'}
_rest = {}
def tech_pose(sk, f, t=0.0, k=0.0, H=0.0, Lb=0.0, Lt=0.0):
    ff = dict(f); ff['lean'] = None; ff['spine'] = None; p = solve.track_pose(ff)
    if Lb or Lt: p['j_belt'] = {'flexion_extension': -Lb}; p['j_chest'] = {'flexion_extension': -Lt}
    for s_ in 'LR': p['hip_' + s_] = {'flexion_extension': H - t + k / 2}; p['knee_' + s_] = {'flexion': k}; p['ankle_' + s_] = {'dorsiflexion_plantarflexion': t + k / 2}
    p['pelvis'] = {'flexion_extension': H}
    # feet planted: the pelvis is moved so that the ankle joint is where it is at rest (legs only: cheap closed form on the three joints)
    J = sk['J']; hp, kn, an, pv = J['hip_L'], J['knee_L'], J['ankle_L'], J['pelvis']; rx = fk.rx; r = math.radians
    hipw = pv + rx(r(H)) @ (hp - pv); Rt = rx(r(H)) @ rx(-r(H - t + k / 2)); knw = hipw + Rt @ (kn - hp); anw = knw + Rt @ rx(r(k)) @ (an - kn); tr_ = an - anw
    p['pelvis'].update({'translate_x': 0.0, 'translate_y': float(tr_[1]), 'translate_z': float(tr_[2])}); return p
def ld_y(R): return float((R['fist']['L'][1] + R['fist']['R'][1]) / 2)
def geo(Ra, Rb): return math.degrees(math.acos(max(-1.0, min(1.0, (np.trace(Ra.T @ Rb) - 1) / 2))))
def smooth_c(x, passes):
    x = np.array(x, float)
    for _ in range(passes): x = 0.25 * np.roll(x, 1) + 0.5 * x + 0.25 * np.roll(x, -1)
    return list(x)
def softcap(v, cap): return cap * math.tanh(v / cap) if cap else v
def solve_track(sk, fr, T, k_share, mid):
    KN = lambda f: T['knee'] + (T.get('knee_top', T['knee']) - T['knee']) * solve.smooth(f['u']); pt = (lambda R: ld_y(R)) if T['kind'] == 'load_line' else (lambda R: float(sys_com(R, k_share)[1])); val = lambda f, **a: pt(fk.fk(sk, tech_pose(sk, f, k=KN(f), **a), limits='off'))
    y0 = [val(f) for f in fr]; ref = mid if T['kind'] == 'load_line' else y0[0]; out = []
    if T['kind'] == 'com_hold': lo, hi = solve.balance_zone(sk, solve.FAMILY_RULES['_balance']); ref = min(hi, max(lo, ref))
    for f, y in zip(fr, y0):
        yt = ref + (1 - T['g']) * (y - ref); c = yt - y; W = T['back'] if c > 0 else T['fwd']; a = dict(t=0.0, H=0.0, Lb=0.0, Lt=0.0); nm = {'ankle': 't', 'hip': 'H', 'lumbar': 'Lb', 'thoracic': 'Lt'}; sg = {'t': -1.0, 'H': -1.0, 'Lb': 1.0, 'Lt': 1.0}
        for j, w in W.items():
            if j == 'hip' or not w: continue
            q = nm[j]; lev = (val(f, **{q: 1.0}) - y); ang = w * c / lev if abs(lev) > 0.05 else 0.0; cap = T['caps'].get(j)
            a[q] = softcap(ang, cap) if cap else ang
        for _ in range(6):                                                     # the hip hinge closes the rest
            v = val(f, **a); v2 = val(f, **dict(a, H=a['H'] + 0.1)); a['H'] += (yt - v) / ((v2 - v) / 0.1)
        out.append(a)
    for q in ('t', 'H', 'Lb', 'Lt'):
        s = smooth_c([o[q] for o in out], 2)
        for o, v in zip(out, s): o[q] = float(v)
    return out, y0
def gap_part(sk, Rs, gtype, part):
    for R in Rs: R['parts'][part] = R['parts'][part + '_L']
    return checks.gear_gap(sk, Rs, gtype, part)[0]
def rng(x): return '%+.1f..%+.1f' % (min(x), max(x))
res = {}
if 'NONE' not in args: print('all y: px from mid-foot, + = toward the heel. angles deg. leg = leg lean (ankle->hip line), hinge = hip hinge (pelvis + torso), + = forward; lumbar / thoracic = lean BACK')
for lid, v in (JOBS if 'NONE' not in args else []):
    T = TECH[FAM[lid]]
    for b in BODIES:
        sk = skel(b); d_ = dims(sk); mid = d_['mid']; tr = raw_track(lid, v, b); fr = tr['frames']; n = len(fr); lift = json.load(open(os.path.join(solve.LIFTS_DIR, lid + '.json'))); ks = lift['load_share']['total']; gt = 'bar' if tr['itype'] in ('bar', 'bar_short') else 'dumbbell'
        P, y0 = solve_track(sk, fr, T, ks, mid); KN = lambda f: T['knee'] + (T.get('knee_top', T['knee']) - T['knee']) * solve.smooth(f['u']); kn = T['knee']; kns = [KN(f) for f in fr]; poses = [tech_pose(sk, f, k=KN(f), **a) for f, a in zip(fr, P)]; Rs = [fk.fk(sk, p, limits='off') for p in poses]; R0 = fk.fk(sk, {}, limits='off'); Ru = [fk.fk(sk, body_pose(f, sk=sk), limits='off') for f in fr]
        parts = ('upper_arm_L', 'forearm_L', 'hand_L'); turn = {p_: [geo(Rs[i]['parts'][p_][:3, :3], Rs[(i + 1) % n]['parts'][p_][:3, :3]) for i in range(n)] for p_ in parts}; ps = [sum(turn[p_][i] for p_ in parts) for i in range(n)]
        fist = max(float(np.linalg.norm(Rs[(i + 1) % n]['fist']['L'] - Rs[i]['fist']['L'])) for i in range(n)); jump = max(abs(ps[(i + 1) % n] - ps[i]) for i in range(n)) / (max(ps) or 1); tmax = max(max(x) for x in turn.values())
        st = lambda a: max(abs(a[(i + 1) % n] - a[i]) for i in range(n)); t = [a['t'] for a in P]; H = [a['H'] for a in P]; Lb = [a['Lb'] for a in P]; Lt = [a['Lt'] for a in P]
        hipj = [h - t_ + k_ / 2 for h, t_, k_ in zip(H, t, kns)]; ankj = [t_ + k_ / 2 for t_, k_ in zip(t, kns)]; load = [ld_y(R) - mid for R in Rs]; com = [float(sys_com(R, ks)[1]) - mid for R in Rs]; comu = [float(sys_com(R, ks)[1]) - mid for R in Ru]
        hip = [float(R['joints']['pelvis'][1]) - mid for R in Rs]; knee = [float(R['joints']['knee_L'][1]) - mid for R in Rs]; sh = [float(R['joints']['shoulder_L'][1]) - mid for R in Rs]; head = [float(R['joints']['head_top'][1]) - mid for R in Rs]
        hstep = max(float(np.linalg.norm(Rs[(i + 1) % n]['joints']['head_top'] - Rs[i]['joints']['head_top'])) for i in range(n))
        slide = max(float(np.linalg.norm(R['joints'][j] - R0['joints'][j])) for R in Rs for j in ('toe_L', 'ankle_L', 'toe_R', 'ankle_R')); drop = max(float(R0['joints']['pelvis'][2] - R['joints']['pelvis'][2]) for R in Rs)
        ferr = max(float(np.linalg.norm(fk.fk(sk, body_pose(f, sk=sk), limits='off')['fist']['L'] - np.array(f['fist']))) for f in fr[:3])
        hg = checks.gear_gap(sk, Rs, gt, 'head')[0]; hgu = checks.gear_gap(sk, Ru, gt, 'head')[0]; tg = gap_part(sk, Rs, gt, 'thigh'); tgu = gap_part(sk, Ru, gt, 'thigh'); top = max(range(n), key=lambda i: fr[i]['u'])
        nu = len(Ru); tu = max(geo(Ru[i]['parts'][p_][:3, :3], Ru[(i + 1) % nu]['parts'][p_][:3, :3]) for i in range(nu) for p_ in parts); print('   upright turn %.1f knee %.0f..%.0f' % (tu, min(kns), max(kns)))
        lim = (min(hipj) >= -20 and max(ankj) <= 20 and min(ankj) >= -50 and max(Lb) <= 10 and max(Lt) <= 15)
        K = key(lid, v) + '_' + b; res[K] = dict(leg=t, hinge=H, lumbar=Lb, thoracic=Lt, hip_joint=hipj, ankle_joint=ankj, load=load, com=com, hip=hip, knee=knee, shoulder=sh, head=head, turn=tmax, fist=fist, jump=jump, head_gap=hg, thigh_gap=tg, slide=slide)
        print('%-12s %s | knee %.0f | leg %s st %.2f | hinge %s st %.2f | lumbar %.1f thoracic %.1f (st %.2f) | joints: hip %s ankle %s lim %s | load %s (upright %s) | COM %s (upright %s) | hip px %s knee px %s sh %s head %s (step %.1f) | top load/sh/hip %+.1f/%+.1f/%+.1f | turn %.1f fist %.2f jump %.2f | head gap %.2f (was %.2f) thigh gap %.2f (was %.2f) | slide %.0e hip drop %.2f' % (
            key(lid, v), b, kn, rng(t), st(t), rng(H), st(H), max(Lb), max(Lt), st(Lt), rng(hipj), rng(ankj), 'ok' if lim else 'OVER', rng(load), rng([ld_y(R) - mid for R in Ru]), rng(com), rng(comu), rng(hip), rng(knee), rng(sh), rng(head), hstep, load[top], sh[top], hip[top], tmax, fist, jump, hg, hgu, tg, tgu, slide, drop), flush=True)
        if b == 'M04' and (lid in ('press_bar',) or 'detail' in args):
            for i, f in enumerate(fr): print('      %2d: u %.2f | leg %+5.2f | hinge %+5.2f | lumbar %4.1f | thoracic %4.1f | load %+5.1f | COM %+4.1f | knee px %+4.1f | hip px %+4.1f | shoulder %+5.1f | head %+5.1f | bar z %.1f' % (i, f['u'], t[i], H[i], Lb[i], Lt[i], load[i], com[i], knee[i], hip[i], sh[i], head[i], float(Rs[i]['fist']['L'][2])))
if 'NONE' not in args: json.dump(res, open(os.path.join(HERE, 'lb_tech.json'), 'w'), default=float)
