// ===== Battle step =====
function weather(dt){B.wx-=dt;const f=scene.fog;
 if(B.bio===2){if(B.storm>0){B.storm-=dt;if(rnd()<.8)part(B.cx+rnd(-45,45),rnd(2,12),B.cz+rnd(-30,30),1,3,.5,["#e8b850","#c88f2c"],.8,.2);if(B.storm<=0)flash("Sandstorm clears",1.5)}else if(B.wx<=0){B.wx=rnd(34,46);B.storm=11;flash("Sandstorm",2);sfx("wind")}
  const k=B.storm>0?1:0;f.near+=((k?46:72)-f.near)*dt*1.5;f.far+=((k?96:190)-f.far)*dt*1.5}
 if(B.bio===0&&rnd()<.6)part(B.cx+rnd(-45,45),rnd(10,26),B.cz+rnd(-32,32),1,2,.42,["#ffffff"],2.4,-1);
 if(B.bio===3&&rnd()<.3)part(B.cx+rnd(-45,45),rnd(6,20),B.cz+rnd(-32,32),1,2,.4,["#8a8494","#ff7a2a","#5a5464"],2.4,.3);
 if(B.bio===3&&B.cones.length&&B.wx<=0&&!B.over){B.wx=rnd(8,13);const c=pick(B.cones),l=B.ms.filter(m=>m.hp>0);sfx("erupt",.9);B.shake=Math.min(1.5,B.shake+.8);if(Math.hypot(c.x-B.cx,c.z-B.cz)<60)part(c.x,c.y+1,c.z,50,12,1.6,FIRE,1.4,2);if(!B.er){B.er=1;flash("Eruption: get clear of the red rings",2.6)}
  for(let i=0;i<5;i++){const t=pick(l),x=clamp(t.x+rnd(-14,14),-HX+4,HX-4),z=clamp(t.z+rnd(-14,14),-HZ+4,HZ-4),T=rnd(2.4,3.6);lob(c.x,c.y,c.z,x,z,T,{s:6.5,d:60,k:"l",hot:1},-1,null);B.warn.push({x,z,l:T})}}
 for(let i=B.warn.length;i--;)if((B.warn[i].l-=dt)<=0)B.warn.splice(i,1);
 for(let i=B.burn.length;i--;){const o=B.burn[i];o.bt-=dt;if(rnd()<.35)part(o.x,rnd(2,5),o.z,1,2,1.5,FIRE,.7,2.5);if(rnd()<dt*.8)for(const n of B.bk[gi(o.x,o.z)])if(n!==o&&rnd()<.3&&Math.hypot(n.x-o.x,n.z-o.z)<7)ignite(n);if(o.bt<=0||o.dead){B.burn.splice(i,1);hitOb(o,999)}}
 for(let i=B.fall.length;i--;){const q=B.fall[i];q.t+=dt*1.6;putOb(q.o,Math.max(.04,1-q.t*q.t));if(q.t>=1)B.fall.splice(i,1)}}
