// PROTOTYPE, throwaway (ticket 12). Makes the buddy loop strips of the mockup page from the NEW boxy lifter.
// Run from the repo root:  node docs/moodboard/workout-buddy/12-scenes-loops/make.mjs
// Arms: the frames of docs/moodboard/lifter-anim/moves/. Legs: whole pixel rows moved, per leg (no leg rig).
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { png, decode } from "../../../../tools/moodboard/png.mjs";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(HERE, "../../../..");
const rd = (f) => decode(fs.readFileSync(path.join(ROOT, f)));
const LIFT = "assets/body/lifter/", MOVES = "docs/moodboard/lifter-anim/moves/";
const PAL = rd(LIFT + "palette.png");
const CW = 104, CH = 128, FW = 168, FH = 144, OX = 32, OY = 16;
const HIP = 86, KNEE = 98, MID = 52;

// palette rows: 0 fixed, 8 skins, 12 hairs, then 4 outfits x (top, bottom, shoes, trim)
const SKIN_ROW = 1 + 2, HAIR_ROW = 1 + 8 + 2, outfitRow = (g, o) => 1 + 8 + 12 + (g - 4) * 4 + o;
const colour = (g, c, outfit) => {
  const row = g === 0 ? 0 : g === 1 ? SKIN_ROW : g <= 3 ? HAIR_ROW : outfitRow(g, outfit);
  const i = (row * PAL.w + c) * 4;
  return [PAL.data[i], PAL.data[i + 1], PAL.data[i + 2], 255];
};
// one body cell of a 5 x 10 atlas -> [{x, y, g, c}]
const cellPx = (img, [cx, cy], w = CW, h = CH) => {
  const out = [];
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const i = ((cy * h + y) * img.w + cx * w + x) * 4;
    if (img.data[i + 3]) out.push({ x, y, g: img.data[i], c: img.data[i + 1] });
  }
  return out;
};

const BODIES = { M: { cell: [0, 4], name: "M04", hair: "hair_crop" }, F: { cell: [4, 9], name: "F44", hair: "hair_bun" } };
const still = rd(MOVES + "still.png");
const OUTFITS = ["scrapper", "bruiser", "paladin", "cablemancer"];
const layerImg = Object.fromEntries(OUTFITS.map((o) => [o, Object.fromEntries(["bottom", "shoes", "top"].map((p) => [p, rd(`${LIFT}outfit_${o}_${p}.png`)]))]));
const armImg = {};
const arms = (variant, f, b) => {
  const k = variant + f;
  armImg[k] ??= rd(`${MOVES}${variant}/arms_${f}.png`);
  return cellPx(armImg[k], b.cell, FW, FH);
};

// ---------- leg and pose operations on body-cell pixels ----------
// lift one leg (side -1 left, 1 right) by n art rows: 2n rows leave the leg, the foot comes up
function lift(px, side, n) {
  if (!n) return px;
  const k = 2 * n;
  return px.flatMap((q) => {
    if (q.y < HIP || (q.x < MID ? -1 : 1) !== side) return [q];
    if (q.y >= KNEE - k / 2 && q.y < KNEE + k / 2) return [];
    return [q.y >= KNEE ? { ...q, y: q.y - k } : q];
  });
}
// sit down by n art rows: both legs lose 2n rows, everything above comes down
function seat(px, n) {
  if (!n) return px;
  const k = 2 * n;
  return px.flatMap((q) => {
    if (q.y >= KNEE - k / 2 && q.y < KNEE + k / 2) return [];
    return [q.y < KNEE ? { ...q, y: q.y + k } : q];
  });
}
// spread the legs: the further under the hip, the further out
const spread = (px, s) => (s ? px.map((q) => (q.y < HIP ? q : { ...q, x: q.x + (q.x < MID ? -1 : 1) * Math.round((s * (q.y - HIP)) / (CH - HIP)) })) : px);

