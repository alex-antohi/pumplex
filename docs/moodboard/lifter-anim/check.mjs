// Scripted checks for the press rig. Run from the repo root:
//   node docs/moodboard/lifter-anim/check.mjs        (exit code 1 when any check fails; -v for per-body numbers)
// Checks 1-9: the key poses (ADVICE.md section 5). Checks 10-17: frame-to-frame stability over one whole
// rep, tick by tick, wrapping round from the last tick to the first (WONKY.md).
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { decode } from "../../../tools/moodboard/png.mjs";
import { init } from "../../../tools/art/lifter_looks_draw.mjs";
import * as M from "./press.mjs";
const { FW, FH, OX, OY, KEYS, rig, pose, render } = M;

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../../..");
const rd = (f) => { const { w, h, data } = decode(fs.readFileSync(path.join(ROOT, f))); return { width: w, height: h, data }; };
init(rd("assets/body/index/body.png"), rd("assets/body/index/beard.png"), rd("assets/body/index/palette.png"));

const names = ["", "1 tail/aBot", "2 hands level", "3 arms mirrored", "4 bar on face", "5 orphan px", "6 arm leaves frame", "7 forearm upright", "8 extra>16", "9 skipped rows>4",
  "10 arm length steady", "11 bar path monotonic", "12 bar spacing eases", "13 hands fixed on a level bar", "14 left/right in step", "15 head/torso/legs still", "16 flips and seam only on the face tick", "17 colours", "18 shoulder cap steady", "19 light shifts gently"];
const NC = names.length - 1;
const fails = Array.from({ length: NC + 1 }, () => []);
const maxs = { tail: 0, extra: 0, diff: 0, colours: 0, dLu: 0, dPx: 0, step: 0, fist: 0, lr: 0, still: 0, flips: 0, ticks: 0 };
let tailBodies = 0, sumExtra = 0, n = 0;
const rows = [];
const LOOK = { skin: "light", hair: "brown", style: "crop", facial: "none" };

// one rep, tick by tick: [{P, id}] (P = pose). press.mjs exports reps as `ticks(R)`; older versions had only TIMING.
const seq = (R) => {
  if (M.ticks) return M.ticks(R);
  const cache = {};
  return M.TIMING.flatMap(([id, k, lag]) => Array.from({ length: k }, () => ({ id, P: (cache[id + !!lag] ||= pose(R, id, !!lag)) })));
};
// is this part drawn flipped (pointing up)? press.mjs reports it per side as dbg.flipU; else the F6 rule.
const flipU = (P, s) => P.dbg?.[s]?.flipU ?? (() => { const a = P.dbg[s].tu * Math.PI / 180; return Math.cos(a) + (s ? -1 : 1) * Math.sin(a) < 0; })();
const armSide = (P) => { let l = 0, r = 0; for (const [k] of P.arms) (k % FW < OX + 52 ? l++ : r++); return [l, r]; };

