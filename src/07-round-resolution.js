// ===== Round resolution =====
const wait=ms=>new Promise(r=>setTimeout(r,ms));
async function doors(s){if(document.body.classList.contains("shut")!==!!s)sfx("door");document.body.classList.toggle("shut",!!s);await wait(520)}
function sim(A,D,fort){let g=0;const tur=Array.from({length:fort*2},()=>({hp:1,H:130+fort*40,d:16+fort*5}));const al=a=>a.filter(u=>u.hp>0),hit=(us,ts,f)=>{for(const u of us){const t=pick(ts.filter(x=>x.hp>0));if(!t)return;t.hp-=(u.d||C[u.c].dps*(.5+.5*u.hp))*rnd(.2,1.8)*f/(t.H||C[t.c].hp);if(t.hp<=0&&u.k!==undefined)u.k++}};
 while(al(A).length&&al(D).length&&g++<500){const a=al(A),d=al(D);hit(a,[...d,...al(tur)],1);hit([...d,...al(tur)],a,1.05)}return al(A).length>0&&!al(D).length}
function capture(i,e,us){const t=S.t[i];t.o=e;t.fort=Math.max(0,t.fort-1);if(t.fac)t.fac.bays=t.fac.bays.map(()=>null);t.u=us.slice(0,10)}
function home(us,e,near){for(const u of us){if(u.hp<=0)continue;const c=[u.hm,...M.T[near].nb].find(k=>k!==undefined&&S.t[k].o===e&&S.t[k].u.length<10);if(c!==undefined)S.t[c].u.push(u);delete u.hm}}
async function endTurn(){if(busy)return;busy=true;sel=-1;sending=false;const log=[],me=S.me,T=S.t,say=(e,s)=>log.push([emp(e).c,s]);
 EMP.forEach((_,e)=>{if(e!==me)aiPlan(e)});await doors(1);$("panel").classList.add("hide");
 const G={};T.forEach((t,i)=>{t.u=t.u.filter(u=>{if(u.ord===undefined)return true;const k=t.o+"_"+u.ord;(G[k]??={e:t.o,to:u.ord,u:[]}).u.push(u);u.hm=i;delete u.ord;return false})});
 for(const g of Object.values(G).sort(()=>rnd()-.5)){const t=T[g.to],nm=M.T[g.to].name,d=t.o;
  if(g.u.length>10)home(g.u.splice(10),g.e,g.to);
  if(d===g.e){const r=10-t.u.length;t.u.push(...g.u.slice(0,r));home(g.u.slice(r),g.e,g.to);continue}
  if(!t.u.length){capture(g.to,g.e,g.u);if(d===me)say(g.e,`${emp(g.e).name} took ${nm} from you. Nobody was guarding it.`);else if(g.e===me)say(me,`You occupied ${nm}.`);else if(d>=0)say(g.e,`${emp(g.e).name} took ${nm} from ${emp(d).name}.`);continue}
  let win,man=false;const inv=g.e===me||d===me,b={A:g.u,D:t.u,ae:g.e,de:d,fort:t.fort,cap:t.cap,fac:!!t.fac,bio:M.T[g.to].bio,name:nm};
  if(inv&&S.mode!=="strat"){paintMap();await doors(0);const c=await askBattle(b);man=c==="fight"&&!!GL;if(man){const r=await runBattle(b);win=r.win;t.fort=Math.min(t.fort,r.fort);if(r.capLost)t.cap=0;if(r.facLost)t.fac=null;$("map").classList.remove("hide");$("ui").classList.remove("hide");music("map")}await doors(1)}
  if(!man)win=sim(g.u,t.u,t.fort);
  const A=g.u.filter(u=>u.hp>0),D=t.u.filter(u=>u.hp>0);
  if(win){t.u=[];capture(g.to,g.e,A);if(D.length&&d>=0)home(D,d,g.to)}else{t.u=D;home(A,g.e,g.to)}
  if(inv)say(win?g.e:d,win?`${g.e===me?"You":emp(g.e).name} conquered ${nm}, losing ${g.u.length-A.length} of ${g.u.length} machines.`:`${d===me?"You":emp(d).name} held ${nm} against ${g.e===me?"your attack":emp(g.e).name}.`);
  else if(win&&d>=0)say(g.e,`${emp(g.e).name} conquered ${nm} from ${emp(d).name}.`)}
 EMP.forEach((_,e)=>{const s=supply(e);S.cr[e]+=Math.round(income(e)*(e===me?1:[.75,1,1.3][S.diff]));
  for(const i of own(e)){const t=T[i],ok=s.has(i);t.u.forEach(u=>{delete u.mv;delete u.hm;if(ok)u.hp=Math.min(1,u.hp+(t.fac?.5:.25))});
   if(t.fac&&ok)t.fac.bays=t.fac.bays.map(b=>{if(!b)return b;b.l-=t.fac.lvl;if(b.l>0)return b;b.l=0;if(t.u.length>=10)return b;t.u.push(mk(b.c));if(e===me)say(me,`${C[b.c].n} ready in ${M.T[i].name}.`);return null})}
  if(!own(e).length&&!S.dead.includes(e)){S.dead.push(e);say(e,`${emp(e).name} has been wiped out.`)}});
 S.turn++;const mine=own(me).length,over=!mine?"lose":mine>=M.n*.7||S.dead.filter(e=>e!==me).length===4?"win":null;
 sel=own(me).find(i=>T[i].cap)??own(me)[0]??-1;picked=new Set(sel<0?[]:T[sel].u.map(u=>u.id));$("panel").classList.remove("hide");paintMap();refresh();save();await doors(0);busy=false;
 if(over){try{localStorage.removeItem("colossus1")}catch(e){}modal(`<h2>${over==="win"?"The continent is yours":"Your empire has fallen"}</h2><p>${over==="win"?`You hold ${mine} of ${M.n} countries after ${S.turn-1} rounds.`:`You lasted ${S.turn-1} rounds.`}</p><button class="go" data-a="quit">Back to title</button>`)}
 else if(log.length)modal(`<h2>Round ${S.turn-1} report</h2><div class="log">${log.map(([c,s])=>`<p style="--c:${c}">${s}</p>`).join("")}</div><button class="go" data-a="close">Plan round ${S.turn}</button>`)}
