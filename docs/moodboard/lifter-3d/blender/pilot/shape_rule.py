# pilot/shape_rule.py: STEP 1 of the shape pilot. The SHAPE RULE (SHAPE-RULE.md) as plain Python (no bpy), a port of shape_plan/compute.mjs.
# shape(body, k) -> dict with torso / shorts / thigh / shin / arm rows (cell rows), neck, head, joints, exp, shoe, leg, skel. Widths = shape_plan/widths.json (shape_plan/measure.mjs from assets/body/parts-new), joints = engine/skeletons/<body>.json (read only).
# VARIANTS = {'FLAT': 0.45, 'MEDIUM': 0.70, 'ROUND': 0.95} (A / B / C of the doc). M04 is NOT built from this (its own designed tables stay in the make scripts: byte-identical); shape('M04', k) is the reference only.
import json, os, math
HERE = os.path.dirname(os.path.abspath(__file__)); BLD = os.path.dirname(HERE)
VARIANTS = {'FLAT': 0.45, 'MEDIUM': 0.70, 'ROUND': 0.95}
BODIES = {'M04': ('M', 0, 4), 'M00': ('M', 0, 0), 'F00': ('F', 0, 0), 'M44': ('M', 4, 4), 'F44': ('F', 4, 4), 'M40': ('M', 4, 0), 'F40': ('F', 4, 0), 'F04': ('F', 0, 4)}
_W = None
def widths():
    global _W
    if _W is None: _W = json.load(open(os.path.join(HERE, 'shape_plan', 'widths.json')))
    return _W
def skeleton(body): return json.load(open(os.path.join(BLD, 'engine', 'skeletons', body + '.json')))
def jsround(x): return math.floor(x + 0.5)
def tab(pts, y):
    if y <= pts[0][0]: return pts[0][1]
    for i in range(1, len(pts)):
        if y <= pts[i][0]:
            y0, v0 = pts[i - 1]; y1, v1 = pts[i]; return v0 + (v1 - v0) * (y - y0) / (y1 - y0)
    return pts[-1][1]
def core(Wd, id, part, y):
    p = Wd[id]['parts'][part]; i = y - p['y0']
    r = p['rows'][i] if 0 <= i < len(p['rows']) else None
    return None if r is None else r[1] - r[0] - 2
# ---- M04 tables, keyed by CELL y (torso picture row r = cell y 31 + r) ----
F04 = [[36, 13], [39, 14], [43, 14.5], [47, 15], [53, 14.5], [57, 12], [61, 10.5], [64, 10.5], [67, 10.5]]
B04 = [[36, 10], [39, 10], [43, 10.5], [47, 12], [53, 12], [57, 11], [61, 8.5], [64, 8.5], [67, 9.5]]
MF = [[36, 0], [39, 0.5], [43, 1], [47, 1.5], [53, 2], [57, 1], [61, 0], [67, 0]]
MB = [[36, 0], [43, 0], [47, 1.5], [53, 2], [57, 2], [61, 0], [64, 0], [67, 0.5]]
GF = [[34, .20], [39, .25], [43, .40], [47, .45], [52, .68], [57, .82], [60, .85], [64, .85], [67, .75]]
GFf = [[34, .20], [39, .40], [43, .60], [47, .60], [52, .68], [57, .82], [60, .85], [64, .85], [67, .75]]
GB = [[34, .30], [39, .35], [43, .35], [47, .30], [52, .28], [57, .25], [64, .25], [67, .30]]
ZF04 = [[68, 8], [69, 9], [70, 9.5], [71, 10], [83, 10]]
ZB04 = [[68, 9], [69, 10], [70, 10], [71, 11], [72, 11], [73, 12], [74, 12], [75, 13], [78, 13], [79, 12.5], [80, 12], [81, 11.5], [82, 11], [83, 10.5]]
GFs = [[68, .72], [72, .55], [76, .32], [80, .20], [83, .20]]; GBs = [[68, .30], [72, .40], [76, .45], [80, .45], [83, .40]]
T_TH = dict(O=[[80, 22], [96, 21.8], [104, 21.2], [112, 21]], G=[[80, -1], [88, -1], [95, 0.1], [104, 1.5], [112, 1.5]], ZB=[[80, 10.5], [91, 10], [97, 9], [101, 8], [104, 7.4], [112, 7.2]],
            ZF=[[80, 9], [84, 9], [91, 9.8], [97, 9.2], [101, 8.4], [104, 9.4], [108, 9.0], [112, 8.5]])
