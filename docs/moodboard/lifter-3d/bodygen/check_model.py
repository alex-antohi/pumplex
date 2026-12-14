# bodygen/check_model.py: checks C1 to C5 and C10 of spec 6 (ticket T4). No Blender. Writes the model half of out/checks.json and out/checks.md.
# run: uv run --with numpy --with scipy python check_model.py      (exit 1 on any FAIL)
# checks.json: {columns, bodies: {code: {short, <column>: {result, worst}}}, notes: {column: [..]}}. A later script (check_mesh.py, C6 to C9)
# adds its names to "columns" and its cells to each body, then calls render_md(doc). A rerun here keeps those cells.
import json, math, os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ansur as A
import model
import tubes

OUT = os.path.join(HERE, os.environ.get('BODYGEN_OUT', 'out'))
BODIES = [(s, m, f, 0.0) for s in 'MF' for m, f in ((0, 0), (4, 0), (0, 4), (4, 4))] + [('M', 4, 0, 1.0), ('M', 4, 4, 1.0), ('F', 4, 0, 1.0), ('F', 4, 4, 1.0)]
COLUMNS = ['C1', 'C2', 'C3', 'C4', 'C5', 'C10']
C1_TOL, C2_TOL, C3_TOL, HEIGHT_TOL_MM, EXACT = 0.005, 0.02, 0.005, 2.0, 1e-6   # spec 6
LANDMARKS = {'knee': 'kneeheightmidpatella', 'crotch': 'crotchheight', 'waist': 'waistheightomphalion', 'chest': 'chestheight', 'acromion': 'acromialheight', 'neck_base': 'cervicaleheight'}
# C2: ring -> (frame or muscle measures, tape column(s), mean of them)
RINGS = {'chest': ('mus', 'chestcircumference'), 'waist': ('nat', 'waistcircumference'), 'hips': ('mus', 'buttockcircumference'), 'thigh_low': ('mus', 'lowerthighcircumference'),
         'thigh_mid': ('mus', 'lowerthighcircumference', 'thighcircumference'), 'thigh_high': ('mus', 'thighcircumference'), 'calf': ('mus', 'calfcircumference'),
         'biceps': ('mus', 'bicepscircumferenceflexed'), 'forearm': ('mus', 'forearmcircumferenceflexed'), 'neck': ('mus', 'neckcircumference'), 'neck_base': ('mus', 'neckcircumferencebase')}
HEAD = ('jaw', 'head_wide', 'head_upper', 'head_top', 'crown')

DATA = {s: A.load(s) for s in 'MF'}
mean = lambda s, k: float(np.mean([o[k] for o in DATA[s]]))
ratio = lambda s, k: float(np.mean([o[k] / o['stature'] for o in DATA[s]]))
sec = lambda b: {x['name']: x for x in b['sections']}

def cell(ok, worst): return dict(result='PASS' if ok else 'FAIL', worst=worst)

def c1(sex):
    """the model at the sex mean FMI, FFMI and stature against the ANSUR sex means: every fitted column and every constant"""
    fmi, ffmi, st = mean(sex, 'fmi'), mean(sex, 'ffmi'), mean(sex, 'stature')
    b = model.build(sex, st, ffmi, ffmi, fmi, 0.5)
    h_eff = b['derived']['H_eff']; C = model.FITS[sex]['const']
    got = model.measures(sex, ffmi, ffmi, fmi, h_eff)[0]
    for k in got:   # heights as the model places them: ankle constant + share of H_eff
        if 'height' in k and k != 'handlength': got[k] = C['ankle_height'] + (model.FITS[sex]['ratios'][k] - model.FITS[sex]['ratios']['lateralmalleolusheight']) * h_eff
    off = {k: got[k] / mean(sex, k) - 1 for k in got}
    head_h = [o['tragiontopofhead'] + A.P['head_height_menton_share'] * o['mentonsellionlength'] for o in DATA[sex]]
    for k, want in (('head_breadth', mean(sex, 'headbreadth')), ('head_length', mean(sex, 'headlength')), ('head_height', float(np.mean(head_h))),
                    ('head_stack', mean(sex, 'stature') - mean(sex, 'cervicaleheight')), ('foot_length', mean(sex, 'footlength')),
                    ('foot_breadth', mean(sex, 'footbreadthhorizontal')), ('ankle_height', mean(sex, 'lateralmalleolusheight'))):
        off[k] = C[k] / want - 1
    k = max(off, key=lambda n: abs(off[n]))
    return cell(all(abs(v) <= C1_TOL for v in off.values()), '%s %+.2f %% (%d measures; chestbreadth %+.2f %%)' % (k, 100 * off[k], len(off), 100 * off['chestbreadth']))

