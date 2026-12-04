// Book colours -> PUMPLEX colours. One rule for the test page and, later, the palette
// tool (tools/art/palette_index.mjs adds palette rows). ES module: runs in the browser
// and in node. No packages.
//
// A "set" is 2-5 colours that go together (from A Dictionary of Color Combinations,
// measured from the scans). The rule keeps what makes a set work: the hue gaps,
// the light-to-dark order and the roles (one accent, quiet bases), and changes how
// loud it is. Three uses:
//   natural  skin and natural hair: only the scan correction, stays muted
//   area     area palettes: darker, leaning toward the app's violet ground
//   neon     clothes, cosmetics, badges, UI: one colour becomes neon, bases sink

export const APP = {
  ground: '#12061f', surface: '#1f0d36', ink: '#0b0414',
  neons: { pink: '#ff5fb0', lime: '#c6ff3d', orange: '#ffa033', violet: '#a77bff', sky: '#3fd2ff' },
  skin: '#d39a6a',   // the lifter's light skin base: must read on any area colour
};
const VIOLET = 265;  // hue the dark colours lean toward

/* ---------- colour maths ---------- */
export const parse = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16));
export const hex = c => '#' + c.map(v => Math.round(v).toString(16).padStart(2, '0')).join('');
export const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
export function rgb2hsl([r, g, b]) {
  r /= 255; g /= 255; b /= 255;
  const mx = Math.max(r, g, b), mn = Math.min(r, g, b); let h = 0, s = 0; const l = (mx + mn) / 2;
  if (mx !== mn) { const d = mx - mn; s = l > .5 ? d / (2 - mx - mn) : d / (mx + mn); h = mx === r ? (g - b) / d + (g < b ? 6 : 0) : mx === g ? (b - r) / d + 2 : (r - g) / d + 4; h *= 60; }
  return [h, s, l];
}
export function hsl2rgb([h, s, l]) {
  h = (((h % 360) + 360) % 360) / 360;
  if (!s) return [l, l, l].map(v => Math.round(v * 255));
  const f = (p, q, t) => { t = (t + 1) % 1; return t < 1 / 6 ? p + (q - p) * 6 * t : t < .5 ? q : t < 2 / 3 ? p + (q - p) * (2 / 3 - t) * 6 : p; };
  const q = l < .5 ? l * (1 + s) : l + s - l * s, p = 2 * l - q;
  return [f(p, q, h + 1 / 3), f(p, q, h), f(p, q, h - 1 / 3)].map(v => Math.round(v * 255));
}
export const hueGap = (a, b) => ((b - a + 540) % 360) - 180;
const toward = (h, t, amt) => { const d = hueGap(h, t); return h + Math.sign(d) * Math.min(Math.abs(d), amt); };
const lin = v => { v /= 255; return v <= .04045 ? v / 12.92 : ((v + .055) / 1.055) ** 2.4; };
export const luminance = ([r, g, b]) => .2126 * lin(r) + .7152 * lin(g) + .0722 * lin(b);
export function contrast(a, b) { const x = luminance(a), y = luminance(b); return (Math.max(x, y) + .05) / (Math.min(x, y) + .05); }
const chroma = ([, s, l]) => s * (1 - Math.abs(2 * l - 1));

/* ---------- 1. scan correction ---------- */
// The page's paper should be a neutral off-white. Its measured tint (the scan) is
// taken out of every colour on that page, channel by channel.
export function correctPaper(rgb, paper, white = 240) {
  const avg = (paper[0] + paper[1] + paper[2]) / 3;
  return rgb.map((v, k) => clamp(v * (avg / paper[k]) * (white / avg), 0, 255));
}

/* ---------- 2. the 5-tone pixel ramp (same rule as the art system) ---------- */
export function ramp(rgb) {
  const [h, s, l] = rgb2hsl(rgb);
  return [-.3, -.15, 0, .12, .22].map((d, i) => hsl2rgb([
    i === 2 ? h : toward(h, i < 2 ? 250 : 55, [24, 11, 0, 8, 16][i]),
    clamp(s + [.06, .04, 0, -.04, -.12][i], 0, 1), clamp(l + d, .05, .96)]));
}

/* raise lightness in small steps until test(colour) passes (max 0.95) */
function lift(hsl, test) {
  const c = hsl.slice(); let n = 0;
  while (!test(hsl2rgb(c)) && c[2] < .95) { c[2] = Math.min(.95, c[2] + .02); n++; }
  return [c, n > 0];
}

