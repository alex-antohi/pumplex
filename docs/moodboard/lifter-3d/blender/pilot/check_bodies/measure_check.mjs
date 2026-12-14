// Copy of shape_plan/measure.mjs (same row measure), for the check bodies M22 / F22 and their fat-0 bodies M02 / F02. Writes check_bodies/widths_check.json; widths.json is not touched.
// Run: node check_bodies/measure_check.mjs <worktree root>
import fs from 'node:fs';
const WT = process.argv[2].replace(/\\/g, '/');
const { decode } = await import('file:///' + WT + '/tools/moodboard/png.mjs');
const d = decode(fs.readFileSync(WT + '/assets/body/parts-new/parts.png'));
const J = JSON.parse(fs.readFileSync(WT + '/assets/body/parts-new/parts.json'));
const out = {};
for (const id of ['M22', 'F22', 'M02', 'F02']) {
  const b = J.bodies[id]; const o = out[id] = { pivots: b.pivots, parts: {} };
  for (const p of b.parts) {
    const rows = [];
    for (let y = 0; y < p.h; y++) { let x0 = -1, x1 = -1; for (let x = 0; x < p.w; x++) { const i = ((p.rect.y + y) * d.w + p.rect.x + x) * 4; if (d.data[i + 3]) { if (x0 < 0) x0 = x; x1 = x; } } rows.push(x0 < 0 ? null : [p.x0 + x0, p.x0 + x1 + 1]); }
    o.parts[p.id] = { x0: p.x0, y0: p.y0, w: p.w, h: p.h, rows };
  }
}
fs.writeFileSync(WT + '/docs/moodboard/lifter-3d/blender/pilot/check_bodies/widths_check.json', JSON.stringify(out));
console.log('widths', Object.keys(out).join(' '));
