/* PUMPLEX body mods trial: today's belly and shoulders on the NEW generator's bodies.
 *
 *   node docs/moodboard/body-comp/mods/mods.mjs        (writes only into this folder)
 *
 * gen.mjs is a copy of tools/art/lifter_bodies.mjs (the 50-body build, without its file writing and checks) with one hook:
 * buildBody(sex, f, m, mods). mods = { torsoEdges: 36 left edges of rows 32-67, armInner: inner edge of the arm per row }.
 * The rest of the generator (head, arm and leg parts, outline, shading, gap rule, mirroring) runs as usual.
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { png, decode } from '../../../../tools/moodboard/png.mjs';
import { buildBody, render, cellChecks } from './gen.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(HERE, '..', '..', '..', '..');
const CW = 104, CH = 128;
const SHIRT = new Set([24, 23, 21, 13, 8]);                       // fixed columns of the shirt (x w u m h; y x v n i in the dumps)

/* a cell of an index atlas as a grid of codes ((group << 8) | column, -1 empty) */
export function cellOf(im, cx, cy) {
  const g = new Int32Array(CW * CH).fill(-1);
  for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) {
    const i = ((cy * CH + y) * im.w + cx * CW + x) * 4;
    if (im.data[i + 3]) g[y * CW + x] = (im.data[i] << 8) | im.data[i + 1];
  }
  return g;
}
export const cellPos = (sex, f, m) => [f, (sex === 'F' ? 5 : 0) + m];

/* ---------------------------------------------------------------- measuring a cell (all in stored px; art px = stored / 2) */
const at = (g, x, y) => (x < 0 || x >= CW ? -1 : g[y * CW + x]);
const isShirt = (c) => c >= 0 && c >> 8 === 0 && SHIRT.has(c & 255);
const isInk = (c) => c === 0;
/* left edge of the shirt in row r (32-67): first shirt pixel; when the pixel before it is ink with empty before that (a gap to the arm)
   the edge is that ink pixel. Rows 32 and 33 (no arm there in today's art) are the first drawn pixel minus the row's cap (2 and 1). */
export function torsoEdge(g, r) {
  let first = -1; for (let x = 0; x < 52; x++) if (at(g, x, r) >= 0) { first = x; break; }
  if (r === 32) return first - 2;
  if (r === 33) return first - 1;
  let s = -1; for (let x = 0; x < 52; x++) if (isShirt(at(g, x, r))) { s = x; break; }
  if (s < 0) return -1;
  if (isInk(at(g, s - 1, r)) && at(g, s - 2, r) < 0) return s - 1;
  return s;
}
/* the arm's inner edge in row r: the last drawn pixel left of the torso edge */
export function armInnerEdge(g, r, x0) { for (let x = x0 - 1; x >= 0; x--) if (at(g, x, r) >= 0) return x; return -1; }
const leftmost = (g, r) => { for (let x = 0; x < 52; x++) if (at(g, x, r) >= 0) return x; return -1; };

export function measure(g) {
  const edges = [], inner = [], outer = [];
  for (let r = 32; r <= 67; r++) edges.push(torsoEdge(g, r));
  for (let r = 0; r < CH; r++) { outer[r] = leftmost(g, r); inner[r] = r >= 34 && r <= 67 ? armInnerEdge(g, r, edges[r - 32]) : -1; }
  const wid = (r) => CW - 2 * edges[r - 32];
  let belly = 0, bellyRow = 0; for (let r = 46; r <= 67; r++) if (wid(r) > belly) { belly = wid(r); bellyRow = r; }
  let sho = 0, shoRow = 0; for (let r = 34; r <= 44; r++) { const w = CW - 2 * outer[r]; if (w > sho) { sho = w; shoRow = r; } }
  let upperTorso = 0; for (let r = 36; r <= 44; r++) upperTorso = Math.max(upperTorso, wid(r));
  return { edges, inner, outer, belly, bellyRow, shoulders: sho, shouldersRow: shoRow, upperTorso, w40: wid(40), w56: wid(56), w64: wid(64),
    armOuter40: outer[40], armInner40: inner[40], armOuter56: outer[56], armInner56: inner[56] };
}

/* ---------------------------------------------------------------- the rule, as a function (can run on all 50 cells)
   today: the cell of today's atlas (codes). opt: { belly: [row0, row1] rows whose torso edge comes from today (default 32-67),
   arm: true = the arm's inner edge follows today's (default true) }.
   Everything else is the NEW generator's own steps for that cell. */
