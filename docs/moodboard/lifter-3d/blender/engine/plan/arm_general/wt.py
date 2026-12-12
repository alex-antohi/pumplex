# plan/arm_general/wt.py: default load (share of body weight) from the prime mover, the gear and the body; its effect on the standing posture (round 4c rules, snapshot solve.balance_posture) on the round 6 arm tracks (ag.json).
#   python wt.py   -> wt.json + table.  Also: world-frame step numbers and the posture / leg checks WITH the posture on (what the step tests measure).
from common import *
import ag, copy
BASE = {'scapula': 1.0, 'press': 0.5, 'elbow': 0.35, 'pull': 0.35, 'raise': 0.19}; GEARF = {'bar': 1.0, 'bar_short': 1.0, 'dumbbell': 0.85}
TODAY = {'press_bar': 0.5, 'press_db': 0.4, 'curl_bar': 0.35, 'curl_db': 0.3, 'hammer': 0.3, 'raise': 0.16, 'front_raise': 0.16, 'upright_safe': 0.35, 'upright_ref': 0.35, 'shrug': 1.0, 'press_front_db': 0.3, 'high_pull': 0.3}
def strength(sk): return (0.6 + 0.1 * sk['muscle']) * (1.0 if sk['sex'] == 'M' else 0.75) * (1.0 - 0.05 * sk['fat'])
def kind(l): return l['mover'] if l['mover'] in ('scapula', 'press', 'elbow') else ('raise' if l.get('still') == 'elbow' else 'pull')
def default_share(sk, l): return BASE[kind(l)] * GEARF[l['gear']] * strength(sk)
if __name__ == '__main__':
    D = json.load(open(os.path.join(HERE, 'ag.json'))); OUT = {}
    print('default share M04 vs today: ' + ', '.join('%s %.2f (%s)' % (k, default_share(skel('M04'), l), TODAY.get(k, '-')) for k, l in ag.LIFTS.items()))
    print('strength: ' + ', '.join('%s %.2f' % (b, strength(skel(b))) for b in BODIES))
    for kb, o in D.items():
        lid, b = kb.split('|'); sk = skel(b); l = ag.LIFTS[lid]; row = {}
        for tag, share in (('default', default_share(sk, l)), ('today', TODAY.get(lid))):
            if share is None: continue
            tr = {'frames': copy.deepcopy(o['frames']), 'report': []}; solve.balance_posture(sk, tr, None, share); fr = tr['frames']; Rs = [fk.fk(sk, solve.track_pose(f), limits='off') for f in fr]; m = metrics(sk, Rs)
            pc = checks.posture_checks(sk, fr, Rs); lc = checks.leg_checks(sk, fr, Rs, press=l['mover'] == 'press'); H = [f['lean']['theta'] for f in fr]; Lt = [-f['spine']['j_chest'] for f in fr]; ly = [checks.load_y(R) - checks.foot_y(sk) for R in Rs]
            row[tag] = dict(share=share, g=share / (share + 0.25), hinge=[min(H), max(H)], thor=max(Lt), load=[min(ly), max(ly)], turn=m['turn'], fist=m['fist'], jump=m['jump'], head=checks.gear_gap(sk, Rs, l['gear'], 'head')[0], posture_ok=pc['ok'], legs_ok=lc['ok'],
                            bad=[k for k, v in list(pc['lines'].items()) + list(lc['lines'].items()) if not v], hinge_step=lc['hinge_step_deg'], thor_step=lc['thoracic_step_deg'])
        OUT[kb] = row; d = row['default']; t = row.get('today')
        print('%-14s %s share %.2f g %.2f hinge %+5.1f..%+5.1f thor %.1f load %+5.1f..%+5.1f | world turn %5.1f fist %5.2f jump %.2f head %5.2f | posture %s legs %s %s %s' % (lid, b, d['share'], d['g'], d['hinge'][0], d['hinge'][1], d['thor'], d['load'][0], d['load'][1], d['turn'], d['fist'], d['jump'], d['head'],
              'ok' if d['posture_ok'] else 'FAIL', 'ok' if d['legs_ok'] else 'FAIL', d['bad'] or '', ('| today share %.2f: hinge %+5.1f..%+5.1f thor %.1f' % (t['share'], t['hinge'][0], t['hinge'][1], t['thor'])) if t else ''), flush=True)
    json.dump(OUT, open(os.path.join(HERE, 'wt.json'), 'w'), default=float)
