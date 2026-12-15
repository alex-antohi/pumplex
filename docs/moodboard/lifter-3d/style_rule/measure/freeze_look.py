"""Makes the numbers of rule 11 (forearms, fists, boots) once: rules/look_parts.json (what the module reads) and tests/m1_look.json (what the tests compare with).
Input: measure/m1_look.json (method 1's forearm, hand and shoe cubes of the 8 corner bodies, made by dump_look.py with Blender). The module reads none of it.
Run from docs/moodboard/lifter-3d/:   uv run --with numpy --with scipy python -B style_rule/measure/freeze_look.py [base corner]
Method 1 body code = sex, fat, muscle (M04 = fat 0, muscle 4); the tables use the module's keys m<muscle>f<fat>.
Per sex: the base parts (the lean corner's cubes with colour codes), and per corner the scale factors fitted so that the finished body has method 1's rows."""
import json
import os
import sys
from types import SimpleNamespace

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, ROOT)
from style_rule import entry, grid                                    # noqa: E402
from style_rule.rules import look_parts as LP, colours                # noqa: E402

RULES, TESTS = os.path.join(os.path.dirname(HERE), 'rules'), os.path.join(os.path.dirname(HERE), 'tests')
FLOOR = 142
CORNER = {'M00': 'm0f0', 'M04': 'm4f0', 'M40': 'm0f4', 'M44': 'm4f4', 'F00': 'm0f0', 'F04': 'm4f0', 'F40': 'm0f4', 'F44': 'm4f4'}
BY_SEX = {'M': ('M00', 'M04', 'M40', 'M44'), 'F': ('F00', 'F04', 'F40', 'F44')}
BASE = {'M': 'M00', 'F': 'F00'}
# method 1's colours -> palette code (group, column): skin ladder, the boot ladder (the dark 211334 is the flat sole code), the white stripe, the dark mark
CODE = {'5e3548': (1, 0), '8c605c': (1, 1), 'b48359': (1, 1), 'd39a6a': (1, 2), 'e4bc97': (1, 3), 'f6dcc0': (1, 4), '0b0414': (0, 0),
        '211334': (6, 0), '33204e': (6, 1), '3a2a52': (6, 2), '857788': (6, 3), 'b0a7b2': (6, 4), 'f6eeff': (0, 25)}
PART = {'fore': 'fore_L', 'hand': 'hand_L', 'boot': 'shoe_L'}


def contexts():
    """{body: ctx} of the 8 corners at 175 cm: the ctx the look parts get (a first run with any factors)"""
    out = {}

    def grab(ctx):
        out['ctx'] = ctx
        raise StopIteration
    real = entry.look_parts.apply
    entry.look_parts.apply = grab
    try:
        for b in CORNER:
            try:
                entry.build(b[0], 175, int(b[2]), int(b[1]))
            except StopIteration:
                pass
            out[b] = out.pop('ctx')
    finally:
        entry.look_parts.apply = real
    return out


def rows_of(cubes):
    """{z above floor: [xmin, xmax, ymin, ymax]} of cubes (x, y, z above floor)"""
    r = {}
    for x, y, z in cubes:
        a = r.setdefault(int(z), [int(x), int(x), int(y), int(y)])
        a[0], a[1], a[2], a[3] = min(a[0], x), max(a[1], x), min(a[2], y), max(a[3], y)
    return r


def runs(cubes):
    """[z above floor, y, x0, x1 exclusive, group, column] runs along x of (x, y, z above floor, code) cubes"""
    c = {(z, y, x): code for x, y, z, code in cubes}
    out = []
    for (z, y, x) in sorted(c):
        if out and out[-1][:2] == [z, y] and out[-1][3] == x and (out[-1][4], out[-1][5]) == c[(z, y, x)]:
            out[-1][3] = x + 1
        else:
            out.append([z, y, x, x + 1, *c[(z, y, x)]])
    return out


KNOTS = {'fore': 5, 'hand': 4, 'boot': 4}      # how many places along the part have their own factor


def knots(part, lo, hi):
    return [round(v, 2) for v in np.linspace(lo, hi, KNOTS[part])]


def m1_cubes(m1, body, part):
    return [(x, y, z + FLOOR) for x, y, z, h in m1[body][PART[part]]]


def stamped(base, cx, z_of, rows, fx, fy, kn):          # cx: a number or a function of the row
    """the rows of the stamped part (left side) as the module makes them"""
    g = grid.Grid()
    LP.stamp(SimpleNamespace(grid=g), base, rows, cx, LP.line(fx, kn), LP.line(fy, kn), z_of, 1, False, ())
    return rows_of(np.argwhere(g.lab == 1) + (grid.X0, grid.Y0, 0))


def diff(mine, ref, ks):
    """(largest, mean) difference of (width, outer edge, front edge, back edge) over the rows ks; a missing row counts as 99"""
    worst, total = 0, 0
    for k in ks:
        if k not in mine:
            return 99.0, 99.0
        a, b = mine[k], ref[k]
        d = max(abs((a[1] - a[0]) - (b[1] - b[0])), abs(a[0] - b[0]), abs(a[2] - b[2]), abs(a[3] - b[3]))
        worst, total = max(worst, d), total + d
    return float(worst), total / max(len(ks), 1)


