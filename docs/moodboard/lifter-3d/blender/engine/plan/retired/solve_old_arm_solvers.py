# retired in A9 (round 6): the frame-by-frame solver (Goal, make_goal, FrameSolver, prepare_lift), the typed press route and path solver, the old _solve_lift. Needs the old solve.py (plan/retired/solve_before_A9.py) to run.
class Goal:
    """everything the solver needs at one u"""
    def __init__(self): self.fixed = {}; self.fist = None; self.mask = (1, 1, 1); self.theta = 0.0; self.elbow_wish = None; self.lift_px = None; self.neck = 0.0; self.widen = 0.0; self.keep_x = False; self.fv = 0.0; self.lock = 0.0; self.scw = 6.0


def make_goal(sk, L, lift, u, widen=0.0):
    g = Goal(); impl = lift.get('implement', {}); bar = impl.get('type') in ('bar', 'bar_short'); width = impl.get('width', 0.0)
    g.theta = grip_theta(impl, u); fam = FAMILIES[lift['family']]; g.fv = fam['forearm_vertical'] * (1 - smooth(u / 0.8))
    x_half = width / 2.0 + widen / (2 * L['sw'])
    # fixed values of the file
    if 'upper' in lift:
        up_ = lift['upper']; g.fixed[0] = val_u(up_.get('flex', 0.0), u)
        if 'out' in up_: g.fixed[1] = val_u(up_['out'], u)
    if 'elbow' in lift:
        e = lift['elbow']
        if isinstance(e, list): e0 = lift.get('_elbow0_clear') if e[0] == 'clear' else float(e[0]); g.fixed[3] = lin(e0, float(e[1]), u)
        else: g.fixed[3] = float(e)
    if 'arc' in lift:
        a = lift['arc']; fr, to = a['from'], a['to']; E0, P0 = fr['elev'], fr['plane']; E1 = lift['_arc_top_elev'] if 'hand' in to else to['elev']; P1 = to['plane']
        f, ab = dir_to_angles(lin(E0, E1, u), lin(P0, P1, u)); g.fixed[0] = f; g.fixed[1] = ab
    # fist goals
    wps = lift.get('path')
    if wps:
        pts = [(w["u"], place_xyz(L, w, w.get("x", x_half)), w.get("axes", "xyz")) for w in wps]
        smooth_ok = len(pts) >= 3 and len(set(p[2] for p in pts)) == 1
        for (u0, p0, m0), (u1, p1, m1) in zip(pts, pts[1:]):
            if u0 <= u <= u1:
                s = 0.0 if u1 == u0 else (u - u0) / (u1 - u0); g.fist = p0 + (p1 - p0) * s; g.mask = tuple(1 if (c in m0 and c in m1) or (m0 == m1 and c in m0) else 0 for c in 'xyz'); break
        else:
            g.fist = (pts[0][1] if u < pts[0][0] else pts[-1][1]).copy(); g.mask = tuple(1 if c in (pts[0][2] if u < pts[0][0] else pts[-1][2]) else 0 for c in 'xyz')
        if smooth_ok and pts[0][0] <= u <= pts[-1][0]:                 # Catmull-Rom through the waypoints: no kink in the speed at a waypoint (smooth loop check)
            k = max(i for i in range(len(pts) - 1) if pts[i][0] <= u or i == 0); k = min(k, len(pts) - 2)
            P0, P1 = pts[k], pts[k + 1]; Pm = pts[k - 1] if k > 0 else None; Pp = pts[k + 2] if k + 2 < len(pts) else None; h = P1[0] - P0[0]; s = (u - P0[0]) / h if h else 0.0
            m0_ = ((P1[1] - Pm[1]) / (P1[0] - Pm[0]) if Pm else (P1[1] - P0[1]) / h) * h; m1_ = ((Pp[1] - P0[1]) / (Pp[0] - P0[0]) if Pp else (P1[1] - P0[1]) / h) * h
            g.fist = (2*s**3 - 3*s**2 + 1) * P0[1] + (s**3 - 2*s**2 + s) * m0_ + (-2*s**3 + 3*s**2) * P1[1] + (s**3 - s**2) * m1_
    elif bar and width and 'upper' in lift:
        g.fist = np.array([-x_half * L['sw'], 0.0, 0.0]); g.mask = (1, 0, 0)          # curl with a bar: the bar keeps its width (rigid), the arm goes out as much as needed
        g.fixed.pop(1, None)
    # elbow wish
    ew = [w for w in lift.get('elbow_wish', [])]
    if ew:
        pre = [(w['u'], w) for w in ew]; w_ = None
        for (u0, a0), (u1, a1) in zip(pre, pre[1:]):
            if u0 <= u <= u1 and a0.get('out') is not None and a1.get('out') is not None:
                s = 0.0 if u1 == u0 else smooth((u - u0) / (u1 - u0)); g.elbow_wish = np.array([lin(a0[k], a1[k], s) if (a0.get(k) is not None and a1.get(k) is not None) else np.nan for k in ("out", "fwd", "up")])
        if g.elbow_wish is None and len(pre) == 1 and ew[0].get('out') is not None: g.elbow_wish = np.array([ew[0][k] if ew[0].get(k) is not None else np.nan for k in ("out", "fwd", "up")])
    lf = lift.get('lift')
    if lf: g.lift_px = lf['top'] * L['head'] * smooth((u - lf.get('from', 0.0)) / max(1e-6, 1.0 - lf.get('from', 0.0)))
    g.scw = 1.2 if lift.get('scapula_free') else 6.0
    g.lock = lift.get('lockout', 0.0) * smooth((u - 0.7) / 0.3)
    g.neck = -pl([tuple(h) for h in lift.get('head', [])], u)
    return g

