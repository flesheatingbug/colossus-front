// ===== Map generation =====
function mul(a){return()=>{a|=0;a=a+0x6D2B79F5|0;let t=Math.imul(a^a>>>15,1|a);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296}}
function mkNoise(seed){const r=mul(seed),p=new Float32Array(65536);for(let i=0;i<65536;i++)p[i]=r();
 return(x,y)=>{const a=Math.floor(x),b=Math.floor(y);let u=x-a,v=y-b;u=u*u*(3-2*u);v=v*v*(3-2*v);const i=(b&255)<<8,j=(b+1&255)<<8,k=a&255,l=a+1&255;return(p[i+k]*(1-u)+p[i+l]*u)*(1-v)+(p[j+k]*(1-u)+p[j+l]*u)*v}}
let M=null;
function genMap(seed,n,w,h){
 const R=mul(seed),N=mkNoise(seed+1),N2=mkNoise(seed+2),px=w*h,cell=new Uint8Array(px).fill(255),shade=new Float32Array(px),elev=new Float32Array(px);
 const fb=(x,y)=>N(x,y)*.55+N(x*2.1,y*2.1)*.28+N(x*4.3,y*4.3)*.17;
 const landF=(x,y)=>{const a=(x/w-.5)*2.12,b=(y/h-.5)*2.12;const e=Math.max(Math.abs(a),Math.abs(b));return .8-Math.pow(Math.abs(a),2.6)-Math.pow(Math.abs(b),2.6)-Math.max(0,e-.84)*9+(fb(x/130+9,y/130+9)-.52)*3.9};
 const sd=[];let g=0;while(sd.length<n&&g++<n*40){let best=null,bd=-1;for(let k=0;k<26;k++){const x=R()*w,y=R()*h;if(landF(x,y)<(g>n*3?0.02:.14))continue;let d=1e9;for(const s of sd)d=Math.min(d,(s[0]-x)**2+(s[1]-y)**2);if(d>bd){bd=d;best=[x,y]}}if(best)sd.push(best)}
 const B=24,bw=Math.ceil(w/B)+4,bh=Math.ceil(h/B)+4,cand=[];
 for(let j=0;j<bh;j++)for(let i=0;i<bw;i++){const x=(i-1.5)*B,y=(j-1.5)*B,d=sd.map(s=>Math.hypot(s[0]-x,s[1]-y)),m=Math.min(...d);cand.push(d.map((v,k)=>v<=m+B*1.5?k:-1).filter(k=>k>=0))}
 for(let y=0,p=0;y<h;y++)for(let x=0;x<w;x++,p++){const f=landF(x,y);elev[p]=f;if(f<=0)continue;
  const wx=clamp(x+(N2(x/26,y/26)-.5)*30+(N2(x/9,y/9)-.5)*9,-B,w+B),wy=clamp(y+(N2(x/26+50,y/26)-.5)*30+(N2(x/9+50,y/9)-.5)*9,-B,h+B);
  let b=1e9,c=0;for(const k of cand[(Math.floor(wy/B)+2)*bw+Math.floor(wx/B)+2]){const d=(sd[k][0]-wx)**2+(sd[k][1]-wy)**2;if(d<b){b=d;c=k}}cell[p]=c;
  shade[p]=fb(x/34,y/34)*.7+N2(x/6,y/6)*.3}
 const sh=new Float32Array(px).fill(1);for(let p=w+1;p<px;p++)sh[p]=clamp(1+(shade[p]-shade[p-w-1])*3.2,.62,1.4);
 {// keep each country in one piece: stray slivers become water
  const id=new Int32Array(px),q=new Int32Array(px),best=sd.map(()=>[0,0]);let n1=0;for(let s=0;s<px;s++){if(cell[s]===255||id[s])continue;let a=0,b=0;const c=cell[s];q[b++]=s;id[s]=++n1;while(a<b){const p=q[a++],x=p%w;for(const o of[x<w-1?p+1:-1,x?p-1:-1,p+w,p-w])if(o>=0&&o<px&&cell[o]===c&&!id[o]){id[o]=n1;q[b++]=o}}if(b>best[c][0])best[c]=[b,n1]}
  for(let p=0;p<px;p++)if(cell[p]!==255&&id[p]!==best[cell[p]][1]){cell[p]=255;elev[p]=-.06}}
 const T=sd.map((s,i)=>({i,nb:new Set,sea:[],x:s[0],y:s[1],sz:0})),dist=new Uint16Array(px),q=new Int32Array(px);let qt=0,qh=0;
 for(let y=0,p=0;y<h;y++)for(let x=0;x<w;x++,p++){const c=cell[p];if(c>=n)continue;T[c].sz++;let e=x==0||y==0||x==w-1||y==h-1;
  if(!e)for(const o of[p+1,p-1,p+w,p-w])if(cell[o]!==c){e=true;if(cell[o]<255)T[c].nb.add(cell[o])}if(e){dist[p]=1;q[qt++]=p}}
 while(qh<qt){const p=q[qh++];for(const o of[p+1,p-1,p+w,p-w])if(o>=0&&o<px&&cell[o]===cell[p]&&!dist[o]){dist[o]=dist[p]+1;q[qt++]=o}}
 const bd=new Uint16Array(n);for(let p=0;p<px;p++){const c=cell[p];if(c<n&&dist[p]>bd[c]){bd[c]=dist[p];T[c].x=p%w;T[c].y=p/w|0}}
 T.forEach(t=>t.nb.forEach(k=>T[k].nb.add(t.i)));
 for(;;){const seen=new Set([0]),st=[0];while(st.length)for(const k of T[st.pop()].nb)if(!seen.has(k)){seen.add(k);st.push(k)}if(seen.size>=T.length)break;
  let b=1e9,A,D;for(const a of seen)for(const t of T)if(!seen.has(t.i)){const d=Math.hypot(T[a].x-t.x,T[a].y-t.y);if(d<b){b=d;A=T[a];D=t}}A.nb.add(D.i);D.nb.add(A.i);A.sea.push(D.i)}
 const s1="Kar Vel Tor Os Mir Dra Hul Sen Bal Cor Ith Ran Zel Nor Fen Ul Gar Pry Ost Lum".split(" "),s2="dan eth ova mark esk ria hold un ast ora ven gard ix ell una stad oth ika mere dal".split(" "),used=new Set;
 for(const t of T){t.nb=[...t.nb];do t.name=pickR(s1,R)+pickR(s2,R);while(used.has(t.name));used.add(t.name);
  const lat=t.y/h+(N2(t.x/90,t.y/90)-.5)*.3,m=N(t.x/120+70,t.y/120),v=N2(t.x/75+30,t.y/75+9);t.bio=R()<.2?4:lat<.17||lat>.86?0:v>.62?3:m<.47?2:1;t.val=40+Math.round(R()*5)*10+(t.bio==4?40:0)}
 if(!T.some(t=>t.bio===3))T[R()*T.length|0].bio=3;
 // bridges: the wet stretch between two linked countries
 const span=(a,b)=>{const L=Math.hypot(b.x-a.x,b.y-a.y);let s=-1,e=-1;for(let k=0;k<=L;k++){const p=(a.y+(b.y-a.y)*k/L|0)*w+(a.x+(b.x-a.x)*k/L|0);if(cell[p]===255){if(s<0)s=k;e=k}}return s<0?null:[s-5,e+5].map(k=>[a.x+(b.x-a.x)*k/L,a.y+(b.y-a.y)*k/L])};
 const avg=Math.sqrt(w*h/T.length);for(const a of T)for(const b of T)if(b.i>a.i&&!a.nb.includes(b.i)&&Math.hypot(a.x-b.x,a.y-b.y)<avg*1.05){const q=span(a,b);if(!q)continue;const l=Math.hypot(q[0][0]-q[1][0],q[0][1]-q[1][1]);let ok=l>14&&l<avg*.75;for(let k=0,L=Math.hypot(b.x-a.x,b.y-a.y);k<=L&&ok;k++){const c=cell[(a.y+(b.y-a.y)*k/L|0)*w+(a.x+(b.x-a.x)*k/L|0)];if(c!==255&&c!==a.i&&c!==b.i)ok=false}if(ok){a.nb.push(b.i);b.nb.push(a.i);a.sea.push(b.i)}}
 const br=[];for(const a of T)for(const k of a.sea){const q=span(a,T[k]);if(q)br.push(q)}
 const base=new Uint8ClampedArray(px*3),hs=(a,b)=>{const v=Math.sin(a*127.1+b*311.7)*43758.5;return v-Math.floor(v)};
 for(let y=0,p=0;y<h;y++)for(let x=0;x<w;x++,p++){let r,g,b;const c=cell[p],e=elev[p];
  if(c===255){const f=Math.pow(clamp(-e*1.1,0,1),.55),q=N2(x/9,y/5)*.12;r=lerp(120,12,f);g=lerp(178,44,f);b=lerp(238,124,f);r*=1-q;g*=1-q;b*=1-q*.6;if(e>-.05){r=190;g=220;b=250}}
  else{const jx=clamp(x+(N(x/6+20,y/6)-.5)*22|0,0,w-1),jy=clamp(y+(N(x/6,y/6+40)-.5)*22|0,0,h-1),c2=cell[jy*w+jx],T2=T[c2<n?c2:c],bi=T2.bio;let s=sh[p];const coast=e<.16&&N(x/5,y/5)>.35+e*2;
   if(bi===0){const v=clamp(1+(shade[p]-shade[Math.max(0,p-3*w-3)])*3.4,.5,1.25);r=236*v;g=242*v;b=250*Math.min(1.05,v+.08);s=1}
   else if(bi===1){const q=N2(x/2.6,y/2.6),k=.72+q*.6;r=54*k;g=126*k;b=20*k;if(coast){r=206*k;g=132*k;b=26*k}else if(N(x/8+9,y/8)>.72){r=120*k;g=128*k;b=26*k}}
   else if(bi===2){const q=Math.sin(x*.07+y*.26+N(x/40,y/40)*16),k=q>.72?1.24:q>.45?.74:1;r=222*k;g=162*k;b=18*k;s=.55+s*.45}
   else if(bi===3){const v=clamp(1+(shade[p]-shade[Math.max(0,p-2*w-2)])*4.5,.35,1.7);r=98*v;g=94*v;b=102*v;s=1;const q=Math.abs(N(x/15+3,y/15)-.5);if(q<.02){r=226;g=44;b=12}else if(q<.045){r*=.5;g*=.4;b*=.4}
    const dx=x-T2.x,dy=y-T2.y+6,d=Math.hypot(dx,dy);if(d<24){const l=(-dx-dy)/(d+1);if(d<6){r=255;g=d<3?226:120;b=d<3?90:20}else{const k=(1.05+l*.42)*(1.15-d/60);r=128*k;g=108*k;b=112*k;if(Math.abs(N(Math.atan2(dy,dx)*3+9,d/14)-.5)<.05){r=240;g=70;b=14}}}}
   else{const u=(x*.94+y*.34)/9,v=(-x*.34+y*.94)/9,iu=Math.floor(u),iv=Math.floor(v),fu=u-iu,fv=v-iv,q=hs(iu,iv),z=hs(iu+9,iv-4);s=1;if(fu<.15||fv<.15||z<.07){r=58;g=60;b=66}else{let k=104+q*92;if(fu<.3||fv<.3)k+=42;if(fu>.84||fv>.84)k-=52;r=k;g=k+2;b=k+8;if(q>.88&&fu>.4&&fv>.4&&fu<.7&&fv<.7){r=240;g=190;b=50}}}
   r*=s;g*=s;b*=s}
  {const hot=c<255&&r>195&&g<235&&b<60&&r>g*1.75,l=(r+g+b)/3,k=hot?1:c===255?.52:.6;if(!hot){r=l+(r-l)*.92;g=l+(g-l)*.92;b=l+(b-l)*.92;const m=v=>255*Math.pow(clamp(v*k/255,0,1),1.16);r=m(r);g=m(g);b=m(b)*1.06}
   if(c<255&&T[c].bio===4&&hs(x>>1,(y>>1)+3)>.965){r=255;g=196;b=92}}
  base[p*3]=r;base[p*3+1]=g;base[p*3+2]=b}
 return{seed,n:T.length,w,h,cell,dist,base,br,T}}
