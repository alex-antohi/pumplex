# bodygen/check_mesh.py: checks C6 to C9 of spec 6 (ticket T6), from mesh.npz + body.json. No Blender. Run check_model.py first.
# run: uv run --with numpy --with scipy python check_mesh.py      (exit 1 on a FAIL of C6, C7, C8; C9 only warns)
#
# C6, what it measures: the mesh cut exactly at the section z (just below the top of the mesh for the crown), inside the section's
# x window; the 10 mm vertex band is kept as info only. The mesh is a union of tubes, so a
# side of a section where ANOTHER tube touches it (within touch_mm) and reaches farther is not the section's surface there: that
# side is not measured, and is listed. Breadth with an inner side taken by the other leg = twice the outer reach.
import json, os, sys
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree
from scipy import ndimage
from skimage.measure import find_contours
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import model
import tubes
from check_model import BODIES, OUT, cell, render_md

K = model.P['mesh_check']
CHAINS = ('trunk', 'leg_L', 'leg_R', 'arm_L', 'arm_R', 'foot_L', 'foot_R')

def cut(v, q, z):
    """points where the edges of a tube cross the plane z"""
    e = np.stack((q, np.roll(q, -1, axis=1)), axis=2).reshape(-1, 2)
    a, b = v[e[:, 0]], v[e[:, 1]]
    hit = (a[:, 2] > z) != (b[:, 2] > z)
    a, b = a[hit], b[hit]
    return a[:, :2] + (b[:, :2] - a[:, :2]) * ((z - a[:, 2]) / (b[:, 2] - a[:, 2]))[:, None]

def covered(s, T):
    """sides ('out', 'in', 'front', 'back') of a trunk or leg section where another tube touches it and reaches farther"""
    own = 'trunk' if s['chain'] == 'trunk' else 'leg_L'
    ring = model.ring(s['b'], s['front'], s['back'], s['n'], 240) + (s['cx'], 0)
    near = cKDTree(ring)
    sides = {}
    for chain in CHAINS:
        if chain == own: continue
        for dz in (-K['band_mm'], 0, K['band_mm']):
            p = cut(*T[chain], s['z'] + dz)
            if not len(p): continue
            rx = np.abs((p[:, 0] - s['cx']) / (s['b'] / 2)); y = p[:, 1]
            ry = np.abs(y / np.where(y < 0, s['front'], s['back']))
            if not ((rx ** s['n'] + ry ** s['n'] <= 1).any() or near.query(p)[0].min() <= K['touch_mm']): continue
            for side, far, mine in (('out', p[:, 0].max(), s['cx'] + s['b'] / 2), ('in', -p[:, 0].min(), -(s['cx'] - s['b'] / 2)),
                                    ('front', -y.min(), s['front']), ('back', y.max(), s['back'])):
                if far > mine + K['farther_mm']: sides.setdefault(side, set()).add(chain)
    return sides

