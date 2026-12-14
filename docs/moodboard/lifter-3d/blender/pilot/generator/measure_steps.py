# generator/measure_steps.py: STEP 2. Today's muscle step and fat step (px of breadth per level) of every section, measured from the 2D front art of the 8 corner bodies
# (shape_plan/widths.json: per-row x ranges of every part). Row = today's Z of the section (cell row = -Z). Muscle step = ((X04 - X00) + (X44 - X40)) / 8, fat step = ((X40 - X00) + (X44 - X04)) / 8.
import json, os
HERE = os.path.dirname(os.path.abspath(__file__))
W = json.load(open(os.path.join(HERE, '..', 'shape_plan', 'widths.json')))
ROW = dict(shoulder=42, chest=50, rib10=61, waist=66, iliac=66, hips=77, thigh_high=86, thigh_mid=92, thigh_low=99, knee=104, calf=101, ankle=109, deltoid=47, biceps=54, elbow=63, forearm=70, wrist=81)
PART = dict(shoulder='torso', chest='torso', rib10='torso', waist='torso', iliac='torso', hips='shorts', thigh_high='thighL', thigh_mid='thighL', thigh_low='thighL', knee='shinL', calf='shinL', ankle='shinL', deltoid='upperL', biceps='upperL', elbow='foreL', forearm='foreL', wrist='handL')
def width(body, k):
    for pid in (PART[k], 'shorts', 'thighL', 'shinL', 'torso'):
        p = W[body]['parts'][pid]; i = ROW[k] - p['y0']
        if 0 <= i < len(p['rows']) and p['rows'][i]: return p['rows'][i][1] - p['rows'][i][0]
    return None
def outer(body, y):
    xs = [r for p in W[body]['parts'].values() if 0 <= y - p['y0'] < len(p['rows']) and p['rows'][y - p['y0']] for r in p['rows'][y - p['y0']]]
    return max(xs) - min(xs)
out = {}
for s in 'MF':
    ids = {k: s + k_ for k, k_ in (('00', '00'), ('04', '04'), ('40', '40'), ('44', '44'))}; mus, fat, raw = {}, {}, {}
    for k in ROW:
        w = {c: width(s + c, k) for c in ('00', '04', '40', '44')}; raw[k] = w
        if None in w.values(): mus[k] = fat[k] = None; continue
        mus[k] = round(((w['04'] - w['00']) + (w['44'] - w['40'])) / 8, 2); fat[k] = round(((w['40'] - w['00']) + (w['44'] - w['04'])) / 8, 2)
    mus['neck'] = 1.0; fat['neck'] = 0.0      # no neck in the front art parts: proto value (muscle), no fat step
    out[s] = dict(muscle=mus, fat=fat, raw_widths=raw, shoulder_outer_muscle=round(((outer(s + '04', 44) - outer(s + '00', 44)) + (outer(s + '44', 44) - outer(s + '40', 44))) / 8, 2))
json.dump(out, open(os.path.join(HERE, 'steps.json'), 'w'), indent=1)
for s in 'MF':
    print(s, 'muscle', out[s]['muscle']); print(s, 'fat   ', out[s]['fat']); print(s, 'shoulders outer (arms included) muscle step', out[s]['shoulder_outer_muscle'])