// ---------- one frame ----------
function frame(b, p) {
  const out = new Uint8Array(FW * FH * 4);
  const put = (x, y, g, c) => {
    if (x < 0 || y < 0 || x >= FW || y >= FH) return;
    out.set(colour(g, c, b.outfit), (y * FW + x) * 4);
  };
  const body = cellPx(still, b.cell);
  const skinAt = new Set(body.map((q) => q.y * CW + q.x));
  const layers = [body, ...["bottom", "shoes", "top"].map((n) => cellPx(layerImg[OUTFITS[b.outfit]][n], b.cell).filter((q) => skinAt.has(q.y * CW + q.x))), cellPx(rd(LIFT + b.hair + ".png"), b.cell)];
  const pose = (px) => spread(seat(lift(lift(px, -1, p.liftL || 0), 1, p.liftR || 0), p.seat || 0), p.spread || 0);
  const up = (p.seat || 0) * 2 - (p.bob || 0) * 2;            // arms and hair follow the upper body
  const armPx = [...arms(p.arm[0], p.arm[1], b).filter((q) => q.x < OX + MID), ...arms(p.arm[0], p.arm[2], b).filter((q) => q.x >= OX + MID)];
  layers.forEach((l, i) => {
    const hair = i === layers.length - 1;
    if (hair) for (const q of armPx) put(q.x, q.y + up, q.g, q.c);
    for (const q of pose(l)) put(q.x + OX, q.y + OY - (p.bob || 0) * 2, q.g, q.c);
  });
  return out;
}

const CURL = "curl_side", PRESS = "press_p3";
const f = (ms, arm, o = {}) => ({ ms, arm, ...o });
// arm = [variant, frame of the left arm, frame of the right arm]
export const LOOPS = {
  idle: [f(750, [CURL, 0, 0]), f(750, [CURL, 0, 0], { bob: 0.5 })],
  sit: [f(750, [CURL, 3, 3], { seat: 4 }), f(750, [CURL, 3, 3], { seat: 4, bob: 0.5 })],
  walk: [f(160, [CURL, 2, 0], { liftL: 2 }), f(160, [CURL, 1, 0], { bob: 1 }), f(160, [CURL, 0, 2], { liftR: 2 }), f(160, [CURL, 0, 1], { bob: 1 })],
  run: [f(110, [CURL, 5, 2], { liftL: 5 }), f(110, [CURL, 4, 4], { bob: 2, liftL: 2 }), f(110, [CURL, 2, 5], { liftR: 5 }), f(110, [CURL, 4, 4], { bob: 2, liftR: 2 })],
  cycle: [f(150, [CURL, 3, 3], { seat: 4, liftL: 4 }), f(150, [CURL, 3, 3], { seat: 4, liftL: 2, liftR: 2 }), f(150, [CURL, 3, 3], { seat: 4, liftR: 4 }), f(150, [CURL, 3, 3], { seat: 4, liftL: 2, liftR: 2 })],
  cardio: [f(220, [PRESS, 0, 0]), f(110, [PRESS, 3, 3], { bob: 2, spread: 4 }), f(220, [PRESS, 7, 7], { spread: 8 }), f(110, [PRESS, 3, 3], { bob: 2, spread: 4 })],
  climb: [f(260, [PRESS, 7, 2], { liftL: 6 }), f(200, [PRESS, 5, 4], { bob: 2 }), f(260, [PRESS, 2, 7], { liftR: 6 }), f(200, [PRESS, 4, 5], { bob: 2 })],
};

const data = {};
for (const [bk, body] of Object.entries(BODIES)) for (const [outfit, id] of OUTFITS.entries()) for (const [name, frames] of Object.entries(LOOPS)) {
  const b = { ...body, outfit };
  const imgs = frames.map((p) => frame(b, p));
  const buf = png(FW * imgs.length, FH, (x, y) => { const i = Math.floor(x / FW), o = (y * FW + (x % FW)) * 4; return imgs[i].subarray(o, o + 4); });
  data[`${bk}_${id}_${name}`] = { src: "data:image/png;base64," + buf.toString("base64"), ms: frames.map((p) => p.ms) };
}
const uri = (f, t = "image/png") => "data:" + t + ";base64," + fs.readFileSync(path.join(ROOT, f)).toString("base64");
const bg = Object.fromEntries(["riptide", "gainsgard", "rustbelt", "arcade", "frostbite"].map((a) => [a, [uri(`assets/areas/${a}/background.png`), uri(`assets/areas/${a}/floor.png`)]]));
const fonts = [["Anton", "Anton-Regular"], ["Mono", "SpaceMono-Regular"]].map(([n, f]) => `@font-face{font-family:${n};src:url(${uri(`assets/fonts/${f}.ttf`, "font/ttf")})}`).join("");
fs.writeFileSync(path.join(HERE, "loops.js"), "window.LOOPS = " + JSON.stringify(data) + ";\nwindow.BG = " + JSON.stringify(bg) + ";\ndocument.head.insertAdjacentHTML('beforeend', " + JSON.stringify("<style>" + fonts + "</style>") + ");\n");
console.log("wrote loops.js", Object.keys(data).length, "strips");
