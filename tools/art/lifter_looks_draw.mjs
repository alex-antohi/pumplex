// PUMPLEX lifter looks: the drawing rules, shared by the moodboard page
// (docs/moodboard/lifter-looks/index.html) and the export tool (tools/art/lifter_looks.mjs),
// so the app ships exactly what the page shows. ES module, no packages, no DOM.
// Coordinates: one body cell of the 2x index atlas (CW x CH). A look returns a Map
// pixelKey (y*CW + x, y may be negative: above the cell) -> {t: hair tone 0-3} | {ink:1}
// | {col:[r,g,b]} | {mix:[tone, weight]} (hair tone over the skin, stubble), with
// behind:true for the layer behind the body.
const CW = 104, CH = 128, PAD = 12;          // PAD: room above the head for tall styles
const COL = {"A":{"skin":{"porcelain":"#edd4c3","fair":"#e7c79a","tan":"#be7a5a","olive":"#bb9759","brown":"#65412f","ebony":"#3c281d"},"hair":{"black":"#302c32","darkbrown":"#523521","auburn":"#9f321d","ginger":"#c4622a","platinum":"#eadfb2","silver":"#b3b8c6"},"neon":["#ff321a","#576aff","#4dffb5","#f133ff"]},"B":{"skin":{"porcelain":"#f5d8c2","fair":"#e9be98","tan":"#b67a4c","olive":"#a8865a","brown":"#70462f","ebony":"#4b2e24"},"hair":{"black":"#2e2638","darkbrown":"#4a2c22","auburn":"#8e3b2a","ginger":"#c8582c","platinum":"#f0e6c8","silver":"#b4b0c8"},"neon":["#ff5fb0","#a77bff","#3fd2ff","#c6ff3d"]}};
COL.A.hair = COL.B.hair; COL.A.neon = COL.B.neon;   // owner's pick: first-pick hair colours
COL.B.skin = COL.A.skin;                             // owner's pick: book skins
const NEON_NAMES = {A:["pink","violet","sky","lime"], B:["pink","violet","sky","lime"]};
const SKINS = ["porcelain","fair","light","tan","olive","deep","brown","ebony"];
const HAIRS = ["black","darkbrown","brown","auburn","ginger","blonde","platinum","silver","neon1","neon2","neon3","neon4"];
const STYLES = ["buzz","crop","mohawk","spikes","afro","long","bun","pigtails"];
const FACIAL = ["none","stubble","moustache","goatee","full","long"];
const BODIES = [[0,2],[1,2],[2,2],[3,2],[4,2],[0,7],[1,7],[2,7],[3,7],[4,7]];
const INK = [11,4,20];

/* ---------- colour ---------- */
const parse = h => [1,3,5].map(i=>parseInt(h.slice(i,i+2),16));
const clamp=(v,a,b)=>Math.max(a,Math.min(b,v));
function rgb2hsl([r,g,b]){r/=255;g/=255;b/=255;const mx=Math.max(r,g,b),mn=Math.min(r,g,b);let h=0,s=0,l=(mx+mn)/2;if(mx!==mn){const d=mx-mn;s=l>.5?d/(2-mx-mn):d/(mx+mn);h=mx===r?(g-b)/d+(g<b?6:0):mx===g?(b-r)/d+2:(r-g)/d+4;h*=60}return[h,s,l]}
function hsl2rgb([h,s,l]){h=(((h%360)+360)%360)/360;if(!s)return[l,l,l].map(v=>Math.round(v*255));const f=(p,q,t)=>{t=(t+1)%1;return t<1/6?p+(q-p)*6*t:t<.5?q:t<2/3?p+(q-p)*(2/3-t)*6:p};const q=l<.5?l*(1+s):l+s-l*s,p=2*l-q;return[f(p,q,h+1/3),f(p,q,h),f(p,q,h-1/3)].map(v=>Math.round(v*255))}
const toward=(h,t,a)=>{const d=((t-h+540)%360)-180;return h+Math.sign(d)*Math.min(Math.abs(d),a)};
// Same 5-tone ramp rule as the art system and neon-rule.mjs
function ramp(hex){const [h,s,l]=rgb2hsl(parse(hex));return [-.3,-.15,0,.12,.22].map((d,i)=>hsl2rgb([i===2?h:toward(h,i<2?250:55,[24,11,0,8,16][i]),clamp(s+[.06,.04,0,-.04,-.12][i],0,1),clamp(l+d,.05,.96)]))}

/* ---------- the app's index files ---------- */
let BODY, BEARD, PAL, SRC = null;
/** Give the module the app's index files (decoded RGBA: {width, height, data}).
 *  hairSource (optional {body, beard, pal}): the atlas whose DRAWN hair the cut-out styles (crop, sweep) copy; the default is the
 *  same atlas. The generated bodies (assets/body/parts/) are bald, so tools/art/lifter_looks.mjs gives assets/body/index/ here. */
export function init(body, beard, pal, hairSource){ BODY = body; BEARD = beard; PAL = pal; SRC = hairSource || null; for (const k in CELLS) delete CELLS[k]; for (const k in SCELLS) delete SCELLS[k]; }
export const pal = () => PAL;
const palRow = r => { const out=[]; for (let x=0;x<PAL.width;x++){ const i=(r*PAL.width+x)*4; if (PAL.data[i+3]) out.push([PAL.data[i],PAL.data[i+1],PAL.data[i+2]]); } return out; };

// Skin and hair ramps per version: today's colours are the app's own palette rows.
function skinRamp(v, id){ if (id==="light") return palRow(1); if (id==="deep") return palRow(2); return ramp(COL[v].skin[id]); }
function hairRamp(v, id){            // 4 hair tones
  if (id==="brown") return palRow(3); if (id==="blonde") return palRow(4);
  const hex = id.startsWith("neon") ? COL[v].neon[+id.slice(4)-1] : COL[v].hair[id];
  const r = ramp(hex); return [r[0], r[1], r[2], r[4]];
}
const hairHex = (v,id) => id==="brown" ? "#5a3424" : id==="blonde" ? "#d9a93e" : id.startsWith("neon") ? COL[v].neon[+id.slice(4)-1] : COL[v].hair[id];
const skinHex = (v,id) => id==="light" ? "#d39a6a" : id==="deep" ? "#8a5534" : COL[v].skin[id];
const hairName = (v,id) => id.startsWith("neon") ? NEON_NAMES[v][+id.slice(4)-1] : id==="darkbrown" ? "dark brown" : id;

