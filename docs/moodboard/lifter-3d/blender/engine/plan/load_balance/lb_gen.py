# plan/load_balance/lb_gen.py: PROTOTYPE round 4c, "general standing rules": NO family numbers. One set G for every standing lift; a lift gives only gear, grip, hand path (the cached arm track) and its load share.
#  R1 knees soft: G.knee for every lift.
#  R2 what stays over the foot: the SUPPORT POINT P = s x load + (1 - s) x centre of mass (body + load). s = how much the load is carried ON the skeleton: 0 while it hangs below the shoulder joint, 1 once it is G.band (arm lengths) above it.
#     reference = s x mid-foot line + (1 - s) x the centre of mass of the rest frame (pulled into the comfort zone). strictness g = k / (k + G.k0), k = load share: a heavier load is held closer.
#  R4 spine braced: it leans back ONLY for clearance: the load is carried on the skeleton (s) but held in front of the shoulder joint because head / chest are beside it (load not higher than the head top + margin).
#     clearance part of the back shift = min(shift, that offset). Upper back first (soft cap G.thor), then lower back (soft cap G.lumb). Never forward.
#  R3 the rest: hips G.hip, ankles 1 - G.hip (ankles soft cap), the hip hinge closes exactly.   R5 is the order (top joint first = least mass moved) and a check (hip travel <= half the shoulder travel).
# Compares with round 4b (lb_tech.json) and runs two NEW lifts with no tuning. Run: run.sh lb_gen.py
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lblib import *
import checks, copy
sys.argv = sys.argv[:sys.argv.index('--') + 1] + ['NONE'] if '--' in sys.argv else sys.argv + ['--', 'NONE']
from lb_tech import tech_pose, ld_y, geo, smooth_c, softcap, gap_part, rng
G = dict(knee=10.0, k0=0.25, band=0.2, hip=0.7, thor=6.0, lumb=2.0, ankle_cap=3.0, margin=6.0)
NEW = {'press_front_db': {"id": "press_front_db", "title": "Dumbbell press from the front (Arnold start)", "family": "press_load", "implement": {"type": "dumbbell", "grip": "over"}, "load_share": {"total": 0.3},
                          "route": {"start_fwd": 0.2, "start_up": 0.25, "x": [[0, 0.4], [0.5, 0.6], [1, 0.54]]}},
       'high_pull': {"id": "high_pull", "title": "High pull to the chin", "family": "row", "implement": {"type": "bar_short", "grip": "over", "width": 0.96}, "load_share": {"total": 0.3},
                     "path": [{"u": 0.5, "at": "lower_chest", "fwd": 0.05, "up": -0.31}, {"u": 1, "at": "chin", "fwd": 0.1, "up": 0.0}]}}
def gen_track(sk, fr, k, L_):
    kn = G['knee']; J = sk['J']; zsh = float(J['shoulder_L'][2]); ysh = float(J['shoulder_L'][1]); hb = sk['parts']['head'].get('mesh_box', sk['parts']['head']['box']); ztop = float(hb['z'][1]); d_ = dims(sk); mid = d_['mid']
    lo, hi = solve.balance_zone(sk, solve.FAMILY_RULES['_balance']); g = k / (k + G['k0']); out = []; info = []
    def both(f, **a):
        R = fk.fk(sk, tech_pose(sk, f, k=kn, **a), limits='off'); return ld_y(R), float(sys_com(R, k)[1]), float((R['fist']['L'][2] + R['fist']['R'][2]) / 2)
    y0, c0, z0 = both(fr[0]); cref = min(hi, max(lo, c0))
    for f in fr:
        yl, yc, zl = both(f); s = solve.smooth((zl - zsh) / (G['band'] * L_['arm'])); val = lambda **a: (lambda r: s * r[0] + (1 - s) * r[1])(both(f, **a)); P = s * yl + (1 - s) * yc; ref = s * mid + (1 - s) * cref
        yt = ref + (1 - g) * (P - ref); c = yt - P; a = dict(t=0.0, H=0.0, Lb=0.0, Lt=0.0); e = max(0.0, ysh - yl) * s * (1.0 - solve.smooth((zl - ztop) / G['margin']))
        if c > 0 and e > 0:
            cc = min(c, e); lev = val(Lt=1.0) - P; a['Lt'] = softcap(cc / lev, G['thor']); got = val(**a) - P; lev2 = val(**dict(a, Lb=1.0)) - val(**a); a['Lb'] = softcap(max(0.0, cc - got) / lev2, G['lumb'])
        v = val(**a); r = yt - v; lev = (val(**dict(a, t=-1.0)) - v); a['t'] = -softcap((1 - G['hip']) * r / lev, G['ankle_cap']) if abs(lev) > 0.05 else 0.0
        for _ in range(6):
            v = val(**a); v2 = val(**dict(a, H=a['H'] + 0.1)); a['H'] += (yt - v) / ((v2 - v) / 0.1)
        out.append(a); info.append(dict(s=s, e=e, g=g))
    for q in ('t', 'H', 'Lb', 'Lt'):
        sm = smooth_c([o[q] for o in out], 2)
        for o, v in zip(out, sm): o[q] = float(v)
    return out, info