def c6(body, v, t, T):
    got = []; skipped = []; misses = []; band_got = []   # got: (off / limit, text); skipped: 'section side'
    top = v[:, 2].max() - K['below_top_mm']
    for s in body['sections']:
        if s['chain'] not in ('trunk', 'leg'): continue
        name, hidden = s['name'], covered(s, T)
        half = s['b'] / 2 + K['window_mm']
        lo, hi = (-half, half) if s['chain'] == 'trunk' else (max(0.0, s['cx'] - half), s['cx'] + half)
        def reaches(p):
            p = p[(p[:, 0] >= lo) & (p[:, 0] <= hi)]
            return p if not len(p) else {'out': p[:, 0].max() - s['cx'], 'in': s['cx'] - p[:, 0].min(), 'front': -p[:, 1].min(), 'back': p[:, 1].max()}
        reach = reaches(cut(v, t, min(s['z'], top)))
        band = reaches(v[np.abs(v[:, 2] - s['z']) <= K['band_mm'], :2])
        if not len(reach) or not len(band):
            got.append((float('inf'), '%s: no mesh' % name)); misses.append((name, 'all', float('inf'))); continue
        dims = []   # (label, sides, factor, section)
        other_leg = s['chain'] == 'leg' and hidden.get('in') == {'leg_R'}
        if 'out' not in hidden and ('in' not in hidden or other_leg):
            dims.append(('breadth', ['out'] if other_leg else ['out', 'in'], 2 if other_leg else 1, s['b']))
        else: skipped.append(name + ' breadth')
        free = [k for k in ('front', 'back') if k not in hidden]
        if len(free) == 2: dims.append(('depth', free, 1, s['front'] + s['back']))
        else:
            dims += [(k, [k], 1, s[k]) for k in free]
            skipped += ['%s %s' % (name, k) for k in ('front', 'back') if k in hidden]
        for label, sides, factor, want in dims:
            m, mb = (factor * sum(r[k] for k in sides) for r in (reach, band))
            limit = max(K['tol_mm'], K['tol_share'] * want)
            band_got.append((abs(mb - want) / limit, mb - want, '%s %s' % (name, label)))
            if abs(m - want) > limit: misses.append((name, label, m - want))
            got.append((abs(m - want) / limit, '%s %s %+.1f mm (%.0f vs %.0f, limit %.1f)' % (name, label, m - want, m, want, limit)))
    bad = [t for r, t in sorted(got, reverse=True) if r > 1]
    text = '%d of %d measured over; ' % (len(bad), len(got)) + ('; '.join(bad) if bad else 'worst ' + max(got)[1])
    w = max(band_got)
    row = dict(cell(not bad, text + '; not measured, another tube there: ' + (', '.join(skipped) or 'none')), measured=len(got), skipped=skipped, misses=misses)
    return row, dict(result='%+.1f mm' % w[1], worst=w[2], over=int(sum(r > 1 for r, _, _ in band_got)))

def silhouette(a, b, px):
    """vertex splat -> closed, filled, smoothed bitmap; returns (float image, origin a, origin b) with pixel (i, j) = (a0 + i px, b0 + j px)"""
    a0, b0 = a.min() - 8 * px, b.min() - 8 * px
    ia, ib = np.round((a - a0) / px).astype(int), np.round((b - b0) / px).astype(int)
    m = np.zeros((ia.max() + 9, ib.max() + 9), bool); m[ia, ib] = True
    m = ndimage.binary_closing(m, np.ones((3, 3), bool), iterations=1)
    m = ndimage.binary_fill_holes(m)
    return ndimage.gaussian_filter(m.astype(float), K['shelf_sigma_px']), a0, b0

def turns(a, b):
    """turning angles (deg, + = convex) at points shelf_chord_mm apart along every outline; list of (a, b, angle)"""
    px = K['shelf_px_mm']; chord = K['shelf_chord_mm']
    img, a0, b0 = silhouette(a, b, px)
    out = []
    for c in find_contours(img, 0.5):
        if len(c) < 40 or not np.allclose(c[0], c[-1]): continue
        c = c[:-1] * px + (a0, b0)
        cc = np.vstack((c, c[:1])); s = np.concatenate(([0], np.cumsum(np.linalg.norm(np.diff(cc, axis=0), axis=1))))
        n = max(8, int(round(s[-1] / chord)))
        for k in range(K['shelf_phases']):   # the chord grid is slid by a fraction of a chord: a corner between two points is still seen
            u = (np.arange(n) + k / K['shelf_phases']) * s[-1] / n
            r = np.column_stack((np.interp(u, s, cc[:, 0], period=None), np.interp(u, s, cc[:, 1])))
            d = np.roll(r, -1, axis=0) - r; e = r - np.roll(r, 1, axis=0)
            ang = np.degrees(np.arctan2(e[:, 0] * d[:, 1] - e[:, 1] * d[:, 0], (e * d).sum(axis=1)))
            area = 0.5 * np.sum(r[:, 0] * np.roll(r[:, 1], -1) - np.roll(r[:, 0], -1) * r[:, 1])
            if area < 0: ang = -ang   # + = convex whichever way the outline runs
            out += [(r[i, 0], r[i, 1], ang[i]) for i in range(n)]
    return out

