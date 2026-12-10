import fs from 'node:fs';
const WT = process.argv[2], NAME = process.argv[3] || 'M04', MOVE = process.argv[4] || 'stand', T = +(process.argv[5] || 0);
const lookArg = JSON.parse(process.argv[6] || '{}');
const { png, decode } = await import('file:///' + WT + '/tools/moodboard/png.mjs');
const L = await import('file:///' + WT + '/docs/moodboard/lifter-3d/lifter3d.mjs?' + Date.now());
const img = (p) => { const d = decode(fs.readFileSync(WT + '/' + p)); return { data: d.data, width: d.w, height: d.h }; };
const A = 'assets/body/lifter/', pal = img(A + 'palette.png'), parts = img('assets/body/parts-new/parts.png'), rest = img('assets/body/parts-new/rest.png');
const J = JSON.parse(fs.readFileSync(WT + '/assets/body/parts-new/parts.json'));
const look = { skin: 'light', hair: 'brown', style: 'crop', outfit: 'none', beard: 'none', ...lookArg };
const body = J.bodies[NAME], [cx, cy] = body.cell;
const lay = (f, h) => L.cellTex(img(A + f), cx * 104, cy * h, 104, h, L.OX, h === 128 ? L.OY : 0);
const layers = { hair: lay(`hair_${look.style}.png`, 144), hairBack: look.style === 'long' ? lay('hair_long_back.png', 144) : null,
  outfit: look.outfit === 'none' ? null : ['bottom', 'shoes', 'top'].map((p) => lay(`outfit_${look.outfit}_${p}.png`, 128)), beard: look.beard === 'none' ? null : lay(`face_${look.beard}.png`, 144) };
let t0 = performance.now();
const boxes = L.buildBoxes(body, parts, layers), shade = L.buildShade(pal), rowOf = L.rowFor(look);
console.log('build ms', (performance.now() - t0).toFixed(1), boxes.map((b) => b.id + ':' + (b.z1 - b.z0)).join(' '));
// rest composite, as the app stacks it
const restTex = L.newTex(); const over = (t) => { if (t) for (let i = 0; i < t.length; i++) if (t[i] >= 0) restTex[i] = t[i]; };
over(layers.hairBack); over(L.cellTex(rest, cx * 104, cy * 128, 104, 128, L.OX, L.OY)); if (layers.outfit) layers.outfit.forEach(over); over(layers.beard); over(layers.hair);
const f = L.newFrame();
for (const inner of [false, true]) { L.renderFrame(boxes, L.anglesAt(L.MOVES.stand, 0), 0, { outline: true, inner }, shade, rowOf, f); let d = 0, list = []; for (let i = 0; i < restTex.length; i++) if (f.code[i] !== restTex[i]) { d++; if (list.length < 12) list.push([i % L.FW - L.OX, (i / L.FW | 0) - L.OY, restTex[i], f.code[i], boxes[f.part[i]]?.id]); } console.log('rest diff inner=' + inner, d, JSON.stringify(list)); }
const YAWS = (process.argv[7] || '0,45,90,135,180,225,270,315').split(',').map(Number), S = 3, opt = { outline: true, inner: true, perspective: process.argv[8] === 'p' };
const shots = []; let ms = 0;
const fw = L.newFrame(); t0 = performance.now(); L.renderFrame(boxes, L.anglesAt(L.MOVES[MOVE], T), 0, opt, shade, rowOf, fw); console.log('ms first frame (cold)', (performance.now() - t0).toFixed(1));
for (let i = 0; i < 20; i++) L.renderFrame(boxes, L.anglesAt(L.MOVES[MOVE], T), i * 7, opt, shade, rowOf, fw);   // warm up the JIT
for (const y of YAWS) { const fr = L.newFrame(); t0 = performance.now(); L.renderFrame(boxes, L.anglesAt(L.MOVES[MOVE], T), y, opt, shade, rowOf, fr); ms += performance.now() - t0; const rgba = new Uint8ClampedArray(L.FW * L.FH * 4); L.colour(fr, pal, rowOf, rgba, process.argv[9] === 'm'); shots.push(rgba); }
console.log('ms/frame (warm, render+outline)', (ms / YAWS.length).toFixed(1));
const out = `shot_${NAME}_${MOVE}.png`;
fs.writeFileSync(out, png(L.FW * S * YAWS.length, L.FH * S, (X, Y) => { const k = (X / (L.FW * S)) | 0, x = ((X / S) | 0) % L.FW, y = (Y / S) | 0, o = (y * L.FW + x) * 4, r = shots[k]; return r[o + 3] ? [r[o], r[o + 1], r[o + 2], 255] : [232, 224, 240, 255]; }));
console.log(out);

