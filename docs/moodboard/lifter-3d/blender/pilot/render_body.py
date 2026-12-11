# pilot/render_body.py: STAND (rest pose, arms hanging) of any lifter blend in LIGHT + DETAILS, exactly the settings of render_lifter.py (160 x 160 art px, camera Z -73, 4x nearest scale-up, the same ladders / ramps / ink).
# Run: blender -b -P pilot/render_body.py -- <blend path> <out dir> [angles a,b,c]       (default angles 0,45; files <out dir>/stand_000.png ...)
import bpy, json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); BLD = os.path.dirname(HERE); sys.path.insert(0, BLD)
import light_render as LR
a = sys.argv[sys.argv.index('--') + 1:]
BLEND, OUT = a[0], a[1]; ANGLES = [int(t) for t in (a[2] if len(a) > 2 else '0,45').split(',')]
os.makedirs(OUT, exist_ok=True)
art = json.load(open(os.path.join(BLD, 'art.json'))); rgbc = lambda g, i: tuple(art['rgb'][str(g)][i]); ink = rgbc(0, 0)
SKIN = [rgbc(1, i) for i in range(5)]
LADS = [{'ladder': SKIN, 'mid': 2, 'tone_idx': [1, 2, 3, 4]}, {'ladder': [rgbc(2, i) for i in range(4)], 'mid': 2, 'tone_idx': [1, 2, 3, 3]},
        {'ladder': [rgbc(0, i) for i in (8, 13, 21, 23, 24)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]}, {'ladder': [rgbc(0, i) for i in (0x06, 0x09, 0x0a, 0x10, 0x14)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]},
        {'ladder': [rgbc(0, i) for i in (0x03, 0x05, 0x07, 0x0c, 0x11)], 'mid': 2, 'tone_idx': [1, 2, 3, 4]}]
ramps = [[rgbc(1, 1), rgbc(1, 2), rgbc(1, 3), rgbc(1, 4)], [rgbc(2, 1), rgbc(2, 2), rgbc(2, 3), rgbc(2, 3)], [rgbc(0, 13), rgbc(0, 21), rgbc(0, 23), rgbc(0, 24)],
         [rgbc(0, 9), rgbc(0, 10), rgbc(0, 16), rgbc(0, 20)], [rgbc(0, 5), rgbc(0, 7), rgbc(0, 12), rgbc(0, 17)]]
R, ZC, SC = 160, -73, 4
_rp = os.path.join(os.path.dirname(os.path.abspath(BLEND)), 'shape_report.json')      # round 2 (R9): the standing frames use the rest abduction written by shape_report.py (arms spread so no hand is inside a hip); no report = arms straight down
ABD = (json.load(open(_rp)).get('rest_abduction_deg') or 0.0) if os.path.exists(_rp) and '--straight' not in sys.argv else 0.0
def REST(b):
    import math
    for s_, sg in (('L', 1), ('R', -1)): b.data.objects['shoulder_' + s_].rotation_euler = (0, math.radians(ABD * sg), 0)
    b.context.view_layer.update()
print('REST abduction', ABD)
st = LR.render_lit(os.path.abspath(BLEND), ANGLES, OUT, rotate=['M04_torso'], cam={'loc': (0, -300, ZC), 'ortho': R}, res=(R, R), ramps=ramps, ink=ink, ladders=LADS, poses=[('stand', REST)], scale=SC)
print('LIGHT', st)
