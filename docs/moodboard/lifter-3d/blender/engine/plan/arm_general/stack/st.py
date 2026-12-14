# plan/arm_general/stack/st.py: the overhead lockout stack. Reads the LIVE engine (read-only, no bytecode written). Numbers only.
#   python st.py            today's lockout, 2 presses x 5 bodies: where bar, shoulder, hips sit against mid-foot, and what the posture did
#   python st.py rule       the lockout rule (strictness rises to 1 with the lock factor; the legs carry the stack) against today
import sys, os, json, math, copy, pickle
sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__)); ENG = os.path.abspath(os.path.join(HERE, '..', '..', '..')); sys.path.insert(0, ENG); sys.path.insert(0, os.path.join(ENG, 'tests'))
import numpy as np
from common import BODIES, skel, lift_path, step_metrics
import fk, solve, checks
S0 = solve.FAMILY_RULES['_standing']; CACHE = os.path.join(HERE, 'arm_tracks.pkl')
def arm_tracks(bodies, lifts):
    D = pickle.load(open(CACHE, 'rb')) if os.path.exists(CACHE) else {}
    for lid in lifts:
        for b in bodies:
            if (lid, b) in D: continue
            solve.BALANCE = False; tr = solve.solve_lift(skel(b), lift_path(lid), None); solve.BALANCE = True; D[(lid, b)] = tr; pickle.dump(D, open(CACHE, 'wb'))
    return D
def measure(sk, tr, lift, share):
    fr = tr['frames']; n = len(fr); mid = checks.foot_y(sk, 0.5); Rs = [fk.fk(sk, solve.track_pose(f), limits='off') for f in fr]; top = max(range(n), key=lambda i: fr[i]['u']); R = Rs[top]; J = R['joints']; ly = checks.load_y(R)
    gt = 'bar' if lift['implement']['type'] in ('bar', 'bar_short') else 'dumbbell'; g = share / (share + S0['k0']); ud = max(abs(checks.load_y(fk.fk(sk, solve.track_pose(dict(f, lean=None, spine=None, legs=None)), limits='off')) - mid) for f in fr)
    ll = checks.load_line_check(sk, Rs, [f['u'] for f in fr], strict=g, upright_dist=ud); pc = checks.posture_checks(sk, fr, Rs); lc = checks.leg_checks(sk, fr, Rs, press=True); m = step_metrics(sk, fr, solve.track_pose)
    f = fr[top]; return dict(bar=ly - mid, sh=float(J['shoulder_L'][1]) - ly, pel=float(J['pelvis'][1]) - ly, hip=float(J['hip_L'][1]) - ly, ank=float(J['ankle_L'][1]) - mid, stack=max(abs(float(J[j][1]) - ly) for j in ('shoulder_L', 'pelvis')), H=f['lean']['theta'], t=f['legs']['ankle'] - f['legs']['knee'] / 2, ankle=f['legs']['ankle'],
                             Lb=-f['spine']['j_belt'], Lt=-f['spine']['j_chest'], g=g, ud=ud, line=ll['ok'], line_max=ll['max_abs_px'], line_lim=ll['limit_px'], posture=pc['ok'], legs=lc['ok'], bad=[k for k, v in list(pc['lines'].items()) + list(lc['lines'].items()) if not v],
                             com=float(solve.total_com(R, None, share)[1]) - mid, head=checks.gear_gap(sk, Rs, gt, 'head')[0], turn=m['turn_max'], fist=m['fist_step'], jump=m['jump'], Hr=[min(x['lean']['theta'] for x in fr), max(x['lean']['theta'] for x in fr)], tr_=[min(x['legs']['ankle'] - x['legs']['knee'] / 2 for x in fr), max(x['legs']['ankle'] - x['legs']['knee'] / 2 for x in fr)])
