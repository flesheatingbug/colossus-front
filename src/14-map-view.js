// ===== Map view =====
const view={x:0,y:0,k:1},mc=$("map"),mx2=mc.getContext("2d");
function fit(){if(!M)return;const wide=innerWidth>760,W0=innerWidth-(wide?348:0),H0=innerHeight*(wide?1:.56)-(wide?70:72);view.k=(wide?Math.min:Math.max)(W0/M.w,H0/M.h)*(wide?.98:.95);view.x=W0/2-M.w/2*view.k;view.y=(wide?70:72)+H0/2-M.h/2*view.k;if(!wide&&sel>=0)focusT(sel);drawMap()}
function focusT(i){const t=M.T[i],wide=innerWidth>760;view.x=(innerWidth-(wide?348:0))/2-t.x*view.k;view.y=innerHeight*(wide?.52:.33)-t.y*view.k}
function targets(){const r=new Set;if(sel<0||!sending)return r;M.T[sel].nb.forEach(k=>r.add(k));const q=[sel],s=new Set(q);while(q.length)for(const k of M.T[q.pop()].nb)if(S.t[k].o===S.me&&!s.has(k)){s.add(k);q.push(k);r.add(k)}r.delete(sel);return r}
const sees=i=>!S.fog||S.t[i].o===S.me||M.T[i].nb.some(k=>S.t[k].o===S.me);
let hl=null,hlKey="";
function overlay(i,col){const{w,h,cell}=M;const key=i+col;if(hl&&hlKey===key)return hl;hlKey=key;hl=hl||document.createElement("canvas");hl.width=w;hl.height=h;const x=hl.getContext("2d"),im=x.createImageData(w,h),d=im.data,[r,g,b]=hex(col);for(let p=w*2;p<cell.length-w*2;p++)if(cell[p]===i){const e=cell[p-2]!==i||cell[p+2]!==i||cell[p-w*2]!==i||cell[p+w*2]!==i;const o=p*4;d[o]=r;d[o+1]=g;d[o+2]=b;d[o+3]=e?255:46}x.putImageData(im,0,0);return hl}
function drawMap(){if(!M||!S||mc.classList.contains("hide"))return;const dp=Math.min(devicePixelRatio||1,2),x=mx2;mc.width=innerWidth*dp;mc.height=innerHeight*dp;x.scale(dp,dp);x.fillStyle="#040d24";x.fillRect(0,0,innerWidth,innerHeight);x.save();x.translate(view.x,view.y);x.scale(view.k,view.k);x.drawImage(mapImg,0,0);if(sel>=0)x.drawImage(overlay(sel,"#ffffff"),0,0);x.restore();
 const X=t=>view.x+t.x*view.k,Y=t=>view.y+t.y*view.k,tg=targets(),z=clamp(view.k*.85,.62,1.25);
 for(const t of M.T){const q=S.t[t.i],a=X(t),b=Y(t),v=sees(t.i),c=emp(q.o).c;if(a<-60||b<-60||a>innerWidth+60||b>innerHeight+60)continue;
  if(tg.has(t.i)){x.strokeStyle=q.o===S.me?"#f1f4e8":"#f5d76a";x.lineWidth=3;x.beginPath();x.arc(a,b,21*z,0,TAU);x.stroke();x.fillStyle=q.o===S.me?"#f1f4e833":"#f5d76a55";x.fill()}
  const ic=[];if(q.o>=0)ic.push("g");if(q.cap)ic.push("c");if(v){if(q.fac)ic.push("f");if(q.fort)ic.push("s")}
  ic.forEach((k,i)=>{x.save();x.translate(a+(i-(ic.length-1)/2)*20*z,b-14*z);x.scale(z,z);x.fillStyle="#17211f";x.strokeStyle="#fff";x.lineWidth=1.6;x.beginPath();
   if(k==="g"){x.fillStyle="#17181c";x.fillRect(-7,-11,3,21);x.moveTo(-4,-11);x.quadraticCurveTo(1,-14,8,-10);x.lineTo(8,0);x.quadraticCurveTo(1,-4,-4,-1);x.fillStyle=c;x.strokeStyle="#17181c"}
   else if(k==="c"){for(let j=0;j<10;j++){const r=j%2?4.2:9.5,g=j*Math.PI/5-Math.PI/2;x.lineTo(Math.cos(g)*r,Math.sin(g)*r)}x.fillStyle="#ffd23c";x.strokeStyle="#17181c"}
   else if(k==="f"){x.moveTo(-8,7);x.lineTo(-8,-2);x.lineTo(-3,1);x.lineTo(-3,-2);x.lineTo(2,1);x.lineTo(2,-8);x.lineTo(7,-8);x.lineTo(7,7)}else{x.moveTo(-7,-7);x.lineTo(7,-7);x.lineTo(7,1);x.quadraticCurveTo(5,7,0,9);x.quadraticCurveTo(-5,7,-7,1)}x.closePath();x.stroke();x.fill();if(k==="s"){x.fillStyle="#fff";x.font="700 11px Saira";x.textAlign="center";x.fillText(q.fort,0,4)}x.restore()});
  const n=v?q.u.length:q.o>=0?"?":0;if(n){const y=b+(ic.length?7:0)*z;x.fillStyle="#17211f";x.beginPath();const w=13*z,h=10*z;x.moveTo(a-w,y-h*.6);x.lineTo(a-w*.6,y-h);x.lineTo(a+w*.6,y-h);x.lineTo(a+w,y-h*.6);x.lineTo(a+w,y+h);x.lineTo(a-w,y+h);x.closePath();x.fill();x.strokeStyle=c;x.lineWidth=2;x.stroke();x.fillStyle="#ffc22e";x.font=`700 ${16*z}px "Chakra Petch"`;x.textAlign="center";x.textBaseline="middle";x.fillText(n,a,y+1);x.textBaseline="alphabetic"}
  if(view.k>1.05){x.font="600 13px Saira";x.textAlign="center";x.lineWidth=3;x.strokeStyle="#17211fcc";x.strokeText(t.name,a,b+33*z);x.fillStyle="#fff";x.fillText(t.name,a,b+33*z)}}
 const seen=new Set;S.t.forEach((t,i)=>{if(t.o===S.me)t.u.forEach(u=>{if(u.ord===undefined||seen.has(i+"_"+u.ord))return;seen.add(i+"_"+u.ord);const A=M.T[i],D=M.T[u.ord],x0=X(A),y0=Y(A),x1=X(D),y1=Y(D),g=Math.atan2(y1-y0,x1-x0),l=Math.hypot(x1-x0,y1-y0)-15;x.save();x.translate(x0,y0);x.rotate(g);x.fillStyle="#fff";x.strokeStyle="#17211f";x.lineWidth=2;x.beginPath();x.moveTo(16,-3);x.lineTo(l-13,-4);x.lineTo(l-13,-11);x.lineTo(l,0);x.lineTo(l-13,11);x.lineTo(l-13,4);x.lineTo(16,3);x.closePath();x.stroke();x.fill();x.restore()})})}
