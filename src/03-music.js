// ===== Music: an original score, played by the browser =====
// Each part: n bars, then which layers play. b pulse, h low hits, l lead line, p pads, d drums, f falling sweep into the next part
const RA=[40,40,36,36,38,38,35,35],RB=[40,43,45,45,36,38,35,35],Q=n=>[36,38,43].includes(n)?4:3;
// lead lines: [step, note, length in steps]
const LA=[[0,71,12],[12,74,4],[16,76,16],[32,79,8],[40,78,8],[48,72,16],[64,69,6],[70,74,10],[80,78,16],[96,75,12],[108,78,4],[112,83,14]];
const LB=[[0,83,10],[10,79,6],[16,86,14],[32,84,8],[40,81,8],[48,76,14],[64,79,6],[70,84,10],[80,81,8],[88,86,8],[96,87,20],[118,83,8]];
const TUNES={
 title:{bpm:134,form:[{n:4,b:1},{n:8,b:1,h:1,p:1},{n:2,b:2,f:1},{n:8,b:1,h:1,l:LA,p:1},{n:2,b:2},{n:2,b:3,f:1},{n:8,b:1,h:1,l:LB,r:RB,p:1,d:1},{n:8,b:1,h:1,l:LA,p:1,d:1,up:1},{n:2,b:3,f:1}]},
 map:{bpm:96,form:[{n:8,b:4,p:1},{n:8,b:4,p:1,l:LA,soft:1},{n:8,b:4,p:1,r:RB}]},
 battle:{bpm:140,form:[{n:4,b:1,h:1,d:1},{n:8,b:1,h:1,d:2,p:1},{n:8,b:1,h:1,d:2,l:LB,r:RB},{n:2,b:3,f:1},{n:8,b:1,h:1,d:2,l:LA,p:1},{n:4,b:1,h:1,d:1}]}};
