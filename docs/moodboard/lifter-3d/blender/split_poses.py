# split_poses.py: the 7 test poses of the torso split (ANSWERS-TORSO.md section 5), set on the joints made by make_lifter.py --split=<KEY>.
# Angles in degrees: [forward (+) / back (-) about X, side bend about Y (+ = top toward screen right at 0 deg), twist about Z].
# Joints: j_hips (pelvis = shorts, folds over the thighs) > j_belt (belt joint) > [j_s<k> ... (fan)] > j_chest (chest joint) > chest, head, j_arms > arms.
# KEY A = one block: only the belt joint exists, it takes chest + belt together. KEY B = both joints. KEY C = the chest bend is shared out over the fan joints + j_chest.
# Limits (both spine joints are LOCKED at 0 unless a pose opens them): chest fwd 35 back 15 side 15 twist 25; belt fwd 25 back 10 side 12 twist 10.
import math
LIMITS = {'chest': (35, 15, 15, 25), 'belt': (25, 10, 12, 10)}      # fwd, back, side, twist
POSES = [
    ('rest',     {}),
    ('crunch',   {'chest': (33, 0, 0), 'belt': (8, 0, 0)}),                                     # ribs curl up, low back stays
    ('situp',    {'chest': (20, 0, 0), 'belt': (20, 0, 0), 'hips': (35, 0, 0)}),                # spine curve + hip fold
    ('sidebend', {'chest': (0, 15, 0), 'belt': (0, 12, 0)}),
    ('twist',    {'chest': (0, 0, 25), 'belt': (0, 0, 10)}),
    ('arch',     {'chest': (-15, 0, 0), 'belt': (-10, 0, 0), 'hips': (-12, 0, 0)}),             # back extension
    ('deadlift', {'hips': (70, 0, 0), 'hang': True}),                                           # spine LOCKED straight: chest and belt stay 0, only the hips fold
]
def check(pose):
    for j, (f, s, t) in ((j, pose[j]) for j in ('chest', 'belt') if j in pose):
        lf, lb, ls, lt = LIMITS[j]
        assert -lb <= f <= lf and abs(s) <= ls and abs(t) <= lt, (j, (f, s, t))
def apply(bpy, name, key):
    pose = dict(POSES)[name]; check(pose); ob = bpy.data.objects
    for n in [o.name for o in ob if o.name.startswith('j_')]: ob[n].rotation_euler = (0, 0, 0)
    for s in 'LR': ob['fore_' + s].rotation_euler = (0, 0, 0)
    rad = lambda v: tuple(math.radians(a) for a in v)
    z = (0, 0, 0); hips = pose.get('hips', z); chest = pose.get('chest', z); belt = pose.get('belt', z)
    ob['j_hips'].rotation_euler = rad(hips)
    if key == 'A':
        ob['j_belt'].rotation_euler = rad(tuple(c + b for c, b in zip(chest, belt)))        # one joint carries it all
    else:
        ob['j_belt'].rotation_euler = rad(belt)
        fan = sorted([o.name for o in ob if o.name.startswith('j_slab')])                    # j_slab1 .. j_slab<n-1>
        n = len(fan) + 1
        for f in fan: ob[f].rotation_euler = rad(tuple(c / n for c in chest))
        ob['j_chest'].rotation_euler = rad(tuple(c / n for c in chest) if fan else chest)
    if pose.get('hang'):                                                                     # arms hang straight down: undo the forward lean at the shoulders
        ob['j_arms'].rotation_euler = (-math.radians(hips[0] + belt[0] + chest[0]), 0, 0)