def balance_rule(sk, tr, share, lock_g=True, lock_legs=True, S=None):
    """solve.balance_posture + the lockout rule. lock = s x smooth((load z - head top z) / margin): the factor that already fades the layback. lock_g: strictness g -> g + (1 - g) x lock. lock_legs: the hip share of the sway -> hip x (1 - lock): at lockout the
    hips are locked out (hinge -> 0) and the whole body line leans about the ankles."""
    S = S or S0; L = solve.landmarks(sk); fr = tr['frames']; kn = float(S['knee']); out = []; hb = sk['parts']['head'].get('mesh_box', sk['parts']['head']['box']); ztop = float(hb['z'][1])
    for f in fr:
        I = solve.standing_inputs(sk, f, share, fr[0], S, L); s = I['s']; ref = I['ref']; P = I['P']; lock = s * solve.smooth((I['load_z'] - ztop) / S['margin']); g = I['g'] + (1 - I['g']) * lock if lock_g else I['g']; hip = S['hip'] * (1 - lock) if lock_legs else S['hip']
        def val(**a):
            R = fk.fk(sk, solve._tech_pose(sk, f, k=kn, **a), limits='off'); return s * float((R['fist']['L'][1] + R['fist']['R'][1]) / 2) + (1 - s) * float(solve.total_com(R, None, share)[1])
        yt = ref + (1 - g) * (P - ref); c = yt - P; a = dict(t=0.0, H=0.0, Lb=0.0, Lt=0.0)
        if c > 0 and I['e'] > 0:
            cc = min(c, I['e']); lev = val(Lt=1.0) - P; a['Lt'] = solve._softcap(cc / lev, S['thoracic_cap']); got = val(**a) - P; lev2 = val(**dict(a, Lb=1.0)) - val(**a); a['Lb'] = solve._softcap(max(0.0, cc - got) / lev2, S['lumbar_cap'])
        v = val(**a); lev = val(**dict(a, t=-1.0)) - v; cap = S['ankle_cap'] + (S.get('ankle_lock', 9.0) - S['ankle_cap']) * (lock if lock_legs else 0.0)
        a['t'] = -solve._softcap((1 - hip) * (yt - v) / lev, cap) if abs(lev) > 0.05 else 0.0
        for _ in range(6):
            v = val(**a); v2 = val(**dict(a, H=a['H'] + 0.1)); a['H'] += (yt - v) / ((v2 - v) / 0.1)
        out.append(a)
    n_ = int(S.get('smooth_passes', 2)); Sm = {q: solve._smooth_loop([o[q] for o in out], n_) for q in ('t', 'H', 'Lb', 'Lt')}
    for i, f in enumerate(fr):
        f.update(solve.leg_pose(sk, Sm['t'][i], kn, Sm['H'][i])); f['spine'] = {'j_belt': -Sm['Lb'][i], 'j_chest': -Sm['Lt'][i]}
    return tr
def balance_stack(sk, tr, share, S=None, full=False):
    """solve.balance_posture + the lockout rule K1..K3. lock = s x smooth((load z - head top z) / margin) (the factor that already fades the layback). As lock goes to 1 the hinge stops being a balance tool: it goes to the STACK hinge
    (the load straight over the hip joints, whatever the weight), and the leg lean alone places that stacked line on the foot with today's strictness g (full: straight over mid-foot)."""
    S = S or S0; L = solve.landmarks(sk); fr = tr['frames']; kn = float(S['knee']); out = []; hb = sk['parts']['head'].get('mesh_box', sk['parts']['head']['box']); ztop = float(hb['z'][1]); locks = []
    for f in fr:
        I = solve.standing_inputs(sk, f, share, fr[0], S, L); s = I['s']; ref = I['ref']; P = I['P']; lock = s * solve.smooth((I['load_z'] - ztop) / S['margin']); g = I['g'] + (1 - I['g']) * lock if full else I['g']; locks.append(lock)
        def pose(**a): return fk.fk(sk, solve._tech_pose(sk, f, k=kn, **a), limits='off')
        def val(**a):
            R = pose(**a); return s * float((R['fist']['L'][1] + R['fist']['R'][1]) / 2) + (1 - s) * float(solve.total_com(R, None, share)[1])
        def off(**a):
            R = pose(**a); return float((R['fist']['L'][1] + R['fist']['R'][1]) / 2) - float(R['joints']['hip_L'][1])          # the load behind (+) the hip joints
        yt = ref + (1 - g) * (P - ref); c = yt - P; a = dict(t=0.0, H=0.0, Lb=0.0, Lt=0.0)
        if c > 0 and I['e'] > 0:
            cc = min(c, I['e']); lev = val(Lt=1.0) - P; a['Lt'] = solve._softcap(cc / lev, S['thoracic_cap']); got = val(**a) - P; lev2 = val(**dict(a, Lb=1.0)) - val(**a); a['Lb'] = solve._softcap(max(0.0, cc - got) / lev2, S['lumbar_cap'])
        v = val(**a); lev = val(**dict(a, t=-1.0)) - v; a['t'] = -solve._softcap((1 - S['hip']) * (yt - v) / lev, S['ankle_cap']) if abs(lev) > 0.05 else 0.0
        for _ in range(6):
            v = val(**a); v2 = val(**dict(a, H=a['H'] + 0.1)); a['H'] += (yt - v) / ((v2 - v) / 0.1)
        if lock > 1e-3:
            b = dict(a)
            for _ in range(4):
                for _ in range(4):                                               # K2: the stack hinge (load over the hip joints)
                    o = off(**b); o2 = off(**dict(b, H=b['H'] + 0.1)); b['H'] -= o / ((o2 - o) / 0.1)
                v = val(**b); v2 = val(**dict(b, t=b['t'] + 0.1)); b['t'] += (yt - v) / ((v2 - v) / 0.1); b['t'] = max(-S.get('ankle_lock', 6.0), min(S.get('ankle_lock', 6.0), b['t']))          # K3: the legs place the stacked line
            a['H'] += lock * (b['H'] - a['H']); a['t'] += lock * (b['t'] - a['t'])
        out.append(a)
    n_ = int(S.get('smooth_passes', 2)); Sm = {q: solve._smooth_loop([o[q] for o in out], n_) for q in ('t', 'H', 'Lb', 'Lt')}; top = max(range(len(fr)), key=lambda i: fr[i]['u'])
    for q in ('t', 'H'): Sm[q][top] = out[top][q] if locks[top] > 0.99 else Sm[q][top]
    for i, f in enumerate(fr):
        f.update(solve.leg_pose(sk, Sm['t'][i], kn, Sm['H'][i])); f['spine'] = {'j_belt': -Sm['Lb'][i], 'j_chest': -Sm['Lt'][i]}
    tr['lock'] = locks; return tr