def c11(body, v, T):
    """shelf gate: the front and the side silhouette (4 mm bitmap of the vertices) may not turn more than shelf_convex_deg (convex) or
    shelf_concave_deg (concave) between chords of shelf_chord_mm. Fixed exemptions only: below the wrist, below ankle + 30 mm, the crotch notch, and
    (round 3) the real armpit cusp: front view, concave, arm_touch_z - web_mm - 25 <= z <= axilla + 10 and -15 <= |x| - trunk b / 2 <= 30, one 40 mm cluster per side;
    under the chin: side view, front edge, concave, neck - 15 <= z <= jaw + 15, limit 100 deg. Side view keeps |x| < 0.6 x shoulder x, and under the crotch every vertex
    whose nearest tube vertex is not an arm (the wide stance legs)."""
    J = {j['name']: j for j in body['joints']}; S = {s['name']: s for s in body['sections']}
    wrist_z = min(J['wrist_L']['z'], J['wrist_R']['z']); ank_z = body['landmarks']['ankle'] + K['shelf_ankle_mm']
    notch_x, notch_z = S['thigh_high']['cx'], S['hips']['z']; sh_x = J['shoulder_L']['x']; axilla = body['landmarks']['axilla']
    tr = sorted((s for s in body['sections'] if s['chain'] == 'trunk'), key=lambda s: s['z'])
    half = lambda z: float(model.pchip([s['z'] for s in tr], [s['b'] / 2 for s in tr], [z])[0])
    arm_lo = body['arm_touch_z'] - K['web_mm'] - K['shelf_armpit_extra_mm']; arm_hi = axilla + 10
    chin_lo, chin_hi = S['neck']['z'] - K['shelf_chin_margin_mm'], S['jaw']['z'] + K['shelf_chin_margin_mm']
    allv = np.vstack([T[c][0] for c in CHAINS]); is_arm = np.concatenate([np.full(len(T[c][0]), c.startswith('arm')) for c in CHAINS])
    tree = cKDTree(allv)
    ev = []   # (view, z, a, angle, class)
    for view in ('front', 'side'):
        if view == 'front': a, b = v[:, 0], v[:, 2]
        else:
            keep = np.abs(v[:, 0]) < K['shelf_side_x_of_shoulder'] * sh_x
            low = np.where(v[:, 2] < body['landmarks']['crotch'])[0]
            if len(low): keep[low[~is_arm[tree.query(v[low])[1]]]] = True
            a, b = v[keep, 1], v[keep, 2]
        for pa, pz, ang in turns(a, b):
            if pz < ank_z or (view == 'front' and (pz < wrist_z or (abs(pa) < notch_x and pz < notch_z))): continue
            ev.append((view, pz, pa, ang, 'armpit' if view == 'front' and ang < 0 and arm_lo <= pz <= arm_hi and -15 <= abs(pa) - half(pz) <= 30 else ''))
    free = set()   # the worst armpit point of each side and every candidate within 40 mm of height of it
    for sg in (1, -1):
        c = [i for i, e in enumerate(ev) if e[4] and e[2] * sg > 0]
        if c:
            w = max(c, key=lambda i: abs(ev[i][3])); free |= {i for i in c if abs(ev[i][1] - ev[w][1]) <= K['shelf_armpit_cluster_mm']}
    bad = []; worst = {}
    for i, (view, pz, pa, ang, cls) in enumerate(ev):
        if i in free: continue
        chin = view == 'side' and ang < 0 and pa < 0 and chin_lo <= pz <= chin_hi
        limit = K['shelf_convex_deg'] if ang > 0 else (K['shelf_chin_concave_deg'] if chin else K['shelf_concave_deg'])
        if abs(ang) > limit and not any(b[0] == view and abs(b[1] - pz) < 12 and abs(b[2] - pa) < 12 for b in bad): bad.append((view, pz, pa, ang))
        r = abs(ang) / limit
        if r > worst.get(view, (0,))[0]: worst[view] = (r, pz, pa, ang)
    text = '; '.join('%s z %.0f %s %.0f %+.0f deg' % (view, z, 'x' if view == 'front' else 'y', x, ang) for view, z, x, ang in bad)
    w = max(worst.values()) if worst else (0, 0, 0, 0)
    return dict(cell(not bad, ('%d points over: ' % len(bad) + text) if bad else 'worst %+.0f deg at z %.0f (%.0f %% of its limit)' % (w[3], w[1], 100 * w[0])), bad=bad)

