# diag 3: the real table of the DP (with the allowance): node cost C, lim, margin part, per (u, phi), hang 0.15; and the path's own phi
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from thinlib import *
for b in (ARGS or ['M00']):
    sk, goal_fn, P = setup(b); N = 41; even = [round(i / (N - 1.0), 6) for i in range(N)]; goals = [goal_fn(u) for u in even]; ta = P['twist_allow']; wl = tuple(P['wrist_lim'])
    for g in goals: g['wrist_lim'] = wl; g['allow'] = float(ta['deg']) if ta['u_from'] <= g['u'] <= ta['u_to'] else 0.0; g['F0'] = g['F'].copy()
    tab, C = rep.table(sk, goals, rep.press_cost(P['cost']), P['nphi'], wl, tuple(P['rot_lim']), P['e_min'], twist_rng=tuple(P['twist_range']), margin=P['margin_deg'], w_lim=P['w_lim'], w_margin=P['w_margin'], hangs=tuple(P['hangs']), tol=P['excess_free'], w_soft=P['w_soft'])
    res, cost = rep.best_path(tab, C, P['w_step'], P['w_turn'], P['turn_unit'], P['jump_deg'], P['w_jump'], None)
    nphi = P['nphi']; cols = [j for j in range(nphi) if -62 <= math.degrees(tab[0][j]['phi']) <= 32]
    print('=====', b, 'C (hang 0.15) | cols phi', [int(round(math.degrees(tab[0][j]['phi']))) for j in cols], '| path phi')
    for i in range(4, 30):
        print('%.3f ' % even[i] + ' '.join('%5.0f' % min(99999, C[i, nphi + j]) for j in cols) + ' | %4.0f' % math.degrees(res[i]['phi']))
    print('lim with allowance')
    for i in range(4, 30):
        print('%.3f ' % even[i] + ' '.join('%5.1f' % tab[i][nphi + j]['lim'] for j in cols))
    print('wrist dev')
    for i in range(4, 30):
        print('%.3f ' % even[i] + ' '.join('%5.0f' % tab[i][nphi + j]['wrist'][1] for j in cols))
    print('forearm twist')
    for i in range(4, 30):
        print('%.3f ' % even[i] + ' '.join('%5.0f' % tab[i][nphi + j]['q'][4] for j in cols))