# ---------------------------------------------------------------- one frame
class FrameSolver:
    def __init__(self, sk, L, lift):
        self.sk, self.L, self.lift = sk, L, lift; self.fam = FAMILIES[lift['family']]; self.follow = lift.get('scapula_follow', self.fam['follow']); self.nat = self.fam['natural']
        self.shoulder = sk['J']['shoulder_L']; self.nfk = 0; self.neck = 0.0
    def run(self, q):
        self.nfk += 1; return fk.fk_arm(self.sk, arm_pose(q, self.neck))
    def resid(self, q, g, qprev):
        R = self.run(q); r = []
        if g.fist is not None:
            e = (R['fist']['L'] - g.fist) * np.array(g.mask, float); r.append(e * 15.0)
        # grip roll: the hand axis x component = -sin(theta)  (over +1, neutral 0, under -1); the roll about the forearm (twist) is wished near the grip value
        ax = R['grip_axis']['L']; fvec = R['joints']['wrist_L'] - R['joints']['elbow_L']; fvec = fvec / np.linalg.norm(fvec)
        wx = 3.0 * math.sqrt(max(0.0, 1.0 - fvec[0] ** 2)) if abs(g.theta) < 1 else 3.0
        th_ = math.radians(g.theta); a_ = np.array([1.0, 0.0, 0.0]) - fvec[0] * fvec; na = float(np.linalg.norm(a_))
        if na > 0.2:                                  # the whole bar axis, not only its X part: a_ = toward the other hand, perpendicular to the forearm; b_ = thumb forward. over = a_, neutral = b_, under = -a_ (no wrong branch when the forearm leans in)
            a_ = a_ / na; b_ = np.cross(fvec, a_); r.append(3.0 * (ax - (-math.sin(th_) * a_ + math.cos(th_) * b_)))
        else: r.append(np.array([wx * (ax[0] + math.sin(th_)) * 1.0]))
        tw = max(-75.0, min(80.0, g.theta)); r.append(np.array([0.04 * (q[4] - tw), 0.05 * q[2], 0.02 * (q[0] - self.nat[0]), 0.02 * (q[1] - self.nat[1])]))
        if g.elbow_wish is not None:
            ex = R['joints']['elbow_L']; rel = ex - self.shoulder; out = -(rel[0]); fwd = -rel[1]; up = rel[2]; w = g.elbow_wish * self.L["UL"]; dm = np.array([out - w[0], fwd - w[1], up - w[2]]); dm = dm[~np.isnan(dm)]      # a part the family leaves out is not wished (step 0)
            if len(dm): r.append(0.5 * dm)
        if g.lock > 0: r.append(np.array([g.lock * q[3]]))
        if g.fv > 0:
            r.append(g.fv * 6.0 * np.array([fvec[0], fvec[1]]))
        # scapula: rise wish = explicit lift + the rhythm (elevation only), weak protraction wish 0
        E = elevation(q); tgt = (g.lift_px if g.lift_px is not None else 0.0) + self.follow * 6.0 * min(1.0, max(0.0, E - 30.0) / 120.0)
        r.append(np.array([g.scw * (q[5] - min(tgt, 6.0)), 2.0 * q[6]]))
        if qprev is not None: r.append(0.04 * (q - qprev))
        return np.concatenate(r)
    def solve(self, g, q0, qprev=None, iters=80):
        self.neck = g.neck; lo, hi = bounds(); q = np.array(q0, float)
        for k, v in g.fixed.items(): q[k] = v
        free = [i for i in range(7) if i not in g.fixed]
        lo, hi = bounds(elevation(q)); q = np.clip(q, lo, hi)
        for k, v in g.fixed.items(): q[k] = v
        lam = 0.5; r = self.resid(q, g, qprev); c = float(r @ r); slow = 0
        for it in range(iters):
            c_before = c
            J = np.zeros((len(r), len(free)))
            for j, i in enumerate(free):
                y = q.copy(); y[i] += 0.1; J[:, j] = (self.resid(y, g, qprev) - r) / 0.1
            A = J.T @ J; b = J.T @ r; ok = False
            for _try in range(6):
                dq = -np.linalg.solve(A + lam * np.eye(len(free)), b); m = np.abs(dq).max()
                if m > 15.0: dq *= 15.0 / m
                y = q.copy(); y[free] += dq; lo, hi = bounds(elevation(y)); y = np.clip(y, lo, hi)
                for k, v in g.fixed.items(): y[k] = v
                ry = self.resid(y, g, qprev); cy = float(ry @ ry)
                if cy < c: q, r, c, lam, ok = y, ry, cy, max(lam * 0.4, 1e-4), True; break
                lam *= 4.0
            slow = slow + 1 if c_before - c < 1e-6 * (1.0 + c_before) else 0           # stalled on a limit: stop after 4 rounds with no real gain (step 0, time)
            if not ok or m < 2e-4 or slow >= 4: break
        return q, c
    def fist_error(self, q, g):
        R = self.run(q)
        if g.fist is None: return 0.0
        return float(np.linalg.norm((R['fist']['L'] - g.fist) * np.array(g.mask, float)))