function step(dt){B.t+=dt;if(!B.over)B.time-=dt;weather(dt);
 for(const m of B.ms){if(m.hp<=0)continue;m.cd[0]-=dt;m.cd[1]-=dt;let v=[0,0];
  if(m.shut>0){m.heat-=m.cr*1.2*dt;if(m.heat<=m.k.heat*.35)m.shut=0;if(rnd()<.3)part(m.x,3.5,m.z,1,1.5,.6,["#d8d8d0","#9a9a92"],1,2)}
  else{if(!B.over||m.team===B.win)v=m===B.me&&!B.auto?player(m,dt):brain(m,dt);if(m.hp<=0)continue;m.heat=Math.max(0,m.heat-m.cr*.55*dt)}
  let sp=m.sp,grip=B.bio===0?3.2:7;const h=hz(m.x,m.z),tip=t=>{if(m===B.me&&m.tp!==h){m.tp=h;flash(t,1.6)}};
  if(h===1){m.heat+=30*dt;sp*=.65;if(m.shut>0||m.heat>m.k.heat*.9)hurt(m,16*dt);if(rnd()<.25)part(m.x,.5,m.z,1,3,.5,FIRE,.4,2);tip("Lava: heat rising")}
  else if(h===3){sp*=.34;if(rnd()<.15)part(m.x,.3,m.z,1,2,.5,["#8d5c10"],.6);tip("Quicksand")}
  else if(h===4){grip=1.1;if(m.k.s>1.1){const i=((m.z+HZ)/HR|0)*HW+((m.x+HX)/HR|0);B.ice[i]+=dt*m.k.s;if(B.ice[i]>.62){tip("The ice gives way");m.tp=5;crack(m.x,m.z)}}}
  else if(h===5){sp*=.42;m.heat=Math.max(0,m.heat-30*dt);hurt(m,9*dt);if(rnd()<.3)part(m.x,.4,m.z,1,4,.5,["#bfe6f4","#ffffff"],.5,1.5)}
  else if(h===6)sp*=.72;else if(h===7){sp*=.6;m.heat=Math.max(0,m.heat-5*dt)}else m.tp=0;
  if(m.hp<=0)continue;if(m.heat>=m.k.heat&&!(m.shut>0)){m.shut=1;m.heat=m.k.heat;if(m===B.me){flash("Overheated");sfx("hot")}}
  const l=Math.hypot(v[0],v[1]),n=l>1?1/l:1,q=1-Math.exp(-dt*grip);m.vx+=(v[0]*n*sp-m.vx)*q;m.vz+=(v[1]*n*sp-m.vz)*q;m.x=clamp(m.x+m.vx*dt,-HX+2,HX-2);m.z=clamp(m.z+m.vz*dt,-HZ+2,HZ-2);
  const pv=Math.hypot(m.vx,m.vz);if(pv>.6)m.face+=clamp(angd(m.face,Math.atan2(m.vx,m.vz)),-5*dt,5*dt);
  const po=m.ph;m.ph+=pv*dt*.62/m.k.s;if(Math.floor(po/Math.PI)!==Math.floor(m.ph/Math.PI)){part(m.x,.3,m.z,2,2,.5,[BIO[B.bio].g2],.7,.5);if(B.bio!==4){const f=Math.floor(m.ph/Math.PI)&1?1:-1,q=m.r*.55*f;mark(m.x+Math.cos(m.face)*q,m.z-Math.sin(m.face)*q,.62*m.k.s,1,[.75,.4,.6,.35][B.bio])}if(m===B.me){sfx("stomp",m.k.s*.65);if(m.k.s>1)B.shake=Math.min(1,B.shake+.07*m.k.s)}}
  for(const o of B.bk[gi(m.x,m.z)]){if(o.dead)continue;const R=Math.min(m.r,2);
   let nx,nz,dp;if(o.hw){const px=o.hw+R-Math.abs(m.x-o.x),pz=o.hd+R-Math.abs(m.z-o.z);if(px<=0||pz<=0)continue;if(px<pz){nx=m.x<o.x?-1:1;nz=0;dp=px}else{nx=0;nz=m.z<o.z?-1:1;dp=pz}}else{const dx=m.x-o.x,dz=m.z-o.z,d=Math.hypot(dx,dz)||.01;dp=o.r+R-d;if(dp<=0)continue;nx=dx/d;nz=dz/d}
   if(tramples(m,o)){hitOb(o,60*m.k.s*dt);m.vx*=.94;m.vz*=.94;continue}m.x+=nx*dp;m.z+=nz*dp;const s=m.vx*nx+m.vz*nz;if(s<0){m.vx-=s*nx;m.vz-=s*nz}if(m.k.n==="Rhino")hitOb(o,130*dt)}
  for(const o of B.st){if(o.hp<=0)continue;const dx=m.x-o.x,dz=m.z-o.z,d=Math.hypot(dx,dz)||.01,R=m.r+o.r;if(d<R){m.x+=dx/d*(R-d);m.z+=dz/d*(R-d)}}
  for(const o of B.ms)if(o!==m&&o.hp>0){const dx=m.x-o.x,dz=m.z-o.z,d=Math.hypot(dx,dz)||.01,R=m.r+o.r;if(d<R){m.x+=dx/d*(R-d)*.5;m.z+=dz/d*(R-d)*.5}}}
 for(const s of B.st){if(s.hp<=0||s.k!=="tur"||B.over)continue;s.cd-=dt;let b=46,f=null;for(const q of B.ms)if(q.team===0&&q.hp>0){const d=Math.hypot(q.x-s.x,q.z-s.z);if(d<b&&!los(s,q,1)){b=d;f=q}}if(!f)continue;const a=Math.atan2(f.x-s.x,f.z-s.z);s.aim+=clamp(angd(s.aim,a),-2.4*dt,2.4*dt);if(s.cd<=0&&Math.abs(angd(s.aim,a))<.12){s.cd=.9;fire({st:1,x:s.x,z:s.z,aim:s.aim+rnd(-.05,.05),g:s.g,cd:[0,0],team:1,dm:1,heat:0},0)}}
 for(let i=B.pr.length;i--;){const p=B.pr[i];p.l-=dt;let die=p.l<=0;
  if(p.k==="l"){p.vy-=30*dt;p.x+=p.vx*dt;p.y+=p.vy*dt;p.z+=p.vz*dt;if(rnd()<.5)part(p.x,p.y,p.z,1,.5,p.w.hot?.8:.35,p.w.hot?FIRE:["#8a8a84"],.4);if(die)splash(p.x,p.z,p.w,p.team,p.m)}
  else{if(p.k==="m"){if(p.tg?.hp>0)p.a+=clamp(angd(p.a,Math.atan2(p.tg.x-p.x,p.tg.z-p.z)),-2.6*dt,2.6*dt);p.vx=Math.sin(p.a)*p.v;p.vz=Math.cos(p.a)*p.v;p.y+=(1.8-p.y)*dt*1.5;if(rnd()<.6)part(p.x,p.y,p.z,1,.6,.42,["#e8e4da","#b8b4aa","#ffb347"],.45)}
   p.x+=p.vx*dt;p.z+=p.vz*dt;let hit=null;for(const f of B.ms)if(f.hp>0&&f.team!==p.team&&(f.x-p.x)**2+(f.z-p.z)**2<(f.r+.5)**2){hit=f;break}if(!hit)for(const f of B.st)if(f.hp>0&&f.team!==p.team&&(f.x-p.x)**2+(f.z-p.z)**2<(f.r+.3)**2){hit=f;break}
   if(hit){die=1;if(p.w.s)splash(p.x,p.z,p.w,p.team,p.m);else{hurt(hit,p.w.d,p.m);if(p.k==="f"&&hit.heat!==undefined)hit.heat+=.8;part(p.x,p.y,p.z,p.w.big?5:2,5,.35,["#fff0b0","#ffb347","#9aa59f"],.25)}}
   else{let ob=null;for(const o of B.bk[gi(p.x,p.z)])if(!o.dead&&!(o.type==="wall"&&p.team===1)&&inOb(o,p.x,p.z)){ob=o;break}
    if(ob){die=1;if(p.w.s)splash(p.x,p.z,p.w,p.team,p.m);else{hitOb(ob,p.w.d*1.25,p.k==="f");part(p.x,p.y,p.z,2,4,.35,["#c8c4b8"],.25)}}else if(die&&p.w.s)splash(p.x,p.z,p.w,p.team,p.m)}
   if(p.k==="f"&&rnd()<.55)part(p.x,p.y*.8,p.z,1,1.5,.95,FIRE.slice(0,4),.3)}
  if(die)B.pr.splice(i,1)}
 for(let i=B.pt.length;i--;){const p=B.pt[i];p.l-=dt;if(p.l<=0){B.pt[i]=B.pt[B.pt.length-1];B.pt.pop();continue}p.vy-=(p.k===0?-1.1:p.k===1?-2.2:p.k===2?16:p.L>2?1.2:9)*dt;p.x+=p.vx*dt;p.y=Math.max(p.k<2?.4:.1,p.y+p.vy*dt);p.z+=p.vz*dt;p.vx*=.97;p.vz*=.97}
 for(let i=B.beams.length;i--;){const b=B.beams[i];b.l-=dt;b.g.material.opacity=Math.max(0,b.l*4);b.g.scale.x=b.g.scale.y=.4+Math.max(0,b.l)*4;if(b.l<=0){scene.remove(b.g);b.g.geometry.dispose();b.g.material.dispose();B.beams.splice(i,1)}}
 B.lt.forEach(l=>l.intensity*=Math.exp(-dt*7));B.shake*=Math.exp(-dt*6);
 if(!B.over){const a=B.ms.some(m=>m.team===0&&m.hp>0),d=B.ms.some(m=>m.team===1&&m.hp>0),cap=B.st.some(s=>s.k==="cap"&&s.hp<=0);if(!a||!d||cap||B.time<=0)finish(a&&(!d||cap)?0:1,a&&d&&cap?"Capitol destroyed":a&&d&&B.time<=0?"Attack stalled":null)}
 else if((B.over-=dt)<=.01)endBattle()}
