// engine/build_technique.js (G10, round 6 A12): writes engine/technique.html: every lift, side view, M04, no variants, no numbers; each lift plays its own number of frames (24 x its rep length). A thin mid-foot line (show / hide), play / slow / slider, PASS / FAIL + note per lift (marks technique:<lift>).
// Frames: frames_look/tech_<key>_M04/f<00..23>_090.png (run_tech.sh). Line: image x = 352 - 4 * y (y = the mid-foot y of the track, 704 px images). Does not touch stop1.html, press_look.html.
const fs = require('fs'), path = require('path');
const H = __dirname, src = fs.readFileSync(path.join(H, 'build_stop1.js'), 'utf8'); const css = src.slice(src.indexOf('<style>') + 7, src.indexOf('</style>'));
const LIFTS = [['press_bar', 'Barbell shoulder press'], ['press_db', 'Dumbbell shoulder press'], ['curl_bar', 'Barbell curl'], ['curl_db', 'Dumbbell curl'], ['hammer', 'Hammer curl'], ['raise', 'Lateral raise'], ['front_raise', 'Front raise'],
  ['upright', 'Upright row'], ['shrug', 'Barbell shrug']];
const EXTRA = {curl_bar: ['M44', 'F44'], front_raise: ['F00', 'M44', 'M00', 'F44'], press_bar: ['F00'], press_db: ['M00', 'F44']};          // the lifts x bodies that had posture failures (tech_solve.py)
const BODIES = Object.fromEntries(LIFTS.map(([k]) => [k, ['M04'].concat(EXTRA[k] || [])]));
const NF = {}, PCTS = {};
for (const [k] of LIFTS) for (const b of BODIES[k]) { const t = JSON.parse(fs.readFileSync(path.join(H, 'tracks_look', 'tech_' + k + '_' + b + '.json'), 'utf8')); NF[k + '|' + b] = t.frames.length; PCTS[k + '|' + b] = ((352 - 4 * t.mid_y) / 704 * 100).toFixed(3);
  const d = path.join(H, 'frames_look', 'tech_' + k + '_' + b); for (const v of (b === 'M04' ? ['090', '000'] : ['090'])) for (let i = 0; i < t.frames.length; i++) if (!fs.existsSync(path.join(d, 'f' + String(i).padStart(2, '0') + '_' + v + '.png'))) throw new Error('missing frame ' + k + ' ' + b + ' ' + v + ' ' + i); }