const pts=new Map;let drag=0,pin=0;
mc.addEventListener("pointerdown",e=>{mc.setPointerCapture(e.pointerId);pts.set(e.pointerId,[e.clientX,e.clientY]);if(pts.size===1)drag=0});
mc.addEventListener("pointermove",e=>{const p=pts.get(e.pointerId);if(!p)return;const o=[...pts.values()].find(q=>q!==p),dx=e.clientX-p[0],dy=e.clientY-p[1];
 if(o){const a=Math.hypot(p[0]-o[0],p[1]-o[1]),b=Math.hypot(e.clientX-o[0],e.clientY-o[1]);drag=99;zoom(b/a,(e.clientX+o[0])/2,(e.clientY+o[1])/2)}else{drag+=Math.abs(dx)+Math.abs(dy);if(drag>6){view.x+=dx;view.y+=dy;drawMap()}}p[0]=e.clientX;p[1]=e.clientY});
mc.addEventListener("pointercancel",e=>pts.delete(e.pointerId));
mc.addEventListener("pointerup",e=>{pts.delete(e.pointerId);if(drag>6||busy)return;const x=Math.round((e.clientX-view.x)/view.k),y=Math.round((e.clientY-view.y)/view.k);let c=255;if(x>=0&&y>=0&&x<M.w&&y<M.h)c=M.cell[y*M.w+x];if(c===255){sending=false;refresh();return}tapT(c)});
function zoom(f,x,y){const k=clamp(view.k*f,.35,3.2);f=k/view.k;view.x=x-(x-view.x)*f;view.y=y-(y-view.y)*f;view.k=k;drawMap()}
mc.addEventListener("wheel",e=>{e.preventDefault();zoom(Math.exp(-e.deltaY*.0014),e.clientX,e.clientY)},{passive:false});
function tapT(c){if(sending&&targets().has(c)){const f=S.t[sel],t=S.t[c],us=f.u.filter(u=>picked.has(u.id)&&!u.mv&&u.ord===undefined);
  if(t.o===S.me){let r=10-t.u.length;for(const u of us)if(r-->0){f.u.splice(f.u.indexOf(u),1);t.u.push(u);u.mv=1}}else{const have=S.t.reduce((a,q)=>a+(q.o===S.me?q.u.filter(u=>u.ord===c).length:0),0);us.slice(0,10-have).forEach(u=>u.ord=c)}
  sending=false;sfx("order");save()}else{sel=c;sending=false;sfx("ui");picked=new Set(S.t[c].u.filter(u=>!u.mv&&u.ord===undefined).map(u=>u.id))}refresh()}

