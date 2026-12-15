"""Measures method 1's clothes lengths once and saves them as rules/clothes.json (STYLE-RULE.md, rule 17). The module reads only that table, never method 1's files.
Run from style_rule/:  uv run python -B measure/measure_clothes.py
Reads measure/m1_rows.json (the 'shorts' object of the 8 corner bodies; run measure/dump_m1.py first) and the joints of the pilot shape reports.
Heights are cubes above the floor (z + 142). The shorts object is the pelvis in the shorts colour: its lowest row is the shorts hem on the legs, the edge over its
top row is the shirt hem (the shirt covers the trunk from there up)."""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
PILOT = os.path.join(os.path.dirname(os.path.dirname(HERE)), 'blender', 'pilot')
FOLDERS = {'M00': 'M00_FLAT', 'M04': 'M04', 'M40': 'M40_FLAT', 'M44': 'M44_FLAT', 'F00': 'F00_FLAT', 'F04': 'F04_FLAT', 'F40': 'F40_FLAT', 'F44': 'F44_FLAT'}


def joints(folder):
    """hip and belt joint heights from the shape report (every folder has one; M04 uses the base joints file)"""
    for name in ('shape_report.json', 'lifter_base4_%s_joints.json'):
        path = os.path.join(PILOT, folder, name if '%s' not in name else name % folder.split('_')[0])
        if os.path.exists(path):
            d = json.load(open(path))
            j = d.get('joints', d)
            return j['hip_L'][2] + 142, j['j_belt'][2] + 142
    raise SystemExit('no joints for ' + folder)


rows = json.load(open(os.path.join(HERE, 'm1_rows.json')))
out = {'note': 'method 1 clothes, cubes above the floor. hem_low = lower edge of the shorts, hem_high = upper edge of the shorts = lower edge of the shirt. Made by measure/measure_clothes.py.', 'bodies': {}}
for body, folder in FOLDERS.items():
    zs = sorted(int(z) + 142 for z in rows[body]['shorts'])
    hip, belt = joints(folder)
    out['bodies'][body] = dict(hem_low=zs[0], hem_high=zs[-1] + 1, hip=hip, belt=belt)
b = list(out['bodies'].values())
span = lambda v: v['belt'] - v['hip']
# the hems as a share of the way from the hip joint to the belt joint (the same on the 8 corners)
out['low_share'] = round(sum((v['hem_low'] - v['hip']) / span(v) for v in b) / len(b), 4)
out['high_share'] = round(sum((v['hem_high'] - v['hip']) / span(v) for v in b) / len(b), 4)
json.dump(out, open(os.path.join(os.path.dirname(HERE), 'rules', 'clothes.json'), 'w'), indent=1)
print(json.dumps(out, indent=1))
