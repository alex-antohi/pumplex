# generator/run_all.py: STEPS 4-5 + checks. Generates bodies (default all 50) without Blender: sections, voxels, meshes, skeleton json, shape_report, then the checks table (out/checks.md, out/checks.json).
# run: <blender python> run_all.py [Body,Body,...]
import json, os, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_body as GB, sections as SE
sys.path.insert(0, os.path.join(GB.HERE, '..', '..', 'engine'))
import fk
bodies = sys.argv[1].split(',') if len(sys.argv) > 1 else [s + str(f) + str(m) for s in 'MF' for f in range(5) for m in range(5)]
OUT = os.path.join(GB.HERE, 'out'); CL = SE.FITS
def klass(bmi): return '0-21' if bmi < 21 else '21-25' if bmi < 25 else '25-29' if bmi < 29 else '29-33' if bmi < 33 else '33-99'
rows = []; t0 = time.time()
for b in bodies:
    sex, f, m = b[0], int(b[1]), int(b[2]); t = time.time(); B = GB.build(sex, f, m); rep, sk, _ = GB.finish(B, OUT); sec = B['S']['sec']; KD = B['S']['style']['KD']; bl = rep['balance']
    cls = CL[sex]['classes'][klass(20 + 7 * f)]; r = {}   # ratios are checked at muscle 0 (muscle is style, not data)
    for k, key in (('chest', 'chest'), ('waist', 'waist'), ('hips', 'hips')):
        real = cls[key]; mine = sec[k]['d'] / sec[k]['b'] / KD; r[k] = (round(mine, 3), round(real, 3), m > 0 or abs(mine / real - 1) <= 0.10)
    wh = sec['waist']['b'] / sec['hips']['b']; r['waist/hip'] = (round(wh, 3), round(cls['waist_hip'], 3), m > 0 or abs(wh / cls['waist_hip'] - 1) <= 0.10)
    try: fk.load_skeleton(os.path.join(OUT, 'skeletons', b + '.json')); skok = True
    except Exception as e: skok = repr(e)
    mn = min(min(v['b'], v['d']) for v in sec.values())
    rows.append(dict(body=b, odd_edges=rep['odd_edges_total'], voxels=rep['total_voxels'], ratios=r, stagger=bl['trunk_stagger_px'], lean=bl['rest_lean_deg'], com_deg=bl['upright_com_angle_deg'], rear=bl['rear_point_y'], front=bl['front_point_y'],
                     abduction=rep['rest_abduction_deg'], skeleton_ok=skok, min_section_px=round(mn, 2), seconds=round(time.time() - t, 2)))
tot = time.time() - t0
json.dump(dict(rows=rows, total_seconds=round(tot, 1)), open(os.path.join(OUT, 'checks.json'), 'w'), indent=1)
L = ['| body | odd edges | voxels | chest d/b | waist d/b | hips d/b | waist/hip | stagger px | rest lean deg | abduction | skeleton json | s |', '|---|---|---|---|---|---|---|---|---|---|---|---|']
for x in rows:
    rr = lambda k: '%s (real %s)%s' % (x['ratios'][k][0], x['ratios'][k][1], '' if x['ratios'][k][2] else ' OUT')
    L.append('| %s | %d | %d | %s | %s | %s | %s | %s | %s | %s | %s | %s |' % (x['body'], x['odd_edges'], x['voxels'], rr('chest'), rr('waist'), rr('hips'), rr('waist/hip'), x['stagger'], x['lean'], x['abduction'], 'ok' if x['skeleton_ok'] is True else x['skeleton_ok'], x['seconds']))
open(os.path.join(OUT, 'checks.md'), 'w').write('\n'.join(L) + '\n')
print('%d bodies in %.1f s (sections, voxels, meshes, normals, skeleton json, report, checks)' % (len(rows), tot))
print('odd edges total', sum(x['odd_edges'] for x in rows), '| skeleton json readable by fk.load_skeleton:', sum(x['skeleton_ok'] is True for x in rows), '/', len(rows))
out = [(x['body'], k) for x in rows for k, v in x['ratios'].items() if not v[2]]; print('ratio outside +-10%% of class mean: %d of %d' % (len(out), 4 * len(rows)), out[:40])  # muscle > 0 rows are not tested
print('stagger > 1 px:', [(x['body'], x['stagger']) for x in rows if x['stagger'] > 1.0][:30]); print('min section px', min(x['min_section_px'] for x in rows))