def start_factors(base_rows, ref, kn):
    """first factors at the knots: the mean ratio of method 1's row size to the base row size, over the rows near each knot"""
    ks = sorted(k for k in ref if k in base_rows)
    rw = np.array([(ref[k][1] - ref[k][0] + 1) / (base_rows[k][1] - base_rows[k][0] + 1) for k in ks])
    rd = np.array([(ref[k][3] - ref[k][2] + 1) / (base_rows[k][3] - base_rows[k][2] + 1) for k in ks])
    ks = np.array(ks)
    half = (kn[1] - kn[0]) / 2
    pick = lambda r, z: float(r[np.abs(ks - z) <= half].mean()) if (np.abs(ks - z) <= half).any() else float(r.mean())
    return [pick(rw, z) for z in kn], [pick(rd, z) for z in kn]


def fit(run, start, free, offset=99):
    """factors with the smallest largest row difference: coordinate search from `start`; run(q) -> (largest, mean)"""
    p = list(start)
    best = run(p)
    for step in (0.2, 0.1, 0.05, 0.025, 0.0125):
        for _ in range(4):
            moved = False
            for i in free:
                for s in (-step, step):
                    q = list(p)
                    q[i] = q[i] + s if i >= offset else max(q[i] + s, 0.2)
                    r = run(q)
                    if r < best:
                        p, best, moved = q, r, True
            if not moved:
                break
    return p, best


PILOT = os.path.join(ROOT, 'blender', 'pilot', 'frames')
FOLDER = {'M00': 'M00_FLAT', 'M04': 'M04', 'M40': 'M40_FLAT', 'M44': 'M44_FLAT', 'F00': 'F00_FLAT', 'F04': 'F04_FLAT', 'F40': 'F40_FLAT', 'F44': 'F44_FLAT'}
PIC_ROWS = range(0, 80)


def pictures(m1, other_rows):
    """method 1's silhouette per cube row from stand_000.png (front: left and right edge x) and stand_090.png (side: front and back edge y), and where a look part
    is the outermost part: {body: {front: {row: [x left, x right]}, side: {row: [y front, y back]}, seen: {front_x, side_front, side_back: [rows]}}}.
    Picture: 640 x 640, 4 px per cube, the sole's lower edge at pixel row 600, the body line at pixel column 320, a 4 px outline round the silhouette,
    -X on the left in the front picture, the back on the left in the side picture."""
    out = {}
    for body, folder in FOLDER.items():
        fr = np.array(Image.open(os.path.join(PILOT, folder, 'stand_000.png')).convert('RGBA'))[:, :, 3] > 0
        sd = np.array(Image.open(os.path.join(PILOT, folder, 'stand_090.png')).convert('RGBA'))[:, :, 3] > 0
        front, side = {}, {}
        for h in PIC_ROWS:
            sl = slice(600 - 4 * (h + 1), 600 - 4 * h)
            c = np.where(fr[sl].any(0))[0]
            front[str(h)] = [int(round((c.min() + 4 - 320) / 4)), int(round((c.max() + 1 - 4 - 320) / 4))]
            c = np.where(sd[sl].any(0))[0]
            side[str(h)] = [-int(round((c.max() + 1 - 324) / 4)), int(round((316 - c.min()) / 4))]
        look = {p: rows_of(m1_cubes(m1, body, p)) for p in PART}
        seen = dict(front_x=[], side_front=[], side_back=[])
        for h in PIC_ROWS:
            mine = [look[p][h] for p in PART if h in look[p]]
            if not mine:
                continue
            others = [rows[str(h - FLOOR)] for rows in other_rows[body].values() if str(h - FLOOR) in rows]
            ox = min([r[0] for r in others], default=99)
            oy0, oy1 = min([r[2] for r in others], default=99), max([r[3] for r in others], default=-99)
            if min(r[0] for r in mine) < ox:
                seen['front_x'].append(h)
            if min(r[2] for r in mine) < oy0:
                seen['side_front'].append(h)
            if max(r[3] for r in mine) + 1 > oy1:
                seen['side_back'].append(h)
        out[body] = dict(front=front, side=side, seen=seen)
    return out


