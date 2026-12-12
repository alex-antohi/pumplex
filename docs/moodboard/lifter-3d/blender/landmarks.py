# landmarks.py: prints the world Z rows (frame y = -Z - LEN... shown as the base-file world Z) of elbow, wrist, fingertips, crotch, knee, mid-thigh for a lifter blend. blender -b -P landmarks.py -- file.blend
import bpy, sys
bpy.ops.wm.open_mainfile(filepath=sys.argv[sys.argv.index('--') + 1]); bpy.context.view_layer.update(); O = bpy.data.objects
w = lambda o: o.matrix_world.translation.z
tip = min((O['hand_L'].matrix_world @ v.co).z for v in O['hand_L'].data.vertices)
crotch = min((O['shorts'].matrix_world @ v.co).z for v in O['shorts'].data.vertices); knee = w(O['shin_L'])
print('LANDMARK z: elbow %.1f wrist %.1f fingertips %.1f | crotch %.1f knee %.1f mid-thigh %.1f' % (w(O['fore_L']), w(O['hand_L']), tip, crotch, knee, (crotch + knee) / 2))
print('LANDMARK fingertips - mid-thigh = %.1f px' % (tip - (crotch + knee) / 2))
import json, os
J = {n: [round(v, 2) for v in O[n].matrix_world.translation] for n in ('j_hips', 'j_belt', 'j_chest', 'j_arms', 'shoulder_L', 'fore_L', 'hand_L', 'hip_L', 'shin_L')}
sj = json.load(open(os.path.join(os.path.dirname(bpy.data.filepath), 'torso_split_B25.json')))
json.dump({'about': 'lifter_base2.blend: L16 legs + torso split B25 (chest + belly, hidden neck) + arms U4_F2, lightdetail parts. World [X, Y, Z] incl. the +16 length lift; face looks to -Y. Tree: M04_torso (turntable, empty) > legs, j_hips > shorts, j_belt > torso_belly, j_chest > torso_chest, head, j_arms > arms_root > shoulder > upper > fore > hand. Spine joints j_belt, j_chest are LOCKED (rotation 0) by default; limits below in degrees (split_poses.py).',
           'joint_world': J, 'limits_deg': sj['limits'], 'spine_pivot_y': sj['spine_y'], 'landmarks_z': {'elbow': w(O['fore_L']), 'wrist': w(O['hand_L']), 'fingertips': tip, 'mid_thigh_canon': -91.0, 'crotch_canon': -78.0, 'knee': knee}}, open(os.path.join(os.path.dirname(bpy.data.filepath), 'lifter_base2_joints.json'), 'w'), indent=1)
