// ===== Sound effects: layered and pre-rendered, so they hit hard but cost little to play =====
let AC=null,mute=false,sBus=null,mDuck=null;const last={},SND={},SR=32000;
// noise layer: {n:1,lp:[from,to],...}  tone layer: {f:[from,to],w:"sine|saw|sq"}  k decay, a attack, d delay, v level, cr crackle rate
const nz=(v,lp,k,o={})=>({n:1,v,lp,k,...o}),tn=(v,f,k,o={})=>({f,v,k,w:"sine",...o});
const REC={
 mg:[.2,3.2,nz(1,[9000,1500],.014),tn(1.1,[210,62],.04),nz(.7,[1900,260],.05)],
 ac:[.7,3.6,nz(1,[10000,800],.022),tn(1.6,[165,38],.12),nz(1,[1500,140],.17),tn(.14,[640,600],.08)],
 shot:[.9,4,nz(1.2,[8000,400],.06),tn(1.6,[140,34],.17),nz(.8,[900,100],.24),nz(.3,[6000,2500],.012,{d:.34}),nz(.35,[4500,1800],.016,{d:.44})],
 pulse:[.4,2.6,tn(.7,[1900,150],.07,{w:"saw"}),tn(1.1,[300,48],.11),nz(.6,[8000,900],.025)],
 flame:[.34,2.2,nz(1,[1500,420],.13,{a:.03}),nz(.6,[300,120],.15,{a:.02}),nz(.5,[4000,2000],.1,{cr:90})],
 rail:[1.7,3.8,nz(1.3,[13000,700],.07),tn(.7,[3400,70],.2,{w:"saw"}),tn(1.8,[120,25],.4),nz(.6,[800,70],.5)],
 srm:[.9,2.6,nz(1,[600,4200],.26,{a:.015}),tn(1.2,[130,42],.12),nz(.7,[5000,500],.03)],
 lrm:[1.3,2.6,...[0,.075,.15,.225,.3].flatMap(d=>[nz(.8,[700,3800],.2,{a:.012,d}),tn(.8,[125,45],.09,{d})])],
 mortar:[.9,3,tn(2,[105,32],.2),nz(.8,[900,120],.13),nz(.5,[6000,900],.012)],
 boom:[1.9,3.4,nz(1.2,[11000,300],.04),tn(1.9,[115,25],.34),nz(1.2,[1500,70],.42),nz(.7,[3500,700],.5,{cr:60,d:.08})],
 bigboom:[3.4,3.8,nz(1.3,[11000,250],.06),tn(2.2,[88,19],.75),nz(1.4,[1100,45],.95),tn(1.3,[70,22],.4,{d:.17}),nz(.8,[2500,200],.5,{d:.16}),nz(.7,[3000,500],1,{cr:45,d:.2})],
 crumble:[2.2,3,nz(1,[900,90],.7,{a:.03}),nz(1.1,[2600,500],.7,{cr:70}),...[.05,.24,.4,.62].map(d=>tn(1.1,[rnd(80,110),30],.13,{d}))],
 crack:[.8,2.8,...[0,.05,.085,.19,.31].map((d,i)=>nz(1-i*.12,[12000,2600],.012,{d})),tn(.8,[1100,140],.05),tn(1.2,[95,34],.16,{d:.19})],
 erupt:[4,3.2,nz(1.5,[700,55],1.3,{a:.25}),tn(1.7,[60,21],1.2,{a:.12}),nz(.6,[2600,400],1.2,{cr:40,d:.2})],
 wind:[4,1.4,nz(1,[420,900],1.7,{a:1}),nz(.5,[1700,700],1.4,{a:1.3})],
 stomp:[.45,2.8,tn(1.7,[88,27],.11),nz(.7,[700,110],.06),tn(.13,[370,340],.05),nz(.2,[3500,1200],.012,{d:.07})],
 clang:[.5,2.4,nz(1,[9000,3000],.01),tn(.55,[523,515],.1),tn(.4,[1217,1205],.08),tn(.3,[1873,1860],.06),tn(.8,[170,70],.05)],
 hurt:[.7,3.6,tn(1.6,[135,36],.14),nz(1,[4500,250],.05),tn(.4,[331,318],.17),tn(.3,[817,800],.1),nz(.5,[700,90],.2)],
 kill:[2.4,3.4,nz(1.2,[10000,300],.05),tn(2,[100,20],.5),nz(1,[1400,60],.6),tn(.45,[150,38],.6,{w:"saw",d:.12}),nz(.6,[5000,1500],.5,{cr:35,d:.15}),tn(.35,[430,380],.3,{d:.1})],
 hot:[.8,2.4,tn(.6,[640,630],.09,{w:"sq"}),tn(.6,[480,470],.14,{w:"sq",d:.2}),nz(.7,[5000,1500],.3,{a:.05,d:.3})],
 ui:[.09,2,nz(.8,[6000,1800],.006),tn(.6,[900,300],.012)],
 order:[.3,2,tn(.5,[520,520],.03,{w:"sq"}),tn(.5,[780,780],.05,{w:"sq",d:.07}),nz(.35,[3000,1500],.07)],
 door:[1.8,3.4,nz(.35,[520,300],.28,{a:.1}),tn(.25,[62,48],.4,{w:"saw",a:.08}),tn(2.2,[92,24],.3,{d:.44}),nz(1.3,[5000,150],.1,{d:.44}),tn(.3,[290,280],.25,{d:.45}),nz(.5,[2500,900],.03,{d:.62})]};
