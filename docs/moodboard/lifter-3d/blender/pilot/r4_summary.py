# pilot/r4_summary.py: round 4 cross-body checks from the 8 shape_report.json files (plain python, no Blender): glute (relief order, peak row), female legs vs the male of the same fat / muscle, stance.
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); R = {}
for b in ('M04', 'M00', 'F00', 'M44', 'F44', 'M40', 'F40', 'F04'): R[b] = json.load(open(os.path.join(HERE, b if b == 'M04' else b + '_FLAT', 'shape_report.json')))
G = {b: R[b]['checks']['glute_round4'] for b in R}; out = {}; C4 = {b: R[b]['checks']['glute_round4c'] for b in R}
for b, g in G.items():
    fem = b[0] == 'F'; fat = {'M04': 0, 'M00': 0, 'F00': 0, 'F04': 0}.get(b, 4)
    out['glute ' + b] = {'relief/depth': g['relief_over_depth'], 'need': .25 if fem else .19, 'ok_relief': g['relief_over_depth'] >= (.25 if fem else .19), 'bulge_over_base': g['bulge_over_base_65_90_px'], 'need_bulge': 3 if fat >= 2 else 2, 'ok_bulge': g['bulge_over_base_65_90_px'] >= (3 if fat >= 2 else 2),
                         'longest_run': g['longest_equal_step_run_rows'], 'ok_run': C4[b]['ok_cell_run'] and C4[b]['ok_no_2step'] and (C4[b]['ok_zero_steps'] or b == 'M04'), 'c4': {k: v for k, v in C4[b].items() if k != 'g3'}, 'ok_rule_rows': C4[b]['ok_rule_d2'] and C4[b]['ok_rule_drop'], 'peak_centre': g['peak_row_centre'], 'ok_peak': (74 <= g['peak_row_centre'] <= 77) if fat == 0 else (77 <= g['peak_row_centre'] <= 79), 'ledge_built': g['ledge_px'], 'ledge_rule': g['ledge_rule_px'], 'ok_ledge': C4[b]['ok_cell_drop'] and C4[b]['ok_rule_drop']}      # round 4c: ledge = the largest one-row drop on rows 78..90 (<= 1.0 rule rows, <= 1 cell built); the 2.7 is M04's own reference
import shape_rule; SRr = {b: shape_rule.shape(b, 0.45) for b in R}
rel = lambda b: G[b]['relief_px']
out['relief order'] = {'M40>M00': rel('M40') > rel('M00'), 'F40>F04': rel('F40') > rel('F04'), 'F40>M40': rel('F40') > rel('M40')}
def ext(b, part, r): return R[b]['leg_extent_L'][part].get(str(r))
for f, m in (('F00', 'M00'), ('F04', 'M04'), ('F40', 'M40'), ('F44', 'M44')):
    w = lambda b, part, r: (lambda e: e[1] - e[0])(ext(b, part, r))
    cen = lambda b, part, r: abs((ext(b, part, r)[0] + ext(b, part, r)[1]) / 2.0)
    outer = max(max(abs(ext(f, 'thigh', r)[0]) - abs(ext(m, 'thigh', r)[0]) for r in range(84, 105)), max(abs(ext(f, 'shin', r)[0]) - abs(ext(m, 'shin', r)[0]) for r in range(105, 124)))
    d = {'knee_built_minus_rule': R[f]['checks']['legs_round4b']['knee_built_minus_rule_cells'], 'ankle_built_minus_rule': R[f]['checks']['legs_round4b']['ankle_built_minus_rule_cells'], 'centre_nearer_axis_at_knee_px': round(cen(m, 'thigh', 104) - cen(f, 'thigh', 104), 2), 'outer_edge_max_beyond_male_px': outer, 'stance_ok': R[f]['feet']['stance_px'] == R[m]['feet']['stance_px'],
         'calf_rule F/M': round(R[f]['checks']['legs_round4b']['calf_bulge_rule_px'] / max(1e-9, R[m]['checks']['legs_round4b']['calf_bulge_rule_px']), 3)}
    cbm = R[m]['checks']['legs_round4b']['calf_bulge_rule_px']; d['calf_F_le_.9M+.15'] = R[f]['checks']['legs_round4b']['calf_bulge_rule_px'] <= 0.9 * cbm + 0.15      # round 4c: both bulges are under 1 px, a ratio means nothing
    if f in ('F00', 'F04'): d['knee_rule_vs_.92M_rule'] = round(SRr[f]['thigh'][104][2] - .92 * SRr[m]['thigh'][104][2], 2); d['ankle_rule_vs_.90M_rule'] = round(SRr[f]['shin'][123][2] - .90 * SRr[m]['shin'][123][2], 2)      # round 4c: on the rule rows (two rounded cell numbers are 2 cells of noise)
    d['ok'] = abs(d['knee_built_minus_rule']) <= 1 and abs(d['ankle_built_minus_rule']) <= 1 and 1.0 <= d['centre_nearer_axis_at_knee_px'] <= 2.2 and outer <= 1 and d['stance_ok'] and d['calf_F_le_.9M+.15'] and (f not in ('F00', 'F04') or (abs(d['knee_rule_vs_.92M_rule']) <= 0.05 and abs(d['ankle_rule_vs_.90M_rule']) <= 0.05))
    out['legs ' + f] = d
out['calf_bulge rule rows >= 0'] = {b: R[b]['checks']['legs_round4b']['calf_bulge_rule_px'] for b in R if 'legs_round4b' in R[b]['checks']}
out['calf_bulge px'] = {b: R[b]['checks']['legs_round3']['calf_bulge_px'] for b in R}
json.dump(out, open(os.path.join(HERE, 'r4_summary.json'), 'w'), indent=1)
for k, v in out.items(): print('R4SUM', k, v)