T_SH = dict(O=[[97, 21], [104, 21], [113, 21.3], [118, 20], [123, 18], [129, 18]], G=[[97, 1.5], [113, 1.5], [118, 1.7], [123, 2.0], [129, 2.0]],
            ZB=[[97, 7.4], [101, 7.2], [104, 7.0], [108, 8.8], [112, 10.4], [115, 10.6], [119, 9.0], [123, 6.4], [129, 5.5]],
            ZF=[[97, 8.4], [101, 8.4], [104, 9.4], [107, 9.0], [109, 8.0], [114, 7.2], [120, 6.4], [123, 6.0], [129, 5.5]])
PROF = [[33, 2.5, 2.5], [34, 3.5, 3.5], [36, 5.5, 5.5], [39, 7.2, 7.4], [44, 7.8, 7.6], [50, 7.8, 7.8], [55, 6.8, 7.2], [59, 5.4, 5.8], [62, 6.8, 5.8], [66, 6.9, 5.6], [71, 5.6, 5.0], [75, 4.4, 4.4], [76, 4.2, 4.0], [78, 5.0, 4.2], [81, 5.0, 4.2], [84, 3.8, 3.2], [86, 2.0, 2.0]]
def lean_of(id): return id[0] + '0' + id[2]
def arm_w(Wd, id, y):
    P = Wd[id]['parts']; x0, x1 = 999, -1
    for k in ('upperL', 'foreL', 'handL'):
        p = P[k]; i = y - p['y0']; r = p['rows'][i] if 0 <= i < len(p['rows']) else None
        if y >= p['y0'] and r: x0 = min(x0, r[0]); x1 = max(x1, r[1])
    return None if x1 < 0 else (x1 - x0 - 2) / 2.0
SEX = {'M': {'belly': 1.0, 'glute': 0.85, 'thigh': 0.90}, 'F': {'belly': 0.85, 'glute': 1.20, 'thigh': 1.10}}      # R5: where fat depth goes, by sex
TF = [[84, 1.0], [91, .90], [100, .65], [104, .45], [108, .50], [113, .55], [119, .40], [123, .25], [129, .25]]      # R3: share of the fat width a leg row keeps (knee, ankle slim)
TF3 = [[84, 1.0], [92, .92], [100, .75], [104, .65], [110, .58], [116, .50], [123, .40], [129, .40]]      # round 3 L1: share of the fat width a leg row keeps; never rises going down
HCF = [[67, 0], [68, .3], [69, .5], [70, .7], [71, .9], [72, 1], [83, 1]]      # round 4 F1: the female hips reach full width 2 rows higher
TF3F = [[84, 1.0], [92, 1.0], [100, .72], [104, .55], [110, .50], [116, .45], [123, .35], [129, .35]]      # round 4 F5: female fat stays on the hips and the upper thigh, off faster below
JF = [[96, 1.0], [104, .92], [123, .90], [129, .90]]      # round 4 F3: female knee / calf / ankle width over the chord. The doc says .95 at the calf (113); that makes the calf bulge LARGER (F04 1.89 vs M04 1.42 built), against F4 and the PASS test, so the calf takes the straight line between the knee and the ankle values (.912)
HC = [[67, 0], [68, .2], [69, .2], [70, .4], [71, .4], [72, .6], [73, .8], [74, 1], [83, 1]]      # round 3 H1: M04's own hip curve (share of the flare reached at each shorts row)
RANGE = {'chest': [.48, .72], 'waist': [.50, .68], 'hips': [.45, .68], 'thigh': [.78, .95], 'knee': [.80, .92], 'calf': [.85, .98], 'upper': [.80, .95], 'fore': [.75, .90]}      # R2: depth / core width
STEP = 1.0; UNDER_GLUTE = 2.7      # R1: px per row; the glute-to-thigh ledge of M04
def arc(y): return math.sqrt(max(0.0, 1 - ((y - 75) / 11.0) ** 2))      # R4: round glute, top at row 75
def smooth(rows, ys, i, ref):      # R1: smooth what the rule ADDS to M04's table (1-2-1 twice), then no step above STEP px per row (peaks are cut, never raised)
    d = [rows[y][i] - ref(y) for y in ys]
    for _ in range(2):
        n = len(d); d = [(d[max(0, j - 1)] + 2 * d[j] + d[min(n - 1, j + 1)]) / 4.0 for j in range(n)]
    v = [ref(y) + d[j] for j, y in enumerate(ys)]
    for _ in range(40):
        for j in range(len(v)):
            lo = min(v[j - 1] if j > 0 else 1e9, v[j + 1] if j < len(v) - 1 else 1e9)
            if v[j] > lo + STEP: v[j] = lo + STEP
    for j, y in enumerate(ys): rows[y][i] = v[j]
