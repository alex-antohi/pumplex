// engine/build_press_look.js: writes engine/press_look.html (the two presses to judge by eye). Same style as stop1.html (the CSS is taken from build_stop1.js). Frames: engine/frames_look/<variant>_<body>/f<00..23>_<000|045|090>.png
// Run: node engine/build_press_look.js        Does not touch stop1.html.
const fs = require('fs'), path = require('path');
const H = __dirname, src = fs.readFileSync(path.join(H, 'build_stop1.js'), 'utf8');
const css = src.slice(src.indexOf('<style>') + 7, src.indexOf('</style>'));
const VARS = [
  { id: 'bar', title: 'Barbell press' },
  { id: 'db_new', title: 'Dumbbell press, new hand spacing' },
  { id: 'db_old', title: 'Dumbbell press, old hand spacing' },
];
const BODIES = ['M04', 'F00', 'M44', 'M00', 'F44'];
const html = `<!doctype html><html lang="en"><head><meta charset="utf-8"><title>Press look: barbell and dumbbells</title><meta name="viewport" content="width=device-width,initial-scale=1">
<style>${css}
.sw{display:flex;gap:6px;align-items:center;flex-wrap:wrap;margin:4px 0}.sw b{min-width:150px;font-size:13px;color:#4a3d6a}#stage{display:flex;gap:10px;flex-wrap:wrap;justify-content:center;margin:12px 0}#stage figure{flex:0 1 360px;min-width:220px}#stage.one figure{flex:0 1 560px}
.mark{display:flex;gap:8px;align-items:center;margin:8px 0}.mark button.pass.on{background:#2a8a4a}.mark button.fail.on{background:#c0302a}.mark button.pass,.mark button.fail{background:#b9aed0}textarea{width:100%;min-height:60px;font:inherit;border-radius:8px;border:1px solid #d6cce6;padding:6px;box-sizing:border-box}
input[type=range]{width:min(420px,60vw)}</style></head><body>
<h1>The two presses, to judge by eye</h1>
<p>Barbell, dumbbells with the new hand spacing, dumbbells with the old hand spacing. Pick the body and the view, or show all five bodies side by side. Mark each version PASS or FAIL and write what you see; the marks stay in this browser.</p>
<div id="bar">
<div class="sw"><b>LIFT</b><button class="lift" data-l="bar">BARBELL</button><button class="lift off" data-l="db">DUMBBELLS</button></div>
<div class="sw" id="spacingRow" hidden><b>DUMBBELL SPACING</b><button class="sp" data-s="new">NEW</button><button class="sp off" data-s="old">OLD</button></div>
<div class="sw"><b>BODY</b>${BODIES.map((b, i) => `<button class="body${i ? ' off' : ''}" data-b="${b}">${b}</button>`).join('')}<label><input type="checkbox" id="all"> SHOW ALL BODIES</label></div>
<div class="sw"><b>VIEW</b><button class="ang" data-a="000">FRONT</button><button class="ang off" data-a="045">45</button><button class="ang off" data-a="090">SIDE</button></div>
<div class="sw"><b>PLAY</b><button id="pp">PAUSE</button><label><input type="checkbox" id="slow"> SLOW</label><input type="range" id="fr" min="0" max="23" value="0"></div>
</div>
<div id="stage" class="one"></div>
<h2 id="vt"></h2>
<div class="card" id="markbox"><div class="mark"><b>This version</b><button class="pass" data-m="PASS">PASS</button><button class="fail" data-m="FAIL">FAIL</button></div><textarea id="note" placeholder="what you see"></textarea></div>
<script>
const BODIES=${JSON.stringify(BODIES)},TITLE=${JSON.stringify(Object.fromEntries(VARS.map(v => [v.id, v.title])))};
let lift='bar',sp='new',body='M04',ang='000',all=false,frame=0,playing=true,acc=0,last=0;
const pad=n=>String(n).padStart(2,'0'),vid=()=>lift==='bar'?'bar':'db_'+sp,$=id=>document.getElementById(id),stage=$('stage');
function src(b){return 'frames_look/'+vid()+'_'+b+'/f'+pad(frame)+'_'+ang+'.png';}
function build(){stage.className=all?'':'one';stage.innerHTML='';for(const b of (all?BODIES:[body])){const f=document.createElement('figure');f.innerHTML='<img alt=""><figcaption>'+b+'</figcaption>';stage.appendChild(f);}show();}
function show(){const im=stage.querySelectorAll('img'),bs=all?BODIES:[body];im.forEach((x,i)=>x.src=src(bs[i]));$('fr').value=frame;}
function mk(){const k='press_look:'+vid(),d=JSON.parse(localStorage.getItem(k)||'{}');$('vt').textContent=TITLE[vid()];$('note').value=d.note||'';document.querySelectorAll('.mark button').forEach(b=>b.classList.toggle('on',d.mark===b.dataset.m));}
function save(m){const k='press_look:'+vid(),d=JSON.parse(localStorage.getItem(k)||'{}');if(m!==undefined)d.mark=d.mark===m?undefined:m;d.note=$('note').value;localStorage.setItem(k,JSON.stringify(d));mk();}
function sel(cls,attr,val){document.querySelectorAll('.'+cls).forEach(x=>x.classList.toggle('off',x.dataset[attr]!==val));}
document.querySelectorAll('.lift').forEach(b=>b.onclick=()=>{lift=b.dataset.l;sel('lift','l',lift);$('spacingRow').hidden=lift==='bar';mk();show();});
document.querySelectorAll('.sp').forEach(b=>b.onclick=()=>{sp=b.dataset.s;sel('sp','s',sp);mk();show();});
document.querySelectorAll('.body').forEach(b=>b.onclick=()=>{body=b.dataset.b;sel('body','b',body);build();});
document.querySelectorAll('.ang').forEach(b=>b.onclick=()=>{ang=b.dataset.a;sel('ang','a',ang);show();});
$('all').onchange=e=>{all=e.target.checked;build();};
$('pp').onclick=e=>{playing=!playing;e.target.textContent=playing?'PAUSE':'PLAY';};
$('fr').oninput=e=>{playing=false;$('pp').textContent='PLAY';frame=+e.target.value;show();};
document.querySelectorAll('.mark button').forEach(b=>b.onclick=()=>save(b.dataset.m));$('note').oninput=()=>save();
function tick(t){const step=$('slow').checked?160:50;if(playing){acc+=t-last;while(acc>step){acc-=step;frame=(frame+1)%24;show();}}last=t;requestAnimationFrame(tick);}
mk();build();requestAnimationFrame(tick);
</script></body></html>`;
fs.writeFileSync(path.join(H, 'press_look.html'), html); console.log('wrote press_look.html', html.length);
