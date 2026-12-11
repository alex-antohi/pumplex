# plan/arm_general/anat.py: what the JOINTS decide (owner: "what is correct from body parts, joints and limb length"). Three scans on the 5 bodies, true joints.json ranges (wrist sideways -20 radial .. +30 ulnar), 1 deg inside every limit.
#   a) bar curl: for each grip width, the largest elbow bend with the hands ON the bar (wrist takes its legal deviation), upper arm within 10 deg of still
#   b) upright row: for each grip width, the highest bar at which the elbow can sit at shoulder-joint height (not above), upper arm near the scapular plane
#   c) press: the grip width at which the forearm is vertical from the front at the rack
from common import *
import ag
G = ag.G; M = 1.0; PH = np.linspace(-math.pi, math.pi, 72, endpoint=False)
def over(v, lo, hi): return max(0.0, lo - v, v - hi)
def states(sk, g, tw, wflex, elev=None):
    out = []
    for h_ in G['hangs']:
        B = ik.arm_ik_batch(sk, g['F'], g['a'], PH, g['elev'] if elev is None else elev, g['prot'], hang=h_, e_min=G['e_min'])
        for j in range(72):
            if B['short'][j]: continue
            r = ik.batch_entry(B, j); sh = min(rep.sh_excess(br, (-90.0 + M, 90.0 - M)) for br in (tuple(r['q'][:3]), r['alt']))
            r['exc'] = sh + over(r['q'][3], 0, 150) + over(r['q'][4], tw[0] + M, tw[1] - M) + over(r['wrist'][0], -wflex + M, wflex - M) + over(r['wrist'][1], -20.0 + M, 30.0 - M); out.append(r)
    return out
which = sys.argv[1:] or ['a', 'b', 'c']; OUT = {}
for b in BODIES:
    sk = skel(b); L = solve.landmarks(sk); S = sk['J']['shoulder_L']; sw = L['sw']; arm = L['arm']
    if 'a' in which:
        rows = []
        for w in np.arange(0.90, 1.71, 0.05):
            goal_fn, info = ag.plan_path(sk, L, dict(ag.LIFTS['curl_bar'], width=float(w))); best = None
            for u in np.linspace(0, 1, 51):
                g = goal_fn(float(u)); ok = [r for r in states(sk, g, (-5.0, 85.0), 55.0) if r['exc'] <= 0 and math.degrees(math.acos(max(-1, min(1, float(ik.unit(r['E'] - r['S']) @ g['still']))))) <= 10.0]
                if not ok: break
                r = min(ok, key=lambda r: abs(r['wrist'][1])); best = (float(r['q'][3]), float(r['q'][4]), float(r['wrist'][1]), float(u))
            rows.append((float(w), best))
        top = max(rows, key=lambda t: (t[1][0] if t[1] else 0, -t[0])); OUT['curl|' + b] = rows
        print('a curl %s: elbow max by width: %s | best width %.2f -> elbow %.0f (twist %.0f, wrist sideways %.0f)' % (b, ' '.join('%.2f:%s' % (w, '%.0f' % x[0] if x else '-') for w, x in rows), top[0], top[1][0], top[1][1], top[1][2]), flush=True)
    if 'b' in which:
        cb = sk['parts']['chest'].get('mesh_box', sk['parts']['chest']['box']); bb = sk['parts']['belly'].get('mesh_box', sk['parts']['belly']['box']); elev = 3.0; zsh = float(S[2]) + elev; P = math.radians(G['plane_abd']); n = np.array([math.sin(P), -math.cos(P), 0.0]); rows = []
        for w in np.arange(0.90, 1.91, 0.05):
            goal_fn, info = ag.plan_path(sk, L, dict(ag.LIFTS['upright_safe'], width=float(w))); g = goal_fn(1.0); hit = None
            for z in np.arange(float(S[2]) + 2.0, float(S[2]) - 30.0, -1.0):
                front = float(cb['y'][0]) if z >= float(cb['z'][0]) else float(bb['y'][0]); g2 = dict(g, F=np.array([g['F'][0], front - G['pull_gap'] * arm, z]))
                ok = [r for r in states(sk, g2, (-80.0, 5.0), 55.0, elev) if r['exc'] <= 0 and abs(math.degrees(math.asin(max(-1, min(1, float(ik.unit(r['E'] - r['S']) @ n)))))) <= 20.0 and r['E'][0] < S[0] and abs(r['E'][2] - zsh) <= 1.0]
                if ok: r = min(ok, key=lambda r: abs(r['E'][2] - zsh)); hit = (float(z), float(r['E'][2] - z), float(r['wrist'][1]), float(r['wrist'][0]), float(r['q'][3])); break
            rows.append((float(w), hit))
        OUT['row|' + b] = rows; first = next(((w, h) for w, h in rows if h), None)
        print('b row %s (shoulder z %.0f, lower chest z %.1f): highest bar z with the elbow at shoulder height, by width: %s | narrowest %s' % (b, zsh, float(L['pts']['lower_chest'][2]), ' '.join('%.2f:%s' % (w, '%.0f' % h[0] if h else '-') for w, h in rows), ('%.2f sw: bar z %.0f = %.0f px under the shoulder, elbow %.1f over the fist, wrist ulnar %.0f flex %.0f, elbow bend %.0f' % (first[0], first[1][0], zsh - first[1][0], first[1][1], first[1][2], first[1][3], first[1][4])) if first else 'none'), flush=True)
    if 'c' in which:
        rows = []
        for w in np.arange(0.90, 1.51, 0.025):
            goal_fn, info = ag.plan_path(sk, L, dict(ag.LIFTS['press_bar'], width=float(w))); g = goal_fn(0.0); ok = [r for r in states(sk, g, (-80.0, 5.0), 12.0) if r['exc'] <= 0]
            if not ok: rows.append((float(w), None)); continue
            def side(r): f = ik.unit(r['W'] - r['E']); return math.degrees(math.atan2(abs(f[1]), max(1e-6, f[2])))
            smin = min(side(r) for r in ok); r = min((r for r in ok if side(r) <= smin + 2.0), key=lambda r: abs(ik.unit(r['W'] - r['E'])[0])); f = ik.unit(r['W'] - r['E']); rows.append((float(w), (math.degrees(math.asin(f[0])), side(r))))
        OUT['press|' + b] = rows; good = [(abs(x[0]), w, x) for w, x in rows if x]; bw = min(good)[1:] if good else None
        print('c press %s: forearm lean-in at the rack (front view) by width: %s | vertical at %s' % (b, ' '.join('%.2f:%s' % (w, '%+.0f' % x[0] if x else '-') for w, x in rows[::2]), ('%.3f sw (lean %+.1f, side lean %.0f)' % (bw[0], bw[1][0], bw[1][1])) if bw else 'none'), flush=True)
json.dump(OUT, open(os.path.join(HERE, 'anat.json'), 'w'), default=float)
