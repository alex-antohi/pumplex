// engine/build_press_balance.js (L4): writes engine/press_balance.html: barbell press, M04, SIDE view, six ways to keep the bar over the foot, with a switchable mid-foot line. Does not touch stop1.html or press_look.html.
// Frames: frames_look/bal_<half|close|spine|plank|banana>_M04/f<00..23>_090.png, TODAY = frames_look/bar_more_M04. Line: image x = 352 - 4 * y (y world px, 704 px images); checked against the tracks below.
const fs = require('fs'), path = require('path');
const H = __dirname, src = fs.readFileSync(path.join(H, 'build_stop1.js'), 'utf8'); const css = src.slice(src.indexOf('<style>') + 7, src.indexOf('</style>'));
const NAMES = { today: 'Today: the bar swings far in front of the foot and behind it', half: 'The bar is pulled half way back toward the line', close: 'The bar stays close to the line',
  spine: 'Bar stays on the line, the back leans', plank: 'Bar stays on the line, the whole body leans as one straight piece', banana: 'Bar stays on the line, the back bends a lot' };
const DIR = { today: 'bar_more_M04', half: 'bal_half_M04', close: 'bal_close_M04', spine: 'bal_spine_M04', plank: 'bal_plank_M04', banana: 'bal_banana_M04' };
// the line check: the load (mid of the fists) against mid-foot in every frame of the STRICT variants, in art px of the page image (4 per world px); must be within 2 art px
let worst = 0; for (const v of ['spine', 'plank', 'banana']) { const t = JSON.parse(fs.readFileSync(path.join(H, 'tracks_look', 'bal_' + v + '_M04.json'), 'utf8')); const d = Math.max(...t.load_y.map(y => Math.abs(y - t.mid_y))); worst = Math.max(worst, d); console.log(v, 'bar to line, worst', d.toFixed(2), 'art px'); }
const LINEX = 352 - 4 * -5.5, PCT = (LINEX / 704 * 100).toFixed(2);
const html = `<!doctype html><html lang="en"><head><meta charset="utf-8"><title>Press balance: where the bar travels</title><meta name="viewport" content="width=device-width,initial-scale=1">
<style>${css}
.sw{display:flex;gap:6px;align-items:center;flex-wrap:wrap;margin:4px 0}.sw b{min-width:150px;font-size:13px;color:#4a3d6a}#stage{display:flex;justify-content:center;margin:12px 0}#stage figure{position:relative;margin:0;flex:0 1 560px}#stage img{width:100%;display:block}
#ln{position:absolute;top:0;bottom:0;left:${PCT}%;width:0;border-left:2px dashed #d0402a;pointer-events:none}
.mark{display:flex;gap:8px;align-items:center;margin:8px 0}.mark button.pass.on{background:#2a8a4a}.mark button.fail.on{background:#c0302a}.mark button.pass,.mark button.fail{background:#b9aed0}textarea{width:100%;min-height:60px;font:inherit;border-radius:8px;border:1px solid #d6cce6;padding:6px;box-sizing:border-box}
input[type=range]{width:min(420px,60vw)}</style></head><body>
<h1>The barbell press, side view: where does the bar go?</h1>
<p>The red dashed line is the middle of the foot. Today the bar swings far past it. Pick how strictly the bar must stay over the line, and how the body gives way to let it. Mark each version PASS or FAIL and write what you see (for example: does it look like a lunge?); the marks stay in this browser.</p>
<div id="bar">
<div class="sw"><b>HOW STRICT</b><button class="st" data-s="today">TODAY</button><button class="st off" data-s="half">HALF</button><button class="st off" data-s="close">CLOSE</button><button class="st off" data-s="strict">ON THE LINE</button></div>
<div class="sw" id="bodyRow" hidden><b>BODY GIVES WAY BY</b><button class="bd" data-b="spine">BACK LEANS</button><button class="bd off" data-b="plank">STRAIGHT LEAN</button><button class="bd off" data-b="banana">BACK BENDS</button></div>
<div class="sw"><b>LINE</b><button class="ls" data-l="1">SHOW</button><button class="ls off" data-l="0">HIDE</button></div>
<div class="sw"><b>PLAY</b><button id="pp">PAUSE</button><label><input type="checkbox" id="slow"> SLOW</label><input type="range" id="fr" min="0" max="23" value="0"></div>
</div>
<div id="stage"><figure><img alt=""><div id="ln"></div></figure></div>
<h2 id="vt"></h2>
<div class="card" id="markbox"><div class="mark"><b>This version</b><button class="pass" data-m="PASS">PASS</button><button class="fail" data-m="FAIL">FAIL</button></div><textarea id="note" placeholder="what you see"></textarea></div>
<script>
const NAMES=${JSON.stringify(NAMES)},DIR=${JSON.stringify(DIR)};
let st='today',bd='spine',line=1,frame=0,playing=true,acc=0,last=0;
const pad=n=>String(n).padStart(2,'0'),$=id=>document.getElementById(id),vid=()=>st==='strict'?bd:st;
function show(){$('stage').querySelector('img').src='frames_look/'+DIR[vid()]+'/f'+pad(frame)+'_090.png';$('ln').style.display=line?'block':'none';$('fr').value=frame;$('bodyRow').hidden=st!=='strict';}
function mk(){const k='press_balance:'+vid(),d=JSON.parse(localStorage.getItem(k)||'{}');$('vt').textContent=NAMES[vid()];$('note').value=d.note||'';document.querySelectorAll('.mark button').forEach(b=>b.classList.toggle('on',d.mark===b.dataset.m));}
function save(m){const k='press_balance:'+vid(),d=JSON.parse(localStorage.getItem(k)||'{}');if(m!==undefined)d.mark=d.mark===m?undefined:m;d.note=$('note').value;localStorage.setItem(k,JSON.stringify(d));mk();}
function sel(cls,attr,val){document.querySelectorAll('.'+cls).forEach(x=>x.classList.toggle('off',x.dataset[attr]!==val));}
document.querySelectorAll('.st').forEach(b=>b.onclick=()=>{st=b.dataset.s;sel('st','s',st);mk();show();});
document.querySelectorAll('.bd').forEach(b=>b.onclick=()=>{bd=b.dataset.b;sel('bd','b',bd);mk();show();});
document.querySelectorAll('.ls').forEach(b=>b.onclick=()=>{line=+b.dataset.l;sel('ls','l',String(line));show();});
$('pp').onclick=e=>{playing=!playing;e.target.textContent=playing?'PAUSE':'PLAY';};
$('fr').oninput=e=>{playing=false;$('pp').textContent='PLAY';frame=+e.target.value;show();};
document.querySelectorAll('.mark button').forEach(b=>b.onclick=()=>save(b.dataset.m));$('note').oninput=()=>save();
function tick(t){const step=$('slow').checked?160:50;if(playing){acc+=t-last;while(acc>step){acc-=step;frame=(frame+1)%24;show();}}last=t;requestAnimationFrame(tick);}
mk();show();requestAnimationFrame(tick);
</script></body></html>`;
fs.writeFileSync(path.join(H, 'press_balance.html'), html); console.log('wrote press_balance.html', html.length, 'line at', PCT + '%', worst <= 0.5 ? 'LINE OK (worst %s art px = %s screen px)'.replace('%s', worst.toFixed(2)).replace('%s', (worst * 4).toFixed(1)) : 'check');
