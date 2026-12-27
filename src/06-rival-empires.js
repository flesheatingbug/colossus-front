// ===== Rival empires =====
function build(e,cls,t){const b=t.fac?.bays.findIndex(b=>!b);if(b===undefined||b<0||S.cr[e]<C[cls].cost)return false;S.cr[e]-=C[cls].cost;t.fac.bays[b]={c:cls,l:C[cls].wk};return true}
function aiPlan(e){const o=own(e);if(!o.length)return;const T=S.t,sup=supply(e),edge=i=>M.T[i].nb.some(k=>T[k].o!==e),hostile=i=>M.T[i].nb.some(k=>T[k].o!==e&&T[k].o>=0);
 if(!o.some(i=>T[i].cap)&&S.cr[e]>=COST.cap){T[pick(o)].cap=1;S.cr[e]-=COST.cap;return aiPlan(e)}
 const fs=o.filter(i=>T[i].fac);if(fs.length<1+Math.floor(o.length/6)&&S.cr[e]>=COST.fac){const c=o.filter(i=>!T[i].fac&&sup.has(i));if(c.length){const i=pick(c);T[i].fac={bays:[null],lvl:1};S.cr[e]-=COST.fac;fs.push(i)}}
 for(const i of fs){const f=T[i].fac;if(!sup.has(i))continue;if(S.cr[e]>1500&&f.bays.length<4){const n=f.bays.length;S.cr[e]-=n==1?COST.bay2:COST.bay4;while(f.bays.length<n*2)f.bays.push(null)}else if(S.cr[e]>1900&&f.lvl<3){f.lvl++;S.cr[e]-=COST.lvl}
  while(f.bays.includes(null)){const can=C.map((c,k)=>k).filter(k=>C[k].cost<=S.cr[e]*(S.turn<4?1:.8));if(!can.length)break;const k=S.turn<4?can[Math.min(rnd(2)|0,can.length-1)]:can[Math.max(rnd(can.length)|0,rnd(can.length)|0)];if(!build(e,k,T[i]))break}}
 if(S.cr[e]>1000){const c=o.filter(i=>T[i].fort<3&&hostile(i)&&T[i].u.length);if(c.length){const t=T[pick(c)];S.cr[e]-=COST.fort[t.fort];t.fort++}}
 const taken=new Set;
 for(const i of o.sort(()=>rnd()-.5)){const t=T[i];let us=t.u.filter(u=>u.ord===undefined&&!u.mv).sort((a,b)=>power([a])-power([b]));if(!us.length)continue;
  const tg=M.T[i].nb.filter(k=>T[k].o!==e&&!taken.has(k)).sort((a,b)=>defPow(T[a])-defPow(T[b])||M.T[b].val-M.T[a].val);
  for(const k of tg){if(!us.length)break;const d=defPow(T[k]);if(d===0){const u=us.shift();u.ord=k;taken.add(k);continue}
   const keep=hostile(i)&&us.length>2?1:0,force=us.slice(keep);if(power(force)>d*(S.diff==2?1.15:1.35)*rnd(.9,1.25)){force.forEach(u=>u.ord=k);us=us.slice(0,keep);taken.add(k)}}
  if(!edge(i)&&us.length){const seen=new Set([i]),q=[i];let goal=-1;while(q.length&&goal<0){for(const k of M.T[q.shift()].nb)if(T[k].o===e&&!seen.has(k)){seen.add(k);q.push(k);if(edge(k)&&T[k].u.length<9){goal=k;break}}}
   if(goal>=0)for(const u of us)if(T[goal].u.length<10){t.u.splice(t.u.indexOf(u),1);T[goal].u.push(u);u.mv=1}}}}

