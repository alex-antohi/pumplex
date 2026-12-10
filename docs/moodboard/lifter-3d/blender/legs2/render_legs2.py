# render_legs2.py: assemble (B/C/D: lifter_base2.blend with the legs2_<V>.blend legs swapped in) and render STAND 0/45/90 + SQUAT 0/90, lightdetail like render_lifter.py.
# Run: blender -b -P legs2/render_legs2.py -- --var=A|B|C|D --step=assemble|render     (A = lifter_base2.blend untouched, only rendered)
# Output: legs2/frames_<V>/stand_000.png ... squat_090.png  (160 x 160 art px, 3x)
import bpy, json, math, os, sys
out_dir = os.path.dirname(os.path.abspath(__file__)); here = os.path.dirname(out_dir)
ARGV = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
def arg(n, d): return next((a.split('=', 1)[1] for a in ARGV if a.startswith('--' + n + '=')), d)
VAR = arg('var', 'B'); STEP = arg('step', 'render')
BLEND = os.path.join(here, 'lifter_base2.blend') if VAR == 'A' else os.path.join(out_dir, 'lifter_legs2_%s.blend' % VAR)
if STEP == 'assemble':
    bpy.ops.wm.open_mainfile(filepath=os.path.join(here, 'lifter_base2.blend'))
    D = bpy.data.objects
    old = [o for o in D if o.name in ('legs', 'shorts') or o.name.split('_')[0] in ('hip', 'thigh', 'shin', 'shoe')]
    for o in old: D.remove(o, do_unlink=True)
    with bpy.data.libraries.load(os.path.join(out_dir, 'legs2_%s.blend' % VAR), link=False) as (src, dst): dst.objects = list(src.objects)
    new = {o.name: o for o in dst.objects if o is not None}
    for o in new.values(): bpy.context.scene.collection.objects.link(o)
    T = D['M04_torso']; legs = new['legs']; legs.parent = T; legs.location = (0, 0, 0)
    bpy.context.view_layer.update()
    sh = new['shorts']; M = sh.matrix_world.copy(); j = D['j_hips']; sh.parent = j; sh.matrix_parent_inverse = j.matrix_world.inverted(); sh.matrix_basis = M
    bpy.ops.wm.save_as_mainfile(filepath=BLEND); print('assembled', BLEND); sys.exit(0)
sys.path.insert(0, here)
import light_render as LR
art = json.load(open(os.path.join(here, 'art.json'))); rgbc = lambda g, i: tuple(art['rgb'][str(g)][i])
ink = rgbc(0, 0)
SKIN = [rgbc(1, i) for i in range(5)]
LADS = [{'ladder': SKIN, 'mid': 2, 'tone_idx': [1, 2, 3, 4]},
        {'ladder': [rgbc(2, i) for i in range(4)], 'mid': 2, 'tone_idx': [1, 2, 3, 3]},
        {'ladder': [rgbc(0, i) for i in (8, 13, 21, 23, 24)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]},
        {'ladder': [rgbc(0, i) for i in (0x06, 0x09, 0x0a, 0x10, 0x14)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]},
        {'ladder': [rgbc(0, i) for i in (0x03, 0x05, 0x07, 0x0c, 0x11)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]}]
ramps = [[rgbc(1, 1), rgbc(1, 2), rgbc(1, 3), rgbc(1, 4)], [rgbc(2, 1), rgbc(2, 2), rgbc(2, 3), rgbc(2, 3)], [rgbc(0, 13), rgbc(0, 21), rgbc(0, 23), rgbc(0, 24)],
         [rgbc(0, 9), rgbc(0, 10), rgbc(0, 16), rgbc(0, 20)], [rgbc(0, 5), rgbc(0, 7), rgbc(0, 12), rgbc(0, 17)]]
R, ZC, SC = 160, -73, 3
# ---- the hand-made squat pose (no solver): thighs 70 deg forward, knees bent 100, feet flat, torso leaning 30, arms forward ----
TH, KB = 70.0, 100.0
THIGH_L = SHIN_L = 19.0                                   # hip -> knee -> ankle (rows 85.5 / 104.5 / 123.5)
def squat(b):
    D = b.data.objects; rad = math.radians
    for s in 'LR':
        D['hip_' + s].rotation_euler = (-rad(TH), 0, 0)
        D['shin_' + s].rotation_euler = (rad(KB), 0, 0)
        D['shoe_' + s].rotation_euler = (-rad(KB - TH), 0, 0)             # the foot stays flat on the ground
        D['shoulder_' + s].rotation_euler = (-rad(110), 0, 0)             # arms forward (the lean tilts them back by 30: 110 - 30 = 80 deg forward of hanging)
    D['j_hips'].rotation_euler = (rad(12), 0, 0); D['j_belt'].rotation_euler = (rad(8), 0, 0); D['j_chest'].rotation_euler = (rad(10), 0, 0)   # 30 lean in all, inside the spine limits
    a1 = rad(TH); a2 = rad(KB - TH)                                       # world angles of thigh (forward) and shin (back) from straight down
    dy = -THIGH_L * math.sin(a1) + SHIN_L * math.sin(a2); dz = -THIGH_L * math.cos(a1) - SHIN_L * math.cos(a2)   # ankle relative to the hip
    off = (0.0, -dy, -(38.0 + dz))                                        # body offset so that the ankle stays where it stood: back by -dy, down by 38 + dz
    T = D['M04_torso']; E = bpy.data.objects.new('pose_E', None)
    b.context.scene.collection.objects.link(E); b.context.view_layer.update()
    E.parent = T; E.matrix_parent_inverse = T.matrix_world.inverted()
    for c in list(T.children):
        if c is E: continue
        M = c.matrix_world.copy(); c.parent = E; c.matrix_parent_inverse = E.matrix_world.inverted(); c.matrix_basis = M
    E.location = (0.0, -dy, -dz - 38.0)
    print('squat offset', tuple(E.location))
def stand(b): pass
for name, setter, ang in (('stand', stand, [0, 45, 90]), ('squat', squat, [0, 90])):
    st = LR.render_lit(BLEND, ang, os.path.join(out_dir, 'frames_%s' % VAR), rotate=['M04_torso'], cam={'loc': (0, -300, ZC), 'ortho': R}, res=(R, R), ramps=ramps, ink=ink, ladders=LADS,
                       poses=[(name, setter)], scale=SC)
    print('LIGHT', VAR, name, st)