let modalDone=null;
function modal(h){$("modal").firstElementChild.innerHTML=h;$("modal").classList.remove("hide");$("modal").querySelector(".go")?.focus({preventScroll:true})}
function closeModal(){$("modal").classList.add("hide")}
const img=(c,e=S?.me??0)=>`<img alt="" src="${portraits[c]||"data:image/gif;base64,R0lGODlhAQABAAAAACw="}">`;
function askBattle(b){const a=power(b.A),d=power(b.D)+[0,350,800,1500][b.fort],p=Math.round(a/(a+d)*100),side=(e,us,x)=>`<div><h3 style="color:${emp(e).c}">${emp(e).name}</h3><p class="dim">${x}</p><div class="row">${us.map(u=>img(u.c)).join("")}</div></div>`;
 modal(`<h2>Battle for ${b.name}</h2><p>${BIO[b.bio].n}: ${BIO[b.bio].note}.</p><div class="vs">${side(b.ae,b.A,"Attacking with "+b.A.length)}${side(b.de,b.D,"Defending with "+b.D.length+(b.fort?", "+FORT[b.fort].toLowerCase()+" fort":""))}</div><div><p class="dim">Balance of strength: ${p} to ${100-p}</p><div class="odds"><s style="width:${p}%;background:${emp(b.ae).c}"></s><s style="width:${100-p}%;background:${emp(b.de).c}"></s></div></div><div class="row"><button class="go" data-a="fight" ${GL?"":"disabled"}>Take command</button><button data-a="auto">Resolve automatically</button></div>`);
 return new Promise(r=>modalDone=r)}