def clamp_ratio(row, rg, w):
    d = row[0] + row[1]; r = d / w; t = rg[0] if r < rg[0] else (rg[1] if r > rg[1] else r)
    if t != r: row[0] *= t / r; row[1] *= t / r; return True
    return False
def clamp_ratio_add(row, rg, w):      # round 4c G4: too thin (depth / width under the range) -> the missing depth is added half front, half back; too deep -> scaled down as clamp_ratio
    d = row[0] + row[1]; r = d / w
    if r < rg[0]: add = rg[0] * w - d; row[0] += add / 2.0; row[1] += add / 2.0; return True
    return clamp_ratio(row, rg, w)
G3_D2 = 0.28; G3_CREASE = 65      # the rule limit is 0.35; G3 smooths to 0.28 so the clamp passes that follow stay inside it
def g3_round(o, T):      # round 4c G3: on back rows 62..90 (torso 62..67, shorts 68..83, thigh 84..90) the one-row step changes by at most 0.35 px (second difference), except at the waist-crease row; repeated 1-2-1 smoothing, rows 62, 65 (crease) and 90 held; the peak is smoothed with the rest (a held peak would only sharpen it)
    ys = list(range(62, 91)); rowof = lambda y: T[y] if y < 68 else (o['shorts'][y] if y < 84 else o['thigh'][y])
    v = [rowof(y)[1] for y in ys]; v0 = list(v); it = 0
    d2 = lambda v: max(abs(v[j - 1] + v[j + 1] - 2 * v[j]) for j in range(1, len(v) - 1) if ys[j] != G3_CREASE)
    while d2(v) > G3_D2 and it < 400:
        w = list(v)
        for j in range(1, len(v) - 1):
            if ys[j] != G3_CREASE: w[j] = (v[j - 1] + 2 * v[j] + v[j + 1]) / 4.0
        v = w; it += 1
    for j, y in enumerate(ys): rowof(y)[1] = v[j]
    o['glute']['g3'] = {'iter': it, 'peak_before': max(v0), 'peak_after': max(v), 'max_d2': d2(v)}
def front_area(id):      # round 3 R8: the 2D art's front area (torso + shorts + 2 arms + 2 legs, no head, no shoes)
    P = widths()[id]['parts']; t = 0
    for k, m in (('torso', 1), ('shorts', 1), ('upperL', 2), ('foreL', 2), ('handL', 2), ('thighL', 2), ('shinL', 2)):
        for r in P[k]['rows']:
            if r: t += m * (r[1] - r[0])
    return t
