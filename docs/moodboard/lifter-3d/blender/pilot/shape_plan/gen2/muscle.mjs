// two-marker fit: measure/stature = a + bF*W + bM*A ; W = waist circumference/stature (fat marker), A = forearm circumference flexed/stature (muscle marker). read only.
import fs from 'fs';
const dir='../balance/ansur/';
function load(f){const L=fs.readFileSync(dir+f,'latin1').split(/\r?\n/).filter(x=>x.length>10);const H=L[0].split(',').map(s=>s.trim().toLowerCase());
  return L.slice(1).map(l=>{const c=l.split(',');const o={};H.forEach((h,i)=>o[h]=+c[i]);return o})}
const D={F:load('ANSUR_II_FEMALE_Public.csv'),M:load('ANSUR_II_MALE_Public.csv')};const PI=Math.PI;
const cols={bideltoid:r=>r.bideltoidbreadth,biacromial:r=>r.biacromialbreadth,chest_b:r=>r.chestbreadth,chest_d:r=>r.chestdepth,chest_circ_dia:r=>r.chestcircumference/PI,interscye:r=>r.interscyei,waist_b:r=>r.waistbreadth,waist_d:r=>r.waistdepth,hip_b:r=>r.hipbreadth,buttock_d:r=>r.buttockdepth,
 thigh_dia:r=>r.thighcircumference/PI,lowthigh_dia:r=>r.lowerthighcircumference/PI,calf_dia:r=>r.calfcircumference/PI,ankle_dia:r=>r.anklecircumference/PI,biceps_dia:r=>r.bicepscircumferenceflexed/PI,forearm_dia:r=>r.forearmcircumferenceflexed/PI,wrist_dia:r=>r.wristcircumference/PI,
 neck_dia:r=>r.neckcircumference/PI,neckbase_dia:r=>r.neckcircumferencebase/PI,head_b:r=>r.headbreadth,face_b:r=>r.bizygomaticbreadth,hand_b:r=>r.handbreadth,shoulder_circ_dia:r=>r.shouldercircumference/PI};
function fit2(X1,X2,Y){const n=Y.length,m=a=>a.reduce((x,y)=>x+y)/n,m1=m(X1),m2=m(X2),my=m(Y);let s11=0,s22=0,s12=0,s1y=0,s2y=0,syy=0;
 for(let i=0;i<n;i++){const a=X1[i]-m1,b=X2[i]-m2,c=Y[i]-my;s11+=a*a;s22+=b*b;s12+=a*b;s1y+=a*c;s2y+=b*c;syy+=c*c}
 const det=s11*s22-s12*s12,b1=(s1y*s22-s2y*s12)/det,b2=(s2y*s11-s1y*s12)/det;const r2=(b1*s1y+b2*s2y)/syy;return{a:my-b1*m1-b2*m2,b1,b2,r2,my}}
const out=[];
for(const s of 'FM'){const R=D[s];const W=R.map(r=>r.waistcircumference/PI/r.stature),A=R.map(r=>r.forearmcircumferenceflexed/PI/r.stature);
 const pc=(a,p)=>{const b=[...a].sort((x,y)=>x-y);return b[Math.floor(p*(b.length-1))]};
 out.push(`== ${s}: W (waist dia/stature) pct 2 ${pc(W,.02).toFixed(4)} 50 ${pc(W,.5).toFixed(4)} 98 ${pc(W,.98).toFixed(4)} | A (forearm dia/stature) pct 2 ${pc(A,.02).toFixed(4)} 50 ${pc(A,.5).toFixed(4)} 98 ${pc(A,.98).toFixed(4)}`);
 // residual A at constant W: spread
 const f=fit2(W,W.map((w,i)=>w*0+1e-9*i),A);
 const dA=(pc(A,.98)-pc(A,.02)), dW=pc(W,.98)-pc(W,.02);
 const F={};for(const [k,fn] of Object.entries(cols)) F[k]=fit2(W,A,R.map(r=>fn(r)/r.stature));
 for(const k of Object.keys(cols)){const q=F[k];const base=q.a+q.b1*pc(W,.02)+q.b2*pc(A,.02);
  out.push(`${s} ${k.padEnd(18)} lean-thin value ${base.toFixed(4)} | fat: per W unit ${q.b1.toFixed(3)} (2->98 pct of W: +${(100*q.b1*dW/base).toFixed(0)} %) | muscle: per A unit ${q.b2.toFixed(3)} (2->98 pct of A: +${(100*q.b2*dA/base).toFixed(0)} %), relative to biceps ${(q.b2/F.biceps_dia.b2).toFixed(2)} | R2 ${q.r2.toFixed(2)}`)}}
fs.writeFileSync('muscle_out.txt',out.join('\n'));console.log(out.join('\n'));