const pickR=(a,r)=>a[r()*a.length|0],hex=c=>[1,3,5].map(i=>parseInt(c.substr(i,2),16));
let mapImg=document.createElement("canvas");
function paintMap(){const{w,h,cell,base,dist,T,br}=M;mapImg.width=w;mapImg.height=h;const x=mapImg.getContext("2d"),im=x.createImageData(w,h),d=im.data,own=T.map(t=>S.t[t.i].o),col=EMP.map(e=>hex(e.c));own[255]=-9;
 for(let p=0,i=0;p<cell.length;p++,i+=4){const c=cell[p];let r=base[p*3],g=base[p*3+1],b=base[p*3+2];if(c<255){const e=dist[p],o=own[c];if(e===1){r*=.12;g*=.12;b*=.12}else if(o>=0&&e<8){const X=p%w;let f=false;for(const q of[p+9,p-9,p+9*w,p-9*w,p+6*w+6,p-6*w-6])if(q>=0&&q<cell.length&&own[cell[q]]!==o){f=true;break}if(f){const k=e<6?.86:.4;r+=(col[o][0]-r)*k;g+=(col[o][1]-g)*k;b+=(col[o][2]-b)*k}}}d[i]=r;d[i+1]=g;d[i+2]=b;d[i+3]=255}
 x.putImageData(im,0,0);for(const[[a,b],[c,e]]of br){for(const[W,C]of[[9,"#1c2028"],[6.5,"#666c75"],[2.5,"#33373e"]]){x.lineWidth=W;x.strokeStyle=C;x.beginPath();x.moveTo(a,b);x.lineTo(c,e);x.stroke()}}}

