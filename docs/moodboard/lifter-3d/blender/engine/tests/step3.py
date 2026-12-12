# step 3: engine/ik.py against fk.fk. 600 random poses per body (goal = the fist of a random reachable pose, handle axis random, swivel random, hang random): fist error < 1e-6 px, handle axis error < 1e-3 deg,
# elbow place error < 1e-6 px, both shoulder angle sets give the same pose, <= 1 ms per call.
import os, sys, random; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
import ik
fails = 0
for b in BODIES:
    sk = skel(b); random.seed(11); worst = [0.0, 0.0, 0.0, 0.0]; n = 0; tries = 0; shorts = 0
    while n < 600:
        tries += 1; q0 = [random.uniform(-20, 150), random.uniform(-20, 120), random.uniform(-70, 70), random.uniform(5, 140), random.uniform(-80, 80), random.uniform(-3, 6), random.uniform(-3, 3)]
        p0 = {'scapula_L': {'elevation_depression': q0[5], 'protraction_retraction': q0[6]}, 'shoulder_L': {'flexion_extension': q0[0], 'abduction_adduction': q0[1], 'internal_external_rotation': q0[2]}, 'elbow_L': {'flexion': q0[3]}, 'forearm_twist_L': {'pronation_supination': q0[4]}}
        F = fk.fk(sk, p0, limits='off')['fist']['L']; phi = random.uniform(-math.pi, math.pi)
        a = np.array([random.choice([1.0, -1.0]), 0, 0]) if random.random() < 0.6 else ik.unit(np.array([random.uniform(-1, 1), random.uniform(-1, 1), random.uniform(-1, 1)]))
        r = ik.arm_ik(sk, F, a, phi, q0[5], q0[6], hang=random.choice([0.0, 0.5, 1.0]))
        if r['short']: shorts += 1; continue
        n += 1; ref = None
        for br in (None, r['alt']):
            R = fk.fk(sk, ik.pose_of(r, branch=br), limits='off')
            worst[0] = max(worst[0], float(np.linalg.norm(R['fist']['L'] - F))); worst[1] = max(worst[1], math.degrees(math.acos(min(1.0, abs(float(R['grip_axis']['L'] @ a)))))); worst[2] = max(worst[2], float(np.linalg.norm(R['joints']['elbow_L'] - r['E'])))
            if ref is None: ref = R
            else: worst[3] = max(worst[3], float(np.abs(R['parts']['upper_arm_L'] - ref['parts']['upper_arm_L']).max()), float(np.abs(R['parts']['hand_L'] - ref['parts']['hand_L']).max()), float(np.abs(R['parts']['forearm_L'] - ref['parts']['forearm_L']).max()))
    t0 = time.time(); a1 = np.array([1.0, 0, 0]); F1 = np.array([-43.0, -16, -20])
    for i in range(1000): ik.arm_ik(sk, F1, a1, 0.3 + i * 1e-3, 3, 0, hang=1.0)
    ms = (time.time() - t0)
    ok = worst[0] < 1e-6 and worst[1] < 1e-3 and worst[2] < 1e-6 and worst[3] < 1e-6 and ms <= 1.0; fails += 0 if ok else 1
    print('%s %s %d poses (%d unreachable skipped): fist %.1e px, axis %.1e deg, elbow %.1e px, branch pose diff %.1e, %.3f ms per call' % ('PASS' if ok else 'FAIL', b, n, shorts, worst[0], worst[1], worst[2], worst[3], ms), flush=True)
print('STEP3', 'PASS' if fails == 0 else 'FAIL (%d)' % fails)
# the batch version (used by the path search): same numbers as arm_ik for every swivel value, and the speed
for b in ('M04', 'F44'):
    sk = skel(b); random.seed(5); worst = 0.0; F = np.array([-43.0, -16, -20]); a = np.array([1.0, 0, 0]); phis = np.linspace(-math.pi, math.pi, 72, endpoint=False)
    for hang in (0.0, 0.5, 1.0):
        B = ik.arm_ik_batch(sk, F, a, phis, 3.0, 0.5, hang=hang, e_min=4.0)
        for j, ph in enumerate(phis):
            r = ik.arm_ik(sk, F, a, ph, 3.0, 0.5, hang=hang, e_min=4.0)
            worst = max(worst, float(np.abs(r['q'] - B['q'][j]).max()), float(np.abs(np.array(r['wrist']) - B['wrist'][j]).max()), float(np.abs(r['E'] - B['E'][j]).max()), float(np.abs(r['Rh'] - B['Rh'][j]).max()))
    t0 = time.time()
    for i in range(50): ik.arm_ik_batch(sk, F, a, phis, 3.0, 0.5, hang=0.0, e_min=4.0)
    ms = (time.time() - t0) / 50 * 1e3; ok = worst < 0.05; fails += 0 if ok else 1      # both are exact for the fist and the handle axis; they differ only by where the hand-direction loop stopped (tolerance 1e-4)
    print('%s batch %s: 72 swivel values vs arm_ik worst difference %.1e; %.2f ms per 72 (%.3f ms per value)' % ('PASS' if ok else 'FAIL', b, worst, ms, ms / 72))
print('STEP3 (with batch)', 'PASS' if fails == 0 else 'FAIL (%d)' % fails)
