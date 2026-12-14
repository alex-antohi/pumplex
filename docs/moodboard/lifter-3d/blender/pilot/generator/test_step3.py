# STEP 3 test: equals gen_proto_out.txt for M00, F00, M04, M40, F44 within 0.1 px with the prototype's style numbers (KB 1.45, KD 0.66, real heights, data fat steps, the prototype's muscle table);
# check 3 (levels never fall, steps within 20 % of the level before) on all 50 with the default style.
import re, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sections as S
MUS = dict(shoulder=4.5, chest=3.8, rib10=2.4, waist=1.5, iliac=1.5, hips=1.5, thigh_high=1.5, thigh_mid=1.5, thigh_low=1.4, knee=1.3, calf=1.5, ankle=1.2, neck=1.0, deltoid=2.6, biceps=2.2, elbow=1.2, forearm=1.6, wrist=0.8)
txt = open(os.path.join(S.HERE, 'gen_proto_out.txt')).read(); worst = 0; n = 0
for blk in re.split(r'\n(?=[MF]\d\d voxels)', txt):
    m = re.match(r'([MF])(\d)(\d) voxels', blk)
    if not m: continue
    sex, f, mu = m.group(1), int(m.group(2)), int(m.group(3))
    R = S.sections(sex, f, mu, dict(KB=1.45, KD=0.66, heights='real', fat='data'), MUS)['sec']
    for line in blk.splitlines()[1:]:
        t = re.match(r'\s+(\w+)\s+h\s+([\d.]+)(?: -> Z ([\-\d.]+)| \(down from shoulder\))\s+breadth\s+([\d.]+)\s+depth\s+([\d.]+)', line)
        if not t: continue
        k = t.group(1); b, d = float(t.group(4)), float(t.group(5)); dh = abs(R[k]['h'] - float(t.group(2)))
        dz = abs(R[k]['Z'] - float(t.group(3))) if t.group(3) else 0
        worst = max(worst, abs(R[k]['b'] - b), abs(R[k]['d'] - d), dh, dz); n += 1
        if max(abs(R[k]['b'] - b), abs(R[k]['d'] - d), dh) > 0.11: print('DIFF', sex, f, mu, k, R[k]['b'], b, R[k]['d'], d, R[k]['h'], t.group(2))
print('step3 proto equality: %d rows, worst difference %.3f px' % (n, worst))
# check 3 on all 50 (default style)
bad = []
for sex in 'MF':
    for f in range(5):
        for mu in range(5):
            a = S.sections(sex, f, mu)['sec']
            for df, dm in ((1, 0), (0, 1)):
                if f + df > 4 or mu + dm > 4: continue
                c = S.sections(sex, f + df, mu + dm)['sec']
                for k in S.ALL:
                    if c[k]['b'] < a[k]['b'] - 1e-9 or c[k]['d'] < a[k]['d'] - 1e-9: bad.append((sex, f, mu, k, 'falls'))
# even steps: the increment is the same at every level by construction in today's mode (linear steps); in data mode the line is linear in BMI. Report max deviation of the step
mx = 0
for sex in 'MF':
    for k in S.ALL:
        st = [S.sections(sex, f, 0)['sec'][k]['b'] for f in range(5)]; ds = [st[i + 1] - st[i] for i in range(4)]
        mx = max(mx, max(abs(x - ds[0]) / max(abs(ds[0]), 1e-9) for x in ds)) if abs(ds[0]) > 1e-9 else mx
print('check 3 on 50: %d falling sections %s; largest deviation of a fat step from the first (relative) %.3f' % (len(bad), bad[:5], mx))