def main():
    m1 = json.load(open(os.path.join(HERE, 'm1_look.json'), encoding='utf-8'))
    ctxs = contexts()
    out, tests, report = {}, {}, {}
    for sex in 'MF':
        cb = ctxs[BASE[sex]]
        arm_x, boot_x = -int(round(cb.jx['shoulder'])), -int(round(cb.jx['ankle']))
        res = {}
        bases = {}
        for part in PART:
            cs = [(x - (boot_x if part == 'boot' else arm_x), y, z + FLOOR, CODE[h]) for x, y, z, h in m1[BASE[sex]][PART[part]]]
            rr = runs(cs)
            bases[part] = LP.Base(rr)
            zs = [r[0] for r in rr]
            res[part] = dict(runs=rr, z_min=min(zs), z_max=max(zs), knots=knots(part, min(zs), max(zs) + 1), fx={}, fy={}, ox={})
        K = []
        for body in BY_SEX[sex]:
            ctx, key = ctxs[body], CORNER[body]
            elbow = int(round(ctx.lm['elbow']))
            ref_all = {p: rows_of(m1_cubes(m1, body, p)) for p in PART}
            for part in ('fore', 'hand'):
                ref, base, d = ref_all[part], bases[part], res[part]
                rows = LP.rows_of_part(part, d, 1.0, elbow)
                ks = [k for k in ref if k < elbow]
                mean_w = lambda r: np.mean([r[k][1] - r[k][0] + 1 for k in r])
                mean_d = lambda r: np.mean([r[k][3] - r[k][2] + 1 for k in r])
                bw, bd = rows_of([(x, y, z) for z, y, a, b, g, c in d['runs'] for x in range(a, b)]), None
                b_rows = rows_of([(x, y, z) for z, y, a, b, g, c in d['runs'] for x in range(a, b)])
                sx, sy = mean_w(ref) / mean_w(b_rows), mean_d(ref) / mean_d(b_rows)
                n = len(d['knots'])
                c0 = -int(round(ctx.jx['shoulder']))
                run = lambda q: diff(stamped(base, lambda k: c0 + float(np.interp(k + 0.5, d['knots'], q[2 * n:])), lambda zc: zc, rows, q[:n], q[n:2 * n], d['knots']), ref, ks)
                w0, d0 = start_factors(b_rows, ref, d['knots'])
                m0 = stamped(base, -int(round(ctx.jx['shoulder'])), lambda zc: zc, rows, w0, d0, d['knots'])
                o0 = float(np.mean([(ref[k][0] + ref[k][1]) / 2 - (m0[k][0] + m0[k][1]) / 2 for k in ks]))        # where the arm sits against the joint
                p, best = fit(run, w0 + d0 + [round(o0 * 2) / 2] * n, range(3 * n), 2 * n)
                d['fx'][key], d['fy'][key], d['ox'][key] = [round(v, 4) for v in p[:n]], [round(v, 4) for v in p[n:2 * n]], [round(v, 3) for v in p[2 * n:]]
                report[(body, part)] = best
            # boot: the length from the foot, the width fitted
            d, base = res['boot'], bases['boot']
            lenb = LP.foot_cubes(ctx)
            K.append((body, lenb))
        res['boot']['ox'] = {}
        res['boot']['length_m1'] = 29.0
        res['boot']['length_k'] = round(29.0 / np.mean([l for _, l in K]), 4)
        for body in BY_SEX[sex]:
            ctx, key = ctxs[body], CORNER[body]
            d, base = res['boot'], bases['boot']
            ref = rows_of(m1_cubes(m1, body, 'boot'))
            fy = LP.foot_cubes(ctx) * d['length_k'] / d['length_m1']
            top = 21
            n = len(d['knots'])
            cx = -int(round(ctx.jx['ankle']))
            run = lambda q: diff(stamped(base, cx + q[n], lambda zc: zc, range(top), q[:n], [fy] * n, d['knots']), ref, list(ref))
            w0 = start_factors(rows_of([(x, y, z) for z, y, a, b, g, c in d['runs'] for x in range(a, b)]), ref, d['knots'])[0]
            m0 = stamped(base, cx, lambda zc: zc, range(top), w0, [fy] * n, d['knots'])
            o0 = float(np.mean([(ref[k][0] + ref[k][1]) / 2 - (m0[k][0] + m0[k][1]) / 2 for k in ref]))
            p, best = fit(run, w0 + [round(o0 * 2) / 2], range(n + 1), n)
            d['fx'][key], d['ox'][key] = [round(v, 4) for v in p[:n]], round(p[n], 3)
            report[(body, 'boot')] = best
        d = res['boot']
        d.pop('fy')
        out[sex] = res
    for k, v in sorted(report.items()):
        print(k, 'largest %.1f mean %.2f' % v)
    with open(os.path.join(RULES, 'look_parts.json'), 'w', encoding='utf-8', newline='\n') as fh:
        json.dump(out, fh, separators=(',', ':'))
    for body in CORNER:
        ref = {p: rows_of(m1_cubes(m1, body, p)) for p in PART}
        union = rows_of(m1_cubes(m1, body, 'fore') + m1_cubes(m1, body, 'hand'))
        tests[body] = dict(union=union, fore=ref['fore'], hand=ref['hand'], boot=ref['boot'])
    rows = json.load(open(os.path.join(HERE, 'm1_rows.json'), encoding='utf-8'))
    other = {b: {p: v for p, v in rows[b].items() if p in ('torso_chest', 'torso_belly', 'shorts', 'thigh_L', 'shin_L', 'upper_L', 'shoulder_L')} for b in rows}
    with open(os.path.join(TESTS, 'm1_look.json'), 'w', encoding='utf-8', newline='\n') as fh:
        json.dump(dict(rows=tests, pictures=pictures(m1, other)), fh, separators=(',', ':'))
    print('rules/look_parts.json, tests/m1_look.json written')


if __name__ == '__main__':
    main()