/* ---------- one body cell: index pixels + head geometry ---------- */
const CELLS = {}, SCELLS = {};
// The mouth: the dark mouth colour of the male face, or the lips (#A83C66, fixed colour, 4 x 2 px) of the female face of lifter_heads.mjs.
const MOUTH = ["#2a0e1f", "#a83c66"];
function cell(pos){ return build(pos, BODY, BEARD, PAL, CELLS); }
// a cell of the hair source (see init): the drawn hair that crop and sweep copy
function srcCell(pos){ return SRC ? build(pos, SRC.body, SRC.beard, SRC.pal, SCELLS) : cell(pos); }
function build([cx,cy], BODY, BEARD, PAL, CELLS){
  const key = cx+","+cy; if (CELLS[key]) return CELLS[key];
  const g = new Int16Array(CW*CH).fill(-1), c = new Uint8Array(CW*CH), beard = new Int8Array(CW*CH).fill(-1);
  for (let y=0;y<CH;y++) for (let x=0;x<CW;x++){
    const i = ((cy*CH+y)*BODY.width + cx*CW + x)*4, k = y*CW+x;
    if (BODY.data[i+3]) { g[k] = BODY.data[i]; c[k] = BODY.data[i+1]; }
    if (BEARD.data[i+3]) beard[k] = BEARD.data[i+1];
  }
  const fixedHex = k => { const q = c[k]*4; return "#"+[0,1,2].map(j=>PAL.data[q+j].toString(16).padStart(2,"0")).join(""); };
  const at = (x,y) => g[y*CW+x];
  let top = CH; for (let k=0;k<CW*CH;k++) if (g[k]>=0){ top = Math.floor(k/CW); break; }
  // face centre from the two pink visor ends; head left edge = first pixel on the visor row
  let px0=CW, px1=-1, vy=-1;
  for (let y=top+8;y<top+18;y++) for (let x=0;x<CW;x++){ const k=y*CW+x; if (g[k]===0 && fixedHex(k)==="#ff5fb0"){ px0=Math.min(px0,x); px1=Math.max(px1,x); vy=y; } }
  const cxm = (px0+px1)/2;
  let L=0; for (let x=0;x<CW;x++) if (at(x,vy)>=0){ L=x; break; }
  const R = Math.round(2*cxm - L);
  // my = the mouth's row (the lowest row of the dark mouth pixels; for the lips, which are two rows high, their upper row: that is
  // the row the male mouth has, so moustache, goatee and stubble sit on the same rows); mx0 / mx1 = the mouth's / the lips' ends
  let my=-1, mx0=CW, mx1=-1, lipY=-1, lipY2=-1;
  for (let y=vy;y<vy+16;y++) for (let x=L;x<=R;x++){ const k=y*CW+x; if (g[k]!==0) continue; const h=fixedHex(k);
    if (h===MOUTH[0]){ my=y; mx0=Math.min(mx0,x); mx1=Math.max(mx1,x); }
    else if (h===MOUTH[1]){ if (lipY<0) lipY=y; lipY2=y; mx0=Math.min(mx0,x); mx1=Math.max(mx1,x); } }
  let myLow = my;                                      // the mouth's lowest row (= my, except for the 2 row high lips)
  if (my<0){ my=lipY; myLow=lipY2; }
  let chin = my; for (let y=my;y<my+10;y++){ let l=-1; for (let x=0;x<CW;x++) if (at(x,y)>=0){ l=x; break; } if (l>=0 && l<=L+1) chin=y; }
  // BALD base: hair becomes the mirrored face, or scalp where the mirror is hair too, or nothing outside the head
  const bg = g.slice(), bc = c.slice();
  for (let y=0;y<CH;y++) for (let x=0;x<CW;x++){
    const k=y*CW+x; if (g[k]!==2) continue;
    const m = Math.round(2*cxm - x), mk = y*CW+m;
    if (x>R || x<L || m<0 || m>=CW || g[mk]<0){ bg[k]=-1; continue; }
    if (g[mk]!==2){ bg[k]=g[mk]; bc[k]=c[mk]; continue; }
    bg[k]=1; bc[k]=[1,2,3,4][c[k]];                       // scalp: hair tone -> skin tone
  }
  // ...and the hair's outline outside the head goes with the hair (a fixed-ink pixel touching removed hair)
  const gone = k => g[k]===2 && bg[k]===-1;
  for (let y=0;y<CH;y++) for (let x=0;x<CW;x++){
    const k=y*CW+x; if (g[k]!==0 || (x>=L && x<=R)) continue;
    if ([1,-1,CW,-CW].some(d => gone(k+d))) bg[k]=-1;
  }
  return CELLS[key] = {g, c, bg, bc, beard, top, L, R, cx:cxm, hw:(R-L)/2, my, myLow, mx0, mx1, chin, vy};
}