/* ---------- 3. refine a set for one use ---------- */
// set: array of '#rrggbb' as measured; paper: '#rrggbb' of its page.
// Returns colours (rgb), the accent index, notes, and the ramps.
export function refine(set, paper, use = 'neon') {
  const P = parse(paper), ground = parse(APP.ground);
  const fixed = set.map(h => correctPaper(parse(h), P));
  const H = fixed.map(rgb2hsl), notes = [];
  if (use === 'natural') {
    return { use, colors: fixed.map(c => c.map(Math.round)), accent: -1, notes: ['scan tint removed'], ramps: fixed.map(ramp) };
  }
  if (use === 'area') {
    // Darker and leaning toward violet, so the lifter and the neon read on top.
    const out = H.map(([h, s, l]) => [toward(h, VIOLET, Math.abs(hueGap(h, VIOLET)) * .3), s * .9, .08 + l * .5]);
    const colors = out.map(hsl2rgb);
    const low = colors.filter(c => contrast(c, parse(APP.skin)) < 2).length;
    notes.push('leaned toward violet, darkened');
    notes.push(low ? `${low} colour(s) too close to the lifter's skin: use them away from the lifter` : 'the lifter reads on every colour');
    return { use, colors, accent: -1, notes, ramps: colors.map(ramp) };
  }
  // neon
  let ai = 0; H.forEach((c, i) => { if (chroma(c) > chroma(H[ai])) ai = i; });
  let best = null;
  for (const [name, h] of Object.entries(APP.neons)) { const d = hueGap(H[ai][0], rgb2hsl(parse(h))[0]); if (!best || Math.abs(d) < Math.abs(best.d)) best = { name, d, h }; }
  const snap = Math.abs(best.d) <= 25, turn = snap ? best.d : 0;
  notes.push(snap ? `accent = app ${best.name}` : `accent is a NEW hue (${Math.round(H[ai][0])}°): decide before shipping`);
  // Keep the light-to-dark order of the quiet colours (the accent leaves the order:
  // it is the one that pops). Their lightness ranks go onto dark-world levels.
  const order = H.map((c, i) => [c[2], i]).sort((a, b) => a[0] - b[0]).map(x => x[1]);
  const quiet = order.filter(i => i !== ai);
  const levels = quiet.length === 1 ? [H[quiet[0]][2] < .5 ? .2 : .82]
    : { 2: [.16, .8], 3: [.14, .42, .82], 4: [.12, .3, .55, .84] }[quiet.length];
  const out = H.map(c => c.slice());
  quiet.forEach((i, rank) => {
    const [h, s] = H[i], l = levels[rank];
    const lean = l < .35 ? 18 : l < .6 ? 8 : 0;           // dark colours lean toward violet
    out[i] = [toward(h + turn, VIOLET, lean), clamp(s * 1.5 + .12, .2, .85), l];
  });
  out[ai] = snap ? rgb2hsl(parse(best.h)) : [H[ai][0], 1, clamp(out[ai][2], .55, .65)];
  let colors = out.map(hsl2rgb);
  // Contrast: the accent on the ground, light text on the darkest colour.
  const [acc, accMoved] = lift(out[ai], x => contrast(x, ground) >= 4.5);
  colors[ai] = hsl2rgb(acc); if (accMoved) notes.push('accent lifted for contrast');
  // A set with no dark colour sits on the app surface.
  const dark = quiet.find(i => out[i][2] < .35);
  let base;
  if (dark === undefined) { base = parse(APP.surface); notes.push('no dark colour: app surface added as base'); }
  else {
    base = colors[dark];
    const [b2, bMoved] = lift(rgb2hsl(base), x => contrast(x, ground) >= 1.15);
    if (bMoved) { colors[dark] = base = hsl2rgb(b2); notes.push('base lifted off the ground'); }
  }
  // Text colour: the set's lightest quiet colour, or the app's text if the set has none.
  let li = quiet[quiet.length - 1], text;
  if (li === undefined || li === dark || out[li][2] < .6) { li = undefined; text = parse('#f6eeff'); notes.push('no light colour: app text used'); }
  else {
    const [l2, lMoved] = lift(rgb2hsl(colors[li]), x => contrast(x, base) >= 7);
    colors[li] = text = hsl2rgb(l2); if (lMoved) notes.push('light colour lifted for text');
  }
  // Still under 7:1 (a light base, e.g. olive)? Darken the base instead.
  if (dark !== undefined && contrast(text, base) < 7) {
    const b = rgb2hsl(base);
    while (contrast(text, hsl2rgb(b)) < 7 && b[2] > .06) b[2] -= .02;
    colors[dark] = base = hsl2rgb(b); notes.push('base darkened for text');
  }
  return { use, colors, accent: ai, base, light: li, text, notes, ramps: colors.map(ramp), checks: {
    accentOnGround: +contrast(colors[ai], ground).toFixed(1),
    textOnBase: +contrast(text, base).toFixed(1),
  } };
}
