# exp5: BALANCE. For every current M04 track: where the centre of mass of body + load sits over the feet, and the whole-body lean about the ANKLES that puts it back on the standing value.
# The lean is one closed-form number per frame (no solver): pelvis root turns by theta about the ankle line, the ankles turn back by theta so the shoes stay flat and do not slide.
import sys, os, math, json
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from planlib import *
import solve as cur
FR = json.load(open(os.path.join(ENG, 'families.json'))); SHARE = FR['_load_share']
def total_com(R, itype):
    sh = SHARE.get(itype, 0.0); load = (R['fist']['L'] + R['fist']['R']) / 2; k = sh if itype in ('bar', 'bar_short') else 2 * sh
    return (R['com'] + k * load) / (1 + k)
def lean_pose(sk, pose, theta):
    """whole body turned by theta (deg, + = forward) about the ankle line; shoes stay where they are"""
    J = sk['J']; A = np.array([0.0, J['ankle_L'][1], J['ankle_L'][2]]); R = fk.rx(math.radians(theta)); t = (R - np.eye(3)) @ (J['pelvis'] - A); p = {k: dict(v) for k, v in pose.items()}
    p['pelvis'] = {'translate_x': t[0], 'translate_y': t[1], 'translate_z': t[2], 'flexion_extension': theta}
    for s in 'LR': p['ankle_' + s] = {'dorsiflexion_plantarflexion': theta}
    return p
def correct(sk, pose, itype, target, band=0.0, iters=3):
    th = 0.0
    for _ in range(iters):
        R = fk.fk(sk, lean_pose(sk, pose, th), limits='off'); c = total_com(R, itype); err = c[1] - target; err = (err - band * math.tanh(err / band)) if band > 0 else err          # soft dead band: no kink, 0 near the middle, err - band far out
        h = c[2] - sk['J']['ankle_L'][2]; th += math.degrees(err / h)                 # lean forward (+) moves the COM toward -y (the face side)
    R = fk.fk(sk, lean_pose(sk, pose, th), limits='off'); return th, R
for body in ('M04', 'F00', 'M44', 'M00', 'F44'):
    sk = fk.load_skeleton(body); R0 = fk.fk(sk, {}, limits='off'); sh = sk['parts']['shoe'].get('mesh_box', sk['parts']['shoe']['box']); toe0 = R0['joints']['toe_L'].copy()
    print('--- %s: standing COM y %.1f (fk boxes; voxels say %.1f), z %.1f; foot from y %.0f (toe) to %.0f (heel), middle %.1f; ankle z %.1f' % (body, R0['com'][1], sk['com'][1], R0['com'][2], sh['y'][0], sh['y'][1], (sh['y'][0] + sh['y'][1]) / 2, sk['J']['ankle_L'][2]))
    for k in ['press_bar', 'press_db', 'upright_ref', 'curl_bar', 'curl_db', 'hammer', 'raise', 'front_raise', 'shrug']:
        tr = json.load(open(os.path.join(ENG, 'tracks', k + '_' + body + '.json'))); lid = tr['lift']; itype = json.load(open(os.path.join(ENG, 'lifts', lid + '.json')))['implement']['type']
        ys = []; th_full = []; th_band = []; slide = 0.0; resid = 0.0
        for f in tr['frames']:
            pose = cur.track_pose(f); R = fk.fk(sk, pose, limits='off'); ys.append(total_com(R, itype)[1])
            t1, R1 = correct(sk, pose, itype, R0['com'][1]); th_full.append(t1); slide = max(slide, float(np.linalg.norm(R1['joints']['toe_L'] - toe0))); resid = max(resid, abs(total_com(R1, itype)[1] - R0['com'][1]))
            mid = (sh['y'][0] + sh['y'][1]) / 2; t2, R2 = correct(sk, pose, itype, mid, band=0.12 * (sh['y'][1] - sh['y'][0])); th_band.append(t2)
        if body == 'M04' or k in ('press_bar', 'front_raise'):
            print('   %-12s load %-9s COM y (no correction) %5.1f .. %5.1f | full correction: lean %+.1f .. %+.1f deg (COM error left %.2f px, toe slide %.1e px, 4 fk calls per frame) | RULE PROPOSED (target = middle of the foot, soft dead band 12 %% of the foot length): lean %+.1f .. %+.1f deg'
                  % (k, itype, min(ys), max(ys), min(th_full), max(th_full), resid, slide, min(th_band), max(th_band)))
