// pilot/png_diff.mjs: pixel difference of two PNG folders. node pilot/png_diff.mjs <worktree> <dirA> <dirB>   -> "PNGDIFF file: n differing px (w x h)" per file, "PNGDIFF TOTAL n"
import fs from 'node:fs';
const WT = process.argv[2], { decode } = await import('file:///' + WT.replace(/\\/g, '/') + '/tools/moodboard/png.mjs');
let total = 0;
for (const f of fs.readdirSync(process.argv[3]).filter((n) => n.endsWith('.png')).sort()) {
  const A = decode(fs.readFileSync(process.argv[3] + '/' + f)), B = decode(fs.readFileSync(process.argv[4] + '/' + f)); let n = 0;
  if (A.w !== B.w || A.h !== B.h) { console.log('PNGDIFF', f, 'SIZE', A.w, A.h, B.w, B.h); total += 1e9; continue; }
  for (let i = 0; i < A.w * A.h; i++) { let d = false; for (let c = 0; c < 4; c++) if (A.data[i * 4 + c] !== B.data[i * 4 + c]) d = true; if (d) n++; }
  total += n; console.log('PNGDIFF', f + ':', n, 'differing px (' + A.w + ' x ' + A.h + ')');
}
console.log('PNGDIFF TOTAL', total);