def balance_stack2(sk, tr, share, S=None):
    """the proposed rule. solve.balance_posture as it is, then ONE correction found at the lockout frame and faded in with lock = s x smooth((load z - head top z) / margin):
    K2 the hinge goes to the stack hinge (the load straight over the hip joints), whatever the weight. K3 the legs keep what the balance gave them; they lean further only if the stacked load would be further from mid-foot than the strictness g allows."""
    S = S or S0; L = solve.landmarks(sk); fr = tr['frames']; kn = float(S['knee']); out = []; hb = sk['parts']['head'].get('mesh_box', sk['parts']['head']['box']); ztop = float(hb['z'][1]); locks = []; keep = {}
    for i, f in enumerate(fr):
        I = solve.standing_inputs(sk, f, share, fr[0], S, L); s = I['s']; ref = I['ref']; P = I['P']; g = I['g']; locks.append(s * solve.smooth((I['load_z'] - ztop) / S['margin']))
        def pose(f=f, **a): return fk.fk(sk, solve._tech_pose(sk, f, k=kn, **a), limits='off')
        def val(s=s, pose=pose, **a):
            R = pose(**a); return s * float((R['fist']['L'][1] + R['fist']['R'][1]) / 2) + (1 - s) * float(solve.total_com(R, None, share)[1])
        yt = ref + (1 - g) * (P - ref); c = yt - P; a = dict(t=0.0, H=0.0, Lb=0.0, Lt=0.0)
        if c > 0 and I['e'] > 0:
            cc = min(c, I['e']); lev = val(Lt=1.0) - P; a['Lt'] = solve._softcap(cc / lev, S['thoracic_cap']); got = val(**a) - P; lev2 = val(**dict(a, Lb=1.0)) - val(**a); a['Lb'] = solve._softcap(max(0.0, cc - got) / lev2, S['lumbar_cap'])
        v = val(**a); lev = val(**dict(a, t=-1.0)) - v; a['t'] = -solve._softcap((1 - S['hip']) * (yt - v) / lev, S['ankle_cap']) if abs(lev) > 0.05 else 0.0
        for _ in range(6):
            v = val(**a); v2 = val(**dict(a, H=a['H'] + 0.1)); a['H'] += (yt - v) / ((v2 - v) / 0.1)
        out.append(a); keep[i] = (pose, val, yt)
    top = max(range(len(fr)), key=lambda i: fr[i]['u']); pose, val, yt = keep[top]; b = dict(out[top]); b['Lb'] = b['Lt'] = 0.0
    def off(**a):
        R = pose(**a); return float((R['fist']['L'][1] + R['fist']['R'][1]) / 2) - float(R['joints']['hip_L'][1])
    for _ in range(4):
        for _ in range(4):
            o = off(**b); o2 = off(**dict(b, H=b['H'] + 0.1)); b['H'] -= o / ((o2 - o) / 0.1)
        v = val(**b)
        if v > yt + 1e-6:                                                         # the stacked load is further behind mid-foot than g allows: the legs bring the whole stack forward
            v2 = val(**dict(b, t=b['t'] + 0.1)); b['t'] = min(S.get('ankle_lock', 6.0), b['t'] + (yt - v) / ((v2 - v) / 0.1))
    dH = b['H'] - out[top]['H']; dt = b['t'] - out[top]['t']
    for o, lk in zip(out, locks): o['H'] += lk * dH; o['t'] += lk * dt
    n_ = int(S.get('smooth_passes', 2)); Sm = {q: solve._smooth_loop([o[q] for o in out], n_) for q in ('t', 'H', 'Lb', 'Lt')}
    for i, f in enumerate(fr):
        f.update(solve.leg_pose(sk, Sm['t'][i], kn, Sm['H'][i])); f['spine'] = {'j_belt': -Sm['Lb'][i], 'j_chest': -Sm['Lt'][i]}
    tr['lock'] = locks; tr['stack'] = dict(dH=dH, dt=dt, H=b['H'], lock_top=locks[top], frames_locked=sum(1 for x in locks if x > 0.05)); return tr
