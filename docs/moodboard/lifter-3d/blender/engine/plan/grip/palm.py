# plan/grip/palm.py: per frame, which way the hand faces in the world, from the STORED tracks through fk.fk (numpy only, no bpy).
#   python palm.py [-v key_body ...]      -v = print every frame of those tracks
# Hand frame (fk.py, L hand; R = mirror): local +x = handle axis (GRIP_AXIS, "thumb in"), local -z = fingers, so the hand the SOLVER means has its palm normal at local +y (left hand: palm = thumb x fingers).
# The MESH (live/<body>_voxels.bin, plan/grip/hand_shape.py): thumb bump at the inner FRONT corner (local +x, -y), knuckle marks on the outer face (-x), palm shade on the inner face (+x): the drawn hand is a NEUTRAL hand
#   (drawn palm = local +x, drawn thumb edge = local -y).
import sys, os, json, math, numpy as np
E = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); sys.path.insert(0, E)
import fk, solve
S = fk.S; args = sys.argv[1:]; verbose = [a for a in args if a != '-v'] if '-v' in args else []
T = os.path.join(E, 'tracks'); files = sorted(f for f in os.listdir(T) if f.endswith('.json') and not f.startswith('reach'))
def d3(v): return '(%+.2f %+.2f %+.2f)' % tuple(v)
def facing(v):
    names = [('right', 'left'), ('back', 'front'), ('up', 'down')]; i = int(np.argmax(np.abs(v))); return names[i][0 if v[i] > 0 else 1]
out = {}; rows = []
for fn in files:
    key = fn[:-5]; tr = json.load(open(os.path.join(T, fn))); sk = fk.load_skeleton(tr['body']); lift = solve.load_lift(os.path.join(solve.LIFTS_DIR, tr['lift'] + '.json'), tr.get('variant'))
    fr = []
    for i, f in enumerate(tr['frames']):
        R = fk.fk(sk, solve.track_pose(f), limits='off'); H = R['parts']['hand_L'][:3, :3]; HR = R['parts']['hand_R'][:3, :3]
        line = R['fist']['R'] - R['fist']['L']; line = line / np.linalg.norm(line)                    # from the L fist toward the R fist
        fore = R['joints']['wrist_L'] - R['joints']['elbow_L']; fore = fore / np.linalg.norm(fore)
        palm = H @ np.array([0.0, 1.0, 0.0]); thumb = H @ np.array([1.0, 0.0, 0.0]); fingers = H @ np.array([0.0, 0.0, -1.0])
        palmR = HR @ np.array([0.0, 1.0, 0.0]); thumbR = HR @ np.array([-1.0, 0.0, 0.0])
        mesh_palm = H @ np.array([1.0, 0.0, 0.0]); mesh_thumb = H @ np.array([0.0, -1.0, 0.0])
        sym = float(np.abs(palm - S @ palmR).max())                                                    # L / R mirror
        fr.append(dict(u=f['u'], th=solve.grip_theta(lift['implement'], f['u']), twist=f['q']['twist'], rot=f['q']['rot'], abd=f['q']['abd'], flex=f['q']['flex'], palm=palm, thumb=thumb, fingers=fingers, fore=fore, thumb_in=float(thumb @ line), thumb_inR=float(thumbR @ -line),
                       mesh_palm=mesh_palm, mesh_thumb=mesh_thumb, sym=sym, wrist=f.get('wrist', [0, 0])))
    out[key] = fr; grip = lift['implement']['grip']; g = grip if isinstance(grip, str) else 'neutral>under'
    top = max(range(len(fr)), key=lambda i: fr[i]['u']); a, b = fr[0], fr[top]
    rows.append((key, g, lift.get('handle'), min(x['thumb_in'] for x in fr), max(x['thumb_in'] for x in fr), a, b, max(x['sym'] for x in fr), min(x['twist'] for x in fr), max(x['twist'] for x in fr)))
    if any(key.startswith(v) for v in verbose):
        print('== %s  grip %s  handle %s' % (key, g, lift.get('handle')))
        for i, x in enumerate(fr):
            print(' f%02d u %.2f  twist %+6.1f rot %+7.1f abd %+6.1f flex %+6.1f | thumb_in %+.2f | SOLVER palm %s %-5s fingers %s forearm %s | DRAWN palm %s %-5s drawn thumb edge %s %-5s' % (i, x['u'], x['twist'], x['rot'], x['abd'], x['flex'], x['thumb_in'],
                  d3(x['palm']), facing(x['palm']), d3(x['fingers']), d3(x['fore']), d3(x['mesh_palm']), facing(x['mesh_palm']), d3(x['mesh_thumb']), facing(x['mesh_thumb'])))
print('\nkey                  grip           handle    thumb_in min..max  twist min..max | BOTTOM: solver palm / drawn palm / drawn thumb | TOP: solver palm / drawn palm / drawn thumb | L-R mirror err')
for key, g, h, t0, t1, a, b, sym, w0, w1 in rows:
    print('%-20s %-14s %-9s %+.2f..%+.2f      %+5.0f..%+4.0f  | %s %-5s / %-5s / %-5s | %s %-5s / %-5s / %-5s | %.1e' % (key, g, h, t0, t1, w0, w1, d3(a['palm']), facing(a['palm']), facing(a['mesh_palm']), facing(a['mesh_thumb']),
          d3(b['palm']), facing(b['palm']), facing(b['mesh_palm']), facing(b['mesh_thumb']), sym))
json.dump({k: [{kk: (vv.tolist() if hasattr(vv, 'tolist') else vv) for kk, vv in x.items()} for x in v] for k, v in out.items()}, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'palm.json'), 'w'))
