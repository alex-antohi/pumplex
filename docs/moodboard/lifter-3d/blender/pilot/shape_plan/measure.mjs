// scratch: per-row front widths of the pilot bodies from assets/body/parts-new (read only). node measure.mjs <worktree root>
import fs from 'node:fs';
const WT = process.argv[2];
const { decode } = await import('file:///' + WT + '/tools/moodboard/png.mjs');
const d = decode(fs.readFileSync(WT + '/assets/body/parts-new/parts.png'));
const J = JSON.parse(fs.readFileSync(WT + '/assets/body/parts-new/parts.json'));
const BODIES = (process.argv[3] || 'M04,M00,F00,M44,F44,M40,F04,F40').split(',');
const out = {};
for (const id of BODIES) {
  const b = J.bodies[id]; const o = out[id] = { pivots: b.pivots, parts: {} };
  for (const p of b.parts) {
    const rows = [];
    for (let y = 0; y < p.h; y++) { let x0 = -1, x1 = -1; for (let x = 0; x < p.w; x++) { const i = ((p.rect.y + y) * d.w + p.rect.x + x) * 4; if (d.data[i + 3]) { if (x0 < 0) x0 = x; x1 = x; } } rows.push(x0 < 0 ? null : [p.x0 + x0, p.x0 + x1 + 1]); }
    o.parts[p.id] = { x0: p.x0, y0: p.y0, w: p.w, h: p.h, rows };
  }
}
fs.writeFileSync(WT + '/docs/moodboard/lifter-3d/blender/pilot/shape_plan/widths.json', JSON.stringify(out));
const W = (id, part, y) => { const p = out[id].parts[part]; const r = p.rows[y - p.y0]; return r ? r[1] - r[0] : 0; };
for (const part of ['head', 'torso', 'shorts', 'upperL', 'foreL', 'handL', 'thighL', 'shinL', 'shoeL']) {
  console.log('\n== ' + part + ' : box ' + BODIES.map((id) => { const p = out[id].parts[part]; return id + ' x0=' + p.x0 + ' y0=' + p.y0 + ' w=' + p.w + ' h=' + p.h; }).join(' | '));
  const y0 = Math.min(...BODIES.map((id) => out[id].parts[part].y0)), y1 = Math.max(...BODIES.map((id) => out[id].parts[part].y0 + out[id].parts[part].h));
  console.log('row  ' + BODIES.join('  '));
  for (let y = y0; y < y1; y++) console.log(String(y).padStart(3) + '  ' + BODIES.map((id) => { const p = out[id].parts[part]; return (y >= p.y0 && y < p.y0 + p.h ? String(W(id, part, y)) : '-').padStart(3); }).join('  '));
}
console.log(JSON.stringify(Object.fromEntries(BODIES.map((id) => [id, out[id].pivots]))));