SEEDS = [[0, 4, 0, 10, 0, 0, 0], [30, 10, 0, 105, 0, 0, 0], [20, 55, 0, 110, 0, 0, 0], [80, 30, 0, 100, 0, 0, 0], [45, 25, 0, 40, 0, 0, 0], [15, 80, 0, 20, 0, 0, 0], [120, 20, 0, 20, 0, 0, 0]]
def prepare_lift(sk, L, lift):
    """derived numbers that depend on the body: the elbow bend that clears the shorts, the raise's top elevation"""
    fs = FrameSolver(sk, L, lift)
    impl = lift.get('implement', {}); bar = impl.get('type') in ('bar', 'bar_short')
    if isinstance(lift.get('elbow'), list) and lift['elbow'][0] == 'clear':
        up0 = lift.get('upper', {}); f0 = val_u(up0.get('flex', 0.0), 0.0); a0 = val_u(up0.get('out', 0.0), 0.0); th = grip_theta(impl, 0.0); lim = L['shorts_front'] - BAR_R - lift.get('clear_gap', 1.5)
        fs.neck = 0.0
        for e in np.arange(8.0, 80.0, 0.5):
            q = np.array([f0, a0, 0, e, max(-75, min(80, th)), 0, 0]); R = fs.run(q)
            if R['fist']['L'][1] <= lim: break
        lift['_elbow0_clear'] = float(e)
    if 'arc' in lift and 'hand' in lift['arc']['to']:
        to = lift['arc']['to']; zt = L['pts'][to['hand']][2] + to.get('up', 0.0) * L['arm']; P1 = to['plane']; e_fix = lift.get('elbow', 0.0); e_fix = e_fix if isinstance(e_fix, (int, float)) else e_fix[1]
        lo, hi = 20.0, 120.0
        for _ in range(40):
            mid = (lo + hi) / 2; f, a = dir_to_angles(mid, P1); q = np.array([f, a, 0, e_fix, 0, 0, 0]); z = fs.run(q)['fist']['L'][2]
            lo, hi = (mid, hi) if z < zt else (lo, mid)
        lift['_arc_top_elev'] = (lo + hi) / 2
    return lift

def path_goal(sk, L, lift, u, P):
    """the goal of the file at progress u as the path solver wants it: fist goal, handle axis (a bar: along x), shoulder rise, head script"""
    g = make_goal(sk, L, lift, u); return {'u': float(u), 'F': g.fist.copy(), 'a': np.array([1.0, 0.0, 0.0]), 'elev': float(min(6.0, g.lift_px or 0.0)), 'prot': 0.0, 'neck': float(g.neck), 'hang': float(P.get('hang', 0.0))}
