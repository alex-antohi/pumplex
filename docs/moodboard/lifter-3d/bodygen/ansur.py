# bodygen/ansur.py: ANSUR II loading, the DoD tape equation and the section measures (port of pilot/generator/ansur.py with the spec 4.4 changes). numpy only.
import csv, json, math, os
HERE = os.path.dirname(os.path.abspath(__file__))
ANS = os.path.join(HERE, '..', 'blender', 'pilot', 'shape_plan', 'balance', 'ansur')
with open(os.path.join(HERE, 'params.json'), encoding='utf-8') as fh: P = json.load(fh)
S = P['sec']
PI = math.pi

def tape_bf(sex, o):
    """Body fat as a fraction, US DoD tape equation (Hodgdon and Beckett), lengths in cm."""
    t = P['tape'][sex]
    girth = o['waistcircumference'] - o['neckcircumference'] + (o['buttockcircumference'] if sex == 'F' else 0)
    return (495 / (t['k0'] - t['k_girth'] * math.log10(girth / 10) + t['k_stature'] * math.log10(o['stature'] / 10)) - 450) / 100

def load(sex):
    """One dict per subject: every numeric column (mm) plus bmi, bf (fraction), fmi, ffmi."""
    f = os.path.join(ANS, 'ANSUR_II_%s_Public.csv' % ('MALE' if sex == 'M' else 'FEMALE'))
    with open(f, encoding='latin1', newline='') as fh:
        rd = csv.reader(fh); H = [h.strip().lower().replace('"', '') for h in next(rd)]; rows = []
        for p in rd:
            if len(p) < len(H): continue
            o = {}
            for h, v in zip(H, p):
                try: o[h] = float(v)
                except ValueError: pass
            o['bmi'] = (o['weightkg'] / 10) / (o['stature'] / 1000) ** 2
            o['bf'] = tape_bf(sex, o); o['fmi'] = o['bmi'] * o['bf']; o['ffmi'] = o['bmi'] - o['fmi']
            rows.append(o)
    return rows

def _round(h, girth_share, o_girth, d_share=None):
    b = girth_share * o_girth / PI
    return dict(h=h, b=b, d=b if d_share is None else d_share * o_girth / PI)

def _knee_h(o, share): return o['kneeheightmidpatella'] + share * (o['crotchheight'] - o['kneeheightmidpatella'])

def _thigh_high(o, h): return dict(h=h, b=o['thighcircumference'] / PI * S['thigh_high_b'], d=o['thighcircumference'] / PI * S['thigh_high_d'])

def _wrist_at(o): return o['acromionradialelength'] + o['radialestylionlength']

# section -> {h, b, d} (mm); h = height above floor, for arms distance from the acromion.
# The head, the foot and the end caps come from the constants of spec 4.3, not from a subject: the model (T2) builds them.
SEC = {
 # leg
 'ankle': lambda o: dict(h=o['lateralmalleolusheight'], b=o['bimalleolarbreadth'], d=2 * o['anklecircumference'] / PI - o['bimalleolarbreadth']),
 'calf': lambda o: _round(o['tibialheight'] * S['calf_h_tibial'], 1, o['calfcircumference']),
 'knee': lambda o: _round(o['kneeheightmidpatella'], S['knee_calf_breadth'], o['calfcircumference']),
 'thigh_low': lambda o: _round(_knee_h(o, S['thigh_low_h']), 1, o['lowerthighcircumference']),
 'thigh_mid': lambda o: _round(_knee_h(o, S['thigh_mid_h']), 1, 0.5 * (o['lowerthighcircumference'] + o['thighcircumference'])),
 'thigh_high': lambda o: _thigh_high(o, o['crotchheight']),
 'thigh_top': lambda o: _thigh_high(o, o['trochanterionheight']),  # hidden end inside the pelvis
 # trunk
 'hips': lambda o: dict(h=o['buttockheight'], b=o['hipbreadth'], d=o['buttockdepth']),
 'waist': lambda o: dict(h=o['waistheightomphalion'], b=o['waistbreadth'], d=o['waistdepth']),
 'rib10': lambda o: dict(h=o['tenthribheight'], b=0.5 * (o['waistbreadth'] + o['chestbreadth']) * S['rib10_b'], d=0.5 * (o['waistdepth'] + o['chestdepth']) * S['rib10_d']),
 'chest': lambda o: dict(h=o['chestheight'], b=o['chestbreadth'], d=o['chestdepth']),
 'axilla': lambda o: dict(h=o['axillaheight'], b=o['chestbreadth'], d=o['chestdepth'] * S['axilla_d_chest']),
 'shoulder': lambda o: dict(h=o['acromialheight'], b=o['biacromialbreadth'], d=o['chestdepth'] * S['shoulder_d_chest']),
 'neck_base': lambda o: _round(o['cervicaleheight'], 1, o['neckcircumferencebase']),
 'neck': lambda o: _round(o['cervicaleheight'], 1, o['neckcircumference']),  # same height as neck_base in the data: the model places it above
 # arm
 'deltoid': lambda o: dict(h=S['deltoid_h'] * o['acromionradialelength'], b=(o['bideltoidbreadth'] - o['biacromialbreadth']) + S['deltoid_b_biceps'] * o['bicepscircumferenceflexed'] / PI, d=S['deltoid_d_biceps'] * o['bicepscircumferenceflexed'] / PI),
 'biceps': lambda o: _round(S['biceps_h'] * o['acromionradialelength'], S['biceps'], o['bicepscircumferenceflexed']),
 'elbow': lambda o: _round(o['acromionradialelength'], S['elbow'], o['forearmcircumferenceflexed']),
 'forearm': lambda o: _round(o['acromionradialelength'] + S['forearm_h'] * o['radialestylionlength'], S['forearm'], o['forearmcircumferenceflexed']),
 'wrist': lambda o: _round(_wrist_at(o), S['wrist_b'], o['wristcircumference'], S['wrist_d']),
 'hand': lambda o: dict(h=_wrist_at(o) + S['hand_h'] * o['handlength'], b=o['handbreadth'], d=S['hand_d_breadth'] * o['handbreadth']),
}
