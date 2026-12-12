# plan/arm_general/round7/r7.py: cheap numbers for round 7 (numpy only, engine snapshot of round 6 read-only, no Blender). Sections: s1 shoulder blades, s2 head, s3 gear from weight, s4 support base, s5 set start / end.
import sys, os, copy
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from common import *
import ag, wt
R7 = os.path.dirname(os.path.abspath(__file__)); PILOT = os.path.join(HERE, '..', '..', '..', 'pilot'); SHAPE = {'M04': 'M04', 'F00': 'F00_FLAT', 'M44': 'M44_FLAT', 'M00': 'M00_FLAT', 'F44': 'F44_FLAT'}
def shape(b): return json.load(open(os.path.join(PILOT, SHAPE[b], 'shape_report.json')))
AG = json.load(open(os.path.join(HERE, 'ag.json'))); which = sys.argv[1:] or ['s1', 's2', 's3', 's4', 's5']; OUT = {}
def frames_R(sk, fr): return [fk.fk(sk, solve.track_pose(f), limits='off') for f in fr]
def elev_E(R):                                              # arm elevation from hanging, against the chest (the arm tracks are in the chest frame)
    d = ik.unit(R['joints']['elbow_L'] - R['joints']['shoulder_L']); return math.degrees(math.acos(max(-1, min(1, -float(d[2])))))
CLAV = 10.0                                                 # deg the collar bone lifts at full arm elevation: M04 34.5 px x sin 10 = 6.0 px = today's top_px
if 's1' in which:
    for b in BODIES:
        sk = skel(b); sr = shape(b); P = sr['parts']; clav = abs(float(sk['J']['shoulder_L'][0])); top = clav * math.sin(math.radians(CLAV)); bb = P['blade_L']['box']; tb = P['trap_L']['box']
        w = abs(bb['x'][0] - bb['x'][1]); h = abs(bb['z'][1] - bb['z'][0]); cen = (0.6 * w, max(bb['z']) - 0.23 * h); old = (11.5, -43.5); d = math.hypot(cen[0] - old[0], cen[1] - old[1]); ur = 40.0 * 0.3
        th = abs(tb['z'][1] - tb['z'][0]); row = dict(clav=clav, top=top, depress=-top / 3.0, blade_w=w, blade_h=h, centre=cen, off=d, slip=2 * math.sin(math.radians(ur / 2)) * d, trap_h=th, bunch=1.5 * th / 8.0, old_inside=bool(old[0] <= w)); OUT['s1|' + b] = row
        print('s1 %s collar bone %.1f px -> blade rise at full elevation %.1f px (today 6.0 on every body), shrug range %.1f..%.1f | blade %d x %d, centre |x| %.1f z %.1f (constant 11.5, -43.5: %.1f px off%s, blade slips %.1f px at arm 150) | trap %d high -> bunch %.2f (constant 1.5)' % (b, clav, top, -top / 3, top, w, h, cen[0], cen[1], d, '' if row['old_inside'] else ', OUTSIDE this blade', row['slip'], th, row['bunch']), flush=True)
    for lid in ('press_bar', 'press_db', 'upright_safe', 'curl_bar', 'raise', 'front_raise', 'y_raise', 'shrug'):
        line = []
        for b in BODIES:
            sk = skel(b); fr = AG[lid + '|' + b]['frames']; Rs = frames_R(sk, fr); E = [elev_E(R) for R in Rs]; st = [f['q']['elev'] for f in fr]; top = abs(float(sk['J']['shoulder_L'][0])) * math.sin(math.radians(CLAV))
            r6 = [6.0 * min(1.0, max(0.0, e - 30.0) / 120.0) for e in E]; rb = [top * min(1.0, max(0.0, e - 30.0) / 120.0) for e in E]; ur = [max(0.0, e - 30.0) / 3.0 for e in E]
            OUT['s1|%s|%s' % (lid, b)] = dict(E=[min(E), max(E)], stored=max(st), rule6=max(r6), d6=max(abs(a - c) for a, c in zip(st, r6)), ruleb=max(rb), db=max(abs(a - c) for a, c in zip(st, rb)), ur=max(ur))
            line.append('%s E %.0f..%.0f stored %.1f rule %.1f (diff %.1f; same 6 px: %.1f) turn %.0f' % (b, min(E), max(E), max(st), max(rb), OUT['s1|%s|%s' % (lid, b)]['db'], OUT['s1|%s|%s' % (lid, b)]['d6'], max(ur)))
        print('s1 %-12s %s' % (lid, ' | '.join(line)), flush=True)
def pitch(M):                                               # forward pitch (deg) of a part: its up axis against world up in the side view, + = top goes forward (-Y)
    z = M[:3, 2]; return math.degrees(math.atan2(-float(z[1]), float(z[2])))
