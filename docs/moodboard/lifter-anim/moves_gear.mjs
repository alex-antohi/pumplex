// PUMPLEX moves: the gear, drawn at the hands (never in the arm frames). Plain rectangles in the colours of press.mjs.
// drawGear(put, gear, hands, o): put(x, y, [r,g,b]); gear: "bar" | "dumbbell" (side-on) | "dumbbell_end" (end-on);
// hands: [[xl, y], [xr, y]] grip points in the same coordinates as put; o: { lag, hw (half the fist), gap (bar not drawn in the fist columns) }.
const hex = (h) => [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16));
const INK = hex("#0b0414"), BAR = { hi: hex("#c9b8e8"), base: hex("#8672a5"), sh: hex("#4b2a7a") };
const PLATE = { hi: hex("#724eb2"), base: hex("#2a1148"), sh: hex("#1f0d36"), rim: hex("#a77bff") };
export function drawGear(put, gear, hands, o = {}) {
  const xl = Math.round(hands[0][0]), xr = Math.round(hands[1][0]), by = Math.round(hands[0][1]), hw = Math.round(o.hw ?? 7), py = by + (o.lag ? 1 : 0);   // whole pixels only: a half pixel from a fist of even width used to make put() write nowhere (cause of the missing, ghostly gear)
  if (gear === "bar") {
    const x0 = xl - 22, x1 = xr + 22, inFist = (x) => o.gap && (Math.abs(x - xl) <= hw || Math.abs(x - xr) <= hw);
    for (let x = x0 - 1; x <= x1 + 1; x++) { if (inFist(x)) continue; const e = x < x0 || x > x1;
      put(x, by - 2, INK); if (!e) { put(x, by - 1, BAR.hi); put(x, by, BAR.base); put(x, by + 1, BAR.base); put(x, by + 2, BAR.sh); } else { for (let y = by - 1; y <= by + 2; y++) put(x, y, INK); } put(x, by + 3, INK); }
    const box = (xa, w, h, plate) => { const ya = py - (h >> 1);
      for (let y = ya; y < ya + h; y++) for (let x = xa; x < xa + w; x++) { const ed = x === xa || x === xa + w - 1 || y === ya || y === ya + h - 1;
        put(x, y, ed ? INK : plate ? (y === ya + 1 ? PLATE.rim : x === xa + 1 ? PLATE.hi : x === xa + w - 2 || y === ya + h - 2 ? PLATE.sh : PLATE.base) : x === xa + 1 ? BAR.hi : x === xa + w - 2 ? BAR.sh : BAR.base); } };
    box(xl - 11, 4, 11, false); box(xl - 20, 10, 42, true); box(xr + 8, 4, 11, false); box(xr + 11, 10, 42, true);
  } else if (gear === "dumbbell") {                        // two heads 6 x 10 each side of the fist, centred on the grip row
    for (const [hx, s] of [[xl, -1], [xr, -1]]) for (const side of [-1, 1]) { const xa = side < 0 ? hx - hw - 6 : hx + hw + 1;
      for (let y = by - 5; y < by + 5; y++) for (let x = xa; x < xa + 6; x++) { const ed = x === xa || x === xa + 5 || y === by - 5 || y === by + 4;
        put(x, y, ed ? INK : y === by - 4 ? PLATE.rim : x === xa + 1 ? PLATE.hi : x === xa + 4 || y === by + 3 ? PLATE.sh : PLATE.base); } void s; }
  } else if (gear === "dumbbell_end") {                    // one 10 x 10 head, corners cut 2 px, centred on the grip point
    for (const hx of [xl, xr]) for (let y = by - 5; y < by + 5; y++) for (let x = hx - 5; x < hx + 5; x++) { const u = x - (hx - 5), v = y - (by - 5);
      if ((u < 2 || u > 7) && (v < 2 || v > 7) && Math.min(u, 9 - u) + Math.min(v, 9 - v) < 2) continue;
      const ed = u === 0 || u === 9 || v === 0 || v === 9 || Math.min(u, 9 - u) + Math.min(v, 9 - v) === 2 && (u < 2 || u > 7) && (v < 2 || v > 7);
      put(x, y, ed ? INK : v === 1 ? PLATE.rim : u === 1 ? PLATE.hi : u === 8 || v === 8 ? PLATE.sh : PLATE.base); }
  }
}
