# plan/grip/summary.py: reads palm.json (palm.py) -> one line per track: worst frame of the solver palm against the direction the grip asks, and where the DRAWN thumb edge / palm point.
import json, os, numpy as np
D = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'palm.json')))
for k, fr in D.items():
    P = np.array([x['palm'] for x in fr]); T = np.array([x['mesh_thumb'] for x in fr]); MP = np.array([x['mesh_palm'] for x in fr]); ti = [x['thumb_in'] for x in fr]; top = max(range(len(fr)), key=lambda i: fr[i]['u'])
    print('%-18s thumb_in %+.2f..%+.2f | solver palm: front %+.2f..%+.2f  down %+.2f..%+.2f  inward %+.2f..%+.2f | at top: palm (%+.2f %+.2f %+.2f) | drawn thumb edge . solver palm = %+.2f (want +: thumb on the palm side; -1..0 = behind / beside the hand) | drawn palm . solver palm %+.2f' % (
        k, min(ti), max(ti), (-P[:, 1]).min(), (-P[:, 1]).max(), (-P[:, 2]).min(), (-P[:, 2]).max(), P[:, 0].min(), P[:, 0].max(), *P[top], float(np.mean(np.sum(T * P, axis=1))), float(np.mean(np.sum(MP * P, axis=1)))))