def c2(sex, b):
    d = b['derived']
    nat, mus = model.measures(sex, d['FFMI_natural'], d['FFMI'], d['FMI'], d['H_eff'])
    flagged = [f.split()[1].rstrip(':') for f in b['flags'] if f.startswith('girth ')]
    S = sec(b); off = {}
    for name, (which, *cols) in RINGS.items():
        want = float(np.mean([(mus if which == 'mus' else nat)[c] for c in cols])); s = S[name]
        off[name] = model.perimeter(s['b'], s['front'], s['back'], s['n']) / want - 1
    used = {k: v for k, v in off.items() if k not in flagged}
    k = max(used, key=lambda n: abs(used[n]))
    text = '%s %+.2f %%' % (k, 100 * used[k]) + ('; flagged %s' % ', '.join('%s %+.1f %%' % (n, 100 * off[n]) for n in flagged if n in off) if flagged else '')
    return cell(all(abs(v) <= C2_TOL for v in used.values()), text)

def c3(sex, b):
    """landmark height above the fixed ankle / H_eff against the ANSUR ratio above the ankle (spec 4.3), and total height"""
    d = b['derived']; L = b['landmarks']; r_ankle = ratio(sex, 'lateralmalleolusheight')
    off = {k: ((L[k] - L['ankle']) / d['H_eff']) / (ratio(sex, col) - r_ankle) - 1 for k, col in LANDMARKS.items()}
    every = np.vstack([v for v, q in tubes.tubes(b).values()])   # the tubes, domes included: the crown section sits under the top, its dome reaches it
    top, low = float(every[:, 2].max()), float(every[:, 2].min())
    k = max(off, key=lambda n: abs(off[n]))
    ok = all(abs(v) <= C3_TOL for v in off.values()) and abs(top - d['H']) <= HEIGHT_TOL_MM and abs(low) <= HEIGHT_TOL_MM
    return cell(ok, '%s %+.3f %%; top %.1f of %d mm' % (k, 100 * off[k], top, d['H']))

def c3_plain(sex, b):
    """info only: the whole height from the floor / H_eff against the ANSUR ratio"""
    off = {k: (b['landmarks'][k] / b['derived']['H_eff']) / ratio(sex, col) - 1 for k, col in LANDMARKS.items()}
    k = max(off, key=lambda n: abs(off[n]))
    return off[k], k

def c4(sex):
    """all 5 fat steps at every muscle step, all 5 muscle steps at every fat step, waist at exag 0, 0.5, 1"""
    B = {(m, f): model.make(sex, 3, m, f, 0.0) for m in range(5) for f in range(5)}
    g = lambda name: lambda b: sec(b)[name]['girth']
    across = lambda b: 2 * (sec(b)['deltoid']['cx'] + sec(b)['deltoid']['b'] / 2)
    bad = []; least = {}
    def rising(axis, name, fn, line):
        for other in range(5):
            v = [fn(B[line(i, other)]) for i in range(5)]
            step = min(np.diff(v))
            key = '%s %s' % (axis, name)
            if key not in least or step < least[key][0]: least[key] = (float(step), other)
            if step <= 0: bad.append('%s at %s %d: %s' % (key, 'muscle' if axis == 'fat' else 'fat', other, ' '.join('%.0f' % x for x in v)))
    for name, fn in (('waist', g('waist')), ('hips', g('hips')), ('thigh', g('thigh_high'))): rising('fat', name, fn, lambda i, m: (m, i))
    for name, fn in (('biceps', g('biceps')), ('shoulders', across), ('thigh', g('thigh_high')), ('calf', g('calf')), ('chest', g('chest'))): rising('muscle', name, fn, lambda i, f: (i, f))
    moved = 0.0
    for (m, f), b0 in B.items():
        for exag in (0.5, 1.0):
            a, x = sec(b0)['waist'], sec(model.make(sex, 3, m, f, exag))['waist']
            moved = max(moved, max(abs(a[k] - x[k]) for k in ('z', 'b', 'front', 'back', 'n', 'girth')))
    k = min(least, key=lambda n: least[n][0])
    text = 'smallest step %s %+.1f mm; waist moves %.1e mm over exag' % (k, least[k][0], moved)
    return cell(not bad and moved <= EXACT, text + (('; NOT RISING: ' + '; '.join(bad)) if bad else ''))