let mOff=false,mNow=null,mWant=null,mT=0,mS=0,mBus=null,own_=null;try{mOff=localStorage.getItem("colossusMusic")==="0"}catch(e){}
function music(k){mWant=k;if(own_){mute||mOff?own_.pause():own_.play().catch(()=>{});return}if(k!==mNow){mNow=k;mS=0;mT=AC?AC.currentTime+.15:0}}
const mf=n=>440*2**((n-69)/12);
function env(t,v,at,d,rel){const g=AC.createGain();g.gain.setValueAtTime(.0001,t);g.gain.linearRampToValueAtTime(v,t+at);if(rel){g.gain.setValueAtTime(v,t+d);g.gain.linearRampToValueAtTime(.0001,t+d+rel)}else g.gain.exponentialRampToValueAtTime(.0004,t+d);g.connect(mBus);return g}
// two-operator FM, the sound-card voice of the time
function fm(f,t,d,v,ratio,idx,o={}){const c=AC.createOscillator(),m=AC.createOscillator(),i=AC.createGain(),end=t+d+(o.rel||0)+.03;c.frequency.setValueAtTime(f,t);if(o.from){c.frequency.setValueAtTime(o.from,t);c.frequency.exponentialRampToValueAtTime(f,t+.07)}m.frequency.value=f*ratio;i.gain.setValueAtTime(f*idx,t);i.gain.exponentialRampToValueAtTime(Math.max(.1,f*idx*(o.hold||.08)),t+d);m.connect(i).connect(c.frequency);if(o.vib){const l=AC.createOscillator(),lg=AC.createGain();l.frequency.value=5.4;lg.gain.setValueAtTime(0,t);lg.gain.linearRampToValueAtTime(f*.007,t+Math.min(d,.9));l.connect(lg).connect(c.frequency);l.start(t);l.stop(end)}c.connect(env(t,v,o.at||.004,d,o.rel));c.start(t);m.start(t);c.stop(end);m.stop(end)}
function saw(f,t,d,v,cut,o={}){const a=AC.createOscillator(),q=AC.createBiquadFilter();a.type="sawtooth";a.frequency.setValueAtTime(f,t);if(o.to)a.frequency.exponentialRampToValueAtTime(o.to,t+d);if(o.det)a.detune.value=o.det;q.type="lowpass";q.Q.value=o.q||1;q.frequency.setValueAtTime(cut,t);if(o.cut2)q.frequency.exponentialRampToValueAtTime(o.cut2,t+d);a.connect(q).connect(env(t,v,o.at||.005,d,o.rel));a.start(t);a.stop(t+d+(o.rel||0)+.03)}
function hiss(t,d,v,f,o={}){const s=AC.createBufferSource(),q=AC.createBiquadFilter();s.buffer=AC.nb;s.loop=true;q.type=o.ty||"highpass";q.frequency.setValueAtTime(f,t);if(o.to)q.frequency.exponentialRampToValueAtTime(o.to,t+d);s.connect(q).connect(env(t,v,o.at||.002,d));s.start(t,rnd());s.stop(t+d+.03)}
function mkBus(){mBus=AC.createGain();const c=AC.createDynamicsCompressor(),dl=AC.createDelay(1),fb=AC.createGain(),wet=AC.createGain(),hp=AC.createBiquadFilter();c.threshold.value=-14;c.ratio.value=5;hp.type="highpass";hp.frequency.value=300;dl.delayTime.value=.33;fb.gain.value=.38;wet.gain.value=.3;mBus.connect(c);mBus.connect(hp).connect(dl);dl.connect(fb).connect(dl);dl.connect(wet).connect(c);mDuck=AC.createGain();c.connect(mDuck).connect(AC.destination)}
function tick16(T,step,t,s){const total=T.form.reduce((a,p)=>a+p.n,0);let bar=(step>>4)%total,p;for(p of T.form){if(bar<p.n)break;bar-=p.n}const st=step&15,ps=bar*16+st,r=(p.r||RA)[bar%8],q=Q(r),last=bar===p.n-1;
 // driving low pulse
 if(p.b===1){const acc=[1,.45,.6,.9,.45,.7,1,.45,.6,.9,.45,.7,1,.5,.8,.6][st];fm(mf(r-12+(st===14?12:0)),t,s*1.1,.2*acc,1,2.6);if(acc>.8)saw(mf(r),t,s*1.5,.09,620,{cut2:140,q:5})}
 else if(p.b===2&&st%2===0)fm(mf(28),t,s*1.6,.2,1,1.6+bar);
 else if(p.b===3)fm(mf(r+(st%4===3?7:0)),t,s*.8,.1+.1*(ps/(p.n*16)),2,2+3*ps/(p.n*16));
 else if(p.b===4&&[0,3,6,10].includes(st))fm(mf(r-12+(st===10?7:0)),t,s*3.2,.15,1,1.4);
 // huge low hits, every second bar
 if(p.h&&bar%2===0&&[0,3,6].includes(st)){const n=r-12+[0,q,5][st/3];fm(mf(n+12),t,s*(st===6?9:3.4),.3,1,4.2,{hold:.15,from:mf(n+19)});saw(mf(n+24),t,s*(st===6?8:3),.07,1500,{cut2:200,q:2});fm(41,t,.5,.32,1,.4,{from:130})}
 if(p.h&&bar%2===1&&st===10)fm(mf(r),t,s*5,.2,1,3.4,{hold:.15});
 if(p.p&&st===0&&bar%2===0)for(const i of[0,q,7])for(const d of[-8,8])saw(mf(r+12+i),t,s*28,.017,260,{cut2:900,det:d,at:s*8,rel:s*4});
 if(p.l)for(const[a,n0,len]of p.l)if(a===ps%128){const n=n0+(p.up&&bar>3?0:0),v=p.soft?.045:.075,d=len*s*.94;fm(mf(n),t,d,v,1,1.1,{at:p.soft?.18:.07,hold:.75,vib:1,rel:.12});fm(mf(n-12),t,d,v*.75,2,.9,{at:.1,hold:.6,rel:.12});saw(mf(n),t,d,v*.3,900,{cut2:2800,at:d*.5,det:6,rel:.1});if(p.up)fm(mf(n-(Q(r)===3?5:5)),t,d,v*.4,1,.8,{at:.1,hold:.6,rel:.1})}
 if(p.f&&bar===0&&st===0){const d=p.n*16*s;hiss(t,d*.62,.11,500,{ty:"bandpass",to:5200,at:d*.55})}
 if(p.f&&last&&st===4){saw(3300,t,s*12,.075,5200,{to:110,cut2:500,q:3});saw(3340,t,s*12,.05,5200,{to:82,cut2:400})}
 if(p.d){if(st===0||st===8||p.d>1&&(st===11||st===3&&bar%2))fm(44,t,.17,.42,1,.3,{from:160});if(st===4||st===12){hiss(t,.17,.17,1100);fm(170,t,.1,.13,1.5,2)}if(p.d>1?st%2===0:st%4===2)hiss(t,.035,.05,7000);if(last&&st>11)fm(mf(50-(st-12)*3),t,.14,.26,1,.5,{from:mf(60-(st-12)*3)})}
 else if(T.bpm<100&&st===0&&bar%4===0)fm(41,t,1.1,.26,1,.4,{from:95})}