if 's2' in which:
    for lid in ('press_bar', 'press_db', 'curl_bar', 'upright_safe', 'front_raise', 'press_front_db'):
        line = []
        for b in BODIES:
            sk = skel(b); l = ag.LIFTS[lid]; tr = {'frames': copy.deepcopy(AG[lid + '|' + b]['frames']), 'report': []}; solve.balance_posture(sk, tr, None, wt.default_share(sk, l)); fr = tr['frames']; res = {}
            for tag in ('stored', 'still', 'level'):
                f2 = copy.deepcopy(fr)
                if tag == 'still':
                    for f in f2: f['neck'] = 0.0
                if tag == 'level':
                    R0 = frames_R(sk, [dict(f, neck=0.0) for f in f2]); ch = [pitch(R['parts']['head']) for R in R0]
                    for f, c in zip(f2, ch): f['neck'] = 0.0
                    Rp = frames_R(sk, [dict(f, neck=1.0) for f in f2]); sg = [pitch(R['parts']['head']) - c for R, c in zip(Rp, ch)]
                    for f, c, s_ in zip(f2, ch, sg): f['neck'] = -c / s_
                Rs = frames_R(sk, f2); res[tag] = (min(f['neck'] for f in f2), max(f['neck'] for f in f2), checks.gear_gap(sk, Rs, l['gear'], 'head')[0], max(abs(pitch(R['parts']['head'])) for R in Rs))
            OUT['s2|%s|%s' % (lid, b)] = res
            line.append('%s head tilt in the world: scripted %.1f, still on the chest %.1f, eyes level 0 with neck %+.1f..%+.1f | gear to head %.2f / %.2f / %.2f' % (b, res['stored'][3], res['still'][3], res['level'][0], res['level'][1], res['stored'][2], res['still'][2], res['level'][2]))
        print('s2 %-14s %s' % (lid, ' | '.join(line)), flush=True)
PLATES = [(20.0, 10.5, 4), (10.0, 8.0, 3), (5.0, 6.0, 2), (2.5, 4.5, 2)]; BARS = [(20.0, 'bar 116'), (10.0, 'light bar'), (5.0, 'stick')]
def load_gear(kg, gear):
    if gear == 'dumbbell': each = max(1.0, round(kg / 2.0)); return dict(shown=2 * each, text='2 x %.0f kg, head radius %.1f' % (each, 3.8 * (each / 16.8) ** (1 / 3.0)), r=3.8 * (each / 16.8) ** (1 / 3.0))
    bar = next((m for m, n in BARS if m <= max(5.0, kg)), 5.0); side = max(0.0, (kg - bar) / 2.0); side = round(side / 2.5) * 2.5; pl = []; left = side
    for m, r, t in PLATES:
        while left >= m - 1e-9 and sum(p[2] for p in pl) + t <= 12: pl.append((m, r, t)); left -= m
    return dict(shown=bar + 2 * (side - left), text='%.0f kg bar + %s per side' % (bar, ' '.join('%g' % p[0] for p in pl) or 'nothing'), r=max([p[1] for p in pl] or [1.8]), sleeve=sum(p[2] for p in pl), lost=2 * left)
if 's3' in which:
    for b in BODIES:
        sk = skel(b); sr = shape(b); mass = 80.0 * sr['volume']['index_vs_M04']; line = []
        for lid in ('press_bar', 'curl_bar', 'upright_safe', 'shrug', 'press_db', 'curl_db', 'raise'):
            l = ag.LIFTS[lid]; sh = wt.default_share(sk, l); g = load_gear(sh * mass, l['gear']); line.append('%s %.0f kg: %s (shown %.0f)' % (lid, sh * mass, g['text'], g['shown'])); OUT['s3|%s|%s' % (lid, b)] = dict(g, want=sh * mass, share=sh, share_shown=g['shown'] / mass)
        print('s3 %s body %.0f kg (80 x volume index %.2f): %s' % (b, mass, sr['volume']['index_vs_M04'], ' | '.join(line)), flush=True)
    sk = skel('M04'); fr = AG['press_bar|M04']['frames']; Rs = frames_R(sk, fr); top = max(range(len(fr)), key=lambda i: fr[i]['u']); low = min(range(len(fr)), key=lambda i: fr[i]['u'])
    print('s3 face left free by the near plate, press_bar M04 (bottom / lockout): ' + ' | '.join('plate radius %s: %.2f / %.2f' % (r, checks.face_free(sk, Rs[low], r), checks.face_free(sk, Rs[top], r)) for r in (None, 4.5, 6.0, 8.0, 10.5)), flush=True)
    for b in ('M04', 'F00'):                              # the head of a heavy dumbbell against the thigh at the hang and the head at the rack: today's 3.8 against 1.5 x the default weight
        sk = skel(b); fr = AG['press_db|' + b]['frames']; Rs = frames_R(sk, fr); r0 = checks.DB_PLATE_R; res = []
        for mult in (0.5, 1.0, 1.5, 2.0):
            checks.DB_PLATE_R = 3.8 * mult ** (1 / 3.0); res.append('x%.1f radius %.1f: to head %.2f' % (mult, checks.DB_PLATE_R, checks.gear_gap(sk, Rs, 'dumbbell', 'head')[0]))
        checks.DB_PLATE_R = r0; print('s3 press_db %s, dumbbell weight x default (path NOT re-planned): %s' % (b, ' | '.join(res)), flush=True)
