// engine/build_technique.js (G10): writes engine/technique.html: every lift, side view, M04, no variants, no numbers. A thin mid-foot line (show / hide), play / slow / slider, PASS / FAIL + note per lift (marks technique:<lift>).
// Frames: frames_look/tech_<key>_M04/f<00..23>_090.png (run_tech.sh). Line: image x = 352 - 4 * y (y = the mid-foot y of the track, 704 px images). Does not touch stop1.html, press_look.html.
const fs = require('fs'), path = require('path');
const H = __dirname, src = fs.readFileSync(path.join(H, 'build_stop1.js'), 'utf8'); const css = src.slice(src.indexOf('<style>') + 7, src.indexOf('</style>'));
const LIFTS = [['press_bar', 'Barbell shoulder press'], ['press_db', 'Dumbbell shoulder press'], ['curl_bar', 'Barbell curl'], ['curl_db', 'Dumbbell curl'], ['hammer', 'Hammer curl'], ['raise', 'Lateral raise'], ['front_raise', 'Front raise'],
  ['upright_safe', 'Upright row (safe grip height)'], ['upright_ref', 'Upright row (reference)'], ['shrug', 'Barbell shrug']];
const mids = LIFTS.map(([k]) => JSON.parse(fs.readFileSync(path.join(H, 'tracks_look', 'tech_' + k + '_M04.json'), 'utf8')).mid_y); const mid = mids[0]; if (mids.some(m => Math.abs(m - mid) > 1e-9)) throw new Error('mid-foot differs between tracks');
const PCT = ((352 - 4 * mid) / 704 * 100).toFixed(3); console.log('mid-foot y', mid, 'line at', PCT + '%', 'column', 352 - 4 * mid, 'of 704');
const html = `<!doctype html><html lang="en"><head><meta charset="utf-8"><title>Technique: every lift, side view</title><meta name="viewport" content="width=device-width,initial-scale=1">
<style>${css}
.sw{display:flex;gap:6px;align-items:center;flex-wrap:wrap;margin:4px 0}.sw b{min-width:110px;font-size:13px;color:#4a3d6a}#stage{display:flex;justify-content:center;margin:12px 0}#stage figure{position:relative;margin:0;flex:0 1 560px}#stage img{width:100%;display:block}
#ln{position:absolute;top:0;bottom:0;left:${PCT}%;width:0;border-left:2px dashed #d0402a;pointer-events:none}
.mark{display:flex;gap:8px;align-items:center;margin:8px 0}.mark button.pass.on{background:#2a8a4a}.mark button.fail.on{background:#c0302a}.mark button.pass,.mark button.fail{background:#b9aed0}textarea{width:100%;min-height:60px;font:inherit;border-radius:8px;border:1px solid #d6cce6;padding:6px;box-sizing:border-box}
input[type=range]{width:min(420px,60vw)}</style></head><body>
<h1>Does each lift look like a real lifter?</h1>
<p>Side view. The red dashed line is the middle of the foot. Pick a lift and watch the whole body: knees, hips, back, head. Mark each lift PASS or FAIL and write what you see; the marks stay in this browser.</p>
<div id="bar">
<div class="sw"><b>LIFT</b>${LIFTS.map(([k, n], i) => `<button class="lf${i ? ' off' : ''}" data-l="${k}">${n.toUpperCase()}</button>`).join('')}</div>
<div class="sw" id="vwrow" style="display:none"><b>VIEW</b><button class="vw" data-v="090">SIDE</button><button class="vw off" data-v="180">FRONT</button><button class="vw off" data-v="135">FRONT 45 DEGREES</button></div>
<div class="sw"><b>LINE</b><button class="ls" data-l="1">SHOW</button><button class="ls off" data-l="0">HIDE</button></div>
<div class="sw"><b>PLAY</b><button id="pp">PAUSE</button><label><input type="checkbox" id="slow"> SLOW</label><input type="range" id="fr" min="0" max="23" value="0"></div>
</div>
<div id="stage"><figure><img alt=""><div id="ln"></div></figure></div>
<h2 id="vt"></h2>
<div class="card" id="markbox"><div class="mark"><b>This lift</b><button class="pass" data-m="PASS">PASS</button><button class="fail" data-m="FAIL">FAIL</button></div><textarea id="note" placeholder="what you see"></textarea></div>
<script>
const NAMES=${JSON.stringify(Object.fromEntries(LIFTS))};
let lift='${LIFTS[0][0]}',view='090',line=1,frame=0,playing=true,acc=0,last=null;
const pad=n=>String(n).padStart(2,'0'),$=id=>document.getElementById(id);
function show(){$('stage').querySelector('img').src='frames_look/tech_'+lift+'_M04/f'+pad(frame)+'_'+view+'.png';$('ln').style.display=(line&&view==='090')?'block':'none';$('fr').value=String(frame);}
function mk(){const k='technique:'+lift,d=JSON.parse(localStorage.getItem(k)||'{}');$('vt').textContent=NAMES[lift];$('note').value=d.note||'';document.querySelectorAll('.mark button').forEach(b=>b.classList.toggle('on',d.mark===b.dataset.m));}
function save(m){const k='technique:'+lift,d=JSON.parse(localStorage.getItem(k)||'{}');if(m!==undefined)d.mark=d.mark===m?undefined:m;d.note=$('note').value;localStorage.setItem(k,JSON.stringify(d));mk();}
function sel(cls,attr,val){document.querySelectorAll('.'+cls).forEach(x=>x.classList.toggle('off',x.dataset[attr]!==val));}
const VL=['press_bar','press_db'];document.querySelectorAll('.vw').forEach(b=>b.onclick=()=>{view=b.dataset.v;sel('vw','v',view);show();});
document.querySelectorAll('.lf').forEach(b=>b.onclick=()=>{lift=b.dataset.l;$('vwrow').style.display=VL.includes(lift)?'flex':'none';if(!VL.includes(lift)&&view!=='090'){view='090';sel('vw','v',view);}sel('lf','l',lift);mk();show();});
document.querySelectorAll('.ls').forEach(b=>b.onclick=()=>{line=+b.dataset.l;sel('ls','l',String(line));show();});
$('pp').onclick=e=>{playing=!playing;e.target.textContent=playing?'PAUSE':'PLAY';};
$('fr').oninput=e=>{playing=false;$('pp').textContent='PLAY';frame=+e.target.value;show();};
document.querySelectorAll('.mark button').forEach(b=>b.onclick=()=>save(b.dataset.m));$('note').oninput=()=>save();
function tick(t){if(last===null)last=t;const step=$('slow').checked?160:50;if(playing){acc+=t-last;while(acc>step){acc-=step;frame=(frame+1)%24;show();}}last=t;requestAnimationFrame(tick);}
$('vwrow').style.display=VL.includes(lift)?'flex':'none';mk();show();requestAnimationFrame(tick);
</script></body></html>`;
fs.writeFileSync(path.join(H, 'technique.html'), html); console.log('wrote technique.html', html.length);
