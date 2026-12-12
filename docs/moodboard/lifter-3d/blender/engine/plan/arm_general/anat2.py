# plan/arm_general/anat2.py: second pass. a2) bar curl on a finer/narrower width range, and WHICH joint stops it. b2) row: the highest elbow (never above the shoulder joint, never under the fist) the joints allow, per grip width.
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
            r['parts'] = dict(shoulder=sh, elbow=over(r['q'][3], 0, 150), twist=over(r['q'][4], tw[0] + M, tw[1] - M), wflex=over(r['wrist'][0], -wflex + M, wflex - M), wdev=over(r['wrist'][1], -20.0 + M, 30.0 - M)); r['exc'] = sum(r['parts'].values()); out.append(r)
    return out
which = sys.argv[1:] or ['a', 'b']; OUT = {}
for b in BODIES:
    sk = skel(b); L = solve.landmarks(sk); S = sk['J']['shoulder_L']; arm = L['arm']
    if 'a' in which:
        for tol in (10.0, 20.0):
            rows = []
            for w in np.arange(0.60, 1.21, 0.05):
                goal_fn, info = ag.plan_path(sk, L, dict(ag.LIFTS['curl_bar'], width=float(w))); best = None; why = 'path end (chest)'
                for u in np.linspace(0, 1, 51):
                    g = goal_fn(float(u)); st = [r for r in states(sk, g, (-5.0, 85.0), 55.0) if math.degrees(math.acos(max(-1, min(1, float(ik.unit(r['E'] - r['S']) @ g['still']))))) <= tol]; ok = [r for r in st if r['exc'] <= 0]
                    if not ok:
                        why = 'unreachable' if not st else '+'.join('%s %.0f' % (k, v) for k, v in min(st, key=lambda r: r['exc'])['parts'].items() if v > 0); break
                    r = min(ok, key=lambda r: abs(r['wrist'][1])); best = (float(r['q'][3]), float(r['q'][4]), float(r['wrist'][1]), float(u))
                rows.append((float(w), best, why))
            OUT['curl%d|%s' % (tol, b)] = rows; top = max(rows, key=lambda t: (round(t[1][0]) if t[1] else 0, -abs(t[1][2]) if t[1] else 0))
            print('a2 curl %s upper arm within %d: %s | best %.2f sw: elbow %.0f twist %.0f wrist sideways %.0f, stops by: %s' % (b, tol, ' '.join('%.2f:%s' % (w, '%.0f' % x[0] if x else '-') for w, x, y in rows), top[0], top[1][0], top[1][1], top[1][2], top[2]), flush=True)
            print('   stops: ' + ' | '.join('%.2f %s' % (w, y) for w, x, y in rows[::2]), flush=True)
    if 'b' in which:
        cb = sk['parts']['chest'].get('mesh_box', sk['parts']['chest']['box']); bb = sk['parts']['belly'].get('mesh_box', sk['parts']['belly']['box']); elev = 3.0; zsh = float(S[2]) + elev; P = math.radians(G['plane_abd']); n = np.array([math.sin(P), -math.cos(P), 0.0]); rows = []
        for w in np.arange(0.90, 1.91, 0.10):
            goal_fn, info = ag.plan_path(sk, L, dict(ag.LIFTS['upright_safe'], width=float(w))); g = goal_fn(1.0); hit = None
            for z in np.arange(float(S[2]) + 2.0, float(S[2]) - 30.0, -2.0):
                front = float(cb['y'][0]) if z >= float(cb['z'][0]) else float(bb['y'][0]); g2 = dict(g, F=np.array([g['F'][0], front - G['pull_gap'] * arm, z]))
                ok = [r for r in states(sk, g2, (-80.0, 5.0), 55.0, elev) if r['exc'] <= 0 and abs(math.degrees(math.asin(max(-1, min(1, float(ik.unit(r['E'] - r['S']) @ n)))))) <= 20.0 and r['E'][0] < S[0] and r['E'][2] <= zsh + 1.0 and r['E'][2] >= z]
                if ok:
                    r = max(ok, key=lambda r: r['E'][2]); c = (float(r['E'][2] - zsh), float(z - zsh), float(r['E'][2] - z), float(r['q'][3]), float(r['wrist'][1]))
                    if hit is None or c[0] > hit[0] + 0.25: hit = c
            rows.append((float(w), hit))
        OUT['row|' + b] = rows; good = [(w, h) for w, h in rows if h]; top = max(h[0] for w, h in good) if good else None; pick = next(((w, h) for w, h in good if h[0] >= top - 1.0), None)
        print('b2 row %s: highest elbow vs the shoulder joint by width: %s | derived width %s' % (b, ' '.join('%.1f:%s' % (w, '%+.0f' % h[0] if h else '-') for w, h in rows), ('%.1f sw: elbow %+.1f vs shoulder, bar %.0f under the shoulder, elbow %.1f over the fist, bend %.0f, wrist ulnar %.0f' % (pick[0], pick[1][0], -pick[1][1], pick[1][2], pick[1][3], pick[1][4])) if pick else 'none'), flush=True)
json.dump(OUT, open(os.path.join(HERE, 'anat2.json'), 'w'), default=float)