/* ---------- styles: each returns a Map pixelKey -> {t: tone 0-3} or {ink:1} ---------- */
// Shapes are masks; one rule shades and outlines them.
function shadeMask(C, inMask, base, out, strands=false){   // strands: vertical hair lines instead of dots
  const has = (x,y) => inMask(x,y);
  for (let y=-PAD;y<CH;y++) for (let x=0;x<CW;x++){
    if (!has(x,y)) continue;
    const u = x - C.cx; let t;
    if (!has(x,y-1) && u < C.hw*0.4) t = 3;
    else if (!has(x+1,y) || !has(x,y+1)) t = 0;
    else if (!has(x-1,y)) t = 1;
    else t = strands ? ((x % 3 === 0) ? 1 : 2) : ((x*3 + (y>>1)) % 5 === 0) ? 1 : 2;
    out.set(y*CW+x, {t});
  }
  // ink only where the shape meets the background
  for (const k of [...out.keys()]){
    const x = ((k % CW) + CW) % CW, y = Math.floor(k / CW);
    for (const [dx,dy] of [[1,0],[-1,0],[0,1],[0,-1]]){
      const X=x+dx, Y=y+dy, K=Y*CW+X; if (X<0||X>=CW||out.has(K)||has(X,Y)) continue;
      const bgPix = Y>=0 && Y<CH ? base[K] : -1;
      if (bgPix < 0) out.set(K, {ink:1});
    }
  }
  return out;
}
function cutOut(C, src, isHair){             // today's drawn hair, fitted to this head's width
  const out = new Map();
  const mapX = xt => { const dl = xt - C.L, dr = C.R - xt;
    if (dl <= dr) return Math.min(src.L + dl, Math.floor(src.cx)); return Math.max(src.R - dr, Math.ceil(src.cx)); };
  // The female head is the male head with 2 rows taken out of the top half (lifter_heads.mjs SHORT: source rows 10-11 are deleted,
  // rows above move down 2, rows from 12 stay): the hair copies the same rows, so its top follows the lower head top.
  const shift = C.top - src.top;
  for (let yt=0;yt<CH;yt++) for (let xt=Math.max(0,C.L-12); xt<=Math.min(CW-1,C.R+12); xt++){
    const y = yt >= 12 ? yt : yt - shift; if (y < 0) continue;
    const xs = mapX(xt); if (xs<0||xs>=CW) continue; const k = y*CW+xs;
    if (src.g[k]===2) out.set(yt*CW+xt, {t: src.c[k]});
    // the hair's own outline only: ink outside the head that touches hair (not the body's ink)
    else if (src.g[k]===0 && (xs > src.R || xs < src.L) && y > src.top && y <= src.chin &&
      [1,-1,CW,-CW].some(d => src.g[k+d]===2)) out.set(yt*CW+xt, {ink:1});
  }
  return out;
}
// Clump painter (pixel-art rules: big clumps not strands, light from the top left, few tones,
// 1 px ink only against the background, a dark edge where the shape sits on the body).
function paint(C, has, toneAt, base, out = new Map(), softBelow = false){   // softBelow: hair over skin gets a mid edge, not black
  for (let y=-PAD;y<CH;y++) for (let x=0;x<CW;x++){
    if (!has(x,y)) continue;
    let t = toneAt(x,y);
    const onBody = (X,Y) => !has(X,Y) && Y>=0 && Y<CH && base[Y*CW+X] >= 0;
    if (softBelow && onBody(x,y+1) && !onBody(x+1,y)) t = Math.min(t,1);   // hairline over the forehead
    else if (onBody(x+1,y) || onBody(x,y+1)) t = 0;            // shadow side meets the body
    else if (onBody(x-1,y) || onBody(x,y-1)) t = Math.min(t,1);
    out.set(y*CW+x, {t});
  }
  for (const k of [...out.keys()]){
    const x=((k%CW)+CW)%CW, y=Math.floor(k/CW);
    for (const [dx,dy] of [[1,0],[-1,0],[0,1],[0,-1]]){
      const X=x+dx, Y=y+dy, K=Y*CW+X; if (X<0||X>=CW||out.has(K)||has(X,Y)) continue;
      if (!(Y>=0 && Y<CH && base[K]>=0)) out.set(K,{ink:1});
    }
  }
  return out;
}
// BUZZ: a dense cap that follows the skull, a straight hairline with recessed temples and short
// sideburns; one soft highlight top-left, the right side in shadow. No dots.
function buzz(C, out = new Map(), v1 = 7){
  const has = (x,y) => { if (y<0||y>=CH) return false; const v=y-C.top, a=Math.abs(x-C.cx), k=y*CW+x;
    if (C.bg[k] !== 1) return false;                                          // on scalp only
    if (v < 0) return false;
    if (v <= v1 - (a >= C.hw-3 && a < C.hw-1 ? 1 : 0)) return true;            // hairline, temples recessed
    return a >= C.hw-1 && v <= v1+4;                                          // sideburns
  };
  return paint(C, has, (x,y)=>{ const u=x-C.cx, v=y-C.top;
    if (v <= 2 && u < -1 && u > -C.hw+2) return (x+y)%3===0 ? 3 : 2;         // soft highlight
    if (u > C.hw*0.45) return 1;
    return (x*5 + y*3) % 7 === 0 ? 1 : 2; }, C.bg, out);
}
// LONG HAIR, one drawing rule with options (front view: dome on top, curtains over the shoulders,
// a dark back layer behind the body). bangs: part | blunt | side | curtain; curl: straight | wavy |
// curly; ends: points | blunt | flip.
// Chosen by the owner from six options (straight part, blunt bangs, side-swept, wavy curtain,
// curly, flipped ends): wavy with curtain bangs. The other dials stay in longHair for later rewards.
const LONG = {bangs:"curtain", curl:"wavy", ends:"points"};
function longHair(C, o){
  const hw = C.hw, cv = C.chin - C.top, curly = o.curl === "curly", wavy = o.curl === "wavy";
  const vol = curly ? 2 : wavy ? 1 : 0, CWD = 6 + vol;
  const end = cv + (o.ends === "blunt" ? 10 : 12) - (curly ? 1 : 0);
  const wave = v => wavy ? Math.round(Math.sin(v * 0.55) * 1.2) : curly ? ((v >> 1) % 2) : 0;
  const pu = -hw * 0.6;                                                    // side part position (deep)
  const hairline = u => { const a = Math.abs(u);
    if (o.bangs === "blunt") return 11 + ((Math.round(u) & 1) ? 1 : 0);    // straight fringe, tiny zigzag
    if (o.bangs === "side") return u > pu ? Math.min(13, 6 + Math.round(8 * ((u - pu) / (hw - pu)) ** 0.8)) : 6 + Math.round(2 * (pu - u) / (hw + pu));   // sweeps across, low over the right brow
    if (o.bangs === "curtain") return a < hw*0.5 ? 8 + Math.round(3 * a / (hw*0.5)) : 11 - Math.round(2 * (a - hw*0.5) / (hw*0.5));
    return 7 + Math.round(4 * Math.min(1, a / (hw - 1)) ** 1.5); };          // centre part
  const domeW = v => (v === -1 ? hw-4 : v === 0 ? hw-1.5 : v === 1 ? hw : v <= 3 ? hw+1 : hw+2) + vol
    + (curly && v >= 1 && v % 3 === 0 ? 1 : 0);                            // curly: bumpy outline
  const flip = v => o.ends === "flip" && v >= end - 2 ? v - (end - 3) : 0;
  const tipOf = (side, c) => end - (side < 0 ? [2, 0, 1] : [0, 3, 1])[c];
  const inCurtain = (x,y) => { const u=x-C.cx, a=Math.abs(u), v=y-C.top, side = u<0?-1:1;
    if (v < 8) return false;
    const inner = hw - 1, outer = hw + CWD - 1 + wave(v) + (v > cv + 2 ? 1 : 0) + flip(v);
    if (a < inner || a > outer) return false;
    if (o.ends === "blunt") return v <= end - ((x & 1) ? 0 : (curly ? 1 : 0));
    if (o.ends === "flip") return v <= end;
    const p = a - inner, c = Math.min(2, Math.floor(p / 3)), mid = inner + c*3 + 1;
    return v <= tipOf(side,c) - Math.max(0, Math.abs(a - mid) * 1.6 - 0.4); };
  const inDome = (x,y) => { const u=x-C.cx, a=Math.abs(u), v=y-C.top;
    return v >= -1 && v <= 12 && a <= domeW(v) && (v < hairline(u) || a > hw-2); };
  // curls: 4x3 cells in a brick pattern; each curl is lit on top and has a shadow under it
  const curlTex = (x,y,left) => { const row = Math.floor(y / 3), tx = (((x + (row % 2) * 2) % 4) + 4) % 4, ty = ((y % 3) + 3) % 3;
    if (ty === 0 && (tx === 1 || tx === 2)) return left || tx === 1 ? 3 : 2;
    if (ty === 2 && (tx === 1 || tx === 2)) return 1;
    if (tx === 0 && ty === 1) return 1;
    return 2; };
  const front = paint(C, (x,y) => inDome(x,y) || inCurtain(x,y), (x,y)=>{
    const u=x-C.cx, a=Math.abs(u), v=y-C.top, left = u < 0, hl = hairline(u);
    if (!inCurtain(x,y) || v < 9){                                           // dome and fringe
      if (curly && v >= 1) return curlTex(x,y,left);
      if ((o.bangs === "part" || o.bangs === "curtain") && a < 0.8 && v >= 0 && v <= 4) return 1;   // part
      if (o.bangs === "side" && Math.abs(u - pu) < 0.8 && v >= 0 && v <= 6) return 1;
      const arc = 2 + Math.round(1.6 * (a / hw) ** 2);
      if (left && v === arc && a >= 2 && a <= hw - 1) return 3;             // highlight follows the dome
      if (left && v === arc + 1 && a >= 3 && a <= hw - 3) return 3;
      if (!left && v === arc && a >= 2 && a <= hw*0.6) return 3;
      if (v >= 6 && v < hl && a <= hw - 1){                                  // strand lines in the fringe
        if (o.bangs === "blunt" && ((x % 3) + 3) % 3 === 0) return 1;
        if (o.bangs === "side" && (((x - v) % 3) + 3) % 3 === 0) return 1;
        if (o.bangs === "curtain" && (((x + (left ? v : -v)) % 3) + 3) % 3 === 0) return 1; }
      return left ? 2 : (a > hw*0.45 ? 1 : 2); }
    const p = a - (hw - 1) - Math.max(0, wave(v));                            // curtains
    if (curly) return p < 1 ? 1 : curlTex(x,y,left);
    if (Math.round(p) === 3 && v > 11) return 1;                             // line between clumps
    if (p < 1) return 1;
    if (o.ends === "flip" && v >= end - 1) return left ? 3 : 2;              // light on the flipped ends
    if (left) return (v <= 13 && p >= 1 && p <= 2) ? 3 : 2;
    return (v <= 12 && p >= 1 && p <= 2) ? 2 : 1; }, C.bg, new Map(), true);
  const hasBack = (x,y) => { const a=Math.abs(x-C.cx), v=y-C.top; return v >= 8 && v <= end - 2 && a <= hw + CWD - 1; };
  const back = paint(C, hasBack, (x,y)=> ((x + y) % 4 === 0 ? 1 : 0), C.bg);
  const m = new Map();
  for (const [k,p] of back) m.set(k, {...p, behind: true});
  for (const [k,p] of front) m.set(k, p);
  return m;
}
// BRAIDS, one rule with a layout dial. Every braid is a chain of 3-row links that lean left, then
// right (light on top of each link, shadow under it); thin braids use a 2-tone version.
const BRAID_OPTS = [
  {id:"A", name:"two braids in front", layout:"twin"},
  {id:"B", name:"one side braid",      layout:"side"},
  {id:"G", name:"two braids · side part",     layout:"twinSide"},
  {id:"H", name:"two braids · curtain bangs", layout:"twinBangs"},
  {id:"I", name:"two Dutch braids",           layout:"dutch"},
  {id:"J", name:"low braids from loose hair", layout:"twinLow"},
  {id:"K", name:"side braid · swept fringe",  layout:"sideFringe"},
  {id:"L", name:"fishtail side braid",        layout:"fishtail"},
  {id:"M", name:"bangs + braids (LPC style)", layout:"bangsBraids", link:"lumps", taper:true},
  {id:"N", name:"lumpy twin braids, tapered", layout:"twin",        link:"lumps", taper:true},
  {id:"O", name:"Dutch braids, lumps",        layout:"dutch",       link:"lumps", taper:true},
  {id:"P", name:"chevron side braid",         layout:"side",        link:"chevron", taper:true},
];
const PINK = [255,95,176];
function braidPx(x, v, c, half, v0, link = "lean"){     // a braid running down: tone at (x, v), or null
  const n = v - v0, r = ((n % 3) + 3) % 3, k = Math.floor(n / 3);
  if (link === "lumps"){                                  // rounded lumps that alternate side to side (3-strand look)
    const lc = c + (k % 2 ? 0.5 : -0.5), dx = x - lc, w = half - (r === 0 ? 0.5 : r === 2 ? 1 : 0);
    if (Math.abs(dx) > w) return null;                    // notches between lumps shape the outline
    if (r === 0 && dx < -0.5 && dx > -w + 0.5) return 3;  // sheen on top of each lump
    if (r === 2) return dx > 0 ? 0 : 1;
    return dx > w - 1 ? 1 : 2; }
  if (link === "chevron"){                                // stacked V shapes
    if (Math.abs(x - c) > half) return null;
    const q = (((n - Math.round(Math.abs(x - c))) % 3) + 3) % 3;
    return q === 0 ? 1 : q === 1 ? (x < c ? 3 : 2) : (x > c + half - 1 ? 1 : 2); }
  if (Math.abs(x - c) > half) return null;
  const lean = k % 2 ? 1 : -1, p = (x - c) * lean;
  if (half < 1.5) return r === 2 ? 1 : r === 0 ? (p < 0 ? 3 : 2) : 2;
  if (r === 2) return p > 0.5 ? 0 : 1;
  if (r === 0) return p < -0.5 ? 3 : 2;
  return p > 1 ? 1 : 2;
}
function braidHair(C, o){
  const hw = C.hw, cv = C.chin - C.top, F = new Map(), B = new Map(), ties = [];
  const at = (M, x, v, t) => { if (t != null) M.set((C.top + v) * CW + Math.round(x), t); };
  const X0 = Math.floor(C.cx - hw - 12), X1 = Math.ceil(C.cx + hw + 12);
  const dome = (partU = 0, temples = true) => {           // smooth hair on top, part at partU
    for (let v = -1; v <= 10; v++) for (let x = X0; x <= X1; x++){ const u = x - C.cx, a = Math.abs(u);
      let inside = v === -1 ? a <= hw-4 : v === 0 ? a <= hw-1 : v <= 6 ? a <= hw+1
        : temples && a >= hw-2 + (v-7)*0.5 && a <= hw+2;
      if (!inside) continue;
      let t = (v >= 4 && a > hw-1) || u > hw*0.5 ? 1 : 2;
      if (Math.abs(u - partU) < 0.6 && v <= 3) t = 0;
      else if (v === 2 && a >= 2 && a <= hw-1) t = u < 0 ? 3 : 2;
      at(F, x, v, t); } };
  const hang = (M, cAt, half, v0, v1, tie = true) => {    // one braid from v0 to v1, centre line cAt(v)
    for (let v = v0; v <= v1; v++){ const h = o.taper ? half * (1 - Math.max(0, v - (v1 - 5)) * 0.1) : half;   // narrows toward the tie
      for (let x = Math.floor(cAt(v) - half - 1); x <= Math.ceil(cAt(v) + half + 1); x++)
        at(M, x, v, braidPx(x, v, cAt(v), h, v0, o.link)); }
    if (tie){ const c = cAt(v1 + 1); ties.push([c, v1 + 1, half, M === B]);
      for (let v = v1 + 2; v <= v1 + 3; v++) for (let x = Math.round(c - 1); x <= Math.round(c + 1); x++) at(M, x, v, 2); } };
  const fringe = hl => {                                  // bangs down to hairline hl(u), with strand lines
    for (let v = 6; v <= 13; v++) for (let x = X0; x <= X1; x++){ const u = x - C.cx, a = Math.abs(u);
      if (a > hw - 1 || v >= hl(u)) continue;
      at(F, x, v, (((x + (u < 0 ? v : -v)) % 3) + 3) % 3 === 0 ? 1 : (u < 0 ? 2 : (a > hw*0.5 ? 1 : 2))); } };
  const front = (side, half, v0, end) => v => C.cx + side*(hw + 1) - side*Math.min(2, Math.max(0, v - cv)/4);
  if (o.layout === "bangsBraids"){                        // blunt bangs, braids from behind the ears over the shoulders
    dome(0, true);
    fringe(u => 11 + ((Math.round(u) & 1) ? 1 : 0));
    for (const side of [-1, 1]) hang(F, front(side), 2.5, 10, cv + 14);
  }
  if (o.layout === "twinSide"){                           // side part, thicker braids
    dome(-hw*0.4);
    for (const side of [-1, 1]) hang(F, front(side), 2.5, 9, cv + 14);
  }
  if (o.layout === "twinBangs"){                          // two braids under curtain bangs
    dome();
    fringe(u => { const a = Math.abs(u); return a < hw*0.5 ? 8 + Math.round(3 * a / (hw*0.5)) : 11 - Math.round(2 * (a - hw*0.5) / (hw*0.5)); });
    for (const side of [-1, 1]) hang(F, front(side), 2, 10, cv + 13);
  }
  if (o.layout === "dutch"){                              // braided along the scalp from the front, then over the shoulders
    dome();
    for (const side of [-1, 1]) hang(F, v => v <= 9 ? C.cx + side*(hw*0.45 + (hw*0.55 + 1) * (Math.max(0, v) / 9) ** 0.8)
      : front(side)(v), 2, 0, cv + 13);
  }
  if (o.layout === "twinLow"){                            // loose hair to the jaw, tied, then braided
    dome();
    for (let v = 7; v <= cv - 2; v++) for (let x = X0; x <= X1; x++){ const u = x - C.cx, a = Math.abs(u);
      if (a >= hw - 1 && a <= hw + 3) at(F, x, v, a < hw ? 1 : (u < 0 ? (a > hw + 2 ? 3 : 2) : 1)); }
    for (const side of [-1, 1]){ const c0 = C.cx + side*(hw + 1); ties.push([c0, cv - 1, 2, false]);
      hang(F, front(side), 2, cv, cv + 13); }
  }
  if (o.layout === "sideFringe"){                         // one braid over the right shoulder, fringe swept across from a left part
    dome(-hw*0.45, false);
    fringe(u => Math.min(12, 7 + Math.round(5 * (u + hw) / (2*hw))));
    for (let v = 5; v <= 10; v++) for (let x = C.cx; x <= X1; x++){ const a = x - C.cx; if (a >= hw-1 && a <= hw+2 - (v>8?1:0)) at(F, x, v, 1); }
    hang(F, v => C.cx + (hw + 1) - Math.min(5, Math.max(0, v - cv + 2) / 2), 2.5, 9, cv + 16);
  }
  if (o.layout === "fishtail"){                           // one fishtail braid: fine 2-row herringbone
    dome(hw*0.45, false);
    for (let v = 5; v <= 10; v++) for (let x = X0; x <= C.cx; x++){ const a = C.cx - x; if (a >= hw-1 && a <= hw+2 - (v>8?1:0)) at(F, x, v, 2); }
    const cAt = v => C.cx - (hw + 1) + Math.min(5, Math.max(0, v - cv + 2) / 2), v1 = cv + 16;
    for (let v = 9; v <= v1; v++){ const c = cAt(v), half = 2.5 - Math.max(0, v - (v1 - 6)) * 0.2;
      for (let x = Math.floor(c - 3); x <= Math.ceil(c + 3); x++){ const p = x - c; if (Math.abs(p) > half) continue;
        const r = v % 2; at(F, x, v, Math.abs(p) < 0.5 ? 1 : r ? (p < 0 ? 3 : 1) : (p < 0 ? 1 : 2)); } }   // strands cross at the centre
    ties.push([cAt(v1 + 1), v1 + 1, 1.5, false]);
    for (let v = v1 + 2; v <= v1 + 3; v++) for (let x = Math.round(cAt(v) - 1); x <= Math.round(cAt(v) + 1); x++) at(F, x, v, 2);
  }
  if (o.layout === "twin"){
    dome();
    for (const side of [-1, 1]) hang(F, v => C.cx + side*(hw + 1) - side*Math.min(2, Math.max(0, v - cv)/4), 2, 9, cv + 13);
  }
  if (o.layout === "side"){                               // all the hair swept to one thick braid over the left shoulder
    dome(hw*0.45, false);
    for (let v = 5; v <= 10; v++) for (let x = X0; x <= C.cx; x++){ const a = C.cx - x; if (a >= hw-1 && a <= hw+2 - (v>8?1:0)) at(F, x, v, 2); }
    hang(F, v => C.cx - (hw + 1) + Math.min(5, Math.max(0, v - cv + 2) / 2), 2.5, 9, cv + 16);
  }
  if (o.layout === "pigtails"){                           // tied high above the ears, braids swing out and down
    dome(0, false);
    for (const side of [-1, 1]){ const c0 = C.cx + side*(hw + 3);
      ties.push([c0, 3, 1.5]);
      hang(F, v => c0 + side*Math.min(2, (v - 4) / 5), 2, 4, cv + 6); }
  }
  if (o.layout === "box"){                                // many thin braids, also on the dome
    for (let v = -1; v <= 9; v++) for (let x = X0; x <= X1; x++){ const u = x - C.cx, a = Math.abs(u);
      const inside = v === -1 ? a <= hw-4 : v === 0 ? a <= hw-1 : v <= 6 ? a <= hw+1 : a >= hw-3 && a <= hw+2;
      if (!inside) continue;
      const k = (((x - Math.round(C.cx)) % 2) + 2) % 2;   // tracks: 1 px braid, 1 px gap
      at(F, x, v, k ? 1 : (((v % 3) + 3) % 3 === 0 ? 3 : 2)); }
    for (const side of [-1, 1]) for (const [da, len] of [[-0.5, 12], [2, 15]]){
      const c = C.cx + side*(hw + da); hang(F, () => c, 1, 8, cv + len, false); }
    for (const side of [-1, 1]) for (const da of [5]) hang(B, () => C.cx + side*(hw + da), 1, 8, cv + 11, false);
  }
  if (o.layout === "crown"){                              // a braid over the top like a headband, the rest down the back
    dome(0, true);
    for (let x = X0; x <= X1; x++){ const u = x - C.cx, a = Math.abs(u); if (a > hw + 1) continue;
      const cy = 3 + Math.round(7 * (a / (hw + 1)) ** 2);                    // follows the head's curve down to the ears
      for (let dv = -1; dv <= 1; dv++){ const link = Math.floor((u + 40) / 3), r = (((Math.round(u) + 40) % 3) + 3) % 3, lean = link % 2 ? 1 : -1;
        const t = r === 2 ? (dv*lean > 0 ? 0 : 1) : r === 0 ? (dv*lean < 0 ? 3 : 2) : (dv*lean > 0 ? 1 : 2);
        at(F, x, cy + dv, t); } }
    for (let v = 8; v <= cv + 12; v++) for (let x = X0; x <= X1; x++){ const a = Math.abs(x - C.cx);
      if (a <= hw + 5 - (v > cv + 9 ? (v - cv - 9) : 0)) at(B, x, v, ((x + v) % 4 === 0) ? 2 : 1); }
  }
  if (o.layout === "cornrows"){                           // tight braids along the scalp (skin between), two braids behind
    for (const tu of [-hw*0.55, 0, hw*0.55]) for (let v = -1; v <= 8; v++){
      const c = C.cx + tu * (1 + Math.max(0, 4 - v) * 0.04);
      for (let x = Math.floor(c - 2); x <= Math.ceil(c + 2); x++){ const a = Math.abs(x - C.cx);
        if ((v === -1 && a > hw-4) || (v === 0 && a > hw-1) || a > hw+1) continue;
        at(F, x, v, braidPx(x, v, c, 1.5, -1)); } }
    for (const side of [-1, 1]) hang(F, v => C.cx + side*(hw + 1) - side*Math.min(2, Math.max(0, v - cv)/4), 1.5, 8, cv + 12);   // over the shoulders
  }
  const paintMap = (M, soft) => paint(C, (x,y) => M.has(y*CW + x), (x,y) => M.get(y*CW + x), C.bg, new Map(), soft);
  const m = new Map();
  for (const [k,p] of paintMap(B, false)) m.set(k, {...p, behind: true});
  for (const [k,p] of paintMap(F, true)) m.set(k, p);
  for (const [c, v, half, behind] of ties) for (let x = Math.round(c - half); x <= Math.round(c + half); x++) m.set((C.top + v) * CW + x, {col: PINK, behind});
  return m;
}
// MORE FEMININE STYLES (proposals). Style names from the free LPC sprite sets (ponytail, bob/lob,
// pixie, bunches, princess, shoulder, bangs with bun); drawn with this page's own rules, not copied.
const FEM_OPTS = [
  {id:"ponytail",  name:"high ponytail"},
  {id:"bob",       name:"bob · side part"},
  {id:"lob",       name:"lob · wavy shoulder length"},
  {id:"pixie",     name:"pixie · swept fringe"},
  {id:"bunches",   name:"bunches (low pigtails)"},
  {id:"spacebuns", name:"space buns"},
  {id:"princess",  name:"princess · half up with bow"},
  {id:"sidepony",  name:"side ponytail over the shoulder"},
];
// PIGTAILS: dials for where they are tied (high / mid / low), how long (short / long), wavy, bangs
const PIG_OPTS = [
  {id:"P1", name:"high · short",  h:"high", len:"short"},
  {id:"P2", name:"high · long",   h:"high", len:"long"},
  {id:"P3", name:"mid · short",   h:"mid",  len:"short"},
  {id:"P4", name:"mid · long",    h:"mid",  len:"long"},
  {id:"P5", name:"low · short",   h:"low",  len:"short"},
  {id:"P6", name:"low · long",    h:"low",  len:"long"},
  {id:"P7", name:"high · long · wavy",  h:"high", len:"long", wavy:true},
  {id:"P8", name:"low · long · bangs",  h:"low",  len:"long", bangs:true},
].map(p => ({...p, id:"pig_"+p.id, pig:true}));
function femHair(C, o){
  const hw = C.hw, cv = C.chin - C.top, F = new Map(), B = new Map(), ties = [], bows = [];
  const at = (M, x, v, t) => { if (t != null) M.set((C.top + v) * CW + Math.round(x), t); };
  const X0 = Math.floor(C.cx - hw - 14), X1 = Math.ceil(C.cx + hw + 14);
  const each = (v0, v1, fn) => { for (let v = v0; v <= v1; v++) for (let x = X0; x <= X1; x++) fn(x, v, x - C.cx, Math.abs(x - C.cx)); };
  const dome = (partU = null, extra = 1) => each(-1, 8, (x, v, u, a) => {
    const w = (v === -1 ? hw-4 : v === 0 ? hw-1.5 : v === 1 ? hw : hw + extra);
    if (a > w || (v >= 7 && a < hw - 2)) return;
    let t = u < 0 ? 2 : (a > hw*0.45 ? 1 : 2);
    const arc = 2 + Math.round(1.6 * (a / hw) ** 2);
    if (u < 0 && v === arc && a >= 2 && a <= hw - 1) t = 3;
    if (u >= 0 && v === arc && a >= 2 && a <= hw*0.5) t = 3;
    if (partU != null && Math.abs(u - partU) < 0.6 && v <= 4) t = 1;
    at(F, x, v, t); });
  const fringe = hl => each(6, 13, (x, v, u, a) => { if (a > hw - 1 || v >= hl(u)) return;
    at(F, x, v, (((x + (u < 0 ? v : -v)) % 3) + 3) % 3 === 0 ? 1 : (u < 0 ? 2 : 1)); });
  const sides = (vEnd, w, opt = {}) => each(7, vEnd + 2, (x, v, u, a) => {    // hair falling beside the face
    const inner = opt.inner ?? hw - 1, wav = opt.wavy ? Math.round(Math.sin(v * 0.55)) : 0;
    const curl = opt.curlIn && v >= vEnd - 1 ? (v - vEnd + 2) : 0;           // bob: ends turn under
    if (a < inner - curl || a > hw + w + wav - curl) return;
    const tipCut = opt.points ? Math.max(0, Math.abs(a - (inner + (hw + w - inner)/2)) * 1.2 - 0.5) : 0;
    if (v > vEnd - tipCut) return;
    const p = a - inner;
    at(F, x, v, p < 1 ? 1 : u < 0 ? (v <= 12 && p <= 2 ? 3 : 2) : (p <= 2 && v <= 12 ? 2 : 1)); });
  const blob = (M, cx, cy, rx, ry) => each(cy - ry - 1 - C.top, cy + ry + 1 - C.top, (x, v) => {
    const dx = (x - cx) / rx, dy = (C.top + v - cy) / ry, d = dx*dx + dy*dy; if (d > 1) return;
    at(M, x, v, dx < -0.2 && dy < -0.2 ? 3 : dx > 0.35 || dy > 0.45 ? 1 : 2); });
  const tail = (M, cAt, w0, v0, v1) => { for (let v = v0; v <= v1; v++){        // a lock that hangs and ends in a point
    const t = (v - v0) / (v1 - v0), w = Math.max(0.6, w0 * (t < 0.5 ? 1 : 1 - (t - 0.5) * 1.6)), c = cAt(v);
    for (let x = Math.floor(c - w - 1); x <= Math.ceil(c + w + 1); x++){ const p = x - c; if (Math.abs(p) > w) continue;
      at(M, x, v, Math.abs(p) < 0.5 && v > v0 + 2 ? 1 : p < 0 ? (v < v0 + 4 ? 3 : 2) : 1); } } };
  if (o.id === "ponytail"){                               // slicked up, side locks, tail behind the head
    dome(null, 1); sides(14, 1, {points: true});
    blob(F, C.cx + hw*0.25, C.top - 2, 3, 2.2); ties.push([C.cx + hw*0.25, -0.2, 2]);
    tail(B, v => C.cx + hw*0.25 + Math.min(hw + 3, (v + 2) * 0.9), 3, 0, cv + 8);
  }
  if (o.id === "bob"){
    dome(-hw*0.4, 1);
    fringe(u => u > -hw*0.4 ? Math.min(11, 7 + Math.round(4 * (u + hw*0.4) / (hw*1.4))) : 7);
    sides(cv + 1, 3, {curlIn: true});
  }
  if (o.id === "lob"){
    dome(0, 2); sides(cv + 7, 4, {wavy: true, points: true});
    each(8, cv + 5, (x, v, u, a) => { if (a <= hw + 4 && a > hw - 1) at(B, x, v, 0); });
  }
  if (o.id === "pixie"){
    dome(null, 0);
    fringe(u => Math.min(11, 7 + Math.round(4 * (u + hw) / (2*hw))));
    sides(11, 0, {points: true, inner: hw - 1});
  }
  if (o.id === "bunches"){
    dome(0, 1); sides(12, 1);
    for (const side of [-1, 1]){ const c0 = C.cx + side*(hw + 2); ties.push([c0, 12, 1.5]);
      tail(F, v => c0 + side*Math.min(2, (v - 13) / 3), 2.5, 13, cv + 6); }
  }
  if (o.id === "spacebuns"){
    dome(0, 1); sides(12, 1, {points: true});
    for (const side of [-1, 1]) blob(F, C.cx + side*hw*0.6, C.top - 2, 3.6, 3);
  }
  if (o.id === "princess"){                               // curtain bangs, long sides, half pulled back with a bow
    dome(0, 2);
    fringe(u => { const a = Math.abs(u); return a < hw*0.5 ? 8 + Math.round(3 * a / (hw*0.5)) : 11 - Math.round(2 * (a - hw*0.5) / (hw*0.5)); });
    sides(cv + 12, 5, {points: true});
    each(8, cv + 10, (x, v, u, a) => { if (a <= hw + 5 && a > hw - 1) at(B, x, v, ((x + v) % 4 === 0) ? 1 : 0); });
    bows.push([C.cx, -1]);
  }
  if (o.id === "sidepony"){                               // everything swept to the left, tied, over the shoulder
    dome(hw*0.4, 1);
    each(5, 12, (x, v, u, a) => { if (u < 0 && a >= hw-1 && a <= hw+2) at(F, x, v, v < 8 ? 3 : 2); });
    ties.push([C.cx - (hw + 0.5), 12, 1.5]);
    tail(F, v => C.cx - (hw + 0.5) + Math.min(4, Math.max(0, v - 13) / 3), 3, 13, cv + 12);
  }
  if (o.id === "topbun"){                                 // swept up from every side into a round knot on top
    dome(null, 0);
    for (const sl of [-1.05, -0.45, 0.45, 1.05]) each(1, 7, (x, v, u) => {   // comb lines that lead up to the knot
      const k = (C.top + v) * CW + x; if (F.has(k) && Math.abs(u - sl * (v + 3)) < 0.5) F.set(k, 1); });
    const ky = C.top - 5;
    blob(F, C.cx, ky, 4.6, 4);
    for (const [dx, dv, t] of [[-2,-1,1],[-1,0,1],[0,0,1],[1,1,1],[2,1,1],[-1,-2,3],[0,-2,3],[2,-1,2]])  // the twist and its sheen
      at(F, C.cx + dx, ky - C.top + dv, t);
    for (const side of [-1, 1]) tail(F, v => C.cx + side*(hw - 0.5) + side*Math.max(0, v - 9) * 0.5, 0.6, 7, 11);  // wisps at the temples
  }
  const spike = (bu, bv, tu, tv, w0, back = false) => {   // base centre, tip, half-width at the base; back = the darker row behind
    const dx = tu - bu, dv = tv - bv, L2 = dx*dx + dv*dv, L = Math.sqrt(L2);
    each(Math.floor(Math.min(bv, tv)) - 1, Math.ceil(Math.max(bv, tv)) + 1, (x, v, u) => {
      const px = u - bu, pv = v - bv, t = (px*dx + pv*dv) / L2; if (t < 0 || t > 1) return;
      const sd = (px*dv - pv*dx) / L, w = w0 * (1 - t) + 0.35; if (Math.abs(sd) > w) return;
      const lx = u - (bu + dx*t);                                     // left or right of the spike's middle
      at(F, x, v, back ? (lx < 0 ? 1 : 0) : lx < -0.5 ? (lx > -1.6 && t > 0.15 ? 3 : 2) : lx < 0.5 ? 2 : 1); }); };
  if (o.id === "mohawk"){                                // a fin of clumps from the forehead up, on top of the buzz
    each(-1, 6, (x, v, u) => { if (Math.abs(u) <= 2.5) at(F, x, v, u < -0.5 ? (v <= 1 && u > -2 ? 3 : 2) : u < 0.5 ? 2 : 1); });  // the strip over the scalp
    for (const p of [[-1.5, 1, -4, -6, 2, true], [1.5, 1, 4.5, -5, 2, true],     // back clumps, darker, fanned out
                     [-0.5, 2, -2, -9, 2.4], [0.8, 1, 1.5, -11, 2.6]])            // front clumps, the tallest leaning right
      spike(...p);
  }
  if (o.id === "spiky"){                                  // bold clumps fanning out from a smooth cap
    dome(null, 1);
    const S = [                                         // uneven, swept to the right
      [-hw*0.7, 2, -hw-2, -5, 2.4, true], [-hw*0.15, 0, -hw*0.05, -8, 2.6, true], [hw*0.4, 0, hw*0.6+2, -6, 2.6, true],  // back row, darker
      [-hw+1, 5, -hw-2, 0, 2.2],                       // low over the left ear
      [-hw*0.55, 2, -hw*0.35, -6, 2.8],
      [-hw*0.05, 1, hw*0.3, -10, 3.2],                 // the tallest, leaning right
      [hw*0.45, 2, hw*0.9+2, -5, 3],
      [hw-1, 4, hw+4, 1, 2.4],                         // low, sticking out right
      [-hw*0.4, 5, -hw*0.25, 9, 1.8], [hw*0.1, 5, hw*0.35, 8, 1.6], [hw*0.6, 5, hw*0.75, 8, 1.3]];  // points onto the forehead
    for (const p of S) spike(...p);
  }
  if (o.id === "afro"){                                   // a big round cloud: scalloped outline, curl clusters inside
    const cy = 4, rx = hw + 5, ry = 12;
    each(cy - ry - 1, cy + ry + 1, (x, v, u, a) => {
      const dy = v - cy, th = Math.atan2(dy, u), e = Math.sqrt((u/rx) ** 2 + (dy/ry) ** 2);
      if (e > 0.92 + 0.08 * Math.abs(Math.cos(th * 5))) return;                 // ten rounded lobes round the edge
      if (v >= 8 && a <= hw - 1) return;                                       // the face stays clear
      let best = null;                                                         // nearest curl on a staggered grid (4 wide, 3 tall)
      for (let r = Math.floor((v + 30) / 3) - 1; r <= Math.floor((v + 30) / 3) + 1; r++){
        const pv = r * 3 - 30 + 1, off = r % 2 ? 2 : 0;
        for (const pu of [Math.floor((u - off) / 4) * 4 + off, Math.floor((u - off) / 4) * 4 + off + 4]){
          const d = (u - pu) ** 2 + ((v - pv) * 1.3) ** 2; if (!best || d < best[0]) best = [d, u - pu, v - pv]; } }
      const [, dx, dv] = best;
      let t = (dx <= -1 && dv <= -1 && dx + dv >= -3) ? 3 : (dx + dv >= 2 || dv >= 1.5) ? 1 : 2;
      const g = (u / rx) * 0.7 + (dy / ry) * 0.7;                                // light from the top left over the whole cloud
      if (g > 0.35) t = Math.max(1, t - 1); else if (g > -0.1 && t === 3) t = 2;
      at(F, x, v, t); });
  }
  if (o.pig){
    const tieV = o.h === "high" ? 0 : o.h === "mid" ? 8 : cv - 3;               // where the tie sits
    const tieA = o.h === "high" ? hw - 1 : hw + 1.5;                            // how far out from the centre
    const out = o.h === "high" ? 5 : o.h === "mid" ? 3 : 1.5;                   // how far the tail swings out
    const end = o.len === "long" ? cv + 13 : tieV + 11;
    dome(0, 1);
    if (o.bangs) fringe(u => 11 + ((Math.round(u) & 1) ? 1 : 0));
    if (o.h === "low") sides(tieV - 1, 1);                                      // hair down to the ties
    else sides(o.h === "mid" ? 9 : 12, 1, {points: true});
    for (const side of [-1, 1]){ const c0 = C.cx + side*tieA;
      if (o.h === "high") blob(F, c0 + side*0.5, C.top + tieV, 2.2, 1.8);       // gathered knot under the tie
      const t0 = o.h === "high" ? tieV + 2 : tieV + 1;                          // high: tail starts under the knot
      if (o.h === "high"){ ties.push([c0 + side*0.5, tieV + 1, 2]); ties.push([c0 + side*0.5, tieV + 2, 2]); }
      else ties.push([c0, tieV, 1.5]);
      const cAt = v => c0 + side*out*(1 - Math.exp(-(v - tieV) / 4)) + (o.wavy ? Math.round(Math.sin((v - tieV) * 0.6)) : 0);
      tail(F, cAt, o.len === "long" ? 3 : 2.6, t0 + (o.h === "high" ? 1 : 0), end); }
  }
  const paintMap = (M, soft) => paint(C, (x,y) => M.has(y*CW + x), (x,y) => M.get(y*CW + x), C.bg, new Map(), soft);
  const m = new Map();
  for (const [k,p] of paintMap(B, false)) m.set(k, {...p, behind: true});
  for (const [k,p] of paintMap(F, true)) m.set(k, p);
  for (const [c, v, half] of ties) for (let x = Math.round(c - half); x <= Math.round(c + half); x++) m.set((C.top + Math.round(v)) * CW + x, {col: PINK});
  for (const [c, v] of bows) for (const [dx, dv] of [[-3,0],[-2,-1],[-2,0],[-2,1],[-1,0],[0,0],[1,0],[2,-1],[2,0],[2,1],[3,0]])
    m.set((C.top + v + dv) * CW + Math.round(c) + dx, {col: dx === 0 ? [200,40,130] : PINK});
  return m;
}
const STYLE = {
  bald: () => new Map(),
  buzz: C => buzz(C, new Map()),
  crop: C => cutOut(C, srcCell([1,2])),
  sweep: C => cutOut(C, srcCell([1,7])),
  mohawk: C => { const m = buzz(C, new Map(), 5); for (const [k,v] of femHair(C, {id:"mohawk"})) m.set(k,v); return m; },
  spikes: C => femHair(C, {id:"spiky"}),
  afro: C => femHair(C, {id:"afro"}),
  long: C => longHair(C, LONG),
  // BUN: swept up with comb lines into a round top knot with a twist; two loose wisps at the temples.
  bun: C => femHair(C, {id:"topbun"}),
  braids: C => braidHair(C, BRAID_OPTS[0]),
};
BRAID_OPTS.forEach(o => { STYLE['braids_'+o.id] = C => braidHair(C, o); });
FEM_OPTS.forEach(o => { STYLE['fem_'+o.id] = C => femHair(C, o); });
// Chosen by the owner from eight pigtail options: tied high, long.
const PIGTAILS = PIG_OPTS.find(o => o.id === "pig_P7");
STYLE.pigtails = C => femHair(C, PIGTAILS);
const FACE = {
  none: () => new Map(),
  // STUBBLE: a shadow, not dots: the skin under the beard area is tinted toward the hair colour,
  // stronger on the chin and the shadow side, thinner up the cheeks; a few sparse hairs on the chin.
  stubble: C => { const m=new Map(); for (let k=0;k<CW*CH;k++){ if (C.beard[k]<0) continue;
      const x=k%CW, y=Math.floor(k/CW); if (y===C.my && x>=C.mx0 && x<=C.mx1) continue;
      const low = y >= C.my, right = x > C.cx;
      const w = (low ? .42 : .26) + (right ? .08 : 0);
      if (low && (x*2 + y*3) % 7 === 0) m.set(k,{t:0}); else m.set(k,{mix:[0, w]}); }
    return m; },
  moustache: C => moustache(C, new Map()),
  // GOATEE: moustache, thin lines round the mouth corners, a chin patch from under the lip that narrows
  // to a short point two rows below the chin (the beard's lowest row; C.chin sits too low, so it is not used).
  goatee: C => { const m = moustache(C, new Map());
    let yb = -1; for (let k=0;k<CW*CH;k++) if (C.beard[k]>=0) yb = Math.max(yb, Math.floor(k/CW));
    const cx = (C.mx0 + C.mx1)/2, w0 = (C.mx1 - C.mx0)/2;
    for (const x of [C.mx0-1, C.mx1+1]) m.set((C.myLow+2)*CW+x, {t: x < cx ? 1 : 0});  // round the mouth corners
    const y0 = C.myLow + 1, yEnd = yb + 2;                                              // right under the lip (the lips are 2 rows high), to a point below the chin
    for (let y=y0; y<=yEnd; y++){
      const half = y <= yb ? Math.max(1.6, w0 - 1 - (y - y0) * 0.5) : y === yb + 1 ? 1.2 : 0.5;
      for (let x=Math.round(cx-half); x<=Math.round(cx+half); x++){
        const p = x - cx; let t = p > half - 1 ? 1 : 2;
        if (y === yEnd || (y >= yb && Math.abs(p) > half - 0.6)) t = 0;                    // dark under-edge
        else if (y === y0 && p < 0 && p > -half + 0.5) t = 3;                            // lit top left
        else if (p < -half + 1) t = 1;
        m.set(y*CW+x, {t}); } }
    return m; },
  full: C => { const m=new Map(); for (let k=0;k<CW*CH;k++) if (C.beard[k]>=0) m.set(k,{t:C.beard[k]+1}); return m; },
  // LONG: today's full beard grown down. It starts exactly as wide as the beard at the chin (so the
  // outline continues, no step), then tapers to one rounded point. Plain shading: lit left, shadow
  // right, dark along the bottom, a small highlight high on the left, a few clump marks; ink only
  // against the background.
  long: C => { const m = FACE.full(C);
    let x0=CW, x1=-1, yb=-1;                          // the beard's lowest row and its width
    for (const k of m.keys()){ const y=Math.floor(k/CW); if (y > yb) yb = y; }
    for (const k of m.keys()) if (Math.floor(k/CW) === yb){ const x=k%CW; x0=Math.min(x0,x); x1=Math.max(x1,x); }
    if (x1 < 0) return m;
    const cx = (x0+x1)/2, W0 = (x1-x0)/2 + 0.5, len = 9;
    const hwAt = d => d === 0 ? W0 : Math.max(0.6, W0 * (1 - Math.pow(d/(len+1), 1.7)));
    const has = (x,y) => { const d = y-yb; if (d < 1 || d > len) return false; return Math.abs(x-cx) <= hwAt(d); };
    for (let y=yb+1; y<=yb+len; y++) for (let x=0; x<CW; x++){ if (!has(x,y)) continue;
      const d=y-yb, u=x-cx, hw=hwAt(d); let t;
      if (!has(x,y+1)) t = 0;                                   // bottom edge
      else if (u > 0 && !has(x+1,y)) t = 0;                     // shadow side edge
      else if (u < 0 && !has(x-1,y)) t = 1;                     // lit side edge, soft
      else if (d <= 2 && u < -hw*0.3 && u > -hw*0.75) t = 3;                    // small highlight
      else if (u > hw*0.35) t = 1;                              // shadow half
      else t = (d >= 4 && ((x + d*2) % 5 === 0)) ? 1 : 2;       // clump marks
      m.set(y*CW+x, {t}); }
    for (let y=yb+1; y<=yb+len+1; y++) for (let x=0; x<CW; x++){   // ink only against the background
      const k=y*CW+x; if (m.has(k) || has(x,y)) continue;
      if (C.bg[k] < 0 && [[1,0],[-1,0],[0,-1]].some(([dx,dy]) => has(x+dx,y+dy))) m.set(k,{ink:1}); }
    return m; },
};
function moustache(C, m){
  for (let x=C.mx0-1;x<=C.mx1+1;x++){ m.set((C.my-2)*CW+x,{t:2}); m.set((C.my-1)*CW+x,{t:1}); }
  for (const x of [C.mx0-1, C.mx1+1]){ m.set(C.my*CW+x,{t:1}); if (C.myLow === C.my) m.set((C.my+1)*CW+x,{t:0}); }   // 2 row high lips: only the upper end pixel, not a frame round them
  return m;
}

export { CW, CH, PAD, COL, NEON_NAMES, SKINS, HAIRS, STYLES, FACIAL, BODIES, INK, PINK,
  ramp, skinRamp, hairRamp, hairHex, skinHex, hairName, cell, STYLE, FACE, FEM_OPTS };
