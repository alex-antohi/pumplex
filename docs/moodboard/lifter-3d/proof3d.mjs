// Throwaway proof: M04 arm as a box-voxel model, front raise toward the viewer, output = palette INDEX codes.
import fs from 'node:fs';
const WT = 'C:/Users/Anca/source/repos/pumplex/.claude/worktrees/agent-aba9a25e1d68018a5/';
const { png, decode } = await import('file:///' + WT + 'tools/moodboard/png.mjs');
const P = decode(fs.readFileSync(WT + 'assets/body/parts-new/parts.png'));
const PAL = decode(fs.readFileSync(WT + 'assets/body/lifter/palette.png'));
const J = JSON.parse(fs.readFileSync(WT + 'assets/body/parts-new/parts.json'));
const BODY = process.argv[2] || 'M04', B = J.bodies[BODY];
const CW = 104, CH = 128, MX = 32, MY = 16, W = CW + 2 * MX, H = CH + MY;      // the app's 168 x 144 frame cell
const at = (x, y) => (y + MY) * W + x + MX;
const part = id => B.parts.find(p => p.id === id);
// code = group*256 + column, -1 = empty
function draw(buf, id, hiddenToo) {
  const q = part(id);
  for (const pass of hiddenToo ? [128, 255] : [255]) for (let y = 0; y < q.h; y++) for (let x = 0; x < q.w; x++) {
    const i = ((q.rect.y + y) * P.w + q.rect.x + x) * 4; if (P.data[i + 3] !== pass) continue;
    buf[at(q.x0 + x, q.y0 + y)] = P.data[i] * 256 + P.data[i + 1];
  }
}
const still = new Int32Array(W * H).fill(-1);
for (const id of ['thighL','thighR','shinL','shinR','shoeL','shoeR','shorts','torso','head']) draw(still, id, true);
const arm = new Int32Array(W * H).fill(-1);
for (const id of ['upperL','foreL','handL']) draw(arm, id, false);
// skin = arm minus ink (group 0)
const skin = (x, y) => { if (x < -MX || x >= CW + MX || y < -MY || y >= CH) return -1; const c = arm[at(x, y)]; return c >= 256 ? c : -1; };
// box depth per part (Minecraft style): one depth for the whole arm = 0.7 x median skin width
const rows = []; for (let y = 0; y < CH; y++) { let n = 0; for (let x = 0; x < CW; x++) if (skin(x, y) >= 0) n++; if (n) rows.push(n); }
rows.sort((a, b) => a - b); const D = Math.round(0.7 * rows[rows.length >> 1]), HD = D / 2;
const [sx, sy] = B.pivots.upperL;
const solid = (x, y, z) => (z >= -HD && z < HD) ? skin(Math.floor(x), Math.floor(y)) : -1;
const shade = (code, d) => { const g = code >> 8, c = code & 255; return g * 256 + Math.max(0, Math.min(4, c + d)); };
function render(deg) {
  const a = deg * Math.PI / 180, ca = Math.cos(a), sa = Math.sin(a);
  const out = new Int32Array(W * H).fill(-1), zb = new Float32Array(W * H).fill(1e9);
  for (let py = -MY; py < CH; py++) for (let px = -MX; px < CW + MX; px++) {
    let prev = null;
    for (let wz = -40; wz <= 40; wz += 0.25) {               // ray from the viewer (z = -inf) into the screen
      const dy = py + 0.5 - sy, dz = wz;                     // inverse turn about the shoulder's x axis
      const oy = sy + dy * ca - dz * sa, oz = dy * sa + dz * ca, ox = px + 0.5;
      const c = solid(ox, oy, oz);
      if (c >= 0) {
        // which face did the ray enter by: y face (arm end / shoulder end) or z face (front)
        let d = 0;
        if (prev && Math.floor(prev[0]) !== Math.floor(oy) && solid(ox, prev[0], oz) < 0) d = -1;      // the end of the arm seen from below: one shade darker
        else if (prev && (prev[1] < -HD || prev[1] >= HD)) d = sa > 0.5 ? 1 : 0;                     // the front face, turned up to the light: one lighter
        out[at(px, py)] = shade(c, d); zb[at(px, py)] = wz; break;
      }
      prev = [oy, oz];
    }
  }
  // ink: 1 px outline outside the silhouette (as lifter_moves does after a turn)
  const res = out.slice();
  for (let y = -MY; y < CH; y++) for (let x = -MX; x < CW + MX; x++) {
    if (out[at(x, y)] >= 0) continue;
    for (const [ex, ey] of [[1,0],[-1,0],[0,1],[0,-1]]) { const nx = x + ex, ny = y + ey; if (nx < -MX || nx >= CW + MX || ny < -MY || ny >= CH) continue; if (out[at(nx, ny)] >= 0) { res[at(x, y)] = 0; break; } }
  }
  return res;
}
// checks: only codes the rest arm has; no skin touching empty (in the arm layer alone); one piece
function check(f) {
  const allowed = new Set(arm.filter(c => c >= 0)); let bad = 0, open = 0, n = 0;
  for (let y = -MY; y < CH; y++) for (let x = -MX; x < CW + MX; x++) { const c = f[at(x, y)]; if (c < 0) continue; n++; if (!allowed.has(c)) bad++;
    if (c >= 256) for (const [ex, ey] of [[1,0],[-1,0],[0,1],[0,-1]]) { const nx = x + ex, ny = y + ey; if (nx < -MX || nx >= CW + MX || ny < -MY || ny >= CH || f[at(nx, ny)] < 0) { open++; break; } } }
  const seen = new Uint8Array(W * H); let pieces = 0;
  for (let i = 0; i < W * H; i++) { if (f[i] < 0 || seen[i]) continue; pieces++; const st = [i]; seen[i] = 1; while (st.length) { const k = st.pop(), x = k % W, y = (k / W) | 0; for (const [ex, ey] of [[1,0],[-1,0],[0,1],[0,-1]]) { const nx = x + ex, ny = y + ey; if (nx < 0 || nx >= W || ny < 0 || ny >= H) continue; const m = ny * W + nx; if (f[m] >= 0 && !seen[m]) { seen[m] = 1; st.push(m); } } } }
  return { px: n, newCodes: bad, skinOpen: open, pieces };
}
const ANG = [0, 15, 30, 45, 60, 72, 82, 88];
const frames = ANG.map(render);
ANG.forEach((a, i) => console.log(BODY, 'f' + i, a + ' deg', JSON.stringify(check(frames[i]))));
// frame 0 against the rest arm
{ let diff = 0; for (let i = 0; i < W * H; i++) if (frames[0][i] !== arm[i]) diff++; console.log('f0 vs rest arm (shown px): differ', diff); }
// write: index strip (the app's format: r = group, g = column) + a coloured preview x4
const mirror = f => { const m = new Int32Array(W * H).fill(-1); for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) m[y * W + (W - 1 - x)] = f[y * W + x]; return m; };
const both = frames.map(f => { const m = mirror(f), o = f.slice(); for (let i = 0; i < W * H; i++) if (m[i] >= 0) o[i] = m[i]; return o; });
fs.writeFileSync(`proof_${BODY}_index.png`, png(W * 8, H, (x, y) => { const c = both[(x / W) | 0][y * W + x % W]; return c < 0 ? [0,0,0,0] : [c >> 8, c & 255, 0, 255]; }));
const rgb = c => { const g = c >> 8, col = c & 255, i = ((g === 0 ? 0 : 1) * PAL.w + col) * 4; return [PAL.data[i], PAL.data[i + 1], PAL.data[i + 2], 255]; };
const S = 3, show = [0, 2, 3, 4, 5, 7];
fs.writeFileSync(`proof_${BODY}_preview.png`, png(W * S * show.length, H * S, (X, Y) => { const k = show[(X / (W * S)) | 0], x = ((X / S) | 0) % W, y = (Y / S) | 0, i = y * W + x; const c = both[k][i] >= 0 ? both[k][i] : still[i]; return c < 0 ? [38, 36, 44, 255] : rgb(c); }));
console.log('depth', D, 'wrote', `proof_${BODY}_index.png`, `proof_${BODY}_preview.png`);
