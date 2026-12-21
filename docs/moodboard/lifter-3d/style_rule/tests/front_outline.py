"""Only the hard faults of the front outline after the arms turn: this does NOT measure the owner's taste (ticket 19). The faults: a 1-row tooth on arm or
fist, a spike at the fist, a sharp shoulder corner, a point over the boot, a
bulge of the forearm (bump), a hip point, hip notch or small hole at the hem next to the wrist (wrist), a shin further in than the boot cuff (shin_in),
an arm that touches the hip under the elbow (touch), a waist on the outer edge of the forearm (waist). Each check returns True when the fault is there."""
import numpy as np

from style_rule.render import turn


def edge(c, s):
    """{z: the outermost cube of the row in the direction s, as s * x}"""
    return {int(z): int((c[c[:, 2] == z, 0] * s).max()) for z in np.unique(c[:, 2])}


def cubes(b, side, *names):
    return np.concatenate([b['parts'][n + side]['cubes'] for n in names])


def dents(values, length):
    """the deepest run of at most `length` rows that stands out from, or in from, both of its neighbours (cubes)"""
    worst, i = 0, 1
    while i < len(values) - 1:
        j = i
        while j + 1 < len(values) and values[j + 1] == values[i]:
            j += 1
        if j < len(values) - 1 and j - i + 1 <= length:
            a, b, v = values[i - 1], values[j + 1], values[i]
            worst = max(worst, v - max(a, b), min(a, b) - v)
        i = j + 1
    return worst


def bulge(values, start, length):
    """True if a run of at most `length` rows, from index `start` on, stands out from both of its neighbours"""
    i = 1
    while i < len(values) - 1:
        j = i
        while j + 1 < len(values) and values[j + 1] == values[i]:
            j += 1
        if i >= start and j < len(values) - 1 and j - i + 1 <= length and values[i] > max(values[i - 1], values[j + 1]):
            return True
        i = j + 1
    return False


def hangs(values):
    """True if a run of at most 8 rows stands out over a longer dent (values: top row first)"""
    at = [0] + [i for i in range(1, len(values)) if values[i] != values[i - 1]] + [len(values)]
    return any(a and b - a <= 8 and b - a < c - b and values[a] > max(values[a - 1], values[b]) and values[c] > values[b]
               for a, b, c, d in zip(at, at[1:], at[2:], at[3:]))


def small_hole(arm, everything, wrist):
    """True if 1 to 3 empty cubes (front view), shut in on all sides, touch the arm between 10 rows over and 8 rows under the wrist"""
    full = {(int(x), int(z)) for x, z in everything[:, [0, 2]]}
    near = lambda x, z: ((x - 1, z), (x + 1, z), (x, z - 1), (x, z + 1))
    for x, z in {(int(x), int(z)) for x, z in arm[:, [0, 2]] if wrist - 8 <= z <= wrist + 10}:
        for start in near(x, z):
            if start in full:
                continue
            hole, todo = {start}, [start]
            while todo and len(hole) <= 3:
                for q in near(*todo.pop()):
                    if q not in full and q not in hole:
                        hole.add(q)
                        todo.append(q)
            if len(hole) <= 3:
                return True
    return False


def faults(body, posed=turn.posed):
    """{name: bool}"""
    t = posed(body)
    out = dict(teeth=False, spike=False, ankle=False, shoulder=False, bump=False, wrist=False, shin_in=False, shelf=False, point=False, touch=False, waist=False)
    for side, sign in (('L', -1), ('R', 1)):
        arm = cubes(t, side, 'upper_arm_', 'forearm_', 'fist_')
        elbow, wrist = body['joints']['elbow_' + side][2], body['joints']['wrist_' + side][2]
        top = int(arm[:, 2].max())
        for s in (sign, -sign):
            e = edge(arm, s)
            for z in range(min(e) + 1, top - 4):
                if z - 1 in e and z + 1 in e and not elbow - 2 <= z <= elbow and dents([e[z - 1], e[z], e[z + 1]], 1) > 0:
                    out['teeth'] = True
        for s in (sign, -sign):                                                          # A: from the elbow to the wrist an edge does not go out and in again
            e = edge(arm, s)
            out['bump'] |= bulge([e[z] for z in range(int(round(elbow)) + 3, int(round(wrist)) - 3, -1) if z in e], 3, 8)
        e = edge(arm, sign)                                                              # no point under the round of the shoulder
        out['point'] |= bulge([e[z] for z in range(top - 6, int(round(elbow)) - 1, -1) if z in e], 1, 8)
        out['point'] |= hangs([e[z] for z in range(top, int(round(elbow)) - 1, -1) if z in e])
        e = edge(arm, -sign)                                                             # no step of 2 cubes or more on the inner edge
        inner = [e[z] for z in range(int(round(elbow)), int(round(wrist)) - 5, -1) if z in e]
        out['shelf'] |= any(abs(b - a) > 1 for a, b in zip(inner, inner[1:]))
        side_parts = np.concatenate([p['cubes'] for n, p in t['parts'].items() if not n.startswith(('upper_arm', 'forearm', 'fist'))])
        out['touch'] |= turn.touches(arm, side_parts, sign, int(round(elbow)), int(3 * min(1.0, body['height_cm'] / 175.0)))      # under 175 cm the gap is smaller with the body
        e = edge(arm, sign)
        top_fist = int(cubes(t, side, 'fist_')[:, 2].max())
        out['waist'] |= bulge([-e[z] for z in range(int(round(elbow)) - 2, top_fist - 3, -1) if z in e], 1, 8)
        wr = int(round(wrist))                                                           # B: the hip next to the wrist, and the space between
        hip = edge(np.concatenate([t['parts']['trunk']['cubes'], t['parts']['thigh_' + side]['cubes']]), sign)
        rows = [hip[z] for z in range(wr + 8, wr - 9, -1) if z in hip]
        out['wrist'] |= any(b - a > 1 for a, b in zip(rows, rows[1:])) or bulge([-v for v in rows], 1, 2)
        out['wrist'] |= small_hole(arm, np.concatenate([p['cubes'] for p in t['parts'].values()]), wr)
        e = edge(arm, sign)
        out['spike'] |= any(e[z] - e[z + 1] > 1 for z in e if z + 1 in e and z < elbow)
        # the outer columns of the shoulder lose 2 rows and 1 row under the top (a round corner)
        x = arm[:, 0] * sign
        outer = x[arm[:, 2] > top - 7].max()
        out['shoulder'] |= any(arm[x == outer - i, 2].max(initial=-999) > top - drop for i, drop in ((1, 2), (2, 1)))
        leg = cubes(t, side, 'thigh_', 'shin_', 'boot_')
        waist = []
        boot_top = int(t['parts']['boot_' + side]['cubes'][:, 2].max())
        for s in (sign, -sign):                                                          # over the boot: from the cuff out by 1 cube in 2 rows at most
            e, cuff = edge(leg, s), edge(cubes(t, side, 'boot_'), s)[boot_top]
            out['ankle'] |= any(e[boot_top + n] > cuff + n // 2 for n in range(1, 13))
            waist.append(any(e[boot_top + n] < cuff for n in range(1, 13)))
        out['shin_in'] |= all(waist)                                                     # C: further in than the cuff on both sides
    return out