def measure(sk, fr, P, k, gt):
    n = len(fr); mid = dims(sk)['mid']; kn = G['knee']; Rs = [fk.fk(sk, tech_pose(sk, f, k=kn, **a), limits='off') for f, a in zip(fr, P)]; R0 = fk.fk(sk, {}, limits='off'); parts = ('upper_arm_L', 'forearm_L', 'hand_L')
    turn = {p_: [geo(Rs[i]['parts'][p_][:3, :3], Rs[(i + 1) % n]['parts'][p_][:3, :3]) for i in range(n)] for p_ in parts}; ps = [sum(turn[p_][i] for p_ in parts) for i in range(n)]; st = lambda x: max(abs(x[(i + 1) % n] - x[i]) for i in range(n))
    m = dict(t=[a['t'] for a in P], H=[a['H'] for a in P], Lb=[a['Lb'] for a in P], Lt=[a['Lt'] for a in P], load=[ld_y(R) - mid for R in Rs], com=[float(sys_com(R, k)[1]) - mid for R in Rs], hip=[float(R['joints']['pelvis'][1]) - mid for R in Rs],
             sh=[float(R['joints']['shoulder_L'][1]) - mid for R in Rs], head=[float(R['joints']['head_top'][1]) - mid for R in Rs], knee=[float(R['joints']['knee_L'][1]) - mid for R in Rs])
    m['turn'] = max(max(x) for x in turn.values()); m['fist'] = max(float(np.linalg.norm(Rs[(i + 1) % n]['fist']['L'] - Rs[i]['fist']['L'])) for i in range(n)); m['jump'] = max(abs(ps[(i + 1) % n] - ps[i]) for i in range(n)) / (max(ps) or 1)
    m['hgap'] = checks.gear_gap(sk, Rs, gt, 'head')[0]; m['slide'] = max(float(np.linalg.norm(R['joints'][j] - R0['joints'][j])) for R in Rs for j in ('toe_L', 'ankle_L', 'toe_R', 'ankle_R')); m['hstep'] = max(float(np.linalg.norm(Rs[(i + 1) % n]['joints']['head_top'] - Rs[i]['joints']['head_top'])) for i in range(n))
    m['steps'] = (st(m['t']), st(m['H']), st(m['Lt'])); hipj = [h - t_ + kn / 2 for h, t_ in zip(m['H'], m['t'])]; ankj = [t_ + kn / 2 for t_ in m['t']]; m['lim'] = min(hipj) >= -20 and max(ankj) <= 20; m['ratio'] = (max(m['hip']) - min(m['hip'])) / max(1e-6, max(m['sh']) - min(m['sh'])); m['shtr'] = max(m['sh']) - min(m['sh']); return m
OLD = json.load(open(os.path.join(HERE, 'lb_tech.json'))); res = {}
print('y: px from mid-foot. general rules G =', G)
print('\n#### REPRODUCTION of round 4b (largest difference over the 24 frames: deg / px)')
for lid, v in JOBS:
    for b in BODIES:
        sk = skel(b); L_ = solve.landmarks(sk); tr = raw_track(lid, v, b); fr = tr['frames']; k = json.load(open(os.path.join(solve.LIFTS_DIR, lid + '.json')))['load_share']['total']; gt = 'bar' if tr['itype'] in ('bar', 'bar_short') else 'dumbbell'
        P, info = gen_track(sk, fr, k, L_); m = measure(sk, fr, P, k, gt); o = OLD[key(lid, v) + '_' + b]; dd = lambda a, b_: max(abs(x - y) for x, y in zip(a, b_)); res[key(lid, v) + '_' + b] = {q: m[q] for q in ('t', 'H', 'Lb', 'Lt', 'load', 'com', 'hip', 'sh', 'head', 'turn', 'fist', 'jump', 'hgap')}
        print('%-12s %s g %.2f s %.2f..%.2f | leg %s (diff %.1f) hinge %s (diff %.1f) lumbar %.1f (diff %.1f) thoracic %.1f (diff %.1f) | load %s (diff %.1f) COM %s (diff %.1f) head %s (diff %.1f) | steps leg %.2f hinge %.2f thor %.2f head %.1f | hip/shoulder travel %.2f (sh %.1f) | turn %.1f fist %.2f jump %.2f gap %.2f (4b %.2f) slide %.0e lim %s' % (
            key(lid, v), b, info[0]['g'], min(i['s'] for i in info), max(i['s'] for i in info), rng(m['t']), dd(m['t'], o['leg']), rng(m['H']), dd(m['H'], o['hinge']), max(m['Lb']), dd(m['Lb'], o['lumbar']), max(m['Lt']), dd(m['Lt'], o['thoracic']),
            rng(m['load']), dd(m['load'], o['load']), rng(m['com']), dd(m['com'], o['com']), rng(m['head']), dd(m['head'], o['head']), *m['steps'], m['hstep'], m['ratio'], m['shtr'], m['turn'], m['fist'], m['jump'], m['hgap'], o['head_gap'], m['slide'], 'ok' if m['lim'] else 'OVER'), flush=True)
        if b == 'M04' and lid == 'press_bar':
            for i, f in enumerate(fr): print('      %2d: u %.2f | s %.2f e %4.1f | leg %+5.2f | hinge %+5.2f | lumbar %4.1f | thoracic %4.1f | load %+5.1f | COM %+4.1f | hip %+4.1f | shoulder %+5.1f | head %+5.1f   (4b: leg %+5.2f hinge %+5.2f lumbar %4.1f thoracic %4.1f load %+5.1f)' % (i, f['u'], info[i]['s'], info[i]['e'], m['t'][i], m['H'][i], m['Lb'][i], m['Lt'][i], m['load'][i], m['com'][i], m['hip'][i], m['sh'][i], m['head'][i], o['leg'][i], o['hinge'][i], o['lumbar'][i], o['thoracic'][i], o['load'][i]))
