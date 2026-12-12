// engine/build_press_look.js: writes engine/press_look.html (the two presses to judge by eye). Same style as stop1.html (the CSS is taken from build_stop1.js). Frames: engine/frames_look/<variant>_<body>/f<00..23>_<000|045|090>.png
// Run: node engine/build_press_look.js        Does not touch stop1.html.
const fs = require('fs'), path = require('path');
const H = __dirname, src = fs.readFileSync(path.join(H, 'build_stop1.js'), 'utf8');
const css = src.slice(src.indexOf('<style>') + 7, src.indexOf('</style>'));
const BASE = { bar: 'Barbell press', db_new: 'Dumbbell press, new hand spacing', db_old: 'Dumbbell press, old hand spacing' }, LEANS = { '': 'no extra lean', _small: 'small back lean at the bottom', _more: 'more back lean at the bottom' };
const HIPS = { '': 'hips still', _hs: 'hips forward a little', _hm: 'hips forward more' }; const TITLES = {}; for (const [k, t] of Object.entries(BASE)) for (const [ls, lt] of Object.entries(LEANS)) { if (k === 'db_old' && ls) continue; TITLES[k + ls] = t + (k === 'db_old' ? '' : ', ' + lt); if (ls === '_more' && k !== 'db_old') for (const [hs, ht] of Object.entries(HIPS)) if (hs) TITLES[k + ls + hs] = t + ', ' + lt + ', ' + ht; }
const html = `<!doctype html><html lang="en"><head><meta charset="utf-8"><title>Press look: barbell and dumbbells</title><meta name="viewport" content="width=device-width,initial-scale=1">
<style>${css}
.sw{display:flex;gap:6px;align-items:center;flex-wrap:wrap;margin:4px 0}.sw b{min-width:150px;font-size:13px;color:#4a3d6a}#stage{display:flex;gap:10px;flex-wrap:wrap;justify-content:center;margin:12px 0}#stage figure{flex:0 1 360px;min-width:220px}#stage.one figure{flex:0 1 560px}
.mark{display:flex;gap:8px;align-items:center;margin:8px 0}.mark button.pass.on{background:#2a8a4a}.mark button.fail.on{background:#c0302a}.mark button.pass,.mark button.fail{background:#b9aed0}textarea{width:100%;min-height:60px;font:inherit;border-radius:8px;border:1px solid #d6cce6;padding:6px;box-sizing:border-box}
input[type=range]{width:min(420px,60vw)}</style></head><body>
<h1>The two presses, to judge by eye</h1>
<p>Barbell, dumbbells with the new hand spacing, dumbbells with the old hand spacing. Pick the lift, the lean and the view. Mark each version PASS or FAIL and write what you see; the marks stay in this browser.</p>
<div id="bar">
<div class="sw"><b>LIFT</b><button class="lift" data-l="bar">BARBELL</button><button class="lift off" data-l="db">DUMBBELLS</button></div>
<div class="sw" id="spacingRow" hidden><b>DUMBBELL SPACING</b><button class="sp" data-s="new">NEW</button><button class="sp off" data-s="old">OLD</button></div>
<div class="sw" id="leanRow"><b>LEAN</b><button class="ln" data-n="">NONE</button><button class="ln off" data-n="_small">SMALL</button><button class="ln off" data-n="_more">MORE</button></div>
<div class="sw" id="hipRow" hidden><b>HIPS</b><button class="hp" data-h="">STILL</button><button class="hp off" data-h="_hs">SMALL</button><button class="hp off" data-h="_hm">MORE</button></div>
<div class="sw"><b>VIEW</b><button class="ang" data-a="000">FRONT</button><button class="ang off" data-a="045">45</button><button class="ang off" data-a="090">SIDE</button></div>
<div class="sw"><b>PLAY</b><button id="pp">PAUSE</button><label><input type="checkbox" id="slow"> SLOW</label><input type="range" id="fr" min="0" max="23" value="0"></div>
</div>
<div id="stage" class="one"></div>
<h2 id="vt"></h2>
<div class="card" id="markbox"><div class="mark"><b>This version</b><button class="pass" data-m="PASS">PASS</button><button class="fail" data-m="FAIL">FAIL</button></div><textarea id="note" placeholder="what you see"></textarea></div>
<script>
const TITLE=${JSON.stringify(TITLES)};
let lift='bar',sp='new',ln='',hp='',ang='000',frame=0,playing=true,acc=0,last=0;
const pad=n=>String(n).padStart(2,'0'),vid=()=>(lift==='bar'?'bar':'db_'+sp)+(lift==='db'&&sp==='old'?'':ln)+(ln==='_more'&&!(lift==='db'&&sp==='old')?hp:''),$=id=>document.getElementById(id),stage=$('stage');
function src(){return 'frames_look/'+vid()+'_M04/f'+pad(frame)+'_'+(side()?'090':ang)+'.png';}
function side(){return ln==='_more'&&hp!==''&&!(lift==='db'&&sp==='old');}
function build(){stage.className='one';stage.innerHTML='<figure><img alt=""></figure>';show();}
function show(){stage.querySelector('img').src=src();$('fr').value=frame;$('leanRow').hidden=lift==='db'&&sp==='old';$('hipRow').hidden=!(ln==='_more'&&!(lift==='db'&&sp==='old'));document.querySelectorAll('.ang').forEach(x=>x.disabled=side());}
function mk(){const k='press_look:'+vid(),d=JSON.parse(localStorage.getItem(k)||'{}');$('vt').textContent=TITLE[vid()];$('note').value=d.note||'';document.querySelectorAll('.mark button').forEach(b=>b.classList.toggle('on',d.mark===b.dataset.m));}
function save(m){const k='press_look:'+vid(),d=JSON.parse(localStorage.getItem(k)||'{}');if(m!==undefined)d.mark=d.mark===m?undefined:m;d.note=$('note').value;localStorage.setItem(k,JSON.stringify(d));mk();}
function sel(cls,attr,val){document.querySelectorAll('.'+cls).forEach(x=>x.classList.toggle('off',x.dataset[attr]!==val));}
document.querySelectorAll('.lift').forEach(b=>b.onclick=()=>{lift=b.dataset.l;sel('lift','l',lift);$('spacingRow').hidden=lift==='bar';mk();show();});
document.querySelectorAll('.sp').forEach(b=>b.onclick=()=>{sp=b.dataset.s;sel('sp','s',sp);mk();show();});
document.querySelectorAll('.ln').forEach(b=>b.onclick=()=>{ln=b.dataset.n;sel('ln','n',ln);mk();show();});
document.querySelectorAll('.hp').forEach(b=>b.onclick=()=>{hp=b.dataset.h;sel('hp','h',hp);mk();show();});
document.querySelectorAll('.ang').forEach(b=>b.onclick=()=>{ang=b.dataset.a;sel('ang','a',ang);show();});
$('pp').onclick=e=>{playing=!playing;e.target.textContent=playing?'PAUSE':'PLAY';};
$('fr').oninput=e=>{playing=false;$('pp').textContent='PLAY';frame=+e.target.value;show();};
document.querySelectorAll('.mark button').forEach(b=>b.onclick=()=>save(b.dataset.m));$('note').oninput=()=>save();
function tick(t){const step=$('slow').checked?160:50;if(playing){acc+=t-last;while(acc>step){acc-=step;frame=(frame+1)%24;show();}}last=t;requestAnimationFrame(tick);}
mk();build();requestAnimationFrame(tick);
</script></body></html>`;
fs.writeFileSync(path.join(H, 'press_look.html'), html); console.log('wrote press_look.html', html.length);
