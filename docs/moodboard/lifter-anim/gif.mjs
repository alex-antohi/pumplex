// Minimal animated GIF writer (no packages): frames [{W, H, px: RGB Uint8Array}] with the same size,
// one global palette (pixel art: well under 256 colours), LZW, looping forever.
export function gif(frames, delay) {
  const { W, H } = frames[0], index = new Map(), pal = [];
  const idx = frames.map(({ px }) => { const o = new Uint8Array(W * H);
    for (let i = 0; i < W * H; i++) { const k = (px[i * 3] << 16) | (px[i * 3 + 1] << 8) | px[i * 3 + 2];
      let n = index.get(k); if (n === undefined) { if (pal.length >= 256) throw new Error("more than 256 colours"); n = pal.length; index.set(k, n); pal.push(k); } o[i] = n; }
    return o; });
  const bytes = [], u8 = (b) => bytes.push(b & 255), u16 = (v) => { u8(v); u8(v >> 8); };
  for (const c of "GIF89a") u8(c.charCodeAt(0));
  u16(W); u16(H); u8(0xf7); u8(0); u8(0);                                   // global table of 256
  for (let i = 0; i < 256; i++) { const k = pal[i] || 0; u8(k >> 16); u8(k >> 8); u8(k); }
  u8(0x21); u8(0xff); u8(11); for (const c of "NETSCAPE2.0") u8(c.charCodeAt(0)); u8(3); u8(1); u16(0); u8(0);
  for (const f of idx) {
    u8(0x21); u8(0xf9); u8(4); u8(0); u16(delay); u8(0); u8(0);             // graphic control
    u8(0x2c); u16(0); u16(0); u16(W); u16(H); u8(0);                         // image descriptor
    u8(8); const data = lzw(f, 8);
    for (let i = 0; i < data.length; i += 255) { const n = Math.min(255, data.length - i); u8(n); for (let j = 0; j < n; j++) u8(data[i + j]); }
    u8(0);
  }
  u8(0x3b);
  return Buffer.from(bytes);
}
function lzw(px, minSize) {
  const clear = 1 << minSize, eoi = clear + 1, out = [];
  let size = minSize + 1, next = eoi + 1, dict = new Map(), acc = 0, nbits = 0;
  const emit = (code) => { acc |= code << nbits; nbits += size; while (nbits >= 8) { out.push(acc & 255); acc >>>= 8; nbits -= 8; } };
  emit(clear);
  let w = px[0];
  for (let i = 1; i < px.length; i++) {
    const k = px[i], key = w * 4096 + k, hit = dict.get(key);
    if (hit !== undefined) { w = hit; continue; }
    emit(w);
    if (next < 4096) { dict.set(key, next++); if (next > (1 << size) && size < 12) size++; }
    else { emit(clear); dict = new Map(); size = minSize + 1; next = eoi + 1; }
    w = k;
  }
  emit(w); emit(eoi);
  if (nbits > 0) out.push(acc & 255);
  return out;
}