function finish(win,t){B.win=win;B.over=3;flash(t||(win===B.mySide?"Victory":"Defeat"),3)}
function endBattle(){const r=B,b=r.b;B=null;$("red").style.opacity=0;for(const m of r.ms)m.u.hp=m.hp/m.H;scene.traverse(o=>{if(o.isMesh&&!o.material.userData.keep){o.geometry.dispose();o.material.dispose()}if(o.isInstancedMesh)o.dispose()});scene.userData.gd.tx.forEach(t=>t.dispose());$("hud").classList.add("hide");
 r.done({win:r.win===0,fort:b.fort?Math.min(b.fort,Math.ceil(r.st.filter(s=>s.k==="tur"&&s.hp>0).length/2)):0,capLost:r.st.some(s=>s.k==="cap"&&s.hp<=0),facLost:r.st.some(s=>s.k==="fac"&&s.hp<=0)})}
function stopEarly(k){const b=B.b;for(const m of B.ms)m.u.hp=m.hp/m.H;closeModal();if(k==="simrest"){const w=sim(b.A.filter(u=>u.hp>0),b.D.filter(u=>u.hp>0),Math.ceil(B.st.filter(s=>s.k==="tur"&&s.hp>0).length/2));B.win=w?0:1}else B.win=1-B.mySide;for(const m of B.ms)m.hp=Math.max(0,m.u.hp)*m.H;endBattle()}
let lt=0,hudT=0,pf=[0,0];
// drop resolution a step if the device can't keep up
function perf(dt){pf[0]+=dt;if(++pf[1]>=100){const a=pf[0]/pf[1];pf=[0,0];if(a>.03&&resK>.5&&!document.hidden){resK=Math.max(.5,resK*.82);size()}}}
function loop(t){if(!B)return;requestAnimationFrame(loop);const dt=Math.min(.07,(t-lt)/1000||0);lt=t;if(!B.paused){perf(dt);let g=dt;if(B.slow>0){B.slow-=dt;g*=.16}B.acc+=g;while(B&&B.acc>1/60){B.acc-=1/60;step(1/60)}}if(!B)return;draw(dt)}
function draw(dt){for(const m of B.ms){if(m.hp<=0){m.ir.visible=false;if(m.wr>0&&!B.paused){m.wr-=dt;if(rnd()<dt*16){part(m.x+rnd(-1,1),1.4,m.z+rnd(-1,1),1,1.2,1.1*m.k.s,FIRE,.9,1.5);if(rnd()<.6)part(m.x,2.6,m.z,1,1,1.5*m.k.s,['#1c1a1a','#2a2624'],2,3)}}continue}const u=m.g.userData,s=Math.sin(m.ph),mv=Math.min(1,Math.hypot(m.vx,m.vz)/4);m.g.position.set(m.x,ht(m.x,m.z)+Math.abs(Math.cos(m.ph))*.16*mv*m.k.s,m.z);m.g.rotation.y=m.face;u.t.rotation.y=angd(m.face,m.aim);u.t.rotation.x=m.shut>0?.28:0;u.t.position.y=u.H-(m.shut>0?.25:0);m.kick=(m.kick||0)*Math.exp(-dt*11);{const a=angd(m.face,m.aim);u.t.position.x=-Math.sin(a)*m.kick*.55;u.t.position.z=-Math.cos(a)*m.kick*.55}m.ir.position.set(m.x,ht(m.x,m.z)+.3,m.z);m.ir.scale.setScalar(m.r*1.15);m.ir.visible=m!==B.me;u.t.rotation.z=Math.sin(m.ph)*.025*mv;u.legs.forEach((l,i)=>{const e=(i%2)^(i>1)?-1:1;l.rotation.x=.5+s*.5*mv*e;l.children[0].rotation.x=-.95-Math.max(0,-Math.cos(m.ph)*e)*.55*mv-s*.12*mv*e});m.fl=Math.max(0,(m.fl||0)-dt);u.t.children[0].scale.setScalar(m.fl>0?1.02:1)}
 for(const s of B.st)if(s.hd)s.hd.rotation.y=s.aim;
 B.mPr.count=B.pr.length;B.pr.forEach((p,i)=>{const f=p.k==="f",h=Math.hypot(p.vx,p.vz);te.set(p.k==="l"?-Math.atan2(p.vy,h):0,Math.atan2(p.vx,p.vz),0,"YXZ");tq.setFromEuler(te);const w=p.k==="l"?.7:p.k==="m"?.34:f?.01:p.w.big?.34:.17;B.mPr.setMatrixAt(i,tm4.compose(tv.set(p.x,p.y,p.z),tq,ts.set(w,w,p.k==="b"?(p.w.big?2.2:2.6):1.2)));B.mPr.setColorAt(i,tc.set(p.k==="m"||p.k==="l"?"#ffd9a0":p.w.c||"#ffc060").convertSRGBToLinear().multiplyScalar(p.k==="b"?5:1.2))});B.mPr.instanceMatrix.needsUpdate=B.mPr.instanceColor.needsUpdate=true;
 drawParts();if(B.gd.dirty&&(B.gd.w=(B.gd.w||0)-dt)<=0){B.gd.st.needsUpdate=true;B.gd.dirty=0;B.gd.w=.15}
 B.mHole.count=B.holes.length;B.holes.forEach(([x,z,r],i)=>{te.set(0,i,0);tq.setFromEuler(te);B.mHole.setMatrixAt(i,tm4.compose(tv.set(x,ht(x,z)+.09+i*.001,z),tq,ts.set(r,1,r)));});B.mHole.instanceMatrix.needsUpdate=true;B.wr.forEach((r,i)=>{const w=B.warn[i];r.visible=!!w;if(w){r.position.set(w.x,ht(w.x,w.z)+.35,w.z);r.scale.setScalar(6.5*(.75+.25*Math.sin(B.t*14)))}});
 const m=B.me,asp=innerWidth/innerHeight,D=asp<.8?1.38:asp<1.2?1.15:1;B.ring.visible=B.ret.visible=m.hp>0;B.ring.position.set(m.x,ht(m.x,m.z)+.3,m.z);B.ring.scale.setScalar(m.r*1.35);B.ret.position.set(B.mx,ht(B.mx,B.mz)+.4,B.mz);
 const k=1-Math.exp(-dt*5),lx=m.x+clamp((B.mx-m.x)*.28,-9,9),lz=m.z+clamp((B.mz-m.z)*.28,-9,9);B.cx+=(lx-B.cx)*k;B.cz+=(lz-B.cz)*k;const sh=B.shake;cam.position.set(B.cx+rnd(-sh,sh),60*D,B.cz+21*D+rnd(-sh,sh));cam.lookAt(B.cx,0,B.cz-1);
 const sun=scene.userData.sun;sun.position.set(B.cx-38,72,B.cz+24);sun.target.position.set(B.cx,0,B.cz);{let n=0;const G=(x,y,z,s,c,k)=>{if(n>=420||Math.abs(x-B.cx)>70||Math.abs(z-B.cz)>60)return;B.mGl.setMatrixAt(n,tm4.compose(tv.set(x,y,z),cam.quaternion,ts.set(s,s,s)));B.mGl.setColorAt(n++,tc.set(c).convertSRGBToLinear().multiplyScalar(k))};
  for(const p of B.pr)p.k==='f'?rnd()<.5&&G(p.x,p.y,p.z,5,'#ff7a28',.35):G(p.x,p.y,p.z,p.k==='b'?(p.w.big?4.5:3):6,p.w.c||'#ffa040',.75);for(const o of B.burn)G(o.x,3,o.z,12+Math.sin(B.t*13+o.x)*2,'#ff6a1c',.55);for(const w of B.st)if(w.hp>0&&w.k==='tur')G(w.x,3,w.z,2.4,'#ff2a12',.7);for(const o of B.ob)if(o.type==='fuel'&&!o.dead)G(o.x,3.2,o.z,3.4,'#ff3a14',.35+.3*Math.sin(B.t*4+o.x));
  for(const q of B.ms)if(q.hp>0)G(q.x+Math.sin(q.aim)*q.r*.8,q.g.userData.H*1.6*q.k.s,q.z+Math.cos(q.aim)*q.r*.8,1.9*q.k.s,q.team===B.mySide?'#ffb060':'#ff2a12',.35);
  for(let i=B.gl.length;i--;){const g=B.gl[i];g.l-=dt;if(g.l<=0){B.gl.splice(i,1);continue}const k=g.l/g.L;G(g.x,g.y,g.z,g.s*(1.25-.35*k),g.c,k*k*1.3)}B.mGl.count=n;B.mGl.instanceMatrix.needsUpdate=B.mGl.instanceColor.needsUpdate=true;
  for(const w of B.sw){w.t+=dt;const k=w.t/.45;w.visible=k<1;if(k<1){w.scale.setScalar(1+w.S*Math.sqrt(k));w.material.opacity=.6*(1-k)}}
  B.spot.visible=m.hp>0;for(const[x,z]of scene.userData.lamps){G(x,4.9,z,4.2,'#ffc27a',.85);G(x,.6,z,13,'#ff9a48',.13)}B.spot.position.set(m.x,9,m.z);B.spot.target.position.set(m.x+Math.sin(m.aim)*17,0,m.z+Math.cos(m.aim)*17);B.red=(B.red||0)*Math.exp(-dt*4);$('red').style.opacity=clamp(B.red+(m.hp>0&&m.hp/m.H<.25?.22+.12*Math.sin(B.t*7):0),0,1)}
 render(scene,cam);if((hudT-=dt)<0){hudT=.08;hud(m)}}
