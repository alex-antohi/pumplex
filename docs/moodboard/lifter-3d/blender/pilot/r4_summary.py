# pilot/r4_summary.py: round 4 cross-body checks from the 8 shape_report.json files (plain python, no Blender): glute (relief order, peak row), female legs vs the male of the same fat / muscle, stance.
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); R = {}
for b in ('M04', 'M00', 'F00', 'M44', 'F44', 'M40', 'F40', 'F04'): R[b] = json.load(open(os.path.join(HERE, b if b == 'M04' else b + '_FLAT', 'shape_report.json')))
G = {b: R[b]['checks']['glute_round4'] for b in R}; out = {}
for b, g in G.items():
    fem = b[0] == 'F'; fat = {'M04': 0, 'M00': 0, 'F00': 0, 'F04': 0}.get(b, 4)
    out['glute ' + b] = {'relief/depth': g['relief_over_depth'], 'need': .25 if fem else .19, 'ok_relief': g['relief_over_depth'] >= (.25 if fem else .19), 'bulge_chord': g['bulge_over_chord_68_86_px'], 'need_bulge': 3 if fat >= 2 else 2, 'ok_bulge': g['bulge_over_chord_68_86_px'] >= (3 if fat >= 2 else 2),
                         'longest_run': g['longest_equal_step_run_rows'], 'ok_run': g['longest_equal_step_run_rows'] <= 4, 'peak_centre': g['peak_row_centre'], 'ok_peak': (74 <= g['peak_row_centre'] <= 77) if fat == 0 else (77 <= g['peak_row_centre'] <= 79), 'ledge': g['ledge_px'], 'ok_ledge': g['ledge_px'] <= 2.7 + 0.5}
rel = lambda b: G[b]['relief_px']
out['relief order'] = {'M40>M00': rel('M40') > rel('M00'), 'F40>F04': rel('F40') > rel('F04'), 'F40>M40': rel('F40') > rel('M40')}
def ext(b, part, r): return R[b]['leg_extent_L'][part].get(str(r))
for f, m in (('F00', 'M00'), ('F04', 'M04'), ('F40', 'M40'), ('F44', 'M44')):
    w = lambda b, part, r: (lambda e: e[1] - e[0])(ext(b, part, r))
    cen = lambda b, part, r: abs((ext(b, part, r)[0] + ext(b, part, r)[1]) / 2.0)
    kn = (w(f, 'thigh', 104) / float(w(m, 'thigh', 104)), w(f, 'shin', 123) / float(w(m, 'shin', 123)))
    outer = max(max(abs(ext(f, 'thigh', r)[0]) - abs(ext(m, 'thigh', r)[0]) for r in range(84, 105)), max(abs(ext(f, 'shin', r)[0]) - abs(ext(m, 'shin', r)[0]) for r in range(105, 124)))
    out['legs ' + f] = {'knee_width_F/M': round(kn[0], 3), 'ankle_width_F/M': round(kn[1], 3), 'knee_width_diff_cells': w(f, 'thigh', 104) - w(m, 'thigh', 104), 'ankle_width_diff_cells': w(f, 'shin', 123) - w(m, 'shin', 123),
                       'centre_nearer_axis_at_knee_px': round(cen(m, 'thigh', 104) - cen(f, 'thigh', 104), 2), 'outer_edge_max_beyond_male_px': outer, 'stance_px': R[f]['feet']['stance_px'], 'stance_male_px': R[m]['feet']['stance_px']}
out['calf_bulge F04<M04'] = R['F04']['checks']['legs_round3']['calf_bulge_px'] < R['M04']['checks']['legs_round3']['calf_bulge_px']
out['calf_bulge px'] = {b: R[b]['checks']['legs_round3']['calf_bulge_px'] for b in R}
json.dump(out, open(os.path.join(HERE, 'r4_summary.json'), 'w'), indent=1)
for k, v in out.items(): print('R4SUM', k, v)
