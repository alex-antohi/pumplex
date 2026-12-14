# generator/ansur.py: ANSUR II loading, the section measures (port of gen_proto.mjs SEC), least-squares fits. numpy only (Blender's bundled python runs it).
import csv, os, math
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
ANS = os.path.join(HERE, '..', 'shape_plan', 'balance', 'ansur')
PI = math.pi
def load(sex):
    f = os.path.join(ANS, 'ANSUR_II_%s_Public.csv' % ('MALE' if sex == 'M' else 'FEMALE'))
    with open(f, encoding='latin1', newline='') as fh:
        rd = csv.reader(fh); H = [h.strip().lower().replace('"', '') for h in next(rd)]; rows = []
        for p in rd:
            if len(p) < len(H): continue
            o = {}
            for h, v in zip(H, p):
                try: o[h] = float(v)
                except ValueError: pass
            o['bmi'] = (o['weightkg'] / 10) / (o['stature'] / 1000) ** 2; rows.append(o)
    return rows
# section -> {h, b, d} (mm); h = height above floor, for arms distance from the acromion (same definitions as gen_proto.mjs)
SEC = {
 'ankle': lambda o: dict(h=o['lateralmalleolusheight'], b=o['bimalleolarbreadth'], d=2 * o['anklecircumference'] / PI - o['bimalleolarbreadth']),
 'calf': lambda o: dict(h=o['tibialheight'] * 0.70, b=o['calfcircumference'] / PI, d=o['calfcircumference'] / PI),
 'knee': lambda o: dict(h=o['kneeheightmidpatella'], b=0.465 * (o['lowerthighcircumference'] + o['calfcircumference']) / PI, d=0.465 * (o['lowerthighcircumference'] + o['calfcircumference']) / PI),
 'thigh_low': lambda o: dict(h=o['kneeheightmidpatella'] + 0.22 * (o['crotchheight'] - o['kneeheightmidpatella']), b=o['lowerthighcircumference'] / PI, d=o['lowerthighcircumference'] / PI),
 'thigh_mid': lambda o: dict(h=o['kneeheightmidpatella'] + 0.60 * (o['crotchheight'] - o['kneeheightmidpatella']), b=0.5 * (o['lowerthighcircumference'] + o['thighcircumference']) / PI, d=0.5 * (o['lowerthighcircumference'] + o['thighcircumference']) / PI),
 'thigh_high': lambda o: dict(h=o['crotchheight'], b=o['thighcircumference'] / PI * 0.94, d=o['thighcircumference'] / PI * 1.06),
 'hips': lambda o: dict(h=o['buttockheight'], b=o['hipbreadth'], d=o['buttockdepth']),
 'iliac': lambda o: dict(h=o['iliocristaleheight'], b=o['bicristalbreadth'], d=0.5 * (o['buttockdepth'] + o['waistdepth'])),
 'waist': lambda o: dict(h=o['waistheightomphalion'], b=o['waistbreadth'], d=o['waistdepth']),
 'rib10': lambda o: dict(h=o['tenthribheight'], b=0.5 * (o['waistbreadth'] + o['chestbreadth']) * 0.96, d=0.5 * (o['waistdepth'] + o['chestdepth']) * 0.95),
 'chest': lambda o: dict(h=o['chestheight'], b=o['chestbreadth'], d=o['chestdepth']),
 'shoulder': lambda o: dict(h=o['acromialheight'], b=o['biacromialbreadth'], d=o['chestdepth'] * 0.78),
 'neck': lambda o: dict(h=o['cervicaleheight'], b=o['neckcircumference'] / PI, d=o['neckcircumference'] / PI),
 'deltoid': lambda o: dict(h=0.12 * o['acromionradialelength'], b=(o['bideltoidbreadth'] - o['biacromialbreadth']) + 0.35 * o['bicepscircumferenceflexed'] / PI, d=1.10 * o['bicepscircumferenceflexed'] / PI),
 'biceps': lambda o: dict(h=0.55 * o['acromionradialelength'], b=0.93 * o['bicepscircumferenceflexed'] / PI, d=0.93 * o['bicepscircumferenceflexed'] / PI),
 'elbow': lambda o: dict(h=o['acromionradialelength'], b=0.84 * o['forearmcircumferenceflexed'] / PI, d=0.84 * o['forearmcircumferenceflexed'] / PI),
 'forearm': lambda o: dict(h=o['acromionradialelength'] + 0.25 * o['radialestylionlength'], b=0.95 * o['forearmcircumferenceflexed'] / PI, d=0.95 * o['forearmcircumferenceflexed'] / PI),
 'wrist': lambda o: dict(h=o['acromionradialelength'] + o['radialestylionlength'], b=1.12 * o['wristcircumference'] / PI, d=0.88 * o['wristcircumference'] / PI),
}
EXTRA = {'stature': 'stature', 'foot': 'footlength', 'footb': 'footbreadthhorizontal', 'hand': 'handlength', 'troch': 'trochanterionheight', 'cerv': 'cervicaleheight', 'biacromial': 'biacromialbreadth', 'bideltoid': 'bideltoidbreadth'}
# the 14 raw measures of ansur_ratios_out.txt (value / stature = a + b x BMI)
RAW = ['bideltoidbreadth', 'chestbreadth', 'chestdepth', 'waistbreadth', 'waistdepth', 'hipbreadth', 'buttockdepth', 'thighcircumference', 'lowerthighcircumference', 'calfcircumference', 'anklecircumference', 'footlength', 'bicepscircumferenceflexed', 'crotchheight']
def fit(x, y):
    mx, my = x.mean(), y.mean(); b = ((x - mx) * (y - my)).sum() / ((x - mx) ** 2).sum(); return float(my - b * mx), float(b)
def arr(rows, f): return np.array([f(o) for o in rows])
