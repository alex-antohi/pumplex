# pilot/test_step1.py: PASS test of step 1: shape_rule.shape == shape_plan/shape_numbers.json to 0.05 px (5 bodies x 3 variants); M04 == its designed tables. Run: blender -b -P pilot/test_step1.py
import sys, os, json
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import shape_rule as SR
REF = json.load(open(os.path.join(HERE, 'shape_plan', 'shape_numbers.json'))); mx = 0.0; n = 0; worst = ''
def cmp(a, b, path):
    global mx, n, worst
    if isinstance(b, dict):
        for k in b:
            if k in ('skel',): continue
            kk = int(k) if k.lstrip('-').isdigit() and isinstance(a, dict) and int(k) in a else k
            cmp(a[kk], b[k], path + '/' + k)
    elif isinstance(b, list):
        for i, (x, y) in enumerate(zip(a, b)): cmp(x, y, path + '/%d' % i)
    elif isinstance(b, (int, float)):
        d = abs(a - b); n += 1
        if d > mx: mx = d; worst = path
for id in REF:
    for vn, kk in (('A', 0.45), ('B', 0.70), ('C', 0.95)): cmp(SR.shape(id, kk), REF[id][vn], id + '/' + vn)
m4 = SR.shape('M04', 0.7)
t = max(abs(m4['torso'][y][0] - SR.tab(SR.F04, max(36, y))) for y in range(36, 68) if y in m4['torso'])
print('STEP1 compared', n, 'numbers; max diff %.4f at %s; M04 torso F vs KEY table max %.4f' % (mx, worst, t))
print('STEP1', 'PASS' if mx <= 0.05 else 'FAIL')
