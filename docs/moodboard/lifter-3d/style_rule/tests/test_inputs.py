import subprocess
import sys

from .common import LIFTER, M00, Case, body

# run in a fresh process, so that no cache hides a file that is read
WATCH = """
import sys
seen = []
sys.addaudithook(lambda event, args: seen.append(str(args[0])) if event == 'open' else None)
sys.path.insert(0, sys.argv[1])
from style_rule import build
for spec in (('M', 160, 4, 0), ('M', 175, 0, 0), ('F', 190, 0, 0), ('F', 175, 4, 4)):
    build(*spec)
print('BAD', [p for p in seen if any(w in p.replace(chr(92), '/') for w in ('/blender/', '/style_test/', '.blend', '/bodygen_m/out/'))])
print('BPY', 'bpy' in sys.modules)
"""


class Inputs(Case):
    def test_the_entry_needs_no_blender_and_reads_no_method_1_file(self):
        out = subprocess.run([sys.executable, '-B', '-c', WATCH, LIFTER], capture_output=True, text=True, check=True).stdout
        self.assertIn('BAD []', out)
        self.assertIn('BPY False', out)

    def test_the_same_inputs_give_the_same_body(self):
        from style_rule import build
        a, b = body(*M00), build(*M00)
        self.assertEqual(a['joints'], b['joints'])
        for n, p in a['parts'].items():
            self.assertEqual(p['cubes'].tobytes(), b['parts'][n]['cubes'].tobytes(), n)