setInterval(()=>{if(!AC||AC.state!=="running"||!mNow||own_)return;if(!mBus)mkBus();mBus.gain.value=mute||mOff||document.hidden?0:mNow==="battle"?.5:mNow==="map"?1.15:.58;if(mT<AC.currentTime-.3)mT=AC.currentTime+.05;const T=TUNES[mNow],s=60/T.bpm/4;while(mT<AC.currentTime+.28){tick16(T,mS++,mT,s);mT+=s}},60);
// a music file of the player's own stays in this browser only
function ownDB(mode,f){return new Promise((r,j)=>{const q=indexedDB.open("colossus",1);q.onupgradeneeded=()=>q.result.createObjectStore("m");q.onerror=j;q.onsuccess=()=>{const t=q.result.transaction("m",mode),x=f(t.objectStore("m"));t.oncomplete=()=>r(x.result);t.onerror=j}})}
// recordings often trail off into silence: loop just the music at the start
async function trimOwn(b,el){try{const c=new OfflineAudioContext(1,1,8000),d=(await c.decodeAudioData(await b.arrayBuffer())).getChannelData(0),R=[];for(let i=0;i+8000<=d.length;i+=8000){let q=0;for(let k=i;k<i+8000;k++)q+=d[k]*d[k];R.push(Math.sqrt(q/8000))}const m=[...R.slice(0,60)].sort((a,b)=>a-b),ref=m[m.length>>1]*.3;let end=0;for(let i=20;i<R.length-4;i++)if([0,1,2,3].every(k=>R[i+k]<ref)){end=i+.4;break}if(end)el.ontimeupdate=()=>{if(el.currentTime>end)el.currentTime=0};el.end_=end}catch(e){}}
function useOwn(b){if(own_){own_.pause();URL.revokeObjectURL(own_.src);own_=null}if(b){own_=new Audio(URL.createObjectURL(b));own_.loop=true;own_.volume=.5;trimOwn(b,own_);own_.onerror=()=>{own_=null;const w=mWant;mNow=null;music(w)}}else mNow=null;music(mWant)}
try{ownDB("readonly",s=>s.get("song")).then(b=>b&&useOwn(b)).catch(()=>{})}catch(e){}
addEventListener("pointerdown",()=>{if(own_&&own_.paused&&!mute&&!mOff)own_.play().catch(()=>{})});
document.addEventListener("visibilitychange",()=>{if(own_)document.hidden||mute||mOff?own_.pause():own_.play().catch(()=>{})});