def line(tag, lid, b, d): print('%-9s %-9s %s g %.2f | bar %+5.1f from mid-foot (upright %4.1f, line %s %.1f of %.1f) | shoulder %+4.1f hips %+4.1f (pelvis joint %+4.1f) from the bar -> stack %.1f %s | hinge %+5.1f leg lean %+5.1f (ankle %+4.1f) spine %.1f+%.1f | rep: hinge %+.1f..%+.1f leg %+.1f..%+.1f | posture %s legs %s %s | head %.2f turn %.1f fist %.2f jump %.2f' % (
    tag, lid, b, d['g'], d['bar'], d['ud'], 'ok' if d['line'] else 'FAIL', d['line_max'], d['line_lim'], d['sh'], d['hip'], d['pel'], d['stack'], 'ok' if d['stack'] <= 2.0 else 'FAIL', d['H'], d['t'], d['ankle'], d['Lb'], d['Lt'], d['Hr'][0], d['Hr'][1], d['tr_'][0], d['tr_'][1], 'ok' if d['posture'] else 'FAIL', 'ok' if d['legs'] else 'FAIL', d['bad'] or '', d['head'], d['turn'], d['fist'], d['jump']), flush=True)
if __name__ == '__main__':
    args = [a for a in sys.argv[1:] if not a.startswith('--')]; bodies = BODIES; lifts = ['press_bar', 'press_db']; OUT = {}
    for a in sys.argv[1:]:
        if a.startswith('--bodies='): bodies = a[9:].split(',')
    D = arm_tracks(bodies, lifts); modes = [('today', None)] + ([('g to 1', (True, False)), ('rule', 'stack2')] if 'rule' in args else []); shares = [None]
    for a in sys.argv[1:]:
        if a.startswith('--shares='): shares = [None if x == 'default' else float(x) for x in a[9:].split(',')]
    for lid in lifts:
        for b in bodies:
          for sh_ in shares:
            sk = skel(b); lift = solve.load_lift(lift_path(lid), None); share = solve.lift_weight(sk, lift) if sh_ is None else sh_
            for tag, md in modes:
                tr = copy.deepcopy(D[(lid, b)])
                if md is None: solve.balance_posture(sk, tr, None, share)
                elif md == 'stack2': balance_stack2(sk, tr, share); print('          correction: hinge %+.2f leg %+.2f deg, stack hinge %.2f, lock at the top %.2f, frames with lock > 0.05: %d' % (tr['stack']['dH'], tr['stack']['dt'], tr['stack']['H'], tr['stack']['lock_top'], tr['stack']['frames_locked']))
                elif md in ('stack', 'full'): balance_stack(sk, tr, share, full=md == 'full')
                else: balance_rule(sk, tr, share, *md)
                solve.level_head(sk, tr, lift['implement']['type']); d = measure(sk, tr, lift, share); OUT['%s|%s|%s|%.2f' % (lid, b, tag, share)] = d; line(tag, lid, b, d)
    json.dump(OUT, open(os.path.join(HERE, 'st_%s%s.json' % ('rule' if 'rule' in args else 'today', '_shares' if len(shares) > 1 else '')), 'w'), default=float)
