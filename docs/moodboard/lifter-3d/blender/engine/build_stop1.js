// engine/build_stop1.js: writes engine/stop1.html from tracks/*_M04.json, tracks/reach_report.json, ../frames_moves/checks.json. Run: node engine/build_stop1.js
const fs = require('fs'), path = require('path');
const H = __dirname, T = path.join(H, 'tracks');
const hand = JSON.parse(fs.readFileSync(path.join(H, '..', 'frames_moves', 'checks.json')));
const reach = {}; for (const f of fs.readdirSync(T)) if (/^reach_.*.json$/.test(f)) reach[f.slice(6, -5)] = JSON.parse(fs.readFileSync(path.join(T, f)));
const LIFTS = [
  { id: 'curl_bar', title: 'Barbell curl', hand: 'curl_bar', hc: 'curl_bar', eng: ['curl_bar'] },
  { id: 'curl_db', title: 'Dumbbell curl', hand: 'curl_db', hc: 'curl_db', eng: ['curl_db'] },
  { id: 'hammer', title: 'Hammer curl', hand: 'hammer', hc: 'hammer', eng: ['hammer'] },
  { id: 'raise', title: 'Lateral raise', hand: 'raise', hc: 'raise_20', eng: ['raise'] },
  { id: 'shrug', title: 'Barbell shrug', hand: 'shrug', hc: 'shrug', eng: ['shrug'] },
  { id: 'press_bar', title: 'Overhead press, barbell', hand: 'press_bar', hc: 'press_bar_v2', eng: ['press_bar'] },
  { id: 'press_db', title: 'Overhead press, dumbbells', hand: 'press_db', hc: 'press_db', eng: ['press_db'] },
  { id: 'upright', title: 'Upright row', hand: 'upright', hc: 'upright', eng: ['upright_safe', 'upright_ref'], labels: ['safe (bar to the lower chest)', 'ref (bar to the collarbone, elbows ~ear height)'] },
];
const rd = k => JSON.parse(fs.readFileSync(path.join(T, k + '_M04.json')));
const P = (ok, text) => ({ ok, text });
function engineLines(id, t) {
  const c = t.checks, r = c.rules, L = [];
  L.push(P(c.contacts.fist_error_max_px < 0.05, 'hands on their goal in every frame'));
  L.push(P(c.engine_range_flags.length === 0, 'every joint inside its limits (shoulder twist, straight wrist included)'));
  L.push(P(c.gear_overlap_faces === 0 && c.arm_into_body_px <= 0.5, 'nothing clipped: weights clear of the body, arms not in the body'));
  if (c.bar_width_range) L.push(P(c.bar_width_range[1] - c.bar_width_range[0] < 0.1 && c.bar_tilt_max_deg < 0.5, 'bar rigid and level'));
  L.push(P(c['speed_jump_ratio (<0.7)'] < 0.7, 'smooth loop, no jump in speed'));
  if (id.startsWith('curl') || id === 'hammer') L.push(P(r['elbow_drift_px (<=4)'] <= 4, 'upper arm stays still (elbow moves 4 px or less)'));
  if (id === 'raise') { L.push(P(r['fist above shoulder joint px (<=0)'] <= 0, 'hands stay below shoulder height')); L.push(P(r['elbow flex range (fixed, deg)'] < 0.5, 'elbow bend stays fixed')); }
  if (id === 'shrug') { L.push(P(r['elbow flex range (deg)'] < 0.5, 'arms stay straight')); L.push(P(Math.abs(r['shoulder lift px'] - 6) < 1.5, 'shoulders rise about a quarter of a head')); }
  if (id.startsWith('press')) { L.push(P(r['top elbow bend (<=12)'] <= 12, 'arms locked out at the top')); L.push(P(r['head tilt at top (|x|<=3)'] <= 3, 'head back level at lockout (it goes back only while the bar passes the face)')); }
  if (id.startsWith('upright')) L.push(P(r['elbow above hand px at top (>=0)'] >= 0, 'elbows lead: above the hands at the top'));
  if (c.grip_roll_error_max_deg !== undefined) L.push(P(c.grip_roll_error_max_deg <= 30, 'hand roll matches the grip (worst frame ' + c.grip_roll_error_max_deg + ' deg off)'));
  if (c['fist_step_max_px (<=5)'] !== undefined) L.push(P(c['fist_step_max_px (<=5)'] <= 5, 'no frame jump: hands move at most ' + c['fist_step_max_px (<=5)'] + ' px per frame'));
  if (id.startsWith('press')) L.push(P(c.forearm_lean_side_max_deg <= 15, 'side view: forearm stays vertical (worst ' + c.forearm_lean_side_max_deg + ' deg; ' + c.forearm_lean_side_deg.filter(x => x > 15).length + ' of 24 frames over 15)'));
  if (c.face_visible_at_90) L.push(P(c.face_visible_frames_ge_40pct >= 18, 'face readable from the side in ' + c.face_visible_frames_ge_40pct + ' of 24 frames'));
  if (c.frame_gear_top_px_below_edge !== undefined) L.push(P(c.frame_gear_top_px_below_edge >= 4 && c.visible.inside_frame_at_0_45_90_135, 'gear keeps 4 px from the picture edge (camera raised ' + c.frame_shift_px + ' px for this lift)'));
  if (c.balance) L.push(P(c.balance.balanced_all_frames, 'balanced: centre of mass over the feet in every frame' + (c.balance.balanced_all_frames ? '' : ' (' + c.balance.bad_frames.length + ' frames out; the solver does not correct balance yet)')));
  if (c.yielded) L.push(P(c.yielded.clearance_penetration_max_px <= 0.1, 'gear never inside the body (family yields: ' + c.yielded.family_yield + '; head moved up to ' + c.yielded.head_moved_max_deg + ' deg, gear off goal up to ' + c.yielded.gear_moved_off_goal_max_px + ' px; contacts: ' + (c.yielded.contacts_declared.length ? c.yielded.contacts_declared.map(x => x.part).join(',') : 'none') + ')'));
  L.push(P(c.symmetry.fist_mirror_error_px < 0.01, 'left and right mirror each other'));
  L.push(P(c.visible.inside_frame_at_0_45_90_135, 'lifter inside the picture at all four angles'));
  const rep = t.report; L.push(P(rep.length === 0, rep.length ? 'reach: ' + rep.map(x => x.what + ' ' + x.by + ' ' + x.unit).join('; ') : 'reach: nothing had to be relaxed'));
  return L;
}
function handLines(c) {
  const L = [];
  L.push(P(c.gear_overlap_faces === 0 && c.arm_into_body_px <= 0.5, 'nothing clipped'));
  L.push(P(c.range_violations.length === 0, 'joints inside the old limits'));
  L.push(P(c['speed_jump_ratio (<0.7)'] < 0.7, 'smooth loop (' + c['speed_jump_ratio (<0.7)'] + ')'));
  return L;
}
const FAM = JSON.parse(fs.readFileSync(path.join(H, 'families.json')));
const esc = x => x.replace(/&/g, '&amp;').replace(/</g, '&lt;');
function fileBox(lid, trs) {
  const txt = fs.readFileSync(path.join(H, 'lifts', lid + '.json'), 'utf8').trim(), raw = JSON.parse(txt), fam = raw.family, n = txt.split(String.fromCharCode(10)).length;
  const impl = raw.implement.type, fr = FAM[fam], from = Object.keys(Object.assign({}, fr.defaults, (fr.by_implement || {})[impl] || {}));
  const ov = trs.map(t => (t.resolved._overrides || []).map(o => o.key + ': ' + o.why)).flat();
  return '<details class="lf" open><summary>lift file <code>' + lid + '.json</code>: ' + n + ' lines</summary><pre class="file">' + esc(txt) + '</pre><p class="fam">from the family <b>' + fam + '</b> (families.json): ' + (from.length ? from.join(', ') : 'wishes only') + (fr.start ? ', start (straight arms)' : '') + '.<br>overrides of the family: ' + (ov.length ? ov.join('; ') : 'none') + '</p></details>';
}
const li = ls => ls.map(x => '<li class="' + (x.ok ? 'ok' : 'bad') + '"><b>' + (x.ok ? 'pass' : 'FAIL') + '</b> ' + x.text + '</li>').join('');
const cards = LIFTS.map((L, i) => {
  const tr = L.eng.map(rd), lab = L.labels || [''];
  return `<section class="card" data-hand="${L.hand}" data-eng='${JSON.stringify(L.eng)}'>
  <h2>${L.title}</h2>
  ${L.eng.length > 1 ? '<div class="vars">' + L.eng.map((e, j) => `<button class="var${j ? ' off' : ''}" data-v="${j}">${lab[j]}</button>`).join('') + '</div>' : ''}
  <div class="pair"><figure><img class="hi" alt=""><figcaption>HAND-KEYED (older version, old base, arms 4 px shorter)</figcaption></figure>
  <figure><img class="ei" alt=""><figcaption>ENGINE (new base, today's shoulders, arms +4)</figcaption></figure></div>
  <div class="lines"><div><h4>hand-keyed</h4><ul>${li(handLines(hand[L.hc]))}</ul></div>
  <div class="eng">${tr.map((t, j) => `<div class="ev" data-v="${j}" ${j ? 'hidden' : ''}><h4>engine${L.eng.length > 1 ? ' ' + lab[j] : ''}</h4><ul>${li(engineLines(L.eng[j], t))}</ul></div>`).join('')}</div></div>
  ${fileBox(L.id, tr)}
  <label class="nl"><input type="checkbox" class="numtog"> numbers</label>
  <div class="nums" hidden>${tr.map((t, j) => `<pre data-v="${j}" ${j ? 'hidden' : ''}>${JSON.stringify(Object.assign({ solve_seconds: t.solve_seconds, relaxed: t.report }, t.checks), null, 1)}</pre>`).join('')}<pre>hand-keyed (frames_moves/checks.json): ${JSON.stringify(hand[L.hc], null, 1)}</pre></div>
</section>`;
}).join('\n');
const BODIES = ['F00', 'M44', 'M00', 'F44'];
const reachRows = Object.keys(reach).sort().map(k => '<tr><td>' + k + '</td>' + BODIES.map(b => { const r = reach[k][b]; if (!r) return '<td>-</td>'; const rel = r.relaxed.length ? 'goal moved ' + Math.max(...r.relaxed.map(x => x.by)).toFixed(2) + ' px in ' + r.relaxed.length + ' step(s)' : 'reached'; return '<td class="' + (r.relaxed.length ? 'bad' : 'ok') + '">' + rel + (r.limit_violations ? ' ; ' + r.limit_violations + ' limit hits' : '') + '</td>'; }).join('') + '</tr>').join('');
const reachBox = '<section class="card"><h2>Reach on the four extreme bodies</h2><p>Narrow with long arms (F00), widest (M44), and two more (M00, F44). Every goal that could not be met exactly is listed, never hidden; "goal moved" means the hands were put on the nearest reachable point.</p><table><tr><th>lift</th>' + BODIES.map(b => '<th>' + b + '</th>').join('') + '</tr>' + reachRows + '</table></section>';
const fr = rd('front_raise'), frText = fs.readFileSync(path.join(H, 'lifts', 'front_raise.json'), 'utf8');
const front = `<section class="card" data-hand="" data-eng='["front_raise"]' id="front"><h2>New lift: dumbbell front raise (nobody keyed it)</h2>
  <div class="pair"><figure><img class="ei" alt=""><figcaption>ENGINE</figcaption></figure><figure><pre class="file">${frText.replace(/</g, '&lt;')}</pre><p class="fam">the family arc supplies the elbow bend, the tempo and the top height (86 deg)</p><figcaption>its whole lift file (family arc: the arm swings forward about the shoulder; every other value comes from the arc family)</figcaption></figure></div>
  <div class="lines"><div class="eng"><div class="ev" data-v="0"><h4>engine</h4><ul>${li(engineLines('front_raise', fr))}</ul></div></div></div>
  <label class="nl"><input type="checkbox" class="numtog"> numbers</label><div class="nums" hidden><pre data-v="0">${JSON.stringify(fr.checks, null, 1)}</pre></div></section>`;
