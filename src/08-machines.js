// ===== 3D: machines =====
let GL=null,scene,cam,B=null;const V=()=>new THREE.Vector3;
try{if(window.THREE){GL=new THREE.WebGLRenderer({canvas:$("gl"),antialias:true,powerPreference:"high-performance"});GL.outputEncoding=THREE.sRGBEncoding;GL.toneMapping=THREE.ACESFilmicToneMapping;GL.toneMappingExposure=.74;GL.shadowMap.enabled=true;GL.shadowMap.type=THREE.PCFSoftShadowMap}}catch(e){GL=null}
const TOUCH=matchMedia("(pointer:coarse)").matches;
