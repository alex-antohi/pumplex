from common import *
import ag
for lid in ('press_bar','curl_db','raise'):
    for tag in ('_eff0.5','','_eff1.5'):
        d=json.load(open(os.path.join(HERE,'ag%s.json'%tag)))[lid+'|M04']; sk=skel('M04'); L=solve.landmarks(sk); fr=d['frames'][:d['n_up']+1]
        lv=[ag.lever(sk, fk.fk(sk, solve.track_pose(f), limits='off'), ag.LIFTS[lid]['mover'], L) for f in fr]; mx=max(lv)
        print(lid, tag or '_eff1.0', 'up', d['n_up'], 'frames of the rise in the hard zone (lever >= 0.8 max):', sum(1 for x in lv if x>=0.8*mx), 'u per frame', ' '.join('%.2f'%f['u'] for f in fr), 'fist', round(d['fist'],2), 'turn', round(d['turn'],1))
