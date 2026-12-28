// ===== Campaign state =====
let S=null,sel=-1,picked=new Set,sending=false,busy=false,uid=1,portraits=[];
const mk=(c,hp=1)=>({id:uid++,c,hp,k:0});
const own=e=>S.t.map((t,i)=>t.o===e?i:-1).filter(i=>i>=0);
const power=us=>us.reduce((a,u)=>a+C[u.c].cost*(.3+.7*u.hp)*(1+Math.min(u.k,5)*.04),0);
const defPow=t=>t.u.length?power(t.u)+[0,350,800,1500][t.fort]:0;
function supply(e){const s=new Set(S.t.map((t,i)=>t.o===e&&t.cap?i:-1).filter(i=>i>=0)),q=[...s];while(q.length)for(const k of M.T[q.pop()].nb)if(S.t[k].o===e&&!s.has(k)){s.add(k);q.push(k)}return s}
function income(e){const s=supply(e);let v=0;S.t.forEach((t,i)=>{if(t.o===e)v+=(s.has(i)?1:.5)*M.T[i].val+(t.cap?160:0)});return Math.round(v)}
function newGame(o){const land=innerWidth>=innerHeight*.9,[w,h]=land?[1180,800]:[800,1120];S={v:2,seed:rnd(1e9)|0,n:+o.size,w,h,me:+o.emp,diff:+o.diff,fog:+o.fog,mode:o.mode,turn:1,cr:EMP.map(()=>1210),dead:[],t:[]};
 M=genMap(S.seed,S.n,w,h);S.t=M.T.map(()=>({o:-1,u:[],cap:0,fort:0,fac:null}));
 const caps=[Math.random()*M.n|0];while(caps.length<5){let b=-1,bi=0;for(const t of M.T){if(caps.includes(t.i))continue;const d=Math.min(...caps.map(c=>Math.hypot(M.T[c].x-t.x,M.T[c].y-t.y)))*rnd(.85,1);if(d>b){b=d;bi=t.i}}caps.push(bi)}
 caps.sort(()=>rnd()-.5).forEach((c,e)=>{S.t[c].o=e;S.t[c].cap=1});
 S.t.forEach((t,i)=>{if(t.o<0&&rnd()<.3)t.u=Array.from({length:1+(rnd()<.4)},()=>mk(rnd()<.7?0:1))});
 sel=caps[S.me];save()}
function save(){try{localStorage.setItem("colossus1",JSON.stringify({...S,uid}))}catch(e){}}
function loadSave(d){S=d;uid=d.uid||1e6;M=genMap(S.seed,S.n,S.w,S.h);if(!S.v){S.v=2;S.t.forEach(t=>t.u.forEach(u=>delete u.ord))}S.t.length=Math.min(S.t.length,M.n);while(S.t.length<M.n)S.t.push({o:-1,u:[],cap:0,fort:0,fac:null});S.t.forEach(t=>t.u.forEach(u=>{if(!M.T[u.ord])delete u.ord}));sel=own(S.me)[0]??-1}
function peek(){try{return JSON.parse(localStorage.getItem("colossus1"))}catch(e){return null}}
// A damaged save must be refused before it loads: some faults only show up later, in the middle of ending a turn.
function usable(d){const int=(v,a,b)=>Number.isInteger(v)&&v>=a&&v<=b,num=Number.isFinite,cls=v=>int(v,0,C.length-1);
 const unit=u=>u&&cls(u.c)&&num(u.hp)&&num(u.k),bay=b=>b===null||b&&cls(b.c)&&num(b.l);
 const land=t=>t&&int(t.o,-1,EMP.length-1)&&int(t.fort,0,3)&&Array.isArray(t.u)&&t.u.every(unit)&&(!t.fac||int(t.fac.lvl,1,3)&&Array.isArray(t.fac.bays)&&t.fac.bays.every(bay));
 return !!d&&num(d.seed)&&int(d.n,5,200)&&int(d.w,200,3000)&&int(d.h,200,3000)&&int(d.me,0,EMP.length-1)&&int(d.diff,0,2)&&num(d.turn)&&Array.isArray(d.cr)&&d.cr.length===EMP.length&&d.cr.every(num)&&Array.isArray(d.dead)&&Array.isArray(d.t)&&d.t.every(land)&&d.t.some(t=>t.o===d.me)}