def web(body, folder):
    """round 2: the mesh may fuse the arm to the trunk at most web_mm under the height where the turned arm comes within 5 mm of the trunk (body.json arm_touch_z);
    hard: from the elbow joint down to the fingertip the gap between the arm outline and the other outlines is at least arm_gap_hard_mm (blend_body.py, fuse.json)"""
    with open(os.path.join(folder, 'fuse.json'), encoding='utf-8') as fh: f = json.load(fh)
    touch = body['arm_touch_z']; low = f['web_lowest_z']
    ok_web = low is None or low >= touch - K['web_mm']
    ok_gap = f['gap_min_mm'] >= K['arm_gap_hard_mm']
    text = 'web lowest z %s, touch z %.0f (may reach %.0f): %s; arm gap %.1f mm at z %.0f (min %d): %s' % (
        'none' if low is None else '%.0f' % low, touch, touch - K['web_mm'], 'ok' if ok_web else 'TOO LOW (%.0f mm)' % (touch - K['web_mm'] - low),
        f['gap_min_mm'], f['gap_z'], K['arm_gap_hard_mm'], 'ok' if ok_gap else 'TOO SMALL')
    return cell(ok_web and ok_gap, text)

def volume_l(v, t):
    p = v[t] - v.mean(axis=0)
    return float(np.einsum('ij,ij->i', p[:, 0], np.cross(p[:, 1], p[:, 2])).sum()) / 6 / 1e6

def c7(v, t):
    e = np.sort(np.stack((t, np.roll(t, -1, axis=1)), axis=2).reshape(-1, 2), axis=1)
    edges, count = np.unique(e, axis=0, return_counts=True)
    pieces = connected_components(coo_matrix((np.ones(len(edges)), (edges[:, 0], edges[:, 1])), shape=(len(v), len(v))), directed=False)[0]
    bad, vol = int((count != 2).sum()), volume_l(v, t)
    return cell(pieces == 1 and bad == 0 and vol > 0, '%d piece(s), %d of %d edges not in 2 faces, volume %.1f l' % (pieces, bad, len(edges), vol))

def c8(v):
    worst = float(cKDTree(v).query(v * (-1, 1, 1))[0].max())
    return cell(worst <= K['mirror_mm'], 'worst mirror distance %.4f mm' % worst)

def c9(body, v, t):
    d = body['derived']; D = K['density_kg_l']
    mass = volume_l(v, t) / (d['BF'] / D['fat'] + (1 - d['BF']) / D['lean'])
    target = d['BMI'] * (d['H_eff'] / 1000) ** 2
    ratio = mass / target
    natural = body['inputs']['exag'] == 0
    result = ('PASS' if abs(ratio - 1) <= K['mass_tol_share'] else 'WARN') if natural else 'n/a'
    return dict(result=result, worst='mass %.1f kg, target %.1f kg, ratio %.3f' % (mass, target, ratio) + ('' if natural else ' (exaggerated: not judged)'),
                mass_kg=round(mass, 2), target_kg=round(target, 2), ratio=round(ratio, 4))

