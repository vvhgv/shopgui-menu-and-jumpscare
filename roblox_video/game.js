// A small original obby: a blocky runner hopping across floating blocks.
const Game=(()=>{const T=THREE,R=new T.WebGLRenderer({canvas:document.getElementById('game'),antialias:true,preserveDrawingBuffer:true});
R.setSize(720,1280,false);const S=new T.Scene();S.background=new T.Color('#4cc3ff');S.fog=new T.Fog('#8fdcff',26,70);
const C=new T.PerspectiveCamera(58,720/1280,.1,200);S.add(new T.HemisphereLight('#ffffff','#7a6bd0',2.1));
const sun=new T.DirectionalLight('#fff3d0',2.6);sun.position.set(8,16,-6);S.add(sun);
const M=c=>new T.MeshStandardMaterial({color:c,roughness:.55}),B=(w,h,d,c,x,y,z,p)=>{const m=new T.Mesh(new T.BoxGeometry(w,h,d),M(c));m.position.set(x,y,z);(p||S).add(m);return m};
const cols=['#ff3d6e','#ffb300','#2fe07a','#8b5cff','#00c8ff','#ff7a1a'],D=5,coins=[];
for(let i=-3;i<34;i++){B(3.4,.8,3,cols[(i+6)%6],0,-.4,i*D);B(3.5,.18,3.1,'#ffffff',0,-.85,i*D);
 const c=new T.Mesh(new T.CylinderGeometry(.42,.42,.12,24),new T.MeshStandardMaterial({color:'#ffd21f',emissive:'#a86a00',roughness:.3}));c.rotation.x=Math.PI/2;
 const g=new T.Group();g.add(c);g.position.set(0,2.9,(i+.5)*D);S.add(g);coins.push(g);
 for(const s of[-1,1]){const h=3+((i*7+s*3+40)%5)*1.7;B(3,h,3,cols[(i+s+9)%6],s*(8+((i*5+40)%4)),h/2-5,i*D+s)}}
const lava=new T.Mesh(new T.PlaneGeometry(120,300),new T.MeshStandardMaterial({color:'#ff5a1f',emissive:'#ff3000',emissiveIntensity:.7}));lava.rotation.x=-Math.PI/2;lava.position.set(0,-6,70);S.add(lava);
const P=new T.Group();S.add(P);const limb=(w,h,d,c,x,y)=>{const g=new T.Group();g.position.set(x,y,0);B(w,h,d,c,0,-h/2,0,g);P.add(g);return g};
B(1.1,1.1,.58,'#19b8ff',0,1.65,0,P);B(.5,.5,.04,'#ffe14d',0,1.7,.3,P);
const A1=limb(.5,1.1,.5,'#ffcf3d',-.81,2.18),A2=limb(.5,1.1,.5,'#ffcf3d',.81,2.18),L1=limb(.53,1.1,.53,'#2b3a8c',-.28,1.1),L2=limb(.53,1.1,.53,'#2b3a8c',.28,1.1);
const head=new T.Mesh(new T.CylinderGeometry(.38,.38,.72,28),M('#ffcf3d'));head.position.y=2.58;P.add(head);
for(const s of[-1,1])B(.1,.17,.05,'#1a1020',s*.15,2.68,.37,P);B(.32,.07,.05,'#1a1020',0,2.43,.37,P);
B(.86,.26,.86,'#ff3d6e',0,2.98,0,P);B(.86,.08,.4,'#ff3d6e',0,2.89,.55,P);
return t=>{const per=.62,n=Math.floor(t/per),u=t/per-n,run=.32;let z,y=0;
 if(u<run)z=(n+u/run*.25)*D;else{const q=(u-run)/(1-run);z=(n+.25+.75*q)*D;y=3.1*4*q*(1-q)*.75}
 z-=.6;P.position.set(0,y,z);const a=Math.sin(t*20);if(y>0){A1.rotation.x=A2.rotation.x=-2.7;L1.rotation.x=-.7;L2.rotation.x=.6}else{A1.rotation.x=a;A2.rotation.x=-a;L1.rotation.x=-a;L2.rotation.x=a}
 P.rotation.x=.08;coins.forEach((c,i)=>{c.rotation.y=t*4+i;c.visible=c.position.z>z+.5});
 const o=.75+.35*Math.sin(t*.9);C.position.set(Math.sin(o)*8,4.4+y*.3,z+Math.cos(o)*9.4);C.lookAt(0,3.5+y*.55,z+.6);sun.target.position.set(0,0,z);S.updateMatrixWorld();R.render(S,C)}})();
