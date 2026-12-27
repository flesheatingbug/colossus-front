// ===== Data =====
const $=i=>document.getElementById(i),TAU=Math.PI*2,clamp=(v,a,b)=>v<a?a:v>b?b:v,lerp=(a,b,t)=>a+(b-a)*t;
const rnd=(a=1,b)=>b===undefined?Math.random()*a:a+Math.random()*(b-a),pick=a=>a[Math.random()*a.length|0];
const EMP=[["Vesper League","#ff5b38"],["Koval Combine","#4a9bff"],["Ashen Throne","#f2c230"],["Meridian Pact","#b57bff"],["Tessen Order","#35d0a5"]].map(([name,c])=>({name,c}));
const NEUT={name:"Local militia",c:"#a9b3ab"},emp=i=>i<0?NEUT:EMP[i];
const BIO=[
 {n:"Arctic",g:"#dfeaf0",g2:"#b4cbd8",g3:"#ffffff",rim:"#e6f0f5",sky:0x26384c,sun:0xa9c8ff,hs:0x7f9cc0,si:.55,hi:.26,note:"frozen lakes crack under heavy machines, and ice ridges block the way"},
 {n:"Forest",g:"#4a8020",g2:"#2f5f14",g3:"#76a834",rim:"#4a6a2c",sky:0x101c1e,sun:0xb4ccff,hs:0x6c8c94,si:.8,hi:.36,note:"follow the trails, squeeze between trees or burn a way through. Enemies far off are hidden from radar"},
 {n:"Desert",g:"#dba21a",g2:"#b87c10",g3:"#f6cc50",rim:"#b8742a",sky:0x3a2114,sun:0xff9c58,hs:0x94705c,si:.72,hi:.24,note:"mesas, quicksand and exploding fuel tanks, with sandstorms that blind radar"},
 {n:"Volcano",g:"#4e4c68",g2:"#38364a",g3:"#6a6888",rim:"#3a3648",sky:0x1c0b10,sun:0xff8a5c,hs:0x6a4654,si:.85,hi:.6,note:"lava rivers overheat machines and eruptions rain fire inside the red rings"},
 {n:"City",g:"#8e9296",g2:"#6b7174",g3:"#aab0b4",rim:"#6b7078",sky:0x10151c,sun:0xa8c0ec,hs:0x6e8298,si:.85,hi:.46,note:"use the streets or shoot through the buildings. Missiles hit walls, and fuel depots explode"}];
// weapons: k = b bullet, f flame, m missile, l lob, r rail
const W={
 mg:{n:"Machine guns",k:"b",d:4,cd:.11,v:75,r:30,h:1.1,sp:.05},
 pulse:{n:"Pulse laser",k:"b",d:10,cd:.27,v:95,r:36,h:3,sp:.015,c:"#7df0ff"},
 flame:{n:"Flamethrower",k:"f",d:3.6,cd:.05,v:34,r:15,h:.9,sp:.16},
 ac:{n:"Autocannon",k:"b",d:16,cd:.4,v:80,r:40,h:3.8,sp:.025,big:1},
 shot:{n:"Scatter cannon",k:"b",d:7,cd:.95,v:70,r:23,h:8,sp:.2,ct:7},
 rail:{n:"Railgun",k:"r",d:50,cd:1.7,r:60,h:15,sp:0},
 srm:{n:"Rockets",k:"m",d:15,cd:1.8,v:42,r:46,h:8,ct:2,sp:.18,s:3},
 lrm:{n:"Missile rack",k:"m",d:14,cd:2.8,v:36,r:66,h:12,ct:5,sp:.5,s:3.2},
 mortar:{n:"Siege mortar",k:"l",d:42,cd:2.2,v:34,r:60,h:10,s:7}};
const C=[
 {n:"Gnat",hp:90,v:17,w:["mg","srm"],am:4,cost:220,wk:1,heat:60,cool:15,s:.72,home:2,pr:18},
 {n:"Jackal",hp:130,v:15,w:["pulse","srm"],am:6,cost:340,wk:1,heat:70,cool:15,s:.84,home:1,pr:24},
 {n:"Cinder",hp:190,v:13,w:["flame","srm"],am:6,cost:460,wk:2,heat:120,cool:20,s:.95,home:3,pr:9},
 {n:"Bulwark",hp:270,v:10,w:["ac","shot"],am:14,cost:600,wk:2,heat:80,cool:15,s:1.05,home:4,pr:26},
 {n:"Kestrel",hp:160,v:13,w:["mg","lrm"],am:14,cost:680,wk:2,heat:85,cool:16,s:.98,home:1,pr:40},
 {n:"Rhino",hp:360,v:11,w:["shot","ac"],am:40,cost:820,wk:3,heat:95,cool:17,s:1.15,home:0,pr:13},
 {n:"Basilisk",hp:260,v:7.5,w:["ac","mortar"],am:22,cost:960,wk:3,heat:95,cool:16,s:1.18,home:2,pr:42},
 {n:"Warden",hp:320,v:9,w:["pulse","rail"],am:20,cost:1150,wk:4,heat:105,cool:18,s:1.22,home:0,pr:44},
 {n:"Goliath",hp:560,v:6.8,w:["ac","lrm"],am:24,cost:1600,wk:5,heat:130,cool:21,s:1.5,home:4,pr:32}];
C.forEach(c=>c.dps=c.w.reduce((a,k,i)=>a+W[k].d*(W[k].ct||1)/W[k].cd*(i?.55:.6),0));
const COST={cap:800,fac:500,bay2:400,bay4:700,lvl:450,fort:[250,350,600]},FORT=["None","Light","Medium","Heavy"];
const fmt=k=>(k*1000).toLocaleString("en"),short=k=>k>=1000?(k/1000).toFixed(2).replace(/\.?0+$/,"")+"M":k+"K";

