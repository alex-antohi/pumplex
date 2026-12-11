// engine/build_grip_look.js (round 5 G5): writes engine/grip_look.html: three looks side by side (TODAY / HAND TURNED / HAND + FOREARM), M04, side view and 45 deg view, four lifts. No numbers. PASS / FAIL + note per lift and look (marks grip_look:<lift>:<look>).
// Frames: frames_look/tech_<k>_M04/f<NN>_090.png (today, side) and frames_look/gl_<today|hand|fore>_<k>_M04/f<NN>_<090|045>.png (run_grip.sh). Does not touch stop1.html, technique.html.
const fs = require('fs'), path = require('path'); const H = __dirname, src = fs.readFileSync(path.join(H, 'build_stop1.js'), 'utf8'); const css = src.slice(src.indexOf('<style>') + 7, src.indexOf('</style>'));
const LIFTS = [['press_bar', 'Barbell shoulder press'], ['curl_bar', 'Barbell curl'], ['hammer', 'Hammer curl'], ['raise', 'Lateral raise']];
const LOOKS = [['today', 'TODAY'], ['hand', 'HAND TURNED'], ['fore', 'HAND + FOREARM']];
const html = `<!doctype html><html lang="en"><head><meta charset="utf-8"><title>Grip side: the hand and the forearm</title><meta name="viewport" content="width=device-width,initial-scale=1">
<style>${css}
.sw{display:flex;gap:6px;align-items:center;flex-wrap:wrap;margin:4px 0}.sw b{min-width:110px;font-size:13px;color:#4a3d6a}#stage{display:flex;gap:10px;justify-content:center;margin:12px 0;flex-wrap:wrap}.col{flex:1 1 300px;max-width:420px}.col figure{margin:0}.col img{width:100%;display:block}
.mark{display:flex;gap:8px;align-items:center;margin:6px 0}.mark button.pass.on{background:#2a8a4a}.mark button.fail.on{background:#c0302a}.mark button.pass,.mark button.fail{background:#b9aed0}textarea{width:100%;min-height:54px;font:inherit;border-radius:8px;border:1px solid #d6cce6;padding:6px;box-sizing:border-box}
input[type=range]{width:min(420px,60vw)}h3{margin:6px 0}</style></head><body>
<h1>Grip side: the hand and the forearm</h1>
<p>Same lift, three looks, side by side. TODAY is the lifter as it is now. HAND TURNED has the hand drawn the right way round: the palm where the palm is, the thumb along the bar. HAND + FOREARM also lets the forearm twist with the hand. The thumb shows best in the 45 degree view. Mark each look PASS or FAIL for each lift and write what you see; the marks stay in this browser.</p>
<div id="bar">
<div class="sw"><b>LIFT</b>${LIFTS.map(([k, n], i) => `<button class="lf${i ? ' off' : ''}" data-l="${k}">${n.toUpperCase()}</button>`).join('')}</div>
<div class="sw"><b>VIEW</b><button class="vw" data-v="090">SIDE</button><button class="vw off" data-v="045">45 DEGREES</button></div>
<div class="sw"><b>PLAY</b><button id="pp">PAUSE</button><label><input type="checkbox" id="slow"> SLOW</label><input type="range" id="fr" min="0" max="23" value="0"></div>
</div>
<div id="stage">${LOOKS.map(([m, n]) => `<div class="col"><h3>${n}</h3><figure><img alt="${n}" data-m="${m}"></figure><div class="card"><div class="mark"><b>PASS or FAIL</b><button class="pass" data-m="${m}" data-r="PASS">PASS</button><button class="fail" data-m="${m}" data-r="FAIL">FAIL</button></div><textarea data-m="${m}" placeholder="what you see"></textarea></div></div>`).join('')}</div>
<script>
const NAMES=${JSON.stringify(Object.fromEntries(LIFTS))};
let lift='${LIFTS[0][0]}',view='090',frame=0,playing=true,acc=0,last=null;
const pad=n=>String(n).padStart(2,'0'),$=id=>document.getElementById(id),MODES=['today','hand','fore'];
function src(m){const dir=(m==='today'&&view==='090')?'tech_'+lift:'gl_'+m+'_'+lift;return 'frames_look/'+dir+'_M04/f'+pad(frame)+'_'+view+'.png';}
function show(){document.querySelectorAll('#stage img').forEach(i=>i.src=src(i.dataset.m));$('fr').value=String(frame);}
const K=m=>'grip_look:'+lift+':'+m;
function mk(){MODES.forEach(m=>{const d=JSON.parse(localStorage.getItem(K(m))||'{}');document.querySelector('textarea[data-m='+m+']').value=d.note||'';document.querySelectorAll('.mark button[data-m='+m+']').forEach(b=>b.classList.toggle('on',d.mark===b.dataset.r));});}
function save(m,r){const d=JSON.parse(localStorage.getItem(K(m))||'{}');if(r!==undefined)d.mark=d.mark===r?undefined:r;d.note=document.querySelector('textarea[data-m='+m+']').value;localStorage.setItem(K(m),JSON.stringify(d));mk();}
function sel(cls,attr,val){document.querySelectorAll('.'+cls).forEach(x=>x.classList.toggle('off',x.dataset[attr]!==val));}
document.querySelectorAll('.lf').forEach(b=>b.onclick=()=>{lift=b.dataset.l;sel('lf','l',lift);mk();show();});
document.querySelectorAll('.vw').forEach(b=>b.onclick=()=>{view=b.dataset.v;sel('vw','v',view);show();});
$('pp').onclick=e=>{playing=!playing;e.target.textContent=playing?'PAUSE':'PLAY';};
$('fr').oninput=e=>{playing=false;$('pp').textContent='PLAY';frame=+e.target.value;show();};
document.querySelectorAll('.mark button').forEach(b=>b.onclick=()=>save(b.dataset.m,b.dataset.r));document.querySelectorAll('textarea').forEach(t=>t.oninput=()=>save(t.dataset.m));
function tick(t){if(last===null)last=t;const step=$('slow').checked?160:50;if(playing){acc+=t-last;while(acc>step){acc-=step;frame=(frame+1)%24;show();}}last=t;requestAnimationFrame(tick);}
mk();show();requestAnimationFrame(tick);
</script></body></html>`;
fs.writeFileSync(path.join(H, 'grip_look.html'), html); console.log('wrote grip_look.html', html.length);