def c12(body, v, t):
    """option B, report only: convex-hull perimeter of the mesh cut at every section with a girth target (the section's x window, as C6) vs that target; over c12_tol_share is listed, never a FAIL"""
    from scipy.spatial import ConvexHull
    rows = []
    for s in body['sections']:
        if s['chain'] not in ('trunk', 'leg') or s.get('girth_target') is None: continue
        p = cut(v, t, s['z']); half = s['b'] / 2 + K['window_mm']
        lo, hi = (-half, half) if s['chain'] == 'trunk' else (max(0.0, s['cx'] - half), s['cx'] + half)
        p = p[(p[:, 0] >= lo) & (p[:, 0] <= hi)]
        if len(p) > 3: rows.append((s['name'], float(ConvexHull(p).area) / s['girth_target'] - 1))
    over = [(n, r) for n, r in rows if abs(r) > model.P['muscle']['c12_tol_share']]
    text = '%d of %d over %.0f %%: %s; all: %s' % (len(over), len(rows), 100 * model.P['muscle']['c12_tol_share'], ', '.join('%s %+.1f %%' % (n, 100 * r) for n, r in over) or 'none', ', '.join('%s %+.1f' % (n, 100 * r) for n, r in rows))
    return dict(result='info' if over else 'ok', worst=text)

def main():
    path = os.path.join(OUT, 'checks.json')
    with open(path, encoding='utf-8') as fh: doc = json.load(fh)
    new = ['C6', 'C7', 'C8', 'C9', 'C11', 'Web', 'C6 band (info)'] + (['C12'] if 'BODYGEN_OUT' in os.environ else [])
    only = [c for c in os.environ.get('BODYGEN_CODES', '').split(',') if c]
    if only: doc['bodies'] = {c: b for c, b in doc['bodies'].items() if c in only}
    doc['columns'] = [c for c in doc['columns'] if c not in new] + new
    for s, m, f, e in BODIES:
        code = '%s%d%d_h3_e%03d' % (s, m, f, round(e * 100))
        if only and code not in only: continue
        folder = os.path.join(OUT, code)
        with open(os.path.join(folder, 'body.json'), encoding='utf-8') as fh: body = json.load(fh)
        with np.load(os.path.join(folder, 'mesh.npz')) as d: v, t = d['v'].astype(float), d['t']
        T = tubes.tubes(body)
        row = doc['bodies'][code]
        row['C6'], row['C6 band (info)'] = c6(body, v, t, T)
        row.update(C7=c7(v, t), C8=c8(v), C9=c9(body, v, t), C11=c11(body, v, T), Web=web(body, folder))
        row['C11'].pop('bad')
        if 'C12' in new: row['C12'] = c12(body, v, t)
        print('%-8s' % row['short'] + ' | '.join('%s %s: %s' % (c, row[c]['result'], row[c]['worst']) for c in new[:6]))
    doc['notes']['C6'] = ['a side of a section touched by another tube that reaches farther (arm on the chest, other thigh, pelvis over the thigh, foot under the ankle) is not measured there.']
    miss = {}   # section and side -> the largest miss
    for b in doc['bodies'].values():
        for name, label, off in b['C6']['misses']:
            k = '%s %s' % (name, label)
            if k not in miss or abs(off) > abs(miss[k]): miss[k] = off
    doc['notes']['table'] = ['C6 misses (worst over the bodies): %s. Causes: crown and thigh_top are the closed end of a tube, rounded off by the 4 mm voxel remesh plus smoothing; '
                             'neck depth is already about 4 mm off in the tubes (10 mm ring spacing across the narrowest point); jaw is both. To be tuned in T12.'
                             % ', '.join('%s %+.1f mm' % kv for kv in miss.items())] if miss else []
    with open(path, 'w', encoding='utf-8') as fh: json.dump(doc, fh, indent=1)
    with open(os.path.join(OUT, 'checks.md'), 'w', encoding='utf-8') as fh: fh.write(render_md(doc))
    fails = ['%s %s' % (b['short'], c) for b in doc['bodies'].values() for c in ('C6', 'C7', 'C8', 'C11', 'Web') if b[c]['result'] == 'FAIL']
    print('%d FAIL: %s' % (len(fails), ', '.join(fails) or 'none'))
    sys.exit(1 if fails else 0)

if __name__ == '__main__': main()