def solve_by_path(sk, L, lift, fpr):
    import rep
    P = lift['path_solver']; T = lift.get('tempo', [0, 7, 1, 8, 0]); us = [tempo_u(i / fpr, T) for i in range(fpr)]
    P = dict(P, frames_up=fpr * T[1] / float(sum(T)), fpr=fpr, tempo=list(T))
    if lift.get('route'): goal_fn, info = press_route(sk, L, lift, lift['route'], P.get('e_min', 0.0), lift['implement'].get('width', 0.0))
    else: goal_fn, info = (lambda u: path_goal(sk, L, lift, u, P)), {}
    out = rep.solve_rep(sk, goal_fn, us, P); out['route_info'] = info
    return {'lift': lift.get('id'), 'variant': lift.get('variant'), 'body': sk['id'], 'fpr': fpr, 'frames': out['frames'], 'report': out['report'], 'resolved': {k: lift[k] for k in lift if k.startswith('_')}, 'nfk': 0, 'solver': 'path', 'route_info': out['route_info'], 'fine': out.get('fine')}


def _solve_lift(sk, lift, variant=None, fpr=None, relax=True):
    """-> track dict {'lift', 'body', 'frames': [{'t','u','q':{IDX},'neck','fist':[L],'fist_err'}], 'report': [...]}"""
    lift = load_lift(lift, variant) if not isinstance(lift, dict) or variant else copy.deepcopy(lift)
    fpr = FPR if fpr is None else fpr
    L = landmarks(sk)
    if lift.get('mover'): return solve_by_arm(sk, L, lift, fpr)          # round 6: the general arm rules (families.json _arm)
    lift = prepare_lift(sk, L, lift)
    if lift.get('solver') == 'path': return solve_by_path(sk, L, lift, fpr)          # step 4: the whole rep as one path (rep.py), not frame by frame
    fs = FrameSolver(sk, L, lift); T = lift.get('tempo', [2, 6, 2, 11, 1])
    us = [tempo_u(i / fpr, T) for i in range(fpr)]; uniq = sorted(set(round(u, 6) for u in us)); sol = {}; report = []; qprev = None; widen = 0.0
    for u in uniq:
        g = make_goal(sk, L, lift, u)
        if qprev is None:         # first frame: several seeds, the cheapest natural pose wins
            best = None
            for s in SEEDS:
                q, c = fs.solve(g, s, None)
                if best is None or c < best[1] - 1e-9: best = (q, c)
            q, c = best
        else: q, c = fs.solve(g, qprev, qprev)
        err = fs.fist_error(q, g)
        for _p in range(3):
            if err <= 0.02 or g.fist is None: break
            q, c = fs.solve(g, q, qprev, iters=30); e_new = fs.fist_error(q, g); stuck = e_new > err - 1e-3; err = e_new
            if stuck: break                                                  # no progress: more passes only cost time (step 0)
        if relax and err > 0.05 and g.fist is not None:
            note = None
            impl = lift.get('implement', {})
            if impl.get('type') in ('bar', 'bar_short') and g.mask[0]:           # 2. widen the bar
                g2 = make_goal(sk, L, lift, u, widen=10.0); q2, c2 = fs.solve(g2, q, qprev, iters=30); widen_ok = fs.fist_error(q2, g2) <= 0.05      # 10 px does not help -> no smaller widening does (saves 9 solves)
                for wid in (np.arange(1.0, 10.01, 1.0) if widen_ok else []):
                    g2 = make_goal(sk, L, lift, u, widen=wid); q2, c2 = fs.solve(g2, q, qprev, iters=30); e2 = fs.fist_error(q2, g2)
                    if e2 <= 0.05: q, g, err = q2, g2, e2; note = {'what': 'grip widened', 'by': float(wid), 'unit': 'px'}; break
            if note is None:                                                       # 3. move the goal to the nearest reachable point
                note = {'what': 'goal moved to the nearest reachable point', 'by': round(err, 2), 'unit': 'px'}
            report.append(dict(u=u, **note))
        sol[u] = (q.copy(), g, err); qprev = q
    frames = []
    for i in range(fpr):
        u = round(us[i], 6); q, g, err = sol[u]; R = fk.fk(sk, arm_pose(q, g.neck), limits='report')
        frames.append({'t': i / fpr, 'u': u, 'q': {k: float(q[j]) for j, k in enumerate(IDX)}, 'neck': g.neck, 'fist': [float(v) for v in R['fist']['L']], 'fist_err': float(err), 'lim': R['violations']})
    # the reach report: relax notes per u are listed once with the frames they apply to
    for rp in report: rp['frames'] = [i for i, f in enumerate(frames) if abs(f['u'] - rp['u']) < 1e-5]
    return {'lift': lift.get('id'), 'variant': lift.get('variant'), 'body': sk['id'], 'fpr': fpr, 'frames': frames, 'report': report, 'resolved': {k: lift[k] for k in lift if k.startswith('_')}, 'nfk': fs.nfk}


