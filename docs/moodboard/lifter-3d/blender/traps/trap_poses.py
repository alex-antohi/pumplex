# traps/trap_poses.py: the five test poses of the trap check, as fk.py body-term poses (plain numpy, no bpy).
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); BLD = os.path.dirname(HERE); ENG = os.path.join(BLD, 'engine')
sys.path.insert(0, ENG)
import fk
def both(name, axes):
    return {name + '_' + s: dict(axes) for s in 'LR'}
def make_poses():
    P = {}
    P['rest'] = {}
    P['shrug'] = both('scapula', {'elevation_depression': 6.0})
    P['down'] = both('scapula', {'elevation_depression': -2.0})
    P['squeeze'] = both('scapula', {'protraction_retraction': -3.0})
    P['spread'] = both('scapula', {'protraction_retraction': 3.0})
    # press lockout: arms overhead (forward-up), the scapula filled by the coupling rules (upward rotation, elevation, protraction)
    p = {}
    for s in 'LR': p['shoulder_' + s] = {'flexion_extension': 165.0, 'abduction_adduction': 12.0}
    P['overhead'] = fk.apply_coupling(fk.load_skeleton('M04'), p)
    return P
POSE_NAMES = [('rest', 'REST'), ('shrug', 'SHRUG TOP'), ('down', 'SHOULDERS DOWN'), ('squeeze', 'BLADES SQUEEZED'), ('spread', 'BLADES SPREAD'), ('overhead', 'ARMS OVERHEAD')]
