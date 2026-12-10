# exp 8: the engine as it is (three passes, frames = samples) + the right shoulder reading + straight ramps (rep.trap replaced here): is the reading + the ramp enough without the continuous frames?
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from thinlib import *
import e3, e5
rep.limit_cost = e3.limit_cost; rep.pick_branch = e3.pick_branch; rep.trap = e5.trap_lin
for name, patch in (('lin ramp e .25', {'twist_allow': None}), ('lin ramp e .30', {'twist_allow': None, 'ease': 0.3}), ('lin ramp, samples 61', {'twist_allow': None, 'samples': 61}), ('lin ramp, margin 2', {'twist_allow': None, 'margin_deg': 2.0})):
    row = []
    for b in BODIES:
        sk, fr, out = run_engine(b, patch); o = measure(sk, fr, b, 99.0); w, _ = e3.new_excess(fr); row.append('%s%s %.1f/%.2f/%.2f/%.0f x%.1f' % ('' if o['ok'] and w <= 2 else '!', b, o['turn'], o['fist'], o['jump'], o['lean'], w))
    print('%-22s | %s' % (name, '  '.join(row)), flush=True)
