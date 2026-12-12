# exp 7: how steady is the fixed solver? (right shoulder reading + one solve + continuous frames). Small changes of the family values: the numbers must move a little, not flip.
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from thinlib import *
import e3, e5
NOA = {'twist_allow': None}; base_cost = None
def cost_with(**kw):
    sk, g, P = setup('M04'); c = dict(P['cost']); c.update(kw); return c
CASES = [('base', {}, {}), ('samples 61', {'samples': 61}, {}), ('samples 81', {'samples': 81}, {}), ('nphi 144', {'nphi': 144}, {}), ('side_deg 3.0', {'cost': cost_with(side_deg=3.0)}, {}), ('side_deg 4.0', {'cost': cost_with(side_deg=4.0)}, {}),
         ('smooth 2', {}, {'sm': 2}), ('smooth 5', {}, {'sm': 5}), ('retime 27/9.5', {'retime_turn': 27.0, 'retime_fist': 9.5}, {}), ('margin 2', {'margin_deg': 2.0}, {}), ('margin 4', {'margin_deg': 4.0}, {}), ('OUT 75', {}, {'out': 75.0}), ('w_turn 1.0', {'w_turn': 1.0}, {}), ('w_turn 2.5', {'w_turn': 2.5}, {}),
         ('lin ramp', {}, {'ramp': 'lin'})]
only = ARGS
for name, patch, kw in CASES:
    if only and not any(o in name for o in only): continue
    kw = dict(kw); e3.OUT[0] = kw.pop('out', 90.0); row = []; allok = True
    for b in BODIES:
        sk, fr, info = e5.solve2(b, dict(NOA, **patch), **kw); o = measure(sk, fr, b, 99.0); w, _ = e3.new_excess(fr); ok = o['ok'] and w <= 2.0 and 8.0 - 0.01 <= o['el_top'] <= 11.0 and not info['short']; allok &= ok
        row.append('%s%s %.1f/%.2f/%.2f/%.0f x%.1f' % ('' if ok else '!', b, o['turn'], o['fist'], o['jump'], o['lean'], w))
    print('%-14s %s | %s' % (name, 'PASS' if allok else 'FAIL', '  '.join(row)), flush=True)
