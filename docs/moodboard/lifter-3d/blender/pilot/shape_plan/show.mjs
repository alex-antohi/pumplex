// scratch: print a part of a body as characters. node show.mjs <worktree root> <ids> <part,part>
import fs from 'node:fs';
const WT = process.argv[2];
const { decode } = await import('file:///' + WT + '/tools/moodboard/png.mjs');
const d = decode(fs.readFileSync(WT + '/assets/body/parts-new/parts.png'));
const J = JSON.parse(fs.readFileSync(WT + '/assets/body/parts-new/parts.json'));
for (const id of process.argv[3].split(',')) {
  const g = {}; let Y0 = 999, Y1 = 0, X0 = 999, X1 = 0;
  for (const pid of process.argv[4].split(',')) { const p = J.bodies[id].parts.find((q) => q.id === pid); for (let y = 0; y < p.h; y++) for (let x = 0; x < p.w; x++) { const i = ((p.rect.y + y) * d.w + p.rect.x + x) * 4; if (d.data[i + 3]) { g[(p.x0 + x) + ',' + (p.y0 + y)] = d.data[i] * 256 + d.data[i + 1]; Y0 = Math.min(Y0, p.y0 + y); Y1 = Math.max(Y1, p.y0 + y); X0 = Math.min(X0, p.x0 + x); X1 = Math.max(X1, p.x0 + x); } } }
  console.log(id, 'x', X0, '..', X1);
  for (let y = Y0; y <= Y1; y++) { let s = ''; for (let x = X0; x <= X1; x++) { const c = g[x + ',' + y]; s += c === undefined ? '.' : c === 0 ? '#' : (c >> 8) === 1 ? String(c & 255) : String.fromCharCode(97 + (c & 255) % 26); } console.log(String(y).padStart(3) + ' ' + s); }
}