const html = `<!doctype html><html lang="en"><head><meta charset="utf-8"><title>Technique: every lift, side view</title><meta name="viewport" content="width=device-width,initial-scale=1">
<style>${css}
.sw{display:flex;gap:6px;align-items:center;flex-wrap:wrap;margin:4px 0}.sw b{min-width:110px;font-size:13px;color:#4a3d6a}#stage{display:flex;justify-content:center;margin:12px 0}#stage figure{position:relative;margin:0;flex:0 1 560px}#stage img{width:100%;display:block}
#ln{position:absolute;top:0;bottom:0;left:50%;width:0;border-left:2px dashed #d0402a;pointer-events:none}
.mark{display:flex;gap:8px;align-items:center;margin:8px 0}.mark button.pass.on{background:#2a8a4a}.mark button.fail.on{background:#c0302a}.mark button.pass,.mark button.fail{background:#b9aed0}textarea{width:100%;min-height:60px;font:inherit;border-radius:8px;border:1px solid #d6cce6;padding:6px;box-sizing:border-box}
input[type=range]{width:min(420px,60vw)}</style></head><body>
<h1>Does each lift look like a real lifter?</h1>
<p>Side view or front view (FRONT is M04 only). Where a lift failed a posture rule on other bodies, BODY shows them. The red dashed line (side view) is the middle of the shoe. Pick a lift and watch the whole body: knees, hips, back, head. Mark each lift PASS or FAIL and write what you see; the marks stay in this browser.</p>
<div id="bar">
<div class="sw"><b>LIFT</b>${LIFTS.map(([k, n], i) => `<button class="lf${i ? ' off' : ''}" data-l="${k}">${n.toUpperCase()}</button>`).join('')}</div>
<div class="sw" id="vwrow"><b>VIEW</b><button class="vw" data-v="090">SIDE</button><button class="vw off" data-v="000">FRONT</button></div>
<div class="sw" id="bdrow" style="display:none"><b>BODY</b></div>
<div class="sw"><b>LINE</b><button class="ls" data-l="1">SHOW</button><button class="ls off" data-l="0">HIDE</button></div>
<div class="sw"><b>PLAY</b><button id="pp">PAUSE</button><label><input type="checkbox" id="slow"> SLOW</label><input type="range" id="fr" min="0" max="23" value="0"></div>
</div>
<div id="stage"><figure><img alt=""><div id="ln"></div></figure></div>
<h2 id="vt"></h2>
<div class="card" id="markbox"><div class="mark"><b>This lift</b><button class="pass" data-m="PASS">PASS</button><button class="fail" data-m="FAIL">FAIL</button></div><textarea id="note" placeholder="what you see"></textarea></div>
<script>
const NAMES=${JSON.stringify(Object.fromEntries(LIFTS))},NF=${JSON.stringify(NF)},PCTS=${JSON.stringify(PCTS)},BODIES=${JSON.stringify(BODIES)};
let body='M04',lift='${LIFTS[0][0]}',view='090',line=1,frame=0,playing=true,acc=0,last=null;
const pad=n=>String(n).padStart(2,'0'),$=id=>document.getElementById(id);
function show(){$('stage').querySelector('img').src='frames_look/tech_'+lift+'_'+body+'/f'+pad(frame)+'_'+view+'.png';$('ln').style.left=PCTS[lift+'|'+body]+'%';$('ln').style.display=(line&&view==='090')?'block':'none';$('fr').value=String(frame);}
const mkey=()=>'technique:'+lift+(body==='M04'?'':':'+body);
function mk(){const k=mkey(),d=JSON.parse(localStorage.getItem(k)||'{}');$('vt').textContent=NAMES[lift]+(body==='M04'?'':' ('+body+')');$('note').value=d.note||'';document.querySelectorAll('.mark button').forEach(b=>b.classList.toggle('on',d.mark===b.dataset.m));}
function save(m){const k=mkey(),d=JSON.parse(localStorage.getItem(k)||'{}');if(m!==undefined)d.mark=d.mark===m?undefined:m;d.note=$('note').value;localStorage.setItem(k,JSON.stringify(d));mk();}
function sel(cls,attr,val){document.querySelectorAll('.'+cls).forEach(x=>x.classList.toggle('off',x.dataset[attr]!==val));}
const nf=()=>NF[lift+'|'+body];
function bodies(){const r=$('bdrow');r.querySelectorAll('button').forEach(x=>x.remove());BODIES[lift].forEach(b=>{const x=document.createElement('button');x.className='bd'+(b===body?'':' off');x.dataset.b=b;x.textContent=b;x.onclick=()=>{body=b;if(body!=='M04'&&view!=='090'){view='090';sel('vw','v',view);}frame=0;$('fr').max=String(nf()-1);sel('bd','b',body);mk();show();};r.appendChild(x);});r.style.display=BODIES[lift].length>1?'flex':'none';}
document.querySelectorAll('.vw').forEach(b=>b.onclick=()=>{if(b.dataset.v!=='090'&&body!=='M04')return;view=b.dataset.v;sel('vw','v',view);show();});
document.querySelectorAll('.lf').forEach(b=>b.onclick=()=>{lift=b.dataset.l;body='M04';frame=0;$('fr').max=String(nf()-1);sel('lf','l',lift);bodies();mk();show();});
document.querySelectorAll('.ls').forEach(b=>b.onclick=()=>{line=+b.dataset.l;sel('ls','l',String(line));show();});
$('pp').onclick=e=>{playing=!playing;e.target.textContent=playing?'PAUSE':'PLAY';};
$('fr').oninput=e=>{playing=false;$('pp').textContent='PLAY';frame=+e.target.value;show();};
document.querySelectorAll('.mark button').forEach(b=>b.onclick=()=>save(b.dataset.m));$('note').oninput=()=>save();
function tick(t){if(last===null)last=t;const step=$('slow').checked?160:50;if(playing){acc+=t-last;while(acc>step){acc-=step;frame=(frame+1)%nf();show();}}last=t;requestAnimationFrame(tick);}
$('fr').max=String(nf()-1);bodies();mk();show();requestAnimationFrame(tick);
</script></body></html>`;
fs.writeFileSync(path.join(H, 'technique.html'), html); console.log('wrote technique.html', html.length);