function hud(m){$("hName").textContent=m.k.n+(B.auto?" (autopilot)":"");$("bHp").style.width=m.hp/m.H*100+"%";$("bHp").style.background=m.hp/m.H<.35?"#ff5b38":"#7ed08a";const h=m.heat/m.k.heat;$("bHeat").style.width=clamp(h*100,0,100)+"%";$("bHeat").style.background=h>.75?"#ff5b38":"";$("hHeat").textContent=m.shut>0?"Heat: shut down, cooling":"Heat"+(m.cool1?"":", coolant used");$("hAmmo").textContent=`${W[m.k.w[1]].n}: ${m.am} left`;
 const n=t=>B.ms.filter(q=>q.team===t&&q.hp>0).length,s=Math.max(0,Math.ceil(B.time));$("clock").innerHTML=`${s/60|0}:${String(s%60).padStart(2,"0")}<small>You ${n(B.mySide)}, enemy ${n(1-B.mySide)}</small>`;
 const x=$("radar").getContext("2d"),q=224/2;x.clearRect(0,0,224,224);x.strokeStyle="#f1f4e833";x.lineWidth=2;x.beginPath();x.arc(q,q,72,0,TAU);x.stroke();const dot=(o,c,r)=>{let a=(o.x-m.x)*1.05,b=(o.z-m.z)*1.05,l=Math.hypot(a,b);if(l>100){a*=100/l;b*=100/l}x.fillStyle=c;x.beginPath();x.arc(q+a,q+b,r,0,TAU);x.fill()};
 for(const o of B.st)if(o.hp>0)dot(o,o.team===B.mySide?"#9aa59f":"#ffd23c",o.k==="cap"?9:5);const hid=o=>o.team!==B.mySide&&(B.storm>0||B.bio===1&&Math.hypot(o.x-m.x,o.z-m.z)>45);for(const o of B.ms)if(o.hp>0&&o!==m&&!hid(o))dot(o,o.team===B.mySide?"#9ff0b0":"#ff5b38",7);dot(m,"#fff",8)}