if 's4' in which:
    for b in BODIES:
        sk = skel(b); J = sk['J']; P = sk['parts']; shoe = P['shoe'].get('mesh_box', P['shoe']['box']); th = P['thigh'].get('mesh_box', P['thigh']['box']); floor = float(shoe['z'][0]); knee_h = float(J['knee_L'][2]) - floor; back = float(th['y'][1]) - float(J['hip_L'][1]); front = float(J['hip_L'][1]) - float(th['y'][0])
        seat = knee_h - back; thigh = float(np.linalg.norm(J['hip_L'] - J['knee_L'])); pv = P['pelvis'].get('mesh_box', P['pelvis']['box']); foot = float(shoe['y'][1] - shoe['y'][0]); lo, hi = solve.balance_zone(sk, solve.FAMILY_RULES['_balance'])
        # seated: hips on the seat, thighs level, shins upright, shoes flat. Support along y: from the back of the hips to the toes.
        hip_y = 0.0; toe_y = hip_y - thigh - (float(J['ankle_L'][1]) - float(shoe['y'][0])); back_y = hip_y + (float(pv['y'][1]) - float(J['hip_L'][1])); com = sk['com']; trunk_y = float(com[1] - J['hip_L'][1])
        torso = float(J['shoulder_L'][2] - J['hip_L'][2]); OUT['s4|' + b] = dict(seat=seat, knee_h=knee_h, support=back_y - toe_y, standing=hi - lo, foot=foot, torso=torso)
        print('s4 %s seat top %.1f px over the floor (knee height %.1f - thigh underside %.1f; one bench 18 high: %+.1f) | support front to back: standing comfort zone %.1f px (foot %.0f), seated hips-to-toes %.1f px, lying = the torso %.0f px | lean the seated trunk may take before the load line leaves the support: back %.0f deg' % (
            b, seat, knee_h, back, 18.0 - seat, hi - lo, foot, back_y - toe_y, torso, math.degrees(math.atan2(back_y - hip_y, torso))), flush=True)
    # bent over: hip hinge H with soft knees 20; the arm hangs straight down in the world; the leg lean t that puts body + load over mid-foot
    for b in BODIES:
        sk = skel(b); f0 = copy.deepcopy(AG['curl_bar|' + b]['frames'][0]); sh = wt.default_share(sk, ag.LIFTS['upright_safe']); mid = checks.foot_y(sk); line = []
        for H in (45.0, 60.0, 75.0, 90.0):
            best = None
            for t in np.arange(-25.0, 10.01, 0.5):
                f = copy.deepcopy(f0); f['q']['flex'] = f0['q']['flex'] + H; f.update(solve.leg_pose(sk, float(t), 20.0, H)); R = fk.fk(sk, solve.track_pose(f), limits='off'); c = float(solve.total_com(R, None, sh)[1]) - mid
                if best is None or abs(c) < abs(best[0]): best = (c, float(t), f['legs'], R)
            c, t, lg, R = best; sk_knee = R['joints']['knee_L']; gap = float(np.hypot(*(R['fist']['L'][1:] - sk_knee[1:]))); line.append('hinge %d: leg lean %+.1f, hip %.0f knee %.0f ankle %+.0f, off mid-foot %+.1f, fist to knee %.0f px, fist %.0f over the floor' % (H, t, lg['hip'], lg['knee'], lg['ankle'], c, gap, float(R['fist']['L'][2]) - float(sk['parts']['shoe'].get('mesh_box', sk['parts']['shoe']['box'])['z'][0])))
            OUT['s4b|%s|%d' % (b, H)] = dict(t=t, legs=lg, off=c, knee_gap=gap)
        print('s4 bent over %s: %s' % (b, ' | '.join(line)), flush=True)
if 's5' in which:
    ag.LIFTS.update(to_rack_bar=dict(gear='bar', mover='press', frm='hang', to='rack'), to_rack_db=dict(gear='dumbbell', mover='press', frm='hang', to='rack'), to_face_db=dict(gear='dumbbell', mover='press', frm='hang', to='face'))
    for lid in ('to_rack_bar', 'to_rack_db', 'to_face_db'):
        for b in BODIES:
            try:
                o, frames, finef = ag.run(lid, b); OUT['s5|%s|%s' % (lid, b)] = {k: o[k] for k in ('turn', 'fist', 'jump', 'excess', 'head', 'chest', 'legs', 'n_up', 'hold', 'down')}
                print('s5 %-11s %s turn %.1f fist %.2f jump %.2f | up %d | excess %.1f head %.2f chest %.2f legs %.2f | path %.0f px' % (lid, b, o['turn'], o['fist'], o['jump'], o['n_up'], o['excess'], o['head'], o['chest'], o['legs'], float(np.linalg.norm(np.diff(np.array(finef), axis=0), axis=1).sum())), flush=True)
            except Exception as e:
                import traceback; print('s5 %-11s %s CRASH %s: %s' % (lid, b, type(e).__name__, str(e)[:160]), flush=True)
fn = os.path.join(R7, 'r7_%s.json' % '_'.join(which)); json.dump(OUT, open(fn, 'w'), default=float)