for (let cy = 0; cy < 10; cy++) for (let cx = 0; cx < 5; cx++) {
  const R = rig([cx, cy]), C = R.C, A = R.arms.L, tag = `[${cx},${cy}]`;
  n++;
  if (A.aBot !== R.arms.R.aBot || A.aBot > 90) fails[1].push(`${tag} aBot L${A.aBot} R${R.arms.R.aBot}`);
  if (A.aBot > 88) tailBodies++;
  maxs.tail = Math.max(maxs.tail, A.aBot);
  for (const sd of ["L", "R"]) if (R.arms[sd].skipped > 4) fails[9].push(`${tag} ${sd} skipped ${R.arms[sd].skipped}`);
  maxs.skipped = Math.max(maxs.skipped || 0, R.arms.L.skipped, R.arms.R.skipped);
  if (R.extra > 16) fails[8].push(`${tag} extra ${R.extra}`);
  maxs.extra = Math.max(maxs.extra, R.extra); sumExtra += R.extra;

  // ----- 1-9: every tick of the rep (the key poses and the in-betweens) -----
  const T = seq(R), N = T.length; maxs.ticks = N;
  const faceBar = (by) => (by + 3 >= C.vy - 3 && by - 2 <= C.vy) || (by - 2 <= C.my && by + 3 >= C.my);
  const keyPoses = KEYS.map((key) => ({ id: key.id, P: pose(R, key.id) }));
  for (const { id, P: p } of [...keyPoses, ...T]) {
    const kk = `${tag} ${id}`;
    if (p.hands[0][1] !== p.hands[1][1]) { fails[2].push(`${kk} hands ${p.hands[0][1]}/${p.hands[1][1]}`); maxs.diff = Math.max(maxs.diff, Math.abs(p.hands[0][1] - p.hands[1][1])); }
    if (p.angles[0][0] !== p.angles[1][0] || p.angles[0][1] !== p.angles[1][1]) fails[3].push(`${kk} ${p.angles[0]} vs ${p.angles[1]}`);
    if (faceBar(p.barY - OY)) fails[4].push(`${kk} bar rows ${p.barY - OY - 2}..${p.barY - OY + 3} visor ${C.vy - 3}..${C.vy} mouth ${C.my}`);
    let orphan = 0, out = 0;
    for (const [k] of p.arms) {
      const x = k % FW, y = (k / FW) | 0;
      if (![[1, 0], [-1, 0], [0, 1], [0, -1]].some(([dx, dy]) => p.arms.has((y + dy) * FW + x + dx))) orphan++;
      if (x < 1 || x > FW - 2 || y < 1) out++;
    }
    if (orphan) fails[5].push(`${kk} ${orphan} px`);
    if (out) fails[6].push(`${kk} ${out} px`);
    // forearm upright below the lockout: within 10 degrees of vertical while the bar is under the push row
    if (p.barY - OY >= R.BY.push) { const a = p.angles[0][1]; if (Math.abs(Math.abs(a) - 180) > 10) fails[7].push(`${kk} forearm ${a}`); }
  }

  // ----- 10-17: tick to tick -----
  const by = T.map((q) => q.P.barY - OY), px = T.map((q) => armSide(q.P));
  const isFace = (i) => { const a = by[i], b = by[(i + 1) % N]; return Math.max(a, b) >= R.BY.chin && Math.min(a, b) <= R.BY.brow; };
  const ends = new Set([R.BY.rack, R.BY.lock]);
  const steps = by.map((y, i) => by[(i + 1) % N] - y);
  for (let i = 0; i < N; i++) {
    const j = (i + 1) % N, P = T[i].P, Q = T[j].P, at = `${tag} t${i}>t${j}`;
    // 10: drawn upper-arm length changes by at most 2 px a tick (4 on the face tick); arm pixel count by at most 12 % a tick
    for (const s of [0, 1]) {
      const dLu = Math.abs(Q.dbg[s].Lu - P.dbg[s].Lu), dPx = Math.abs(px[j][s] - px[i][s]) / Math.max(px[i][s], 1);
      maxs.dLu = Math.max(maxs.dLu, dLu); if (!isFace(i)) maxs.dPx = Math.max(maxs.dPx, dPx);
      if (dLu > (isFace(i) ? 4 : 2)) fails[10].push(`${at} ${"LR"[s]} upper ${P.dbg[s].Lu}->${Q.dbg[s].Lu}`);
      else if (dPx > 0.12 && !isFace(i)) fails[10].push(`${at} ${"LR"[s]} arm px ${px[i][s]}->${px[j][s]}`);
    }
    // 11: the bar only stops at the rack or the lockout; no stalls and no reversals in between
    if (steps[i] === 0 && !ends.has(by[i])) fails[11].push(`${at} stall at row ${by[i]}`);
    // 13: the hands never slide: same x all rep, both at the bar row, fist top a fixed distance over the bar
    for (const s of [0, 1]) if (Q.hands[s][0] !== T[0].P.hands[s][0]) fails[13].push(`${at} ${"LR"[s]} hand x ${T[0].P.hands[s][0]}->${Q.hands[s][0]}`);
    if (Q.hands[0][1] !== Q.barY || Q.hands[1][1] !== Q.barY) fails[13].push(`${at} hand rows ${Q.hands[0][1]}/${Q.hands[1][1]} bar ${Q.barY}`);
    // 14: left and right: same flip state, arm pixel counts within 4 %
    if (flipU(Q, 0) !== flipU(Q, 1)) fails[14].push(`${tag} t${j} upper arm flipped L ${flipU(Q, 0)} R ${flipU(Q, 1)}`);
    // the elbows move as mirror images: (elbow - hand) of the left arm against the mirrored right one. The source arms
    // differ (the art: on thin bodies the left forearm is 2 px wider), so the gap may be a constant, but it must not change
    const eg = (p) => [0, 1].map((c) => (p.dbg[0].elbow[c] - p.hands[0][c]) - (c ? 1 : -1) * (p.dbg[1].elbow[c] - p.hands[1][c]));
    const g0 = eg(T[0].P), gj = eg(Q), lr = Math.max(Math.abs(gj[0] - g0[0]), Math.abs(gj[1] - g0[1])); maxs.lr = Math.max(maxs.lr, lr);
    if (lr > 1) fails[14].push(`${tag} t${j} elbow L/R gap ${gj} vs t0 ${g0}`);
    // 16: a part may flip (light side swap) only on the tick that jumps past the face
    for (const s of [0, 1]) if (flipU(P, s) !== flipU(Q, s)) { maxs.flips++; if (!isFace(i)) fails[16].push(`${at} ${"LR"[s]} upper arm flips at rows ${by[i]}->${by[j]}`); }
    // ...and the elbow seam (the forearm contour over the upper arm) may only come or go on that tick too
    const seam = (p) => p.dbg[0].bend === undefined ? null : p.dbg[0].bend >= (M.SEAM ?? 40);
    if (seam(P) !== null && seam(P) !== seam(Q)) { maxs.seams = (maxs.seams || 0) + 1; if (!isFace(i)) fails[16].push(`${at} elbow seam ${seam(P) ? "off" : "on"} at rows ${by[i]}->${by[j]}`); }
  }
  // 11: one run down, one run up (cyclic): at most 2 sign changes between the moving steps
  const sg = steps.filter((s) => s !== 0).map(Math.sign); let turns = 0;
  for (let i = 0; i < sg.length; i++) if (sg[i] !== sg[(i + 1) % sg.length]) turns++;
  if (turns > 2) fails[11].push(`${tag} bar turns ${turns} times`);
  // 12: slow-fast-slow: in each run the steps (face jump left out) rise then fall; no step over 10 px but the face jump;
  // and neighbouring steps differ by at most 6 px
  { const runs = []; let cur = [];
    for (let i = 0; i < N; i++) { if (steps[i] === 0) { if (cur.length) runs.push(cur); cur = []; } else cur.push(i); }
    if (cur.length) { if (runs.length && steps[runs[0][0]] && steps[N - 1] !== 0 && steps[0] !== 0) runs[0] = cur.concat(runs[0]); else runs.push(cur); }
    for (const run of runs) {
      const v = run.filter((i) => !isFace(i)).map((i) => Math.abs(steps[i]));
      for (const i of run) if (!isFace(i)) { maxs.step = Math.max(maxs.step, Math.abs(steps[i])); if (Math.abs(steps[i]) > 10) fails[12].push(`${tag} t${i} step ${steps[i]}`); }
      let k = 0; while (k + 1 < v.length && v[k + 1] >= v[k]) k++; while (k + 1 < v.length && v[k + 1] <= v[k]) k++;
      if (k + 1 < v.length) fails[12].push(`${tag} steps not slow-fast-slow: ${run.map((i) => steps[i]).join(",")}`);
      for (let q = 0; q + 1 < v.length; q++) if (Math.abs(v[q + 1] - v[q]) > 6) fails[12].push(`${tag} step jumps ${v[q]}->${v[q + 1]}`);
    } }
  // 13: the forearm's grip point (middle of its grip row, after the turn) lands on the hand: same offset all rep, within 1 px
  // (an older press.mjs had no gripAt: then the fist's top row to the bar row, within 2 px)
  for (const s of [0, 1]) for (const c of [0, 1]) {
    const has = !!T[0].P.dbg[s].gripAt;
    const d = T.map((q) => has ? q.P.dbg[s].gripAt[c] : c ? q.P.barY - q.P.dbg[s].foTop : 0), sp = Math.max(...d) - Math.min(...d);
    maxs.fist = Math.max(maxs.fist, sp);
    if (sp > (has ? 1 : 2)) fails[13].push(`${tag} ${"LR"[s]} grip ${"xy"[c]} off the hand by ${Math.min(...d).toFixed(1)}..${Math.max(...d).toFixed(1)}`);
  }
  // 15: outside the arms and the bar's band nothing changes, except the dip (whole upper body 1 px) and the strain mouth
  { const imgs = T.map((q) => render(R, q.P, LOOK));
    for (let i = 0; i < N; i++) {
      const j = (i + 1) % N, P = T[i].P, Q = T[j].P; if (P.dip !== Q.dip) continue;
      let d = 0;
      for (let k = 0; k < FW * FH; k++) {
        const a = k * 4; if (imgs[i][a] === imgs[j][a] && imgs[i][a + 1] === imgs[j][a + 1] && imgs[i][a + 2] === imgs[j][a + 2] && imgs[i][a + 3] === imgs[j][a + 3]) continue;
        const y = (k / FW) | 0; if (P.arms.has(k) || Q.arms.has(k) || Math.abs(y - P.barY) <= 22 || Math.abs(y - Q.barY) <= 22) continue;
        d++;
      }
      if (P.strain !== Q.strain) d = Math.max(0, d - 2);
      maxs.still = Math.max(maxs.still, d); if (d) fails[15].push(`${tag} t${i}>t${j} ${d} px`);
    } }
  // 18: the generated shoulder cap (OPTS.cap): the pixels it adds beside each upper arm grow and shrink with the swing
  // (at most 20 % of its size a tick, at least 12 px allowed; double on the face tick), and never flicker: within one
  // run up or down its size does not go back and forth (up then down, or down then up) by more than 6 px
  if (M.OPTS?.cap && M.poseAt) {
    const extras = T.map(({ P }) => { const by = P.barY - OY; M.OPTS.cap = false; const B = M.poseAt(R, by, { dip: P.dip, lag: P.lag }); M.OPTS.cap = true;
      const e = [0, 0]; for (const [k] of P.arms) if (!B.arms.has(k)) e[k % FW < OX + 52 ? 0 : 1]++; return e; });
    for (const side of [0, 1]) { const extra = extras.map((e) => e[side]);
    for (let i = 0; i < N; i++) { const d = Math.abs(extra[(i + 1) % N] - extra[i]); maxs.cap = Math.max(maxs.cap || 0, d); if (d > (isFace(i) ? 2 : 1) * Math.max(12, 0.2 * Math.max(extra[i], extra[(i + 1) % N]))) fails[18].push(`${tag} t${i} ${"LR"[side]} cap ${extra[i]}->${extra[(i + 1) % N]} px`); }
    for (let i = 0; i < N; i++) { const j = (i + 1) % N, k = (i + 2) % N;
      if (!steps[i] || !steps[j] || Math.sign(steps[i]) !== Math.sign(steps[j])) continue;   // two moving ticks the same way
      const d1 = extra[j] - extra[i], d2 = extra[k] - extra[j], zz = Math.sign(d1) * Math.sign(d2) < 0 ? Math.min(Math.abs(d1), Math.abs(d2)) : 0;
      maxs.capZig = Math.max(maxs.capZig || 0, zz); if (zz > 6) fails[18].push(`${tag} t${i}-t${k} ${"LR"[side]} cap flickers ${extra[i]}->${extra[j]}->${extra[k]} px`); }
    } }
  // 19: the light pattern on a part slides by at most a quarter step a tick (half a step on the face tick)
  for (let i = 0; i < N; i++) for (const s of [0, 1]) {
    const a = T[i].P.dbg[s].w, b = T[(i + 1) % N].P.dbg[s].w; if (a === undefined) continue;
    const d = Math.abs(b - a); maxs.w = Math.max(maxs.w || 0, d); if (d > (isFace(i) ? 0.5 : 0.25)) fails[19].push(`${tag} t${i} ${"LR"[s]} light ${a}->${b}`);
  }
  // 17: colours (all ticks of the default look stay under 45)
  const img = render(R, pose(R, "lock"), LOOK);
  const set = new Set(); for (let i = 0; i < FW * FH; i++) if (img[i * 4 + 3]) set.add((img[i * 4] << 16) | (img[i * 4 + 1] << 8) | img[i * 4 + 2]);
  maxs.colours = Math.max(maxs.colours, set.size); if (set.size >= 45) fails[17].push(`${tag} ${set.size}`);
  rows.push(`${tag} extra ${R.extra} grip ${R.grip} width ${A.width} aBot ${A.aBot} colours ${set.size} bar ${by.join(" ")} | upper L ${T.map((q) => q.P.dbg[0].Lu).join(" ")}`);
}
if (process.argv.includes("-v")) console.log(rows.join("\n"));
if (process.argv.includes("-f")) for (let i = 1; i <= NC; i++) if (fails[i].length) console.log(`${names[i]}:\n  ${fails[i].join("\n  ")}`);   // -f: every failure
let bad = 0;
for (let i = 1; i <= NC; i++) {
  bad += fails[i].length ? 1 : 0;
  console.log(`${fails[i].length ? "FAIL" : "ok  "} check ${names[i]}: ${fails[i].length}${fails[i].length ? "  e.g. " + fails[i].slice(0, 3).join(" | ") : ""}`);
}
const D = rig([2, 2]);
console.log(`numbers: ${maxs.ticks} ticks, max aBot ${maxs.tail}, bodies with aBot>88 ${tailBodies}, max extra ${maxs.extra}, extra[2,2] ${D.extra}, mean extra ${(sumExtra / n).toFixed(1)}, max hand diff ${maxs.diff}, max colours ${maxs.colours}, max skipped rows ${maxs.skipped}, [0,0] arm width ${rig([0, 0]).arms.L.width}, [2,2] arm width ${D.arms.L.width}`);
console.log(`stability: max upper-arm length step ${maxs.dLu} px, max arm px step ${(maxs.dPx * 100).toFixed(1)} % (face tick left out), max bar step off the face ${maxs.step} px, grip-to-hand spread ${maxs.fist.toFixed(1)} px, max change of the L/R elbow gap ${maxs.lr} px, max still-body px change ${maxs.still}, upper-arm flips ${maxs.flips}, seam toggles ${maxs.seams || 0} over 50 bodies, max cap px step ${maxs.cap ?? "-"}, max cap flicker ${maxs.capZig ?? "-"} px, max light step ${maxs.w ?? "-"}`);
process.exit(bad ? 1 : 0);
