// Dumps a body's arm parts (front art, no outfit) as palette codes for make_arms.py. node dump_arms.mjs <worktree> [print] [--body=M04] [--out=dir]   (needs art.json in the out dir: run dump_art.mjs first)
import fs from 'node:fs';
const WT = process.argv[2];
const ARGS = process.argv.slice(3), flag = (n, d) => { const a = ARGS.find((x) => x.startsWith('--' + n + '=')); return a ? a.slice(n.length + 3) : d; };   // --body=M04 (default) --out=<dir> (default: this blender/ folder, today's file names)
const BODY = flag('body', 'M04'), OUT = flag('out', WT + '/docs/moodboard/lifter-3d/blender'); fs.mkdirSync(OUT, { recursive: true });
const { decode } = await import('file:///' + WT + '/tools/moodboard/png.mjs');
const d = decode(fs.readFileSync(WT + '/assets/body/parts-new/parts.png'));
const J = JSON.parse(fs.readFileSync(WT + '/assets/body/parts-new/parts.json')).bodies[BODY];
if (!J) throw new Error('no body ' + BODY + ' in parts.json');
const out = { parts: {}, pivots: {} };
for (const p of J.parts) {
  if (!/^(cap|upper|fore|hand)/.test(p.id)) continue;
  const a = [], sh = [];
  for (let y = 0; y < p.h; y++) for (let x = 0; x < p.w; x++) { const i = ((p.rect.y + y) * d.w + p.rect.x + x) * 4; a.push(d.data[i + 3] ? d.data[i] * 256 + d.data[i + 1] : -1); sh.push(d.data[i + 3] === 255 ? 1 : 0); }
  out.parts[p.id] = { x0: p.x0, y0: p.y0, w: p.w, h: p.h, a, shown: sh }; out.pivots[p.id] = J.pivots[p.id];
  if (ARGS.includes('print')) { console.log(p.id, p.x0, p.y0, J.pivots[p.id]); for (let y = 0; y < p.h; y++) console.log(String(p.y0 + y).padStart(3), a.slice(y * p.w, y * p.w + p.w).map((c, x) => c < 0 ? ' . ' : (sh[y * p.w + x] ? '' : '') + c.toString(16).padStart(3, '0')).join(' ')); }
}
out.rgb = JSON.parse(fs.readFileSync(OUT + '/art.json')).rgb;   // palette rows, same as the head page
fs.writeFileSync(OUT + '/arms_art.json', JSON.stringify(out));
console.log(BODY, 'arms', Object.keys(out.parts).map((k) => k + ' ' + out.parts[k].w + 'x' + out.parts[k].h + '@' + out.parts[k].x0 + ',' + out.parts[k].y0).join('  '));
