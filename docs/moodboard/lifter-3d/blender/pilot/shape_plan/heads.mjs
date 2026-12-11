// scratch: do the 2D heads differ between bodies? (cell rows 4..28 = skull + face + chin). node heads.mjs <worktree root>
import fs from 'node:fs';
const WT = process.argv[2];
const { decode } = await import('file:///' + WT + '/tools/moodboard/png.mjs');
const d = decode(fs.readFileSync(WT + '/assets/body/parts-new/parts.png'));
const J = JSON.parse(fs.readFileSync(WT + '/assets/body/parts-new/parts.json'));
const grid = (id) => { const p = J.bodies[id].parts.find((q) => q.id === 'head'), g = {}; for (let y = 0; y < p.h; y++) for (let x = 0; x < p.w; x++) { const i = ((p.rect.y + y) * d.w + p.rect.x + x) * 4; if (d.data[i + 3]) g[(p.x0 + x) + ',' + (p.y0 + y)] = d.data[i] * 256 + d.data[i + 1]; } return g; };
const diff = (a, b, y0, y1) => { const A = grid(a), B = grid(b); let n = 0, rows = new Set(); for (const k of new Set([...Object.keys(A), ...Object.keys(B)])) { const y = +k.split(',')[1]; if (y < y0 || y > y1) continue; if (A[k] !== B[k]) { n++; rows.add(y); } } return n + ' px, rows ' + [...rows].sort((p, q) => p - q).join(','); };
const all = Object.keys(J.bodies);
for (const sex of 'MF') { const base = sex + '00'; console.log('--- vs ' + base + ' (rows 4..28)'); for (const id of all.filter((k) => k[0] === sex)) console.log(id, diff(base, id, 4, 28)); }
const show = (id) => { const p = J.bodies[id].parts.find((q) => q.id === 'head'); const g = grid(id); console.log(id); for (let y = p.y0; y < p.y0 + p.h; y++) { let s = ''; for (let x = 34; x < 70; x++) { const c = g[x + ',' + y]; s += c === undefined ? '.' : c === 0 ? '#' : (c >> 8) === 1 ? String(c & 255) : (c >> 8) === 0 ? String.fromCharCode(97 + (c & 255) % 26) : '?'; } console.log(String(y).padStart(3) + ' ' + s); } };
for (const id of ['M04', 'M44', 'F00', 'F44']) show(id);
