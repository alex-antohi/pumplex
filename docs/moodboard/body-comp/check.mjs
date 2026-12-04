/* Numbers for ANALYSIS.md and a check of the page's own numbers.
 *   node docs/moodboard/body-comp/check.mjs            summary: today, arm fix, arm + hip fix, parts (run parts/parts.mjs first)
 *   node docs/moodboard/body-comp/check.mjs cells      one line per cell too
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { decode } from '../../../tools/moodboard/png.mjs';
import { cellClasses, measureCell, summary, COLS, ROWS } from './measure.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url)), ROOT = path.resolve(HERE, '..', '..', '..');
const SETS = [['today', path.join(ROOT, 'assets/body/lifter/body.png')], ['arm fix', path.join(HERE, 'out/assets/body/lifter/body.png')], ['arm + hip fix', path.join(HERE, 'out-hip/assets/body/lifter/body.png')], ['parts', path.join(HERE, 'parts/out/body.png')]];
const all = {};
for (const [name, file] of SETS) {
  if (!fs.existsSync(file)) { console.log(`${name}: ${file} is missing (run build.mjs)`); continue; }
  const im = decode(fs.readFileSync(file)), cells = [];
  for (let cy = 0; cy < ROWS; cy++) for (let cx = 0; cx < COLS; cx++) cells.push({ cx, cy, m: measureCell(cellClasses(im.data, im.w, cx, cy)) });
  all[name] = cells;
  const s = summary(cells);
  console.log(`\n== ${name}`);
  console.log(`inner edge follows the torso in by >= 2 px: ${s.dip2.length} cells, >= 4 px: ${s.dip4.length} cells, worst ${s.dipMax} px`);
  console.log(`hand >= 2 px wider than the upper arm: ${s.handWider.length} cells: ${s.handWider.join(' ')}`);
  console.log(`hand >= 2 px wider than the forearm: ${s.handLump.length} cells: ${s.handLump.join(' ')}`);
  console.log(`hand reaches >= 2 px toward the hip: ${s.handInward.length} cells: ${s.handInward.join(' ')}`);
  console.log(`left arm != right arm (upper or hand width): ${s.leftRight.length} cells: ${s.leftRight.join(' ')}`);
  console.log(`hand fused to the thigh: ${s.fused.length} cells`);
  console.log(`1-row nicks in the arms' outer edge: ${s.nicks}`);
  console.log(`shorts off centre by >= 1 px: ${s.shortsOff.length} cells: ${s.shortsOff.join(' ')}`);
  console.log(`thigh wider than the hem by >= 2 px a side: ${s.shelf2.length} cells, worst ${s.shelfMax} px`);
  if (process.argv[2] === 'cells') for (const c of cells) { const f = (a) => (a ? `up ${a.upper} fore ${a.fore} hand ${a.hand} dip ${a.dip}@${a.dipY} step ${a.innerStep}${a.fused ? ' FUSED' : ''}` : '-'), w = c.m.widths;
    console.log(`${c.cx},${c.cy} | head ${w.head} sh ${w.shoulders} chest ${w.chest} waist ${w.waist} hip ${w.hip} thigh ${w.thigh} shelf ${c.m.shelf} off ${c.m.shortsOff} | L ${f(c.m.arms.L)} | R ${f(c.m.arms.R)}`); }
}