const LV={mg:.42,ac:.75,shot:.85,pulse:.5,flame:.34,rail:.95,srm:.55,lrm:.6,mortar:.85,boom:.95,bigboom:1.15,crumble:.8,crack:.75,erupt:1.05,wind:.4,stomp:.5,clang:.3,hurt:.75,kill:1.1,hot:.4,ui:.25,order:.28,door:.75};
function bake([dur,drive,...L]){const N=dur*SR|0,o=new Float32Array(N);for(const l of L){const s=(l.d||0)*SR|0,at=Math.max(1,(l.a||.0008)*SR),tj=rnd(.94,1.06);let ph=0,a=0,b=0,c=0;for(let i=s,j=0;i<N;i++,j++){const t=j/SR,e=(j<at?j/at:Math.exp(-(j-at)/SR/l.k));if(e<.0006&&j>at)break;const q=Math.exp(-t/(l.k*.6)),A=l.n?l.lp:l.f,f=A[1]+(A[0]-A[1])*q;let x;
  if(l.n){x=l.cr?(Math.random()<l.cr/SR?(Math.random()<.5?-1:1)*26*Math.random():0):Math.random()*2-1;const g=1-Math.exp(-TAU*f/SR);a+=g*(x-a);b+=g*(a-b);x=b*(l.cr?1.6:Math.min(5,1+900/f*1.4))}else{ph+=f*tj/SR;const p=ph%1;x=l.w==="saw"?p*2-1:l.w==="sq"?(p<.5?.8:-.8):Math.sin(ph*TAU)}o[i]+=x*e*l.v}}
 let m=0,dc=0,y=0;for(let i=0;i<N;i++){let v=Math.tanh(o[i]*drive*.6);y=v-dc;dc+=(v-dc)*.0015;v=y*Math.min(1,(N-i)/(SR*.03));o[i]=v;m=Math.max(m,Math.abs(v))}const bf=AC.createBuffer(1,N,SR);for(let i=0;i<N;i++)o[i]*=.95/(m||1);bf.copyToChannel(o,0);return bf}
function sfxBus(){sBus=AC.createGain();const c=AC.createDynamicsCompressor(),v=AC.createConvolver(),w=AC.createGain(),n=AC.sampleRate*1.5|0,ir=AC.createBuffer(2,n,AC.sampleRate);for(let ch=0;ch<2;ch++){const d=ir.getChannelData(ch);let l=0;for(let i=0;i<n;i++){l+=(Math.random()*2-1-l)*.22;d[i]=l*Math.pow(1-i/n,3.2)}}v.buffer=ir;w.gain.value=.34;c.threshold.value=-9;c.knee.value=8;c.ratio.value=7;c.attack.value=.004;c.release.value=.14;sBus.connect(c);sBus.connect(v).connect(w).connect(c);c.connect(AC.destination)}
function sfx(t,vol=1,x,z){if(mute||!AC||!sBus||!SND[t])return;const n=AC.currentTime;if(n-(last[t]||0)<(t==="flame"?.09:t==="clang"?.07:.045))return;last[t]=n;let pan=0,cut=20000;if(x!==undefined&&B){const d=Math.hypot(x-B.cx,z-B.cz);pan=clamp((x-B.cx)/42,-.85,.85);cut=clamp(16000*Math.exp(-Math.max(0,d-14)/24),420,20000)}
 const s=AC.createBufferSource(),g=AC.createGain(),q=AC.createBiquadFilter();s.buffer=pick(SND[t]);s.playbackRate.value=t==="ui"||t==="order"||t==="hot"||t==="door"?1:rnd(.9,1.09);q.type="lowpass";q.frequency.value=cut;g.gain.value=LV[t]*vol;s.connect(q).connect(g);if(AC.createStereoPanner){const p=AC.createStereoPanner();p.pan.value=pan;g.connect(p).connect(sBus)}else g.connect(sBus);s.start();
 if(mDuck&&vol>.45&&(t==="bigboom"||t==="kill"||t==="erupt"||t==="rail")){mDuck.gain.cancelScheduledValues(n);mDuck.gain.setTargetAtTime(.35,n,.02);mDuck.gain.setTargetAtTime(1,n+.35,.35)}}
function wake(){if(AC){if(AC.state!=="running")AC.resume();return}try{AC=new(window.AudioContext||webkitAudioContext)();AC.nb=AC.createBuffer(1,AC.sampleRate*2,AC.sampleRate);const d=AC.nb.getChannelData(0);for(let i=0;i<d.length;i++)d[i]=Math.random()*2-1;sfxBus();const ks=["ui","door","order",...Object.keys(REC)].filter((k,i,a)=>a.indexOf(k)===i);const nx=()=>{const k=ks.shift();if(!k)return;SND[k]=Array.from({length:["mg","ac","boom","stomp","clang","shot"].includes(k)?3:1},()=>bake(REC[k]));setTimeout(nx,4)};nx()}catch(e){}}
addEventListener("pointerdown",wake,true);addEventListener("keydown",wake,true);

