# pilot/test_step4.py: PASS test of step 4 (torso split, hidden neck lengths) on <dir>/lifter_lightdetail_L16_U4_F2_splitB<cut>.blend: the spine joints at their LIMITS (chest fwd 35 / back 15 / side 15 / twist 25 with the belt at its own limits 25 / 10 / 12 / 10, and the rest pose),
# 8 view angles (0, 45 .. 315): the silhouette of the trunk (torso_chest + torso_belly + shorts) must have 0 NEW background pixels enclosed by it (holes beyond those of the rest pose at that angle). Run: blender -b -P pilot/test_step4.py -- <dir> <body> <cut>
import bpy, sys, os, math
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import posecheck as PC
D, BODY, CUT = sys.argv[sys.argv.index('--') + 1:][:3]
bpy.ops.wm.open_mainfile(filepath=os.path.join(D, 'lifter_lightdetail_L16_U4_F2_splitB%s.blend' % CUT)); O = bpy.data.objects
POSES = [('rest', (0, 0, 0), (0, 0, 0)), ('fwd', (35, 0, 0), (25, 0, 0)), ('back', (-15, 0, 0), (-10, 0, 0)), ('sideL', (0, 15, 0), (0, 12, 0)), ('sideR', (0, -15, 0), (0, -12, 0)), ('twistL', (0, 0, 25), (0, 0, 10)), ('twistR', (0, 0, -25), (0, 0, -10)),
         ('fwd+twist', (35, 0, 25), (25, 0, 10)), ('back+side', (-15, 15, 0), (-10, 12, 0))]
rad = lambda v: tuple(math.radians(a) for a in v)
def hole_count(ang):
    c, s = math.cos(math.radians(ang)), math.sin(math.radians(ang)); bpy.context.view_layer.update()
    P = PC.raster([O['torso_chest'], O['torso_belly'], O['shorts']], proj=lambda p: (p[0] * c + p[1] * s, p[2])); PC.analyse(P); return len(PC.LAST_HOLES)
base = {}; new = {}; worst = (0, '')
for name, ch, be in POSES:
    O['j_chest'].rotation_euler = rad(ch); O['j_belt'].rotation_euler = rad(be)
    for ang in range(0, 360, 45):
        h = hole_count(ang)
        if name == 'rest': base[ang] = h
        else:
            n = max(0, h - base[ang])
            if n: new[(name, ang)] = n
            if n > worst[0]: worst = (n, '%s @%d' % (name, ang))
print('STEP4 %s cut %s: rest-pose holes %s; NEW enclosed px in %d poses x 8 angles: %s' % (BODY, CUT, sum(base.values()), len(POSES) - 1, new if new else 'none'), 'PASS' if not new else 'FAIL')