def c5(sex):
    """muscle 2, fat 2 on the 5 heights: head and foot equal in mm, everything else equal as a share of H_eff"""
    B = [model.make(sex, h, 2, 2, 0.0) for h in range(1, 6)]
    def values(b):
        d = b['derived']; h = d['H_eff']; L = b['landmarks']; ank = L['ankle']; S = sec(b); v = {}
        for n, s in S.items():
            if s['chain'] == 'foot':
                for k in ('b', 'front', 'back', 'z', 'cy'): v['%s.%s mm' % (n, k)] = s[k]
                v[n + '.cx'] = s['cx'] / h
            elif n in HEAD:
                for k in ('b', 'front', 'back'): v['%s.%s mm' % (n, k)] = s[k]
                if n == 'jaw':   # round 2: the jaw is at least as wide as the neck (a body measure): only its head share is a head constant, the coupling is checked to be exact
                    head_b = A.P['model']['head']['jaw']['b'] * model.FITS[sex]['const']['head_breadth']
                    v['jaw.b mm'] = min(s['b'], head_b); v['jaw.b - max(head share, neck.b) mm'] = s['b'] - max(head_b, S['neck']['b'])
                v[n + ' below top mm'] = d['H'] - s['z']
            else:
                for k in ('b', 'front', 'back', 'girth', 'cx'):
                    if n == 'calf' and k == 'cx':   # the calf height is from the floor (not a share), so the stance shear gives it a slightly different x: its offset from the axis line is compared
                        hip = next(j for j in b['joints'] if j['name'] == 'hip_L')
                        v['calf.cx - axis'] = (s['cx'] - hip['x'] - math.tan(math.radians(b['leg_spread_deg'])) * max(hip['z'] - s['z'], 0.0)) / h
                    else: v['%s.%s' % (n, k)] = s[k] / h
                v[n + '.n'] = s['n']
                if n == 'calf': v['calf.z - share x tibial mm'] = s['z'] - A.P['sec']['calf_h_tibial'] * L['tibial']   # spec 4.4: from the floor
                elif n == 'neck': v['neck above neck base mm'] = s['z'] - L['neck_base']
                elif n == 'crotch': v['crotch cap below crotch mm'] = L['crotch'] - s['z']
                else: v[n + '.z'] = (s['z'] - ank) / h
        for n, z in L.items():
            if n not in ('floor', 'ankle', 'head', 'top'): v['landmark ' + n] = (z - ank) / h
        v['head landmark below top mm'] = d['H'] - L['head']; v['ankle mm'] = ank
        J = {j['name']: j for j in b['joints']}
        for a, c in (('shoulder_L', 'elbow_L'), ('elbow_L', 'wrist_L')):   # lengths: the arm angle is a pose, not a body ratio
            v['%s to %s' % (a, c)] = math.hypot(J[a]['x'] - J[c]['x'], J[a]['z'] - J[c]['z']) / h
        for n, j in J.items():
            if n.split('_')[0] in ('elbow', 'wrist'): continue
            v['joint %s.x' % n] = j['x'] / h
            if n == 'head': v['joint head below top mm'] = d['H'] - j['z']
            else: v['joint %s.z' % n] = (j['z'] - ank) / h
        for k, m in enumerate(model.measures(sex, d['FFMI_natural'], d['FFMI'], d['FMI'], h)):
            for n, x in m.items(): v['measure %d %s' % (k, n)] = x / h
        return v
    V = [values(b) for b in B]
    spread = {k: max(v[k] for v in V) - min(v[k] for v in V) for k in V[0]}
    k = max(spread, key=spread.get)
    over = [n for n, x in spread.items() if x > EXACT]
    return cell(not over, '%d values, widest spread %.1e (%s)' % (len(spread), spread[k], k) + (('; over 1e-6: ' + ', '.join(over)) if over else ''))

