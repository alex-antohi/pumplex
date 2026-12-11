# scratch: print the back / front reach of belly bottom, shorts and thigh top per body (rule rows). python glute.py
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import shape_rule as SR
for b in ['M04', 'M00', 'F00', 'M40', 'F40', 'F04', 'M44', 'F44']:
    try: o = SR.shape(b, 0.45)
    except Exception as e: print(b, 'ERR', e); continue
    T, S, TH = o['torso'], o['shorts'], o['thigh']
    print(b, 'back: waist', ' '.join('%.1f' % T[y][1] for y in (58, 62, 66) if y in T), '| shorts 68..83', ' '.join('%.1f' % S[y][1] for y in sorted(S)), '| thigh 84 88 92', ' '.join('%.1f' % TH[y][1] for y in (84, 88, 92)), '| W shorts 76 %.0f' % S[76][2], '| front shorts 68 76 83', ' '.join('%.1f' % S[y][0] for y in (68, 76, 83)), 'under', o.get('under_glute'))
