"""compare.html: every body in three columns (MakeHuman sliders, option C where built, slice engine), from out/checks.json.
uv run python -B page.py"""
import json, os

HERE = os.path.dirname(os.path.abspath(__file__))
COLS = [('MakeHuman sliders (this try)', 'out'), ('Option C: template fitted to ANSUR', '../bodygen_c/out'), ('Slice engine (current)', '../bodygen/out')]


def figure(root, code):
    imgs = []
    for view in ('front', 'side'):
        rel = '%s/%s/%s.png' % (root, code, view)
        if os.path.isfile(os.path.join(HERE, rel)):
            imgs.append('<img src="%s" alt="%s %s" loading="lazy">' % (rel, code, view))
    return ''.join(imgs) or '<p class="none">not built</p>'


def grid():
    out = []
    for sex, name in (('M', 'Man'), ('F', 'Woman')):
        out.append('<h2>%s: every muscle step x every fat step</h2><table class="grid"><tr><th></th>' % name + ''.join('<th>fat %d</th>' % f for f in range(5)) + '</tr>')
        for m in range(5):
            out.append('<tr><th>muscle %d</th>' % m + ''.join('<td><div class="pics">%s</div></td>' % figure('out/grid', '%s%d%d' % (sex, m, f)) for f in range(5)) + '</tr>')
        out.append('</table>')
    return out


def main():
    with open(os.path.join(HERE, 'out', 'checks.json'), encoding='utf-8') as fh:
        checks = json.load(fh)
    out = ['<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>Lifter bodies compared</title>',
           '<style>body{font:14px/1.4 system-ui,sans-serif;margin:16px;background:#fff;color:#222}'
           '.row{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:12px;border-top:1px solid #ccc;padding:8px 0}'
           '.pics{display:flex}.pics img{width:50%;height:auto}h2{font-size:18px;margin:20px 0 4px}h3{font-size:13px;margin:0 0 4px}'
           '.none{color:#888}.grid{width:100%;table-layout:fixed}.grid th:first-child{width:70px}.grid td{padding:0}table{border-collapse:collapse}td,th{border:1px solid #ccc;padding:2px 8px;text-align:left}small{color:#555}</style>',
           '<h1>Lifter bodies: MakeHuman sliders vs option C vs slice engine</h1>',
           '<p>All 170 cm, same camera. First digit muscle (0 to 4), second digit fat (0 to 4). '
           'Nothing in the first column was fitted to measurements. <a href="mapping.md">Slider mapping</a> | <a href="out/checks.md">all measurements</a></p>']
    out += grid()
    out.append('<h1>The 8 corner bodies against option C and the slice engine</h1>')
    for code, r in checks.items():
        sex = 'Man' if code[0] == 'M' else 'Woman'
        name = code.split('_')[0] + (' max' if code.endswith('100') else '')
        s = r['sliders']
        sec = r['sections']
        def pct(n, k):
            return '%+.0f %%' % sec[n][k][3] if n in sec else '-'
        out.append('<h2>%s <small>%s, muscle %d/4, fat %d/4 | sliders: muscle %.2f, weight %.2f (fat step %.2f), height %.3f</small></h2>' % (name, sex, int(code[1]), int(code[2]), s['muscle'], s['weight'], s['fat_weight'], s['height']))
        out.append('<small>Against real data (ANSUR): across shoulders %s, chest girth %s, waist girth %s, hips girth %s, thigh girth %s, mass %+.0f %%. Body fat from tape: %.0f %% (target %.0f %%).</small>'
                   % (pct('across shoulders', 'breadth'), pct('chest', 'girth'), pct('waist', 'girth'), pct('hips', 'girth'), pct('thigh_high', 'girth'),
                      100 * (r['C9']['ratio'] - 1), 100 * r['tape_bf'], 100 * r['bf_target']))
        out.append('<div class="row">' + ''.join('<div><h3>%s</h3><div class="pics">%s</div></div>' % (title, figure(root, code)) for title, root in COLS) + '</div>')
    with open(os.path.join(HERE, 'compare.html'), 'w', encoding='utf-8') as fh:
        fh.write('\n'.join(out) + '\n')
    print('compare.html: %d bodies' % len(checks))


if __name__ == '__main__':
    main()