print('\n#### NEW LIFTS, no tuning')
for nid, lf in NEW.items():
    for b in BODIES:
        sk = skel(b); L_ = solve.landmarks(sk); p = os.path.join(CACHE, 'new_%s_%s.json' % (nid, b))
        if not os.path.exists(p) and not os.path.exists(p + '.fail'):
            try: lift = solve.load_lift(copy.deepcopy(lf)); tr = solve._solve_lift(sk, lift)
            except Exception as ex: print('%-14s %s ARM SOLVE FAILED (old frame solver): %s' % (nid, b, ex)); open(p + '.fail', 'w').write(str(ex)); continue
            solve.normalise_branch(sk, tr); json.dump({'frames': tr['frames'], 'report': tr['report'], 'itype': lift['implement']['type']}, open(p, 'w'), default=lambda o_: o_.tolist() if hasattr(o_, 'tolist') else float(o_))
        if not os.path.exists(p): print('%-14s %s no arm track' % (nid, b)); continue
        tr = json.load(open(p)); fr = tr['frames']; k = lf['load_share']['total']; gt = 'bar' if tr['itype'] in ('bar', 'bar_short') else 'dumbbell'; P, info = gen_track(sk, fr, k, L_); m = measure(sk, fr, P, k, gt); mid = dims(sk)['mid']
        Ru = [fk.fk(sk, body_pose(f, sk=sk), limits='off') for f in fr]; up = [ld_y(R) - mid for R in Ru]; cu = [float(sys_com(R, k)[1]) - mid for R in Ru]; n = len(fr); tu = max(geo(Ru[i]['parts'][p_][:3, :3], Ru[(i + 1) % n]['parts'][p_][:3, :3]) for i in range(n) for p_ in ('upper_arm_L', 'forearm_L', 'hand_L'))
        print('%-14s %s g %.2f s %.2f..%.2f | leg %s hinge %s lumbar %.1f thoracic %.1f | load %s (upright %s) COM %s (upright %s) | hip %s shoulder %s head %s | hip/shoulder travel %.2f | steps leg %.2f hinge %.2f thor %.2f head %.1f | turn %.1f (upright %.1f) fist %.2f jump %.2f head gap %.2f | slide %.0e lim %s | arm report %s' % (
            nid, b, info[0]['g'], min(i['s'] for i in info), max(i['s'] for i in info), rng(m['t']), rng(m['H']), max(m['Lb']), max(m['Lt']), rng(m['load']), rng(up), rng(m['com']), rng(cu), rng(m['hip']), rng(m['sh']), rng(m['head']), m['ratio'], *m['steps'], m['hstep'], m['turn'], tu, m['fist'], m['jump'], m['hgap'], m['slide'], 'ok' if m['lim'] else 'OVER', [(r_['what'][:24], r_['by']) for r_ in tr['report']][:2]), flush=True)
        if b == 'M04':
            for i, f in enumerate(fr[:13]): print('      %2d: u %.2f | s %.2f e %4.1f | leg %+5.2f | hinge %+5.2f | lumbar %4.1f | thoracic %4.1f | load %+5.1f | COM %+4.1f | hip %+4.1f | shoulder %+5.1f | head %+5.1f' % (i, f['u'], info[i]['s'], info[i]['e'], m['t'][i], m['H'][i], m['Lb'][i], m['Lt'][i], m['load'][i], m['com'][i], m['hip'][i], m['sh'][i], m['head'][i]))
json.dump(res, open(os.path.join(HERE, 'lb_gen.json'), 'w'), default=float)