# ---------------------------------------------------------------- step 6: the press bar routed round the head, built from landmarks of the body (families.json: press_load / bar / route)
def press_route(sk, L, lift, R, e_min, width):
    """-> goal_fn(u): the bar's fist path of a press, a polyline of three legs, parametrised by its length (u = share of the length; the timing is the re-timing's job).
    1 start on the collar (a little in front of the chest); 2 straight up in front of the face (never closer than bar radius + gap to the face); 3 a round corner over the brow; 4 back and up to the lockout:
    `lock_behind` px behind the shoulder joint, as high as the arm reaches with `e_min` deg left in the elbow (the height is the REACH of this body, not a typed number). Also returns an info dict."""
    hb = sk['parts']['head'].get('mesh_box', sk['parts']['head']['box']); J = sk['J']; import ik; gap = BAR_R + R['gap']; xs = [tuple(w) for w in R['x']] if R.get('x') else [(0.0, width / 2.0), (1.0, width / 2.0)]          # x: the half spacing of the hands in sw units over u (a bar: constant; a dumbbell: out, then in)
    floor = (float(hb['x'][1]) + R['inner_reach'] + R['gap']) if R.get('inner_reach') else 0.0          # a dumbbell: its inner plate never closer to the head than gap (thin bodies: the hands go wider than the waypoints)
    def xat(u): return -max(float(np.interp(u, [w[0] for w in xs], [w[1] for w in xs])) * L['sw'], floor)
    x = xat(1.0)
    y0 = L['chest_front'] - R['start_fwd'] * L['arm']; yf = min(y0, L['face_front'] - gap); z0 = L['pts']['collar'][2] + R['start_up'] * L['arm']; z1 = float(hb['z'][1]) + gap
    rise = R['rise']; S = J['shoulder_L'] + np.array([0.0, -R.get('prot_top', 0.0), rise]); yl = float(S[1]) + R['lock_behind']; lo_, hi_ = float(S[2]), float(S[2]) + 2.5 * L['arm']
    for _ in range(40):                                                                         # the highest fist the arm reaches with e_min left in the elbow
        mid = (lo_ + hi_) / 2; lo_, hi_ = (lo_, mid) if ik.arm_ik(sk, np.array([x, yl, mid]), np.array([1.0, 0, 0]), 0.0, rise, R.get('prot_top', 0.0), e_min=R.get('lock_e_min', e_min), iters=3)['short'] else (mid, hi_)
    z2 = lo_
    def unit2(v): return v / np.linalg.norm(v)
    P0, P1, P2 = np.array([yf, z0]), np.array([yf, z1]), np.array([yl, z2]); c = R['corner']
    a_, b_ = P1 + unit2(P0 - P1) * c, P1 + unit2(P2 - P1) * min(c, 0.45 * np.linalg.norm(P2 - P1))                       # round the corner over the brow (quadratic Bezier)
    pts = [P0 + (a_ - P0) * t for t in np.linspace(0, 1, 30)] + [(1 - t) ** 2 * a_ + 2 * t * (1 - t) * P1 + t * t * b_ for t in np.linspace(0, 1, 30)[1:]] + [b_ + (P2 - b_) * t for t in np.linspace(0, 1, 30)[1:]]
    pts = np.array(pts); cum = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
    def goal_fn(u):
        s = min(1.0, max(0.0, u)) * cum[-1]; y = float(np.interp(s, cum, pts[:, 0])); z = float(np.interp(s, cum, pts[:, 1]))
        return {'u': float(u), 'F': np.array([xat(u), y, z]), 'a': np.array([1.0, 0.0, 0.0]), 'elev': rise * smooth((u - R['rise_from']) / (R['rise_to'] - R['rise_from'])), 'prot': R.get('prot_top', 0.0) * smooth((u - R.get('prot_from', 0.6)) / (1.0 - R.get('prot_from', 0.6))),
                'neck': R.get('head_fwd', 0.0) * smooth((u - R.get('head_from', 0.8)) / max(1e-6, 1.0 - R.get('head_from', 0.8))), 'hang': 0.0}
    return goal_fn, {'P0': P0, 'P1': P1, 'P2': P2, 'length': float(cum[-1]), 'lockout_z': float(z2), 'head_top_z': float(hb['z'][1]), 'face_front': float(L['face_front'])}

