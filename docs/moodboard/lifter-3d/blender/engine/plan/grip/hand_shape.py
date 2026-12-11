# plan/grip/hand_shape.py: the hand_L mesh of a body in REST pose (voxel faces of live/<body>_voxels.bin): top-view outline per z band, relative to the wrist joint. Where is the thumb bump?
import sys, os, json, struct, numpy as np
E = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); sys.path.insert(0, E)
import fk
body = sys.argv[1] if len(sys.argv) > 1 else 'M04'
b = open(os.path.join(E, 'live', body + '_voxels.bin'), 'rb').read(); meta = json.load(open(os.path.join(E, 'live', body + '_voxels.json')))
assert b[:4] == b'VOX1'; nparts, npal = struct.unpack_from('<HH', b, 4); off = 8 + 3 * npal; parts = []
for i in range(nparts):
    name = b[off:off + 16].split(b'\0')[0].decode(); ox, oy, oz, nf = struct.unpack_from('<fffI', b, off + 16); parts.append((name, np.array([ox, oy, oz]), nf)); off += 32
N = sum(p[2] for p in parts); ix = np.frombuffer(b, np.uint8, N, off); iy = np.frombuffer(b, np.uint8, N, off + N); iz = np.frombuffer(b, np.uint8, N, off + 2 * N); dr = np.frombuffer(b, np.uint8, N, off + 3 * N); col = np.frombuffer(b, np.uint8, N, off + 4 * N)
sk = fk.load_skeleton(body); W = sk['J']['wrist_L']; print('wrist_L', W, 'fingertip_L', sk['LM']['fingertip_L'], 'GRIP fist centre', W + fk.GRIP_OLD)
s = 0
for (name, o, nf), pm in zip(parts, meta['parts']):
    if pm.get('fk_part') == 'hand_L' or name.lower().startswith('hand_l') or 'hand' in name.lower():
        P = np.stack([ix[s:s + nf], iy[s:s + nf], iz[s:s + nf]], 1).astype(float) + o; d = dr[s:s + nf]; c = col[s:s + nf]
        print(name, pm.get('fk_part'), 'faces', nf, 'box min', P.min(0), 'max', P.max(0) + 1, ' rel wrist min', P.min(0) - W, 'max', P.max(0) + 1 - W)
        if pm.get('fk_part') == 'hand_L':
            for z0 in range(int(P[:, 2].min()), int(P[:, 2].max()) + 1):
                m = P[:, 2] == z0; Q = P[m]
                if not len(Q): continue
                print(' z %+5.1f (rel wrist): x %.0f..%.0f  y %.0f..%.0f   front edge (y min) per x: %s' % (z0 - W[2], Q[:, 0].min() - W[0], Q[:, 0].max() + 1 - W[0], Q[:, 1].min() - W[1], Q[:, 1].max() + 1 - W[1],
                      ' '.join('%d:%d..%d' % (x - W[0], Q[Q[:, 0] == x][:, 1].min() - W[1], Q[Q[:, 0] == x][:, 1].max() + 1 - W[1]) for x in sorted(set(Q[:, 0])))))
            # detail colour faces (knuckle marks): where do they look?
            det = (d & 8) > 0; axis = (d & 7) // 2; sign = np.where((d & 1) == 0, 1, -1)
            for a in range(3):
                for sg in (1, -1):
                    m = (axis == a) & (sign == sg); print('  faces looking %s%s: %d, DETAIL %d, mean colour idx %.2f' % ('+' if sg > 0 else '-', 'xyz'[a], m.sum(), (m & det).sum(), c[m].mean() if m.any() else 0))
    s += nf