export function modBody(sex, f, m, today, opt = {}) {
  const [e0, e1] = opt.belly ?? [32, 67], armOn = opt.arm ?? true;
  const base = buildBody(sex, f, m, null);                         // the NEW edges, for the rows that stay
  const t = measure(today), edges = base.tE.map((v, i) => (i + 32 >= e0 && i + 32 <= e1 ? t.edges[i] : v));
  const mods = { torsoEdges: edges };
  if (armOn) { mods.armInner = t.inner; mods.armTo = opt.armTo ?? 67; }
  const b = buildBody(sex, f, m, mods), r = render(b);
  return { b, r, ck: cellChecks(r), today: t };
}

/* ---------------------------------------------------------------- main */
if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const todayIm = decode(fs.readFileSync(path.join(ROOT, 'docs/moodboard/body-comp/grid/today/body.png')));
  const newIm = decode(fs.readFileSync(path.join(ROOT, 'assets/body/lifter/body.png')));
  const cases = [['M', 3, 0], ['F', 3, 0]];
  const atlas = new Int32Array(cases.length * CW * CH).fill(-1), AW = cases.length * CW;
  const out = { note: 'widths in stored px (2x); art px = stored / 2', cells: {} };
  const rowsOf = (a) => a.join(' ');
  cases.forEach(([sex, f, m], ci) => {
    const name = `${sex}${f}${m}`, [cx, cy] = cellPos(sex, f, m);
    const today = cellOf(todayIm, cx, cy), shipped = cellOf(newIm, cx, cy);
    const plainB = buildBody(sex, f, m, null), plainR = render(plainB);
    let regenDiff = 0; for (let i = 0; i < CW * CH; i++) if (plainR.code[i] !== shipped[i]) regenDiff++;
    const mod = modBody(sex, f, m, today);
    for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) atlas[y * AW + ci * CW + x] = mod.r.code[y * CW + x];
    const mT = measure(today), mN = measure(shipped), mM = measure(Int32Array.from(mod.r.code));
    const edgeCheck = plainB.tE.filter((v, i) => i >= 2 && mN.edges[i] !== v).length;     // image-measure against the generator's own list
    const slits = mod.r.slits.filter(([, y]) => y >= 34 && y <= 83).length;
    out.cells[name] = {
      measures: { today: strip(mT), new: strip(mN), mod: strip(mM) },
      regenDiffersFromShippedNew: regenDiff, imageMeasureVsGeneratorEdges: edgeCheck,
      shift: mod.b.shift.slice(32, 90), armX: { new: plainB.armX, mod: mod.b.armX },
      checks: { mirror: mod.ck.mirror, headMirror: mod.ck.headMirror, edgeInk: !mod.ck.edge, slits1px: mod.ck.gaps1, nicks: mod.ck.nicks, gapRuleViolations: slits, outerEdge: mod.b.outer, gapFixes: mod.b.gapFixes, slitsClosed: mod.b.slitsClosed, limbNickFixes: mod.b.limbNicks },
      edges: { today: mT.edges, new: mN.edges, mod: mod.b.tE },
    };
    console.log(name, 'belly stored px  today', mT.belly, 'new', mN.belly, 'mod', mM.belly, '| shoulders today', mT.shoulders, 'new', mN.shoulders, 'mod', mM.shoulders, '| regen vs shipped diff', regenDiff, '| checks', JSON.stringify(out.cells[name].checks));
    console.log('  edges today', rowsOf(mT.edges)); console.log('  edges new  ', rowsOf(mN.edges)); console.log('  edges mod  ', rowsOf(mod.b.tE)); console.log('  shift', rowsOf(mod.b.shift.slice(32, 84)));
  });
  function strip(m) { const { edges, inner, outer, ...rest } = m; return rest; }
  fs.writeFileSync(path.join(HERE, 'mods.png'), png(AW, CH, (x, y) => { const c = atlas[y * AW + x]; return c < 0 ? [0, 0, 0, 0] : [c >> 8, c & 255, 0, 255]; }));
  fs.writeFileSync(path.join(HERE, 'mods.json'), JSON.stringify(out, null, 1));
  console.log('wrote mods.png, mods.json');
}