def render_md(doc):
    cols = doc['columns']
    lines = ['# bodygen checks', '', '| body | ' + ' | '.join(cols) + ' |', '|' + '---|' * (len(cols) + 1)]
    for b in doc['bodies'].values():
        lines.append('| %s | ' % b['short'] + ' | '.join(b.get(c, {}).get('result', '-') for c in cols) + ' |')
    for n in doc['notes'].get('table', []): lines += ['', n]
    lines += ['', '## Worst numbers', '']
    for c in cols:
        seen = {}
        for b in doc['bodies'].values():
            if c in b and b[c].get('worst'): seen.setdefault(b[c]['worst'], []).append(b['short'])
        if seen:
            lines += ['**%s**' % c, ''] + ['- %s: %s' % (', '.join(names), text) for text, names in seen.items()] + ['']
        lines += [('- note: %s' % n) for n in doc['notes'].get(c, [])] + ([''] if doc['notes'].get(c) else [])
    return '\n'.join(lines)

def main():
    path = os.path.join(OUT, 'checks.json')
    old = {}
    if os.path.exists(path):
        with open(path, encoding='utf-8') as fh: old = json.load(fh)
    doc = dict(columns=COLUMNS + [c for c in old.get('columns', []) if c not in COLUMNS], bodies={}, notes=old.get('notes', {}))
    per_sex = {s: dict(C1=c1(s), C4=c4(s), C5=c5(s)) for s in 'MF'}
    plain = []
    for s, m, f, e in BODIES:
        b = model.make(s, 3, m, f, e); i = b['inputs']; d = b['derived']; code = i['code']
        row = dict(old.get('bodies', {}).get(code, {}), short=i['short'], **per_sex[s])
        row['C2'] = c2(s, b); row['C3'] = c3(s, b)
        row['C10'] = dict(result=d['data'], worst='FFMI %.1f, FMI %.1f' % (d['FFMI'], d['FMI']))
        doc['bodies'][code] = row
        plain.append(c3_plain(s, b) + (i['short'],))
    v, k, short = max(plain, key=lambda p: abs(p[0]))
    doc['notes']['C3'] = ['measured above the ankle, which is a fixed height (spec 4.3). Counted from the floor instead, height / H_eff is off by up to %+.2f %% (%s %s), from that fixed ankle, not from the data.' % (100 * v, short, k)]
    doc['notes']['C5'] = ['the calf ring sits at 0.72 x tibial height from the floor, and the neck ring and crotch cap at fixed mm from a landmark (spec 4.4, params.json): those offsets are compared, not their share of H_eff. For the same reason the calf x is compared as its offset from the stance axis line (calf.cx - axis), not as a share.']
    os.makedirs(OUT, exist_ok=True)
    with open(path, 'w', encoding='utf-8') as fh: json.dump(doc, fh, indent=1)
    with open(os.path.join(OUT, 'checks.md'), 'w', encoding='utf-8') as fh: fh.write(render_md(doc))
    fails = ['%s %s: %s' % (b['short'], c, b[c]['worst']) for b in doc['bodies'].values() for c in COLUMNS if b[c]['result'] == 'FAIL']
    print(render_md(doc))
    print('\n%d FAIL' % len(fails)); print('\n'.join(fails))
    sys.exit(1 if fails else 0)

if __name__ == '__main__': main()
