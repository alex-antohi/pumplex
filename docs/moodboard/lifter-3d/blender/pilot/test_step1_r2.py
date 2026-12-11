# pilot/test_step1_r2.py: ROUND 2 step 1: shape_rule.py (FLAT, k 0.45) equals shape_plan/shape_numbers_r2.json to 0.05 px for the 4 bodies; shape('M04') equals round 1 (shape_numbers.json variant A) to 0.01. Run with Blender's python or any python: python test_step1_r2.py
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); import shape_rule as SR
R2 = json.load(open(os.path.join(HERE, 'shape_plan', 'shape_numbers_r2.json'))); R1 = json.load(open(os.path.join(HERE, 'shape_plan', 'shape_numbers.json')))
worst = 0; n = 0; where = ''
for b in ('M00', 'F00', 'M44', 'F44'):
    s = SR.shape(b, 0.45)
    for part in ('torso', 'shorts', 'thigh', 'shin', 'arm'):
        for y, row in R2[b][part].items():
            for i, v in enumerate(row):
                d = abs(s[part][int(y)][i] - v); n += 1
                if d > worst: worst = d; where = '%s %s %s[%d]' % (b, part, y, i)
    for key in ('Bpeak', 'lift'): d = abs(s['under_glute'][key] - R2[b]['under_glute'][key]); worst = max(worst, d)
    d = abs(s['shoe']['width_scale'] - R2[b]['shoe']['width_scale']); worst = max(worst, d)
s4 = SR.shape('M04', 0.45); w4 = 0
for part in ('torso', 'shorts', 'thigh', 'shin', 'arm'):
    for y, row in R1['M04']['A'][part].items():
        for i in range(3): w4 = max(w4, abs(s4[part][int(y)][i] - row[i]))
print('STEP1-R2: %d numbers compared with shape_numbers_r2.json, max diff %.4f (%s); M04 vs round 1 max diff %.4f' % (n, worst, where, w4), 'PASS' if worst <= 0.05 and w4 <= 0.01 else 'FAIL')