// ---------- HEAD SIDE TEST: M04 curl, forearm forward: the face must be on the side of the hand at 90 and 270, hair on the other ----------
// usage: node check3d.mjs <worktree> M04 curl 0.5   (always runs; drawn head and generated head)
{
  const dj = JSON.parse(fs.readFileSync(WT + '/docs/moodboard/lifter-3d/drawn/M04_head.json')), dimg = decode(fs.readFileSync(WT + '/docs/moodboard/lifter-3d/drawn/M04_head.png'));
  const drawn = { head: L.loadDrawn({ data: dimg.data, width: dimg.w, height: dimg.h }, dj) };
  const bj = JSON.parse(fs.readFileSync(WT + '/docs/moodboard/lifter-3d/drawn/M04_head_block.json')), bimg = decode(fs.readFileSync(WT + '/docs/moodboard/lifter-3d/drawn/M04_head_block.png'));
  const drawnBlock = { head: L.loadDrawn({ data: bimg.data, width: bimg.w, height: bimg.h }, bj) };
  const loadHead = (n) => { const j = JSON.parse(fs.readFileSync(WT + '/docs/moodboard/lifter-3d/drawn/M04_head_' + n + '.json')), im = decode(fs.readFileSync(WT + '/docs/moodboard/lifter-3d/drawn/M04_head_' + n + '.png')); return { head: L.loadDrawn({ data: im.data, width: im.w, height: im.h }, j) }; };
  const drawnB = loadHead('B'), drawnC = loadHead('C');
  const TT = 0.5; let allPass = true;
  for (const [label, lay2] of [['drawn', { ...layers, drawn }], ['block', { ...layers, drawn: drawnBlock }], ['generated', layers], ['B', { ...layers, drawn: drawnB }], ['C', { ...layers, drawn: drawnC }]]) {
    const bx = L.buildBoxes(body, parts, lay2);
    for (const yaw of [90, 270]) {
      const fr = L.newFrame(); L.renderFrame(bx, L.anglesAt(L.MOVES.curl, TT), yaw, { outline: true, inner: true }, shade, rowOf, fr);
      let hx = 0, hn = 0, hx0 = 1e9, hx1 = -1e9, hy0 = 1e9, hy1 = -1e9, sx = 0, sn = 0, rx = 0, rn = 0;
      for (let i = 0; i < fr.code.length; i++) { const c = fr.code[i]; if (c < 0) continue; const id = bx[fr.part[i]]?.id, x = i % L.FW, y = (i / L.FW) | 0;
        if (id === 'handL' || id === 'handR' || id === 'foreL' || id === 'foreR') { hx += x; hn++; }
        if (id === 'head') { hx0 = Math.min(hx0, x); hx1 = Math.max(hx1, x); hy0 = Math.min(hy0, y); hy1 = Math.max(hy1, y); } }
      const cx = (hx0 + hx1) / 2;
      // (hair = nape hair, rows 12+ of the head, not the hairFront cap, which covers the front half by design) quarters of the head width: FRONT = the quarter on the hand's side, BACK = the opposite quarter; skin and hair texels in each
      const wq = (hx1 - hx0 + 1) / 4, dir = Math.sign(hx / hn - cx), cnt = { fs: 0, bs: 0, fh: 0, bh: 0 };
      for (let i = 0; i < fr.code.length; i++) { const c = fr.code[i]; if (c < 0) continue; const id = bx[fr.part[i]]?.id, x = i % L.FW, y = (i / L.FW) | 0; if (y < hy0 || y > hy1 || (id !== 'head' && id !== 'hairFront' && id !== 'hairBackGen')) continue;
        const d = (x + 0.5 - cx) * dir, g = c >> 8, front = d > wq, back = d < -wq;   // d > 0: toward the hand
        if (g === 1 && c !== 0) { sx += x; sn++; if (front) cnt.fs++; if (back) cnt.bs++; } if (g === 2 && id !== 'hairFront' && y >= hy0 + (label !== 'generated' ? 12 : 0)) { rx += x; rn++; if (front) cnt.fh++; if (back) cnt.bh++; } }
      const hand = hx / hn - cx, skin = sx / sn - cx, hair = rn ? rx / rn - cx : 0;
      const ok = cnt.fs > cnt.bs && cnt.bh > cnt.fh;
      console.log('  skin front/back ' + cnt.fs + '/' + cnt.bs + ', hair front/back ' + cnt.fh + '/' + cnt.bh);
      allPass = allPass && ok;
      console.log(`${ok ? 'PASS' : 'FAIL'} ${label} yaw ${yaw}: hand ${hand.toFixed(1)} skin mean ${skin.toFixed(1)} hair mean ${hair.toFixed(1)} (x rel head centre)`);
    }
  }
  if (process.env.ASCII) { const dd = { head: drawn.head }; const bb = L.buildBoxes(body, parts, { ...layers, drawn }); for (const yaw of [90, 270]) { const fr = L.newFrame(); L.renderFrame(bb, L.anglesAt(L.MOVES.curl, TT), yaw, { outline: true, inner: true }, shade, rowOf, fr); console.log("yaw", yaw); for (let y = 4; y < 40; y++) { let s = ""; for (let x = 60; x < 125; x++) { const c = fr.code[y * L.FW + x]; s += c < 0 ? "." : c === 0 ? "#" : "0123456789"[c >> 8] ; } console.log(s); } } }
  console.log(allPass ? 'HEAD SIDE TEST: PASS' : 'HEAD SIDE TEST: FAIL');
  // 0 degrees dump (for before/after byte comparison), drawn head
  const f0 = L.newFrame(), bd = L.buildBoxes(body, parts, { ...layers, drawn });
  for (const [n, bb] of [['drawn', bd], ['block', L.buildBoxes(body, parts, { ...layers, drawn: drawnBlock })], ['gen', boxes], ['B', L.buildBoxes(body, parts, { ...layers, drawn: drawnB })], ['C', L.buildBoxes(body, parts, { ...layers, drawn: drawnC })]]) { L.renderFrame(bb, L.anglesAt(L.MOVES.curl, TT), 0, { outline: true, inner: true }, shade, rowOf, f0); if (process.env.DUMP0) fs.writeFileSync(process.env.DUMP0 + '_' + n + '.bin', Buffer.from(f0.code.buffer)); }
  // ---------- CARVE check (R3): between the views, no head texel may lie outside the side picture's silhouette at its row; flat planks show as long straight edges ----------
  {
    const say = (ok, msg) => { console.log((ok ? 'PASS ' : 'FAIL ') + msg); return ok; };
    const noCarve = loadHead('B'); noCarve.head.carve = false;
    const yawsC = [30, 45, 60, 120, 135, 150], pa = L.pose; let carveOk = true;
    for (const [label, dd, must] of [['A', drawn, true], ['B', drawnB, true], ['C', drawnC, true], ['B carve OFF (for comparison)', noCarve, false]]) {
      const bx = L.buildBoxes(body, parts, { ...layers, drawn: dd }), hi = bx.findIndex((b) => b.id === 'head'), hb = bx[hi], sd = hb.side;
      for (const yaw of yawsC) {
        const fr = L.newFrame(), ang = L.anglesAt(L.MOVES.curl, TT); L.renderFrame(bx, ang, yaw, { outline: true, inner: true }, shade, rowOf, fr);
        const m = L.pose(bx, ang, yaw)[hi], r = m.r, t = m.t; let out = 0, n = 0; const x0 = {}, x1 = {};
        for (let i = 0; i < fr.code.length; i++) {
          const id = bx[fr.part[i]]?.id; if (fr.code[i] < 0 || (id !== 'head' && id !== 'hairFront' && id !== 'hairBackGen')) continue;
          const px = i % L.FW, py = (i / L.FW) | 0;
          if (id === 'head') {   // the ray point of this pixel in the head box (orthographic, as the page)
            const qx = px + 0.5 - t[0], qy = py + 0.5 - t[1], qz = 500 - t[2], s = fr.depth[i];
            const ox = r[0] * qx + r[3] * qy + r[6] * qz, oy = r[1] * qx + r[4] * qy + r[7] * qz, oz = r[2] * qx + r[5] * qy + r[8] * qz;
            const iy = Math.floor(oy - r[7] * s), u = Math.min(hb.depth - 1, Math.max(0, Math.floor(oz - r[8] * s - hb.z0))); n++;
            if (sd.a[Math.min(sd.h - 1, Math.max(0, iy - hb.y0)) * sd.w + u] < 0) out++;
          }
          x0[py] = Math.min(x0[py] ?? 1e9, px); x1[py] = Math.max(x1[py] ?? -1e9, px);
        }
        const rows = Object.keys(x0).map(Number).sort((a, b) => a - b);
        const run = (arr) => { let best = 1, k = 1; for (let j = 1; j < rows.length; j++) { k = arr[rows[j]] === arr[rows[j - 1]] ? k + 1 : 1; best = Math.max(best, k); } return best; };
        const ok = !must || out === 0; carveOk = carveOk && ok;
        say(ok, 'carve ' + label + ' yaw ' + yaw + ': ' + out + ' of ' + n + ' head texels outside the side silhouette; longest straight vertical edge: left ' + run(x0) + ' rows, right ' + run(x1) + ' rows');
        if (process.env.WIDTHS || yaw === 45 || yaw === 135) console.log('   width per row (head+hair, y ' + rows[0] + '..' + rows[rows.length - 1] + '): ' + rows.map((y) => x1[y] - x0[y] + 1).join(' '));
      }
    }
    console.log(carveOk ? 'CARVE TEST: PASS' : 'CARVE TEST: FAIL');
  }
    // ---------- ROUGH TEST (FIX-1c): the carved drawn heads A, B, C between the views. M04, crop hair, curl at 0.5 ----------
  {
    const say = (ok, msg) => { console.log((ok ? 'PASS ' : 'FAIL ') + msg); return ok; };
    const FW = L.FW, FH = L.FH, ang = L.anglesAt(L.MOVES.curl, TT); let roughOk = true;
    for (const [label, dd] of [['A', drawn], ['B', drawnB], ['C', drawnC]]) {
      const bx = L.buildBoxes(body, parts, { ...layers, drawn: dd }), isHead = bx.map((b) => b.id === 'head' || b.id === 'hairFront'), isHF = bx.map((b) => b.id === 'hairFront'), hb = bx.find((b) => b.id === 'head'), sd = hb.side;
      const shot = (yaw) => { const fr = L.newFrame(); L.renderFrame(bx, ang, yaw, { outline: true, inner: true }, shade, rowOf, fr); return fr; };
      const H = (fr, i) => fr.code[i] >= 0 && fr.part[i] >= 0 && isHead[fr.part[i]];
      // one frame: ink INSIDE the head (not within 1 px of its edge): how many, the longest run across and down; rows where the head is split by empty pixels (a flap or a hole); hairFront pixels
      const measure = (fr) => {
        const inside = new Uint8Array(FW * FH); let ink = 0, runH = 0, runV = 0, split = 0, hf = 0;
        for (let y = 1; y < FH - 1; y++) for (let x = 1; x < FW - 1; x++) { const i = y * FW + x; if (!H(fr, i)) continue; if (isHF[fr.part[i]]) hf++; if (fr.code[i] !== 0) continue;
          let edge = false; for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) if (!H(fr, i + dy * FW + dx)) edge = true; if (!edge) { ink++; inside[i] = 1; } }
        for (let y = 0; y < FH; y++) { let k = 0; for (let x = 0; x < FW; x++) { k = inside[y * FW + x] ? k + 1 : 0; if (k > runH) runH = k; } }
        for (let x = 0; x < FW; x++) { let k = 0; for (let y = 0; y < FH; y++) { k = inside[y * FW + x] ? k + 1 : 0; if (k > runV) runV = k; } }
        for (let y = 0; y < FH; y++) { let a = -1, e = -1; for (let x = 0; x < FW; x++) if (H(fr, y * FW + x)) { if (a < 0) a = x; e = x; } for (let x = a; a >= 0 && x <= e; x++) if (fr.code[y * FW + x] < 0) { split++; break; } }
        return { ink, runH, runV, split, hf };
      };
      // 1. at 90 and 270 the head IS the drawn side picture, texel for texel (rows 0..26, above the shoulders; 270 mirrored; one column of empty on each side)
      for (const yaw of [90, 270]) { const fr = shot(yaw); let best = 1e9;
        for (let X = hb.x0 - 4; X < hb.x0 + 12; X++) { let d = 0; for (let y = 0; y < 27; y++) for (let u = -1; u <= sd.w; u++) { const want = u < 0 || u >= sd.w ? -1 : sd.a[y * sd.w + (yaw === 90 ? u : sd.w - 1 - u)]; if (want !== fr.code[(hb.y0 + y) * FW + X + u]) d++; } best = Math.min(best, d); }
        roughOk = say(best === 0, 'rough ' + label + ' yaw ' + yaw + ': ' + best + ' texels differ from the drawn side picture') && roughOk; }
      // 2. every 15 degrees (not 0 / 180): no more ink inside the head than the drawn side picture has (its lines, counted at 270), no run of it longer than 5, no split row, no hairFront pixel left (crop hair lies inside the head shape)
      const cap = measure(shot(270)).ink; let worst = { ink: 0, runH: 0, runV: 0, split: 0, hf: 0 }, bad = [];
      for (let yaw = 15; yaw < 360; yaw += 15) { if (yaw % 180 === 0) continue; const m = measure(shot(yaw)); for (const k in worst) worst[k] = Math.max(worst[k], m[k]); if (m.ink > cap || m.runH > 5 || m.runV > 5 || m.split || m.hf) bad.push(yaw); }
      roughOk = say(!bad.length, 'rough ' + label + ' 15..345: ink inside the head at most ' + worst.ink + ' (limit ' + cap + '), longest run ' + worst.runH + ' across / ' + worst.runV + ' down (limit 5), split rows ' + worst.split + ', hairFront pixels ' + worst.hf + (bad.length ? ' | bad angles ' + bad.join(' ') : '')) && roughOk;
      // 3. no pop: from one degree to the next (1..359) less than 20 % of the head's pixels change
      let prev = shot(1), top = 0, at = 0;
      for (let yaw = 2; yaw <= 359; yaw++) { const cur = shot(yaw); let d = 0, n = 0; for (let i = 0; i < FW * FH; i++) if (H(prev, i) || H(cur, i)) { n++; if (prev.code[i] !== cur.code[i]) d++; } if (d / n > top) { top = d / n; at = yaw - 1; } prev = cur; }
      roughOk = say(top < 0.2, 'rough ' + label + ' pops: the biggest change in one degree is ' + (top * 100).toFixed(0) + ' % of the head (' + at + ' > ' + (at + 1) + '), limit 20 %') && roughOk;
    }
    console.log(roughOk ? 'ROUGH TEST: PASS' : 'ROUGH TEST: FAIL');
  }
  // ---------- STYLE checks for the drawn heads B and C ----------
  {
    const say = (ok, msg) => { console.log((ok ? 'PASS ' : 'FAIL ') + msg); return ok; };
    const faces = ['side', 'back', 'top'], headBox = L.buildBoxes(body, parts, layers).find((b) => b.id === 'head');
    for (const [n, dd] of [['B', drawnB], ['C', drawnC]]) {
      const H = dd.head;
      let groups = new Set(), ink = 0;
      for (const f of faces) for (let i = 0; i < H[f].a.length; i++) { const c = H[f].a[i]; if (c >= 0) groups.add(c >> 8); }
      say([...groups].every((g) => g <= 2), n + ': only groups 0, 1, 2 used (' + [...groups].sort() + ')');
      // every code is a real palette cell: skins fair light tan deep ebony (rows 1 + index in SKINS), 12 hair colours (rows 9 + index), group 0 row 0
      let bad = [];
      for (const f of faces) for (const c of H[f].a) { if (c < 0) continue; const g = c >> 8, col = c & 255;
        const rows = g === 0 ? [0] : g === 1 ? ['fair', 'light', 'tan', 'deep', 'ebony'].map((k) => 1 + L.SKINS.indexOf(k)) : L.HAIRC.map((k, i) => 9 + i);
        for (const r of rows) if (!pal.data[(r * pal.width + col) * 4 + 3]) bad.push(g + ':' + col + '@row' + r); }
      say(!bad.length, n + ': every code is a real palette cell for 5 skins and 12 hair colours' + (bad.length ? ' ' + [...new Set(bad)].join(',') : ''));
      // no ink texel with filled texels on all 4 sides
      let inner = [];
      for (const f of faces) { const g = H[f], at = (x, y) => (x < 0 || y < 0 || x >= g.w || y >= g.h ? -1 : g.a[y * g.w + x]);
        for (let y = 0; y < g.h; y++) for (let x = 0; x < g.w; x++) if (at(x, y) === 0 && at(x - 1, y) >= 0 && at(x + 1, y) >= 0 && at(x, y - 1) >= 0 && at(x, y + 1) >= 0) inner.push(f + '(' + x + ',' + y + ')'); }
      say(!inner.length, n + ': no ink texel inside the shape' + (inner.length ? ' ' + inner.slice(0, 6).join(' ') : ''));
      // back picture fills every texel of the front head's shape
      const bk = H.back, hb = headBox; let gaps = 0;
      for (let y = hb.y0; y < hb.y1; y++) for (let x = hb.x0; x < hb.x1; x++) if (hb.tex[y * L.FW + x] >= 0 && bk.a[(y - hb.y0) * bk.w + (bk.w - 1 - (x - hb.x0))] < 0) gaps++;
      say(gaps === 0, n + ': back picture has no empty texel inside the front head shape (' + gaps + ' gaps)');
      // visor rows 11..15 in side and back: every filled texel of those rows is group 0, and the row is not empty
      let vok = true;
      for (const f of ['side', 'back']) for (let y = 11; y <= 15; y++) { let k = 0; for (let x = 0; x < H[f].w; x++) { const c = H[f].a[y * H[f].w + x]; if (c >= 0) { k++; if (c >> 8 !== 0) vok = false; } } if (!k) vok = false; }
      say(vok, n + ': visor on rows 11..15 in side and back');
      // marks: lit rim only 2:0, 1:0, 0:1
      let mk = 0, mbad = 0; for (const f of faces) for (let i = 0; i < H[f].a.length; i++) if (H[f].e[i]) { mk++; const c = H[f].a[i]; if (c !== 512 && c !== 256 && c !== 1) mbad++; }
      say(mbad === 0 && mk > 0, n + ': ' + mk + ' marked texels, all 2:0 / 1:0 / 0:1');
    }
    let same = true; for (const f of faces) for (let i = 0; i < drawnB.head[f].a.length; i++) { if ((drawnB.head[f].a[i] < 0) !== (drawnC.head[f].a[i] < 0) || drawnB.head[f].e[i] !== drawnC.head[f].e[i]) same = false; }
    say(same, 'B and C fill exactly the same texels and have the same marks');
    // coloured edge: column 0 darker than column 1 (skins), hair column 0 darker than or equal to column 1
    const lum = (r, c) => { const p = (r * pal.width + c) * 4; return pal.data[p] * 0.3 + pal.data[p + 1] * 0.59 + pal.data[p + 2] * 0.11; };
    for (const k of ['fair', 'light', 'tan', 'deep', 'ebony']) { const r = 1 + L.SKINS.indexOf(k); say(lum(r, 0) < lum(r, 1), 'edge: skin ' + k + ' column 0 darker than column 1 (' + lum(r, 0).toFixed(0) + ' < ' + lum(r, 1).toFixed(0) + ')'); }
    for (const [i, k] of L.HAIRC.entries()) { const r = 9 + i; say(lum(r, 0) <= lum(r, 1), 'edge: hair ' + k + ' column 0 darker or equal (' + lum(r, 0).toFixed(0) + ' <= ' + lum(r, 1).toFixed(0) + ')'); }
  }
}
