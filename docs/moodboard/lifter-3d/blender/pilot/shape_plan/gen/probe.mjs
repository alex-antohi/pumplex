// scratch (gen): 1. overhang of every outfit / hair layer beyond the body outline, per body cell (front art); 2. the tone ladder of M04's vest from its front art. node probe.mjs <worktree>
import fs from 'node:fs';
const WT = process.argv[2]; const { decode } = await import('file:///' + WT + '/tools/moodboard/png.mjs');
const A = WT + '/assets/body/lifter/'; const J = JSON.parse(fs.readFileSync(WT + '/assets/body/parts-new/parts.json'));
const img = (f) => decode(fs.readFileSync(A + f)); const body = img('body.png');
const ext = (d, cx, cy, ch) => { const rows = []; for (let y = 0; y < ch; y++) { let x0 = -1, x1 = -1; for (let x = 0; x < 104; x++) if (d.data[((cy * ch + y) * d.w + cx * 104 + x) * 4 + 3]) { if (x0 < 0) x0 = x; x1 = x + 1; } rows.push(x0 < 0 ? null : [x0, x1]); } return rows; };
console.log('body.png', body.w, body.h);
for (const f of fs.readdirSync(A).filter((n) => /^(outfit|hair)_/.test(n))) {
  const d = img(f); const ch = d.h / 10; const off = ch - 128; let line = f.padEnd(30) + ' ' + d.w + 'x' + d.h + ' cell h ' + ch;
  for (const id of ['M04', 'F00', 'F40', 'M44']) {
    const [cx, cy] = J.bodies[id].cell; const b = ext(body, cx, cy, 128), l = ext(d, cx, cy, ch); let over = 0, rows = 0, above = 0, r0 = -1, r1 = -1;
    for (let y = 0; y < ch; y++) { if (!l[y]) continue; rows++; if (r0 < 0) r0 = y - off; r1 = y - off; const br = b[y - off]; if (y - off < 0 || !br) { above++; continue; } over = Math.max(over, br[0] - l[y][0], l[y][1] - br[1]); }
    line += ' | ' + id + ' rows ' + r0 + '..' + r1 + ' max overhang ' + over + ' rows off body ' + above;
  }
  console.log(line);
}
const pal = img('palette.png'); console.log('palette', pal.w, pal.h);
