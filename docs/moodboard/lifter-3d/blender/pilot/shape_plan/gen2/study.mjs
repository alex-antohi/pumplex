// generator study: more ANSUR columns (head, neck, limbs, heights) as fraction of stature, by sex, with the BMI slope. read only.
import fs from 'fs';
const dir = '../balance/ansur/';
function load(f){const L=fs.readFileSync(dir+f,'latin1').split(/\r?\n/).filter(x=>x.length>10);const H=L[0].split(',').map(s=>s.trim().toLowerCase());
  return L.slice(1).map(l=>{const c=l.split(',');const o={};H.forEach((h,i)=>o[h]=+c[i]);o.bmi=(o.weightkg/10)/((o.stature/1000)**2);return o})}
const D={F:load('ANSUR_II_FEMALE_Public.csv'),M:load('ANSUR_II_MALE_Public.csv')};
const PI=Math.PI;
const cols={ // name: fn(row) in mm
 head_b:r=>r.headbreadth, head_l:r=>r.headlength, head_circ_dia:r=>r.headcircumference/PI, face_b:r=>r.bizygomaticbreadth, trag_top:r=>r.tragiontopofhead, menton_sellion:r=>r.mentonsellionlength,
 head_h_est:r=>r.tragiontopofhead+0.82*r.mentonsellionlength,
 neck_dia:r=>r.neckcircumference/PI, neckbase_dia:r=>r.neckcircumferencebase/PI, cervicale_h:r=>r.cervicaleheight, neck_len_est:r=>r.stature-(r.tragiontopofhead+0.82*r.mentonsellionlength)-r.suprasternaleheight,
 suprasternale_h:r=>r.suprasternaleheight, acromial_h:r=>r.acromialheight, axilla_h:r=>r.axillaheight, chest_h:r=>r.chestheight, rib10_h:r=>r.tenthribheight, waist_h:r=>r.waistheightomphalion, iliocrist_h:r=>r.iliocristaleheight,
 troch_h:r=>r.trochanterionheight, buttock_h:r=>r.buttockheight, crotch_h:r=>r.crotchheight, knee_h:r=>r.kneeheightmidpatella, tibial_h:r=>r.tibialheight, malleolus_h:r=>r.lateralmalleolusheight, wrist_h:r=>r.wristheight,
 biacromial:r=>r.biacromialbreadth, bideltoid:r=>r.bideltoidbreadth, shoulder_len:r=>r.shoulderlength, interscye:r=>r.interscyei, chest_b:r=>r.chestbreadth, chest_circ_dia:r=>r.chestcircumference/PI, waist_b:r=>r.waistbreadth, hip_b:r=>r.hipbreadth, buttock_circ_dia:r=>r.buttockcircumference/PI,
 chest_d:r=>r.chestdepth, waist_d:r=>r.waistdepth, buttock_d:r=>r.buttockdepth,
 thigh_dia:r=>r.thighcircumference/PI, lowthigh_dia:r=>r.lowerthighcircumference/PI, calf_dia:r=>r.calfcircumference/PI, ankle_dia:r=>r.anklecircumference/PI, bimalleolar:r=>r.bimalleolarbreadth,
 biceps_dia:r=>r.bicepscircumferenceflexed/PI, forearm_dia:r=>r.forearmcircumferenceflexed/PI, wrist_dia:r=>r.wristcircumference/PI, upperarm_len:r=>r.acromionradialelength, forearm_len:r=>r.radialestylionlength, hand_len:r=>r.handlength, hand_b:r=>r.handbreadth,
 foot_len:r=>r.footlength, foot_b:r=>r.footbreadthhorizontal, heel_b:r=>r.heelbreadth, span:r=>r.span, sitting_h:r=>r.sittingheight };
function fit(xs,ys){const n=xs.length,mx=xs.reduce((a,b)=>a+b)/n,my=ys.reduce((a,b)=>a+b)/n;let sxy=0,sxx=0;for(let i=0;i<n;i++){sxy+=(xs[i]-mx)*(ys[i]-my);sxx+=(xs[i]-mx)**2}const b=sxy/sxx;return{a:my-b*mx,b,my}}
const out=[];const FIT={};
for(const s of 'FM'){const R=D[s];const b=R.map(r=>r.bmi).sort((x,y)=>x-y);const q=p=>b[Math.floor(p*(b.length-1))].toFixed(1);
 out.push(`== ${s} n ${R.length} BMI pct 1 ${q(.01)} 5 ${q(.05)} 25 ${q(.25)} 50 ${q(.5)} 75 ${q(.75)} 95 ${q(.95)} 99 ${q(.99)} max ${q(1)}`);FIT[s]={};
 for(const [k,f] of Object.entries(cols)){const ys=R.map(r=>f(r)/r.stature);const F=fit(R.map(r=>r.bmi),ys);FIT[s][k]=F;
  out.push(`${s} ${k.padEnd(16)} mean/stature ${F.my.toFixed(4)}  at BMI 20 ${(F.a+F.b*20).toFixed(4)}  27 ${(F.a+F.b*27).toFixed(4)}  34 ${(F.a+F.b*34).toFixed(4)}  change 20->34 ${(100*F.b*14/(F.a+F.b*20)).toFixed(0)} %`)}}
out.push('== F / M per stature at BMI 20');for(const k of Object.keys(cols)){const v=s=>FIT[s][k].a+FIT[s][k].b*20;out.push(`${k.padEnd(16)} ${(v('F')/v('M')).toFixed(3)}`)}
// ratios
for(const s of 'FM'){const v=(k,b)=>FIT[s][k].a+FIT[s][k].b*b;for(const b of [20,27,34]) out.push(`${s} BMI ${b}: head_b/bideltoid ${(v('head_b',b)/v('bideltoid',b)).toFixed(3)} head_h/stature ${v('head_h_est',b).toFixed(3)} (1/${(1/v('head_h_est',b)).toFixed(1)} heads) neck/head_b ${(v('neck_dia',b)/v('head_b',b)).toFixed(3)} neck_len/head_h ${(v('neck_len_est',b)/v('head_h_est',b)).toFixed(3)} bideltoid/biacromial ${(v('bideltoid',b)/v('biacromial',b)).toFixed(3)} calf/knee(lowthigh) ${(v('calf_dia',b)/v('lowthigh_dia',b)).toFixed(3)} ankle/calf ${(v('ankle_dia',b)/v('calf_dia',b)).toFixed(3)} thigh/calf ${(v('thigh_dia',b)/v('calf_dia',b)).toFixed(3)} wrist/forearm ${(v('wrist_dia',b)/v('forearm_dia',b)).toFixed(3)} forearm/biceps ${(v('forearm_dia',b)/v('biceps_dia',b)).toFixed(3)} chest_circ_dia/chest_b ${(v('chest_circ_dia',b)/v('chest_b',b)).toFixed(3)} hand_len/head_h ${(v('hand_len',b)/v('head_h_est',b)).toFixed(3)}`)}
fs.writeFileSync('study_out.txt',out.join('\n'));console.log(out.join('\n'));