const html = `<!doctype html><html lang="en"><head><meta charset="utf-8"><title>STOP 1: 8 lifts, hand-keyed and engine</title><meta name="viewport" content="width=device-width,initial-scale=1">
<style>table{border-collapse:collapse;font-size:13px}td,th{padding:3px 10px;border-bottom:1px solid #d6cce6;text-align:left}td.ok{color:#2a8a4a}td.bad{color:#c0302a}details.lf{margin:8px 0}.fam{font-size:13px;color:#6a5d8a;margin:4px 0}body{margin:0;background:#e8e0f0;font:15px system-ui,sans-serif;color:#2a2438;padding:16px 24px;max-width:1200px;margin:auto}h1{font-size:22px}h2{margin:4px 0}h4{margin:4px 0;font-size:13px;text-transform:uppercase;color:#6a5d8a}
#bar{position:sticky;top:0;background:#e8e0f0;padding:8px 0;z-index:5;display:flex;gap:8px;align-items:center;flex-wrap:wrap}button{font:inherit;padding:6px 14px;border-radius:8px;border:0;background:#4a3d6a;color:#fff;cursor:pointer}button.off{background:#b9aed0}
.card{background:#f6f2fa;border-radius:12px;padding:12px 16px;margin:14px 0}.pair{display:flex;gap:12px;flex-wrap:wrap}figure{margin:0;flex:1;min-width:300px;text-align:center}figure img{width:100%;max-width:520px;image-rendering:pixelated;background:#fff;border-radius:8px}
figcaption{font-size:12px;color:#6a5d8a}.lines{display:flex;gap:24px;flex-wrap:wrap}ul{margin:2px 0;padding-left:0;list-style:none}li{padding:1px 0}li.ok b{color:#2a8a4a}li.bad b{color:#c0302a}.vars{margin:4px 0}pre{background:#fff;padding:8px;border-radius:8px;font-size:11px;overflow:auto;max-height:340px}pre.file{font-size:13px;max-height:none;text-align:left}.nl{font-size:13px}</style></head><body>
<h1>STOP 1: the lift engine against the hand-keyed lifts</h1>
<p>Left: the hand-keyed animation from <code>frames_moves</code> (it is the older version, on the old base with 4 px shorter arms, so the look is not identical). Right: the engine, from a short lift file, on the new base. Both play in step. Under each animation: its lift file and what it takes from the family rules. Pass rule: engine as good or better on at least 6 of 8 by your eye, and all automatic checks pass.</p>
<div id="bar"><b>angle</b><button class="ang" data-a="0">0</button><button class="ang off" data-a="45">45</button><button class="ang off" data-a="90">90</button><button class="ang off" data-a="135">135</button><button id="pp">PAUSE</button><span style="font-size:12px">checks and "numbers" under each lift; numbers are hidden unless ticked</span></div>
${cards}
${reachBox}
${front}
<script>
let ang=0,frame=0,playing=true,acc=0,last=0;const A=[0,45,90,135],pad=(n,w)=>String(n).padStart(w,'0');
const cards=[...document.querySelectorAll('.card')];cards.forEach(c=>{c._v=0;});
function show(){for(const c of cards){if(!c.dataset.eng)continue;const h=c.dataset.hand,e=JSON.parse(c.dataset.eng)[c._v];const hi=c.querySelector('.hi');if(hi&&h)hi.src='../frames_moves/'+h+'/a'+pad(A[ang],3)+'_'+pad(frame>>1,2)+'.png';c.querySelector('.ei').src='frames/'+e+'/f'+pad(frame,2)+'_'+pad(A[ang],3)+'.png';}}
document.querySelectorAll('.ang').forEach(b=>b.onclick=()=>{ang=A.indexOf(+b.dataset.a);document.querySelectorAll('.ang').forEach(x=>x.classList.toggle('off',x!==b));show();});
document.getElementById('pp').onclick=e=>{playing=!playing;e.target.textContent=playing?'PAUSE':'PLAY';};
document.querySelectorAll('.var').forEach(b=>b.onclick=()=>{const c=b.closest('.card');c._v=+b.dataset.v;c.querySelectorAll('.var').forEach(x=>x.classList.toggle('off',x!==b));c.querySelectorAll('[data-v]').forEach(x=>{if(!x.classList.contains('var'))x.hidden=(+x.dataset.v!==c._v);});show();});
document.querySelectorAll('.numtog').forEach(t=>t.onchange=()=>{t.closest('.card').querySelector('.nums').hidden=!t.checked;});
function tick(t){if(playing){acc+=t-last;while(acc>50){acc-=50;frame=(frame+1)%24;show();}}last=t;requestAnimationFrame(tick);}
show();requestAnimationFrame(tick);
</script></body></html>`;
fs.writeFileSync(path.join(H, 'stop1.html'), html); console.log('wrote stop1.html', html.length);
