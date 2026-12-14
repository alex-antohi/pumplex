# Runs an UNCHANGED method 1 script for the check bodies: adds M22 / F22 (and the fat-0 widths M02 / F02) to pilot/shape_rule.py in memory, then runs the script. No shared file changes.
# Run: blender -b -P pilot/check_bodies/run_with_bodies.py -- <script.py> <the script's own args>
import sys, os, json, runpy
HERE = os.path.dirname(os.path.abspath(__file__)); PILOT = os.path.dirname(HERE); sys.path.insert(0, PILOT)
import shape_rule as SR
SR.BODIES.update({'M22': ('M', 2, 2), 'F22': ('F', 2, 2), 'M02': ('M', 0, 2), 'F02': ('F', 0, 2)})
SR.widths().update(json.load(open(os.path.join(HERE, 'widths_check.json'))))
# F22: the female knee rule (SHAPE-RULE 4.3 F2) is only in the 4 female pilot skeletons of engine/skeletons; this is the round 4 generator's F22 (copy of pilot/skel_f2/engine_tmp/skeletons/F22.json)
_skel = SR.skeleton
SR.skeleton = lambda body: json.load(open(os.path.join(HERE, 'F22_skeleton.json'))) if body == 'F22' else _skel(body)
i = sys.argv.index('--'); script = os.path.abspath(sys.argv[i + 1]); sys.argv = sys.argv[:i + 1] + sys.argv[i + 2:]
runpy.run_path(script, run_name='__main__')
