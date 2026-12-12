# pilot/make_base3.py: base2 (make_lifter.py --shade=lightdetail --length=16 --arms=U4_F2 --split=B25) + the leg variant C (make_legs2.py --variant=C) -> lifter_base3_<BODY>.blend + lifter_base3_<BODY>_joints.json.
# This is the step that made lifter_base3.blend: no script of it was kept, so it is rebuilt here from legs2/render_legs2.py (--step=assemble: the old legs and shorts are removed, the legs2 ones are hung on
# M04_torso, the shorts on j_hips with the world matrix kept) and landmarks.py (joints json: the landmark joints of the blend + the hip / knee / ankle / toe of legs2/joints_C.json).
# Run: blender -b -P pilot/make_base3.py -- --body=M04 --dir=<dir>      (reads <dir>/lifter_lightdetail_L16_U4_F2_splitB25.blend, <dir>/legs2_C.blend, <dir>/joints_C.json, <dir>/torso_split_B25.json)
import bpy, json, os, sys
ARGV = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
def arg(n, d): return next((a.split('=', 1)[1] for a in ARGV if a.startswith('--' + n + '=')), d)
BODY = arg('body', 'M04'); DIR = arg('dir', None); VAR = arg('legs', 'C'); CUT = arg('cut', '25'); assert DIR
bpy.ops.wm.open_mainfile(filepath=os.path.join(DIR, 'lifter_lightdetail_L16_U4_F2_splitB%s.blend' % CUT))      # M04-DESIGNED: L16, arms +4 / +2, split B25, legs C = the owner's choices
D = bpy.data.objects
old = [o for o in D if o.name in ('legs', 'shorts') or o.name.split('_')[0] in ('hip', 'thigh', 'shin', 'shoe')]
for o in old: D.remove(o, do_unlink=True)
with bpy.data.libraries.load(os.path.join(DIR, 'legs2_%s.blend' % VAR), link=False) as (src, dst): dst.objects = list(src.objects)
new = {o.name: o for o in dst.objects if o is not None}
for o in new.values(): bpy.context.scene.collection.objects.link(o)
T = D['M04_torso']; legs = new['legs']; legs.parent = T; legs.location = (0, 0, 0)
bpy.context.view_layer.update()
sh = new['shorts']; M = sh.matrix_world.copy(); j = D['j_hips']; sh.parent = j; sh.matrix_parent_inverse = j.matrix_world.inverted(); sh.matrix_basis = M
bpy.context.view_layer.update()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(DIR, 'lifter_base3_%s.blend' % BODY)); print('assembled lifter_base3_%s.blend' % BODY)
O = bpy.data.objects
w = lambda o: o.matrix_world.translation.z
tip = min((O['hand_L'].matrix_world @ v.co).z for v in O['hand_L'].data.vertices)
sole = min((O['shoe_L'].matrix_world @ v.co).z for v in O['shoe_L'].data.vertices)
J = {n: [round(v, 2) for v in O[n].matrix_world.translation] for n in ('j_hips', 'j_belt', 'j_chest', 'j_arms', 'shoulder_L', 'fore_L', 'hand_L')}
C = json.load(open(os.path.join(DIR, 'joints_%s.json' % VAR))); L, R = C['L'], C['R']
J.update({'knee_L': L['knee'], 'ankle_L': L['ankle'], 'toe_L': L['toe'], 'hip_R': R['hip'], 'knee_R': R['knee'], 'ankle_R': R['ankle'], 'toe_R': R['toe'], 'shin_L': L['knee'], 'hip_L': L['hip']})
sj = json.load(open(os.path.join(DIR, 'torso_split_B%s.json' % CUT)))
about = ('' if BODY == 'M04' else 'Body %s. ' % BODY) + 'lifter_base3.blend: L16 legs variant C (gap, hips 12.5 each side) + torso split B25 (chest + belly, hidden neck) + arms U4_F2, lightdetail parts. World [X, Y, Z] incl. the +16 length lift; face looks to -Y. Tree: M04_torso (turntable, empty) > legs, j_hips > shorts, j_belt > torso_belly, j_chest > torso_chest, head, j_arms > arms_root > shoulder > upper > fore > hand. Spine joints j_belt, j_chest are LOCKED (rotation 0) by default; limits below in degrees (split_poses.py).'
json.dump({'about': about, 'joint_world': J, 'limits_deg': sj['limits'], 'spine_pivot_y': sj['spine_y'],
           'landmarks_z': {'elbow': w(O['fore_L']), 'wrist': w(O['hand_L']), 'fingertips': tip, 'mid_thigh_canon': -91.0, 'crotch_canon': -78.0, 'knee': w(O['shin_L']), 'ankle': w(O['shoe_L']), 'sole': sole, 'hip': w(O['hip_L'])}},
          open(os.path.join(DIR, 'lifter_base3_%s_joints.json' % BODY), 'w'), indent=1)
print('written lifter_base3_%s_joints.json' % BODY, 'landmarks', w(O['fore_L']), w(O['hand_L']), tip, w(O['shin_L']), w(O['shoe_L']), sole, w(O['hip_L']))
