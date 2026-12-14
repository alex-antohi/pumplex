# bodygen/check_t2.py: writes body.json for the 10 bodies of spec 7 and prints PASS / FAIL per done-when line of ticket T2.
# run: uv run --with numpy --with scipy python check_t2.py
import json, math, os, subprocess, sys
HERE = os.path.dirname(os.path.abspath(__file__))
BODIES = [(s, m, f, 0.0) for s in 'MF' for m, f in ((0, 0), (4, 0), (0, 4), (4, 4))] + [('M', 4, 4, 1.0), ('F', 4, 4, 1.0)]
# spec 4.1 table, mm at 170 cm, columns 00, 40, 04, 44, 44 max
TABLE = {'M': {'waist': (732, 767, 1021, 1192, 1192), 'chest': (858, 1007, 1004, 1222, 1419), 'biceps': (276, 379, 297, 410, 560), 'thigh_high': (491, 610, 574, 732, 895)},
         'F': {'waist': (708, 749, 971, 1125, 1125), 'chest': (834, 942, 1014, 1199, 1319), 'biceps': (253, 329, 314, 416, 515), 'thigh_high': (533, 612, 660, 793, 882)}}
COLUMN = {(0, 0, 0.0): 0, (4, 0, 0.0): 1, (0, 4, 0.0): 2, (4, 4, 0.0): 3, (4, 4, 1.0): 4}
results = []

def check(line, ok, text):
    print(('PASS ' if ok else 'FAIL ') + '%d %s' % (line, text))
    results.append(ok)

B = {}
for s, m, f, e in BODIES:
    path = os.path.join(HERE, 'out', '%s%d%d_h3_e%03d' % (s, m, f, round(e * 100)), 'body.json')
    if os.path.exists(path): os.remove(path)
    run = subprocess.run([sys.executable, os.path.join(HERE, 'model.py'), s, '3', str(m), str(f), str(e)], capture_output=True, text=True)
    if run.returncode == 0 and os.path.exists(path):
        with open(path, encoding='utf-8') as fh: B[s, m, f, e] = json.load(fh)
    else: print(run.stderr)
check(1, len(B) == 10, '%d of 10 body.json written' % len(B))
if len(B) < 10: sys.exit(1)

sec = lambda b, name: next(x for x in b['sections'] if x['name'] == name)
worst = (0, ''); count = 0
for (s, m, f, e), b in B.items():
    for name, row in TABLE[s].items():
        want = row[COLUMN[m, f, e]]; got = sec(b, name)['girth_target']; off = abs(got / want - 1); count += 1
        if off >= worst[0]: worst = (off, '%s %s: %.1f, table %d' % (b['inputs']['short'], name, got, want))
check(2, worst[0] <= 0.01, '%d girth targets, worst %.2f %% (%s)' % (count, 100 * worst[0], worst[1]))

top = [max(x['z'] + (x['front'] if x['chain'] == 'foot' else 0) for x in b['sections']) for b in B.values()]
heff = [b['derived']['H_eff'] for k, b in B.items() if k[0] == 'M']
check(3, all(abs(t - 1700) <= 2 for t in top) and all(abs(h - 1688) <= 2 for h in heff), 'top z %.2f..%.2f, M H_eff %.2f, F H_eff %.2f' % (min(top), max(top), heff[0], B['F', 0, 0, 0.0]['derived']['H_eff']))

bad = []; seen = []
for s in 'MF':
    a, x = B[s, 4, 4, 0.0], B[s, 4, 4, 1.0]
    for name, keys in (('waist', ('b', 'front', 'back', 'girth_target', 'z')), ('wrist', ('b', 'front', 'back', 'girth_target')), ('ankle', ('b', 'front', 'back', 'girth_target')), ('hips', ('b',))):
        bad += ['%s %s %s' % (s, name, k) for k in keys if sec(a, name)[k] != sec(x, name)[k]]
    bad += ['%s landmark %s' % (s, k) for k in a['landmarks'] if a['landmarks'][k] != x['landmarks'][k]]
    seen.append('%s waist %.0f wrist b %.1f ankle b %.1f hip b %.1f' % (s, sec(a, 'waist')['girth_target'], sec(a, 'wrist')['b'], sec(a, 'ankle')['b'], sec(a, 'hips')['b']))
check(4, not bad, '44 = 44 max: %s; %d landmarks; differ: %s' % ('; '.join(seen), len(a['landmarks']), bad or 'none'))

invalid = ['%s %s' % (b['inputs']['short'], x['name']) for b in B.values() for x in b['sections'] if not min(x['b'], x['front'], x['back'], x['n']) > 0]
abd = {b['inputs']['short']: b['rest_abduction_deg'] for b in B.values()}
check(5, not invalid and all(8 <= v <= 45 for v in abd.values()), 'invalid sections: %s; abduction %s' % (invalid or 'none', ', '.join('%s %d' % kv for kv in abd.items())))

for b in B.values():
    d = b['derived']; delt = sec(b, 'deltoid')
    # biceps inner edge past the chest half width, arms turned out (positive = overlap)
    bi, sh = sec(b, 'biceps'), next(j for j in b['joints'] if j['name'] == 'shoulder_L'); a = math.radians(b['rest_abduction_deg'])
    lap = sec(b, 'chest')['b'] / 2 - (sh['x'] + (sh['z'] - bi['z']) * math.sin(a) + (bi['cx'] - sh['x']) * math.cos(a) - bi['b'] / 2 / math.cos(a))
    print('info %-7s arm %d deg, biceps in chest %+.0f mm, chest b %.0f, thigh n %.2f b %.0f |' % (b['inputs']['short'], b['rest_abduction_deg'], lap, sec(b, 'chest')['b'], sec(b, 'thigh_high')['n'], sec(b, 'thigh_high')['b']), end=' ')
    print('%-7s shoulders %.0f FFMI %.1f BF %.1f BMI %.1f %.1f kg %s | %s' % (b['inputs']['short'], 2 * (delt['cx'] + delt['b'] / 2), d['FFMI'], 100 * d['BF'], d['BMI'], d['weight_kg'], d['data'], '; '.join(b['flags']) or 'no flags'))
sys.exit(0 if all(results) else 1)