def shape(id, k):
    Wd = widths(); sex, fat, mus = BODIES[id]; u = fat / 4.0; v = mus / 4.0; L = lean_of(id); fem = sex == 'F'; ms = 0.6 if fem else 1.0; S = SEX[sex]
    o = {'id': id, 'k': k, 'torso': {}, 'shorts': {}, 'thigh': {}, 'shin': {}, 'arm': {}, 'flags': []}
    bc = 42.5 + 0.5 * fat; bH = 2 + 0.6 * fat if fem else 0
    def bust(y):      # note 3: a round dome
        if not fem: return 0
        t = (bc - y - 0.5) / (bc - 35.5) if y + 0.5 <= bc else (y + 0.5 - bc) / 6.5
        return 0 if t >= 1 else bH * (1 - t ** 2.2)
    def dWs(part, y, y0, y1):
        n = 0; t = 0
        for j in range(-2, 3):
            yy = max(y0, min(y1, y + j)); a = core(Wd, id, part, yy); b = core(Wd, L, part, yy)
            if a is not None and b is not None: t += a - b; n += 1
        return t / n if n else 0
    sexF = lambda y: tab([[50, 1], [57, S['belly']]], y)
    for y in range(32, 69):
        yy = max(36, min(67, y)); W = core(Wd, id, 'torso', y); Wl = core(Wd, L, 'torso', y); W4 = core(Wd, 'M04', 'torso', y)
        if W is None: continue
        if Wl is None: Wl = W
        F = tab(F04, yy) + 0.18 * (Wl - W4) - (1 - ms * v) * tab(MF, yy) + bust(y) + k * tab(GFf if fem else GF, yy) * sexF(y) * dWs('torso', y, 34, 67)
        B = tab(B04, yy) + 0.14 * (Wl - W4) - (1 - ms * v) * tab(MB, yy) + k * tab(GB, yy) * dWs('torso', y, 34, 67) - (0.5 if fem and 57 <= y <= 65 else 0)
        o['torso'][y] = [F, B, W]
    T = o['torso']; ty = sorted(y for y in T if y >= 36)
    for y in range(59, 66):      # R4 minimums
        if fat < 2: T[y][0] = min(T[y][0], T[47][0] - 2.0)
        T[y][1] = min(T[y][1], T[47][1] - 1.5)
    for y in ty:
        reg = 'chest' if 43 <= y <= 50 else ('waist' if 57 <= y <= 64 else None)
        if reg and clamp_ratio(T[y], RANGE[reg], T[y][2]): o['flags'].append('%s ratio clamped at row %d' % (reg, y))
    smooth(T, ty, 0, lambda y: tab(F04, min(67, y))); smooth(T, ty, 1, lambda y: tab(B04, min(67, y)))
    for y in range(32, 36):
        if y in T: c = {32: (.154, .2), 33: (.538, .7), 34: (.846, 1), 35: (.923, 1)}[y]; T[y][0] = T[36][0] * c[0]; T[y][1] = T[36][1] * c[1]
    Wt = Wd[id]['parts']['thighL']['w']; Wtl = Wd[L]['parts']['thighL']['w']; sl = Wtl / 23.0; dW = Wt - Wtl
    w04 = lambda y: (tab(T_TH['O'], y) - tab(T_TH['G'], y)) if y <= 104 else (tab(T_SH['O'], y) - tab(T_SH['G'], y))      # round 3 L1: M04's leg width; chord = straight lines through it at rows 84, 104, 123; the rest is the muscle bulge
    def chord(y):
        if y <= 104: return w04(84) + (w04(104) - w04(84)) * (max(y, 84) - 84) / 20.0
        return w04(104.001) + (w04(123) - w04(104.001)) * (y - 104) / 19.0 if y <= 123 else w04(y)
    mW = (0.40 + 0.60 * v) * (1 - 0.5 * u)
    sk = skeleton(id); hipX = abs(sk['joints']['hip_L'][0]); w0 = core(Wd, id, 'shorts', 67) / 2.0      # H1: waist = the drawn half width at row 67; span = outer edge of the thigh top
    span = hipX + (w04(84) * sl + dW) / 2.0; flare_doc = span - (w0 + 2); o['hips'] = {'waist': w0, 'span': span, 'flare_doc': flare_doc, 'cut': 0.0}
    if flare_doc > 9.0: cut = 2 * (flare_doc - 9.0); dW -= cut; o['hips']['cut'] = cut; o['flags'].append('H2: thigh fat width cut by %.2f px' % cut); span = hipX + (w04(84) * sl + dW) / 2.0; o['hips']['span'] = span
    o['leg'] = {'Wt': Wt, 'Wtl': Wtl, 'sl': sl, 'dW': dW}
    fw78 = dWs('shorts', 78, 68, 83)
    mfP = (0.55 + 0.45 * v) * (1 - 0.35 * u) * (0.85 if fem else 1.0); mfN = (0.55 + 0.45 * v) * (1 - 0.60 * u) * (0.85 if fem else 1.0)      # R6: bulges / hollows (round 4 F4: female muscle bulge x 0.85)
    def bulge(pts, y, ya, yb):
        t = tab(pts, y)
        if y < ya or y > yb: return t
        b = tab(pts, ya) + (tab(pts, yb) - tab(pts, ya)) * (y - ya) / (yb - ya); d = t - b
        return b + d * (mfP if d > 0 else mfN)
    TFx = TF3F if fem else TF3; FRt = 0.30 * 0.95 if fem else 0.35; BKt = 0.70 * 0.95 if fem else 0.60      # round 4 F5: female thigh fat depth 30 / 70 (front / back), male 37 / 63
    tb = lambda y, tf: bulge(T_TH['ZB'], y, 84, 104) * sl + k * BKt * S['thigh'] * dW * tf      # thigh back reach (no lift, no glute fat)
    # ---- round 4: ONE glute rule. Back reach of rows 68..83 = base line (waist back row 65 -> thigh back row 90) + muscle bell (M04's own curve) + fat bell (centre row 78, half height 12)
    b04 = lambda y: tab([[65, tab(B04, 65)], [90, tab(T_TH['ZB'], 90)]], y)
    H04 = max(tab(ZB04, y) - b04(y) for y in range(68, 84))
    HmK = H04 * (Wd[L]['parts']['shorts']['w'] / 46.0) * (0.4 + 0.6 * v) * (1.15 if fem else 1.0); HfK = (0.32 if fem else 0.26) * fw78
    hh = max(13.0, 1.75 * HfK); o['glute'] = {'Hf': HfK, 'hh': hh, 'cut': False}      # round 4b G1: a cos^2 bell with soft feet (steepest step Hf x pi / (2 hh) <= 0.9 px a row); the upper foot never goes above row 62. Tried hh 16 on paper: M44 / F44 still rise 1.0 px a row over rows 68..76 (the muscle bell and the base line add to the fat bell), so the equal-step test stays out; not built
    if 78 - hh < 62: hh = 16.0; HfK = min(HfK, 9.1); o['glute'] = {'Hf': HfK, 'hh': hh, 'cut': True}; o['flags'].append('G1: fat bell cut to Hf 9.1, hh 16')
    hl = [hh]      # lower half height (G2: stretched if the ledge fails)
    fb = lambda y: (math.cos(math.pi / 2 * (y - 78) / (hh if y < 78 else hl[0])) ** 2) if abs(y - 78) < (hh if y < 78 else hl[0]) else 0.0
    FRs = {}
    for y in range(68, 84):
        W = core(Wd, id, 'shorts', y); Wl = core(Wd, L, 'shorts', y); W4 = core(Wd, 'M04', 'shorts', y); fw = dWs('shorts', y, 68, 83)
        FRs[y] = tab(ZF04, y) + 0.18 * (Wl - W4) + k * tab(GFs, y) * S['belly'] * fw
    tb90 = tb(90, tab(TFx, 90))
    for it in range(8):      # round 4b G2: no under-glute lift; if the ledge (peak over the thigh back at row 84) passes 2.7, the lower half of the fat bell is stretched
        Gt = {y: tab([[65, T[65][1]], [90, tb90]], y) + HmK * (tab(ZB04, y) - b04(y)) / H04 + HfK * fb(y) for y in range(68, 84)}
        if max(Gt.values()) - (tb(84, tab(TFx, 84)) + HfK * fb(84)) <= UNDER_GLUTE + 0.001: break
        if HfK <= 0 or hl[0] >= 15.0: o['flags'].append('G2: ledge over 2.7 (bell stretch limit)'); break      # the bell must reach 0.5 px at row 90 (the thigh rule owns row 91 and below): its lower half is at most 15 rows
        hl[0] += 2.0
    o['glute']['hh_lower'] = hl[0]
    def glute(): return {y: tab([[65, T[65][1]], [90, tb90]], y) + HmK * (tab(ZB04, y) - b04(y)) / H04 + HfK * fb(y) for y in range(68, 84)}
    G = glute(); peakG = max(G.values())
    if id != 'M04':      # the lower-back fat is capped so the hollow above the glute stays
        hd = max(FRs[y] + G[y] for y in range(72, 81)); cap = peakG - (0.26 if fem else 0.20) * hd      # the glute shape comes from the uncapped waist back; the cap only lowers the torso's lower back (rows 59..67)
        for y in range(59, 69):
            if y in T and T[y][1] > cap: T[y][1] = cap; o['flags'].append('lower back capped at row %d' % y)
    HCx = HCF if fem else HC
    for y in range(68, 84):
        W = core(Wd, id, 'shorts', y)
        o['shorts'][y] = [FRs[y], G[y], 2 * max(W / 2.0, w0 + (span - w0) * tab(HCx, y))]      # H1: the hips hold the legs
    SY = sorted(o['shorts'])
    for y in range(68, 84):
        if id == 'M04':
            if 72 <= y <= 80 and clamp_ratio(o['shorts'][y], RANGE['hips'], o['shorts'][y][2]): o['flags'].append('hips ratio clamped at row %d' % y)      # M04: its original clamp
        else: clamp_ratio_add(o['shorts'][y], RANGE['hips'], o['shorts'][y][2])      # round 4c G4: depth first (half front, half back), then G3 rounds it, then the last clamp below checks again
    smooth(o['shorts'], SY, 0, lambda y: tab(ZF04, y)); smooth(o['shorts'], SY, 1, lambda y: tab(ZB04, y))
    Bpeak = max(o['shorts'][y][1] for y in SY)
    wd = lambda y, tf: (chord(y) * sl + (w04(y) - chord(y)) * sl * mW * (0.85 if fem else 1.0)) * (tab(JF, y) if fem else 1.0) + dW * tf
    csh = lambda y, tf: (-0.2 * dW * (1 - tf) * math.sin(math.pi * (y - 84) / 20.0)) if (fem and 84 <= y <= 104) else 0.0      # round 4 F5: 70 % of the width taken off comes off the inner side below row 96: the centre moves OUT by 0.2 x the width taken
    for y in range(80, 113):
        tf = tab(TFx, y); o['thigh'][y] = [bulge(T_TH['ZF'], y, 84, 104) * sl + k * FRt * S['thigh'] * dW * tf, tb(y, tf) + (HfK * fb(y) if y <= 90 else 0.0), wd(y, tf), csh(y, tf)]
    for y in range(97, 130):
        tf = tab(TFx, y); o['shin'][y] = [bulge(T_SH['ZF'], y, 104, 123) * sl + k * 0.15 * dW * tf, bulge(T_SH['ZB'], y, 104, 123) * sl + k * 0.50 * dW * tf, wd(y, tf), 0.0]      # 4b L1: the saddle offset lives on the thigh only, zero at the joints
    if id != 'M04':      # round 4c G3: the back profile rows 62..90 has no corner at the peak; G4: the hips depth clamp (68..83) and G3 alternate three times, the doc's last clamp (72..80) comes at the end
        for _ in range(3):
            g3_round(o, T)
            for y in range(68, 84): clamp_ratio_add(o['shorts'][y], RANGE['hips'], o['shorts'][y][2])
        g3_round(o, T)
        for y in range(80, 84): o['thigh'][y][1] = o['shorts'][y][1]      # the thigh's own rows 80..83 follow the shorts (the thigh smoothing below reads them)
    o['under_glute'] = {'Bpeak': Bpeak, 'lift': 0.0, 'ledge': Bpeak - o['thigh'][84][1]}      # round 4b G2: no lift, the ledge is a check
    for y in range(86, 99):
        if clamp_ratio(o['thigh'][y], RANGE['thigh'], o['thigh'][y][2]): o['flags'].append('thigh %d' % y)
    for y in range(102, 107):
        if clamp_ratio(o['thigh'][y], RANGE['knee'], o['thigh'][y][2]): o['flags'].append('knee %d' % y)
        clamp_ratio(o['shin'][y], RANGE['knee'], o['shin'][y][2])
    TYs = sorted(o['thigh']); NYs = sorted(o['shin'])
    for i in (0, 1):
        smooth(o['thigh'], TYs, i, lambda y: tab(T_TH['ZB'] if i else T_TH['ZF'], y)); smooth(o['shin'], NYs, i, lambda y: tab(T_SH['ZB'] if i else T_SH['ZF'], y))
    sho = Wd[id]['pivots']['upperL'][1]; top = Wd[id]['parts']['upperL']['y0']; pf = [[p[0], p[1]] for p in PROF]; pb = [[p[0], p[2]] for p in PROF]
    def ab(pts, ym): return tab(pts, ym) if ym <= 44 or ym >= 75 else (bulge(pts, ym, 44, 59) if ym <= 59 else bulge(pts, ym, 59, 75))
    for y in range(top, 86):
        ym = 33 + (y - top) * 11.0 / (sho - top) if y <= sho else (44 + (y - sho) * 15.0 / (59 - sho) if y < 59 else y)
        a = arm_w(Wd, id, y); a4 = arm_w(Wd, 'M04', jsround(ym))
        if a is None or a4 is None: continue
        s = a / a4; f = ab(pf, ym) * s * (1 + 0.04 * u); b = ab(pb, ym) * s * (1 + 0.10 * u * (1 if y < 76 else 0))
        fl = min(a, 3.2 if y < 76 else 2.0)
        if ym >= 39: f = max(f, fl); b = max(b, fl)
        o['arm'][y] = [f, b, a]
        if sho + 2 < y < 55: clamp_ratio(o['arm'][y], RANGE['upper'], 2 * a)
        if 61 < y < 72: clamp_ratio(o['arm'][y], RANGE['fore'], 2 * a)
    H = Wd[id]['parts']['head']; nmin = 99
    for y in range(29, 34):
        i = y - H['y0']; r = H['rows'][i] if 0 <= i < len(H['rows']) else None
        if r: nmin = min(nmin, r[1] - r[0] - 2)
    jaw = H['rows'][25 - H['y0']]; jawW = jaw[1] - jaw[0] - 2
    o['neck'] = {'drawn_core_min': nmin, 'jaw_core': jawW, 'NECKW': min(nmin, jsround(0.68 * jawW))}
    if id != 'M04': o['neck']['NECKW_drawn'] = o['neck']['NECKW']; o['neck']['NECKW'] = 2 * math.ceil(o['neck']['NECKW'] / 2.0)      # round 3c J1: an odd-width slice is built one cell narrower (its outer cell centres lie on the outline), so every neck / chin width is even; M04 stays as it is
    hr = lambda y: H['rows'][y - H['y0']][1] - H['rows'][y - H['y0']][0] - 2
    o['head'] = {'skull_core': hr(14), 'jaw_core': jawW, 'taper': [2 * math.ceil(max(o['neck']['NECKW'], jsround(min(hr(y), jawW * f))) / 2.0) if id != 'M04' else jsround(min(hr(y), jawW * f)) for y, f in zip((26, 27, 28), (.91, .82, .73))]}      # round 3 (neck gap): the chin rows are never narrower than the neck below them (F44 / F04 had a 10 px chin over a 15 / 12 px neck = a notch)
    A = lambda y: o['arm'].get(y, [0, 0, 0]); kn = (o['thigh'][104][0] + o['thigh'][104][1]) / 2; an = (o['shin'][123][0] + o['shin'][123][1]) / 2; hp = (o['thigh'][85][0] + o['thigh'][85][1]) / 2
    o['joints'] = {'R_SHO': min(A(sho)[0], A(sho)[1], A(sho)[2]) - 0.6, 'R_ELB': min(A(59)[0], A(59)[1]) - 0.2, 'R_WRI': min(A(75)[0], A(75)[1]) * 0.886,
                   'cap_hip': 0.62 * hp, 'cap_knee': 0.95 * kn, 'cap_ankle': 0.89 * an, 'sho_row': sho, 'arm_top_row': top}
    o['exp'] = {'torso_front': 2.8 - 0.4 * u, 'torso_back': 2.2, 'flank_back_rows_55_74': 2.2 + 0.5 * u, 'shorts_front': 3.0 - 0.4 * u}
    for y in range(72, 81) if id != 'M04' else []:      # round 4c G4: the hips clamp (first pass over rows 68..83 so the added depth has no jump at the span's edges, before G3; this last pass only the doc's rows 72..80) runs after the widths (H1 / F1) and the glute (G1, G3) and the smoothing; missing depth is added half front, half back
        if clamp_ratio_add(o['shorts'][y], RANGE['hips'], o['shorts'][y][2]): o['flags'].append('hips ratio clamped at row %d' % y)
    for y in range(102, 107):      # round 3: the ratio clamps run LAST (after smoothing); strict doc ranges (round 3c: the rule does not bend to the cells; the test has one cell of room)
        if clamp_ratio(o['thigh'][y], RANGE['knee'], o['thigh'][y][2]): o['flags'].append('knee thigh %d' % y)
        if clamp_ratio(o['shin'][y], RANGE['knee'], o['shin'][y][2]): o['flags'].append('knee shin %d' % y)
    for y in range(108, 121):
        if clamp_ratio(o['shin'][y], RANGE['calf'], o['shin'][y][2]): o['flags'].append('calf %d' % y)
    nw = o['neck']['NECKW']; o['neck']['socket_R'] = nw / 2.0
    o['head']['consts'] = ({'YTOP': 3, 'YC': 13, 'ZC': 9.5, 'R': 10.5, 'YN': 24, 'BN': 8.5 - nw / 2.0, 'del_rows': [6, 7], 'del_cols_x': [9, 10, 19, 20], 'del_cols_depth': [3, 14]} if fem else {'YTOP': 1, 'YC': 12, 'ZC': 10, 'R': 11, 'YN': 24, 'BN': 9.5 - nw / 2.0})      # note 4: the female side picture loses 2 depth columns, not 4
    o['shoe'] = {'width_scale': o['shin'][123][2] / 16.0, 'length_scale': 1.0}      # R3: shoe width = ankle width / 16 (round 1: the art's width). Length: M04's (owner pick 2026-12-11)
    # R8 volume index, R10 read values (as compute2.mjs)
    Av = lambda r, w=None: math.pi / 4 * (r[0] + r[1]) * (r[2] if w is None else w) * 1.06; vol = 0.0
    for y in o['torso']: vol += Av(o['torso'][y])
    for y in o['shorts']: vol += Av(o['shorts'][y])
    for y in o['thigh']:
        if 84 <= y <= 104: vol += 2 * Av(o['thigh'][y])
    for y in o['shin']:
        if 104 < y <= 123: vol += 2 * Av(o['shin'][y])
    for y in o['arm']: vol += 2 * Av(o['arm'][y], 2 * o['arm'][y][2]) * (11 / 7.0 if 50 <= y <= 56 else (9 / 7.0 if 65 <= y <= 71 else 1))
    o['volume'] = vol; o['volume_expected_index'] = (front_area(id) / front_area('M04')) ** 1.5      # round 3 R8: A ^ 1.5 (A = the art's front area against M04's)
    mx = lambda rows, i, a, b: max(rows[y][i] for y in rows if a <= y <= b); mn = lambda rows, i, a, b: min(rows[y][i] for y in rows if a <= y <= b)
    o['read'] = {'chest_over_waist': mx(T, 0, 42, 50) - mn(T, 0, 59, 65) if fat < 2 else None, 'belly_over_chest': mx(T, 0, 55, 66) - T[40][0] if fat >= 2 and not fem else None,
                 'belly_over_hips': mx(T, 0, 55, 66) - o['shorts'][78][0] if fat >= 2 else None, 'glute_over_waist_back': Bpeak - mn(T, 1, 59, 65), 'glute_over_thigh': Bpeak - o['thigh'][92][1],
                 'bust_over_underbust': mx(T, 0, 40, 47) - mn(T, 0, 48, 53) if fem else None, 'back_hollow': mx(T, 1, 44, 54) - mn(T, 1, 59, 65)}
    o['skel'] = {'cut_row': sk['metrics']['cut_row'], 'joints': sk['joints'], 'toe_L': sk['landmarks']['toe_L']}
    return o
