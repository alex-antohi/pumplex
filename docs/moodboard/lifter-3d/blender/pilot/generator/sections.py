# generator/sections.py: STEP 3. body code -> 18 cross-sections (breadth, depth, front share, height). Data: fits.json; steps: steps.json; style: style.json (global).
import json, os, math
HERE = os.path.dirname(os.path.abspath(__file__))
FITS = json.load(open(os.path.join(HERE, 'fits.json'))); STEPS = json.load(open(os.path.join(HERE, 'steps.json'))); STYLE = json.load(open(os.path.join(HERE, 'style.json')))
LEGS = ['ankle', 'calf', 'knee', 'thigh_low', 'thigh_mid', 'thigh_high']; TRUNK = ['hips', 'iliac', 'waist', 'rib10', 'chest', 'shoulder', 'neck']; ARM = ['deltoid', 'biceps', 'elbow', 'forearm', 'wrist']
ALL = LEGS + TRUNK + ARM
def val(s, key, bmi): f = FITS[s]['fits'][key]; return f['a'] + f['b'] * bmi
def remap_height(s, hdata_by_sec, st):
    """data heights (fraction x scale -> px above floor+sole) -> game Z. 'real' = identity; 'today' = piecewise linear through the landmark table."""
    Z = {k: st['floor'] + st['sole'] + h for k, h in hdata_by_sec.items()}
    if st['heights'] == 'real': return Z
    anchors = sorted((Z[k], v) for k, v in st['today_z'].items())      # (data Z, today's Z)
    def f(z):
        if z <= anchors[0][0]: return anchors[0][1] + (z - anchors[0][0])
        if z >= anchors[-1][0]: return anchors[-1][1] + (z - anchors[-1][0])
        for (a0, b0), (a1, b1) in zip(anchors, anchors[1:]):
            if a0 <= z <= a1: return b0 + (z - a0) / (a1 - a0) * (b1 - b0)
    return {k: f(z) for k, z in Z.items()}
def sections(sex, f, m, style=None, steps=None):
    """-> {'scale', 'bmi', 'sec': {name: dict(Z, b, d, share, h)}}. Arm sections: Z = shoulder Z - distance down."""
    st = dict(STYLE); st.update(style or {}); ST = steps or STEPS[sex]; KB, KD = st['KB'], st['KD']
    bmi0 = st['bmi0']; bmi = bmi0 + st['bmi_step'] * f
    body_px = st['neck_z'] - (st['floor'] + st['sole']); scale = body_px / val(sex, 'cerv', bmi0)
    hd = {k: val(sex, k + '.h', bmi0) * scale for k in ALL}
    Zb = remap_height(sex, {k: hd[k] for k in LEGS + TRUNK}, st); zs = Zb['shoulder']; Z = dict(Zb)
    for k in ARM: Z[k] = zs - hd[k]                                    # arms hang from the real shoulder height
    out = {}
    for k in ALL:
        b0, bf = val(sex, k + '.b', bmi0), val(sex, k + '.b', bmi) - val(sex, k + '.b', bmi0)
        d0, df = val(sex, k + '.d', bmi0), val(sex, k + '.d', bmi) - val(sex, k + '.d', bmi0)
        mb = (ST['muscle'].get(k) or 0) * m if 'muscle' in ST else ST.get(k, 0) * m          # ST may be a plain {section: px} table (the prototype's MUS)
        if st['fat'] == 'today' and 'fat' in ST: b = KB * scale * b0 + (ST['fat'].get(k) or 0) * f + mb
        else: b = KB * scale * (b0 + bf) + mb
        d = KB * KD * scale * (d0 + df) + mb * 0.75
        fs = st['front_share'].get(k, [0.5, 0.5]); share = fs[0] + (fs[1] - fs[0]) * f / 4
        if sex == 'F' and k == 'chest': share += st['bust_extra_female']
        out[k] = dict(Z=Z[k], b=b, d=d, share=share, h=hd[k])
    return dict(scale=scale, bmi=bmi, sec=out, style=st)
def clamp_min(S, mn=None):
    mn = mn or S['style']['min_px']
    for k, v in S['sec'].items(): v['b'] = max(v['b'], mn); v['d'] = max(v['d'], mn)
    return S
