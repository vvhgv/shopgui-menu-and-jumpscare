const $=(h,p)=>{const d=document.createElement('div');d.innerHTML=h;const e=d.firstElementChild;(p||document.body).appendChild(e);return e};
const id=x=>document.getElementById(x),cl=(x,a=0,b=1)=>Math.max(a,Math.min(b,x)),pr=(t,a,d)=>cl((t-a)/d);
const io=x=>x*x*(3-2*x),out=x=>1-(1-x)**3,back=x=>x<=0?0:x>=1?1:1+2.9*(x-1)**3+1.9*(x-1)**2;
const mix=(a,b,k)=>a+(b-a)*k,rnd=i=>{const s=Math.sin(i*127.1+3.7)*43758.5453;return s-Math.floor(s)};
const T={};LINES.lines.forEach(l=>T[l.id]=l);const at=(l,w=0)=>T[l].start+T[l].words[Math.min(w,T[l].words.length-1)][1],end=l=>T[l].start+T[l].dur;
// ---- icons
const RB='<svg viewBox="0 0 100 100"><rect width=100 height=100 fill=url(#rg) /><g transform="rotate(15 50 50)"><path fill=#fff fill-rule=evenodd d="M23 23H77V77H23ZM41 41V59H59V41Z"/></g></svg>';
const AS='<svg viewBox="0 0 100 100"><rect width=100 height=100 fill=url(#ag) /><g stroke=#fff stroke-width=8 stroke-linecap=round><path d="M55 23L32 64M45 23L72 72M20 62H56M70 62H80M28 72L26 76"/></g></svg>';
const PS='<svg viewBox="0 0 100 100"><rect width=100 height=100 fill=#fff /><path fill=#00c3ff d="M26 20V80L56 50Z"/><path fill=#00e07a d="M26 20L67 41L56 50Z"/><path fill=#ff3a4a d="M26 80L67 59L56 50Z"/><path fill=#ffcd00 d="M67 41L84 50L67 59L56 50Z"/></svg>';
const GR=[];const gen=i=>{const c=[['#ff9a3c','#ff5a5a'],['#4be38a','#12a454'],['#b07bff','#6a35ff'],['#ffe15a','#ffae00'],['#ff7ac0','#e0338a'],['#6fd6ff','#2b8cff'],['#8d97ab','#4a5266'],['#3c4256','#161a26']][i%8];
 const s=['<circle cx=50 cy=50 r=22 fill=none stroke=#fff stroke-width=9 />','<path d="M25 35H75V65H45L32 77V65H25Z" fill=#fff />','<path d="M38 28L74 50L38 72Z" fill=#fff />','<rect x=27 y=27 width=46 height=46 rx=8 fill=#fff /><rect x=27 y=27 width=46 height=13 fill=#0004 />','<path d="M50 74L26 48A13 13 0 0 1 50 36A13 13 0 0 1 74 48Z" fill=#fff />','<circle cx=42 cy=52 r=15 fill=#fff /><circle cx=60 cy=54 r=12 fill=#fff />','<circle cx=50 cy=50 r=25 fill=#fff /><circle cx=50 cy=50 r=10 fill=#555 />','<path d="M28 70V50M43 70V34M58 70V44M73 70V28" stroke=#5dffa9 stroke-width=8 />'][i%8];
 GR[i%8]=`<linearGradient id=g${i%8} x1=0 y1=0 x2=0 y2=1><stop offset=0 stop-color=${c[0]} /><stop offset=1 stop-color=${c[1]} /></linearGradient>`;return `<svg viewBox="0 0 100 100"><rect width=100 height=100 fill=url(#g${i%8}) />${s}</svg>`};
for(let i=0;i<8;i++)gen(i);$('<svg width=1 height=1 style="position:absolute;opacity:.01"><defs><linearGradient id=rg x1=0 y1=0 x2=0 y2=1><stop offset=0 stop-color=#3f8cff /><stop offset=1 stop-color=#0a3fe0 /></linearGradient><linearGradient id=ag x1=0 y1=0 x2=0 y2=1><stop offset=0 stop-color=#1fc8ff /><stop offset=1 stop-color=#1a6cf5 /></linearGradient>'+GR.join('')+'</defs></svg>');
const ic=(s,x,y,w,i='')=>`<div class=ic ${i&&'id='+i} style="left:${x}px;top:${y}px;width:${w}px;height:${w}px">${s}</div>`;
const grid=(y0,r,lbl,skip=[])=>{let h='';const N=['Camera','Chat','Videos','Notes','Health','Weather','Settings','Stocks'];for(let i=0;i<r*4;i++){if(skip.includes(i))continue;const x=28+(i%4)*91,y=y0+Math.floor(i/4)*102;h+=ic(gen(i+Math.floor(i/4)*3),x,y,62)+(lbl?`<div class=lb style="left:${x-12}px;top:${y+67}px;width:86px">${N[(i+Math.floor(i/4)*3)%8]}</div>`:'')}return h};
const W=id('world'),bar=(c)=>`<div class=bar style="color:${c}"><span>9:41</span><span style="display:flex;gap:5px;align-items:center"><svg width=46 height=14><path d="M1 13V9M6 13V7M11 13V4M16 13V1" stroke=${c} stroke-width=3 /><rect x=23 y=2 width=20 height=10 rx=3 fill=${c} /></svg></span></div>`;
const shots=`<div style="display:flex;gap:10px">${[0,1,2].map(i=>`<div style="width:108px;height:180px;border-radius:14px;overflow:hidden;position:relative;background:linear-gradient(${['#4cc3ff,#b8f0ff','#8b5cff,#ff7ac0','#ffb300,#ff5a5a'][i]})"><div class=a style="left:${[8,40,-10][i]}px;top:120px;width:80px;height:18px;background:${['#ff3d6e','#2fe07a','#8b5cff'][i]}"></div><div class=a style="left:${[32,62,26][i]}px;top:84px;width:20px;height:22px;background:#19b8ff"></div><div class=a style="left:${[35,65,29][i]}px;top:68px;width:14px;height:15px;border-radius:4px;background:#ffcf3d"></div><div class=a style="left:${[32,62,26][i]}px;top:106px;width:20px;height:14px;background:#2b3a8c"></div></div>`).join('')}</div>`;
// keyboard
let kb='';const KP={};['qwertyuiop','asdfghjkl','zxcvbnm'].forEach((r,j)=>{[...r].forEach((c,i)=>{const x=(390-r.length*38)/2+i*38,y=12+j*54;KP[c]=[x+17,y+21];kb+=`<div class=key data-k=${c} style="left:${x+2}px;top:${y}px;width:34px">${c}</div>`})});
kb+=`<div class=key style="left:98px;top:174px;width:190px;font-size:16px">space</div><div class=key style="left:294px;top:174px;width:90px;background:#1a7cff;color:#fff;font-size:16px;font-weight:700">search</div>`;
const ip=$(`<div class=phone><div class=scr>
<div class=s id=ih style="background:radial-gradient(circle at 20% 10%,#ff8ad1,#7a4dff 45%,#101a6b)">${grid(74,5,1)}<div class=a style="left:14px;right:14px;bottom:18px;height:94px;border-radius:34px;background:#ffffff45"></div>${ic(gen(1),33,750,62)}${ic(gen(2),121,750,62)}${ic(AS,209,750,62,'asic')}${ic(gen(4),297,750,62)}</div>
<div class=s id=is style="background:#fff"><div class=a style="left:22px;top:66px;font-size:35px;font-weight:800">Search</div>
<div class=a id=sb style="left:18px;top:120px;width:354px;height:50px;border-radius:15px;background:#e9e9ef;padding:13px 14px 0 46px;font-size:20px;font-weight:600"><svg class=a style="left:13px;top:13px" width=24 height=24><circle cx=10 cy=10 r=7 fill=none stroke=#777 stroke-width=3 /><path d="M15 15L21 21" stroke=#777 stroke-width=3 /></svg><span id=ty></span></div>
<div id=res class=a style="left:18px;top:194px;width:354px">${ic(RB,0,0,82,'ri')}<div class=a style="left:96px;top:9px;font-size:23px;font-weight:800">Roblox</div><div class=a style="left:96px;top:39px;font-size:14px;color:#777">Roblox Corporation</div>
<div class=pill id=gb style="left:268px;top:20px;width:86px;height:42px;background:#1a7cff;color:#fff;font-size:19px">GET</div><svg id=ring class=a style="left:288px;top:16px" width=50 height=50><circle cx=25 cy=25 r=20 fill=none stroke=#dde stroke-width=5 /><circle id=rc cx=25 cy=25 r=20 fill=none stroke=#1a7cff stroke-width=5 stroke-dasharray=126 transform="rotate(-90 25 25)"/><rect x=19 y=19 width=12 height=12 rx=2 fill=#1a7cff /></svg>
<div class=a style="top:104px">${shots}</div><div class=a style="top:304px;left:0;width:354px;height:1px;background:#ddd"></div>${[0,1,2].map(i=>ic(gen(i+2),0,322+i*84,64)+`<div class=a style="left:80px;top:${334+i*84}px;width:${130-i*18}px;height:14px;border-radius:7px;background:#dcdce4"></div><div class=a style="left:80px;top:${358+i*84}px;width:90px;height:11px;border-radius:7px;background:#ececf1"></div>`).join('')}</div>
<div id=sug class=a style="left:22px;top:200px;font-size:22px"><b>Discover</b>${['fun games','play with friends','obby games','building games'].map(x=>`<div style="color:#1a7cff;padding:13px 0;border-bottom:1px solid #ddd;width:346px">${x}</div>`).join('')}</div>
<div id=kb class=a style="left:0;top:600px;width:390px;height:250px;background:#cfd2da">${kb}</div></div>
${bar('#111')}</div><div class=island></div></div>`,W);
const ap=$(`<div class="phone and"><div class=scr style="background:#000">
<div class=s id=ah style="background:linear-gradient(160deg,#00d6a0,#0b6b6b 45%,#0b1f3a)">${grid(90,3,1,[5])}<div id=pop class=a style="left:58px;top:276px;width:230px;border-radius:22px;background:#fff;padding:8px 0;box-shadow:0 12px 40px #0009;font-size:20px;font-weight:700"><div style="padding:13px 20px">App info</div><div id=un style="padding:13px 20px;color:#e5182d">Uninstall</div></div>
${ic(RB,119,192,62,'ari')}<div class=lb id=arl style="left:100px;top:259px;width:100px">Roblox</div>
<div class=a style="left:20px;right:20px;top:590px;height:56px;border-radius:30px;background:#fffffff0"></div>${ic(gen(1),33,700,62)}${ic(gen(2),121,700,62)}${ic(PS,209,700,62,'psic')}${ic(gen(0),297,700,62)}
<div id=dim class=s style="background:#000a"></div><div id=dlg class=a style="left:30px;top:320px;width:330px;height:190px;border-radius:30px;background:#fff;padding:26px"><div style="font-size:25px;font-weight:800">Uninstall Roblox?</div><div style="font-size:16px;color:#666;margin-top:12px">You can download it again.</div><div class=pill style="right:24px;bottom:22px;width:130px;height:50px;background:#e5182d;color:#fff;font-size:19px">Uninstall</div><div class=a style="left:70px;bottom:36px;font-size:19px;font-weight:700;color:#555">Cancel</div></div></div>
<div class=s id=pl style="background:#fff"><div class=a style="left:18px;top:58px;width:354px;height:54px;border-radius:30px;background:#eaf3ee;padding:15px 20px;font-size:19px;font-weight:600">&#8592;&nbsp;&nbsp;roblox</div>
${ic(RB,22,140,98,'pri')}<div class=a style="left:138px;top:148px;font-size:30px;font-weight:800">Roblox</div><div class=a style="left:138px;top:188px;font-size:15px;color:#01875f;font-weight:700">Roblox Corporation</div><div class=a id=pst style="left:138px;top:212px;font-size:15px;color:#666"></div>
<div class=pill id=ib style="left:22px;top:266px;width:346px;height:62px;background:#01875f;color:#fff;font-size:24px;overflow:hidden"><div id=ifl class=a style="left:0;top:0;bottom:0;background:#00c98a"></div><span id=itx style="position:relative"></span></div>
<div class=a style="left:22px;top:356px">${shots}</div>${[0,1,2].map(i=>`<div class=a style="left:22px;top:${566+i*34}px;width:${[340,310,220][i]}px;height:15px;border-radius:8px;background:#e7ebe9"></div>`).join('')}</div>
${bar('#111')}</div><div class=punch></div></div>`,W);
const big=$(`<div id=bigicon><div class=ic style="inset:0;box-shadow:0 0 0 12px #fff,0 40px 90px #000c">${RB}</div></div>`,W);
const touch=$('<div id=touch></div>',id('stage')),rip=$('<div id=rip></div>',id('stage'));
// ---- big 3D text
const PAL={y:['#fffbd0','#ffe019','#ff9a00','#ff5a00','#a82800'],b:['#e8fdff','#3fe0ff','#1a7cff','#3b2bff','#14108a'],r:['#ffe3d8','#ff6a5a','#ff1f3d','#c4003f','#6b0028'],g:['#f2ffd8','#8dff3a','#14e05a','#00a84c','#00552f'],w:['#ffffff','#ffffff','#dfe6ff','#a9b6ea','#4a5490'],p:['#ffe3ff','#ff7af0','#d42bff','#7a1fff','#3a0a8a']};
// group: line, first word index, rows of [text,color,size,wordIndex]
const G=[['hook',0,[[['WANT TO','w',124,0]],[['DOWNLOAD','g',190,2]],[['ROBLOX','b',262,3]]]],['hook',4,[[['AND','w',140,4]],[['PLAY IT?','y',250,5]]]],
['store',0,[[['GO TO THE','w',140,0]],[['APP STORE','b',216,3]]]],['search',0,[[['TAP','w',140,0]],[['SEARCH','y',270,1]]]],['search',2,[[['AND TYPE','w',140,2]],[['ROBLOX','b',272,4]]]],
['get',0,[[['THEN HIT','w',140,0]],[['DOWNLOAD','g',222,2]]]],['wait',0,[[['NOW','w',150,0]],[['WAIT...','p',260,1]]]],['stuck',0,[[['WAIT... IS IT','w',140,0]],[['STUCK?!','r',280,3]]]],
['delete',0,[[['ON','w',140,0]],[['ANDROID?','g',232,1]]]],['delete',2,[[['DELETE','r',270,2]],[['ROBLOX','w',200,3]]]],['back',0,[[['THEN DOWNLOAD','w',130,0]],[['IT BACK!','g',264,2]]]],
['boom',0,[[['BOOM!','y',340,0]]]],['boom',1,[[['IT','w',150,1],['WORKS!','g',216,2]]]],['boom',3,[[['NOW GO','w',170,3]],[['PLAY!','y',360,5]]]]];
const mc=document.createElement('canvas').getContext('2d');let groups=[];const build=()=>{groups=G.map(([l,w0,rows],gi)=>{const el=$('<div style="position:absolute;inset:0;transform-origin:50% 380px"></div>',id('txt'));const H=rows.reduce((s,r)=>s+Math.max(...r.map(w=>w[2]))*.98,0);let y=400-H/2;const ws=[];
 rows=rows.map(r=>{mc.font='100px LG';const w=r.reduce((s,a)=>s+mc.measureText(a[0]).width*a[2]/100+34,0),k=Math.min(1,880/w);return r.map(a=>[a[0],a[1],Math.round(a[2]*k),a[3]])});
 rows.forEach(r=>{const h=Math.max(...r.map(w=>w[2]));const R=$(`<div class=row style="top:${y}px;height:${h}px"></div>`,el);y+=h*.98;
  r.forEach(([tx,c,sz,wi])=>{const p=PAL[c],n=Math.round(sz/13);let sh=[];for(let k=1;k<=n;k++)sh.push(`${k*.35}px ${k}px 0 ${p[4]}`);
   const bs=[];for(let k=2;k<=n+6;k+=3)bs.push(`${k*.35}px ${k}px 0 #07050f`);
   const e=$(`<div class=w style="font-size:${sz}px"><i class=b style="-webkit-text-stroke-width:${sz*.15}px;text-shadow:${bs.join()}">${tx}</i><i class=e style="color:${p[4]};text-shadow:${sh.join()}">${tx}</i><i class=f style="background-image:linear-gradient(${p[0]} 8%,${p[1]} 40%,${p[2]} 52%,${p[3]} 88%)">${tx}</i><i class=h>${tx}</i></div>`,R);
   ws.push({e,t:at(l,wi),hit:c!='w',p})})});
 return{el,ws,t0:at(l,w0),l}});
groups.forEach((g,i)=>g.t1=i+1<groups.length?groups[i+1].t0:1e9)};
// ---- timeline of taps: time, phone, x, y
const typ=at('search',4),K=[...'roblox'],t={};
t.openAS=at('store',3)+.35;t.sb=at('search',1)+.1;t.ent=typ+.95;t.get=at('get',1)+.3;t.stuck=at('stuck',3);t.swap=at('delete',0)-.25;
t.hold=at('delete',2)-.15;t.un=t.hold+.95;t.ok=t.un+.75;t.gone=t.ok+.12;t.ps=at('back',0)+.1;t.ins=at('back',3)+.15;t.done=t.ins+1.55;t.open=at('boom',0)-.02;
const taps=[[t.openAS,ip,240,781],[t.sb,ip,190,145],...K.map((c,i)=>[typ+i*.14,ip,KP[c][0],600+KP[c][1]]),[t.ent,ip,339,795],[t.get,ip,329,235],
[t.hold,ap,150,223,.6],[t.un,ap,125,350],[t.ok,ap,271,463],[t.ps,ap,240,731],[t.ins,ap,195,297],[t.open-.1,ap,195,297]];
window.EV=()=>({typ,...t,total:LINES.total,hits:groups.flatMap(g=>g.ws.filter(w=>w.hit).map(w=>w.t)),groups:groups.map(g=>g.t0)});
// camera for the phones: time, zoom, focus x/y in phone units, rotY, rotX
const cam=[[0,1.28,195,422,-16,8],[at('store'),1.28,195,422,-14,8],[t.openAS-.35,1.75,215,650,12,4],[t.openAS+.25,1.45,195,300,8,6],[t.sb,1.95,195,290,-9,8],[typ-.1,1.72,195,420,-7,10],[t.ent+.1,1.72,195,420,-7,10],[t.ent+.5,1.5,195,330,10,6],[t.get-.2,2.0,225,280,13,6],[at('wait'),2.0,225,280,8,5],[at('stuck'),2.2,205,265,-6,3],[t.stuck,2.45,205,262,0,0],[end('stuck')+.1,2.4,205,262,0,0],
[t.swap,1.4,195,422,0,6],[t.hold-.3,1.4,195,420,0,6],[t.hold,1.9,175,300,10,5],[t.un,1.95,185,330,8,5],[t.ok,1.85,195,400,-8,5],[t.gone+.6,1.6,195,330,-6,6],[t.ps-.1,1.6,205,600,-10,5],[t.ps+.5,1.5,195,330,-8,6],[t.ins,1.85,195,290,9,6],[t.done,1.9,195,290,4,4],[t.open,2,195,290,0,0],[t.open+.45,6,195,300,0,0]];
const camAt=T0=>{let i=0;while(i<cam.length-2&&cam[i+1][0]<=T0)i++;const a=cam[i],b=cam[i+1],k=io(pr(T0,a[0],Math.max(.01,b[0]-a[0])));return a.slice(1).map((v,j)=>mix(v,b[j+1],k))};
const show=(e,v)=>e.style.display=v?'':'none',bx=id('bg').getContext('2d'),fx=id('fx').getContext('2d');
const cubes=[...Array(26)].map((_,i)=>({x:rnd(i)*1080,y:rnd(i+50)*1920,s:22+rnd(i+90)*60,v:60+rnd(i+130)*130,r:rnd(i+7)*6}));
function bgd(T0){const h=T0<t.stuck?mix(222,262,pr(T0,2,8)):T0<t.swap?348:T0<t.ps?160:T0<t.open?190:215,g=bx.createRadialGradient(540,1150,60,540,1000,1250);g.addColorStop(0,`hsl(${h} 95% 52%)`);g.addColorStop(.5,`hsl(${h+22} 85% 26%)`);g.addColorStop(1,`hsl(${h+36} 90% 7%)`);bx.fillStyle=g;bx.fillRect(0,0,1080,1920);
 bx.save();bx.translate(540,1150);bx.rotate(T0*.16);bx.fillStyle='#ffffff12';for(let i=0;i<14;i++){bx.rotate(Math.PI/7);bx.beginPath();bx.moveTo(0,0);bx.lineTo(-170,-1700);bx.lineTo(170,-1700);bx.fill()}bx.restore();
 cubes.forEach((c,i)=>{const y=((c.y-T0*c.v)%2100+2100)%2100-90;bx.save();bx.translate(c.x,y);bx.rotate(c.r+T0*(i%2?.8:-.8));bx.fillStyle=`hsl(${h+(i%3)*24} 100% ${60+i%3*8}% / .32)`;bx.fillRect(-c.s/2,-c.s/2,c.s,c.s);bx.fillStyle='#ffffff30';bx.fillRect(-c.s/2,-c.s/2,c.s,c.s*.16);bx.restore()})}
function burst(T0,t0,x,y,n,cols,sp,life,g=1500){const q=T0-t0;if(q<0||q>life)return;for(let i=0;i<n;i++){const a=rnd(i+t0)*6.283,v=sp*(.35+rnd(i+31)),s=(12+rnd(i+77)*26)*(1-q/life*.6);fx.save();fx.globalAlpha=1-(q/life)**3;fx.translate(x+Math.cos(a)*v*q*(1-.25*q),y+Math.sin(a)*v*q*(1-.25*q)+g*q*q/2);fx.rotate(rnd(i)*6+q*9);fx.fillStyle=cols[i%cols.length];fx.fillRect(-s/2,-s/2,s,s*.75);fx.restore()}}
const scrn=(ph,x,y)=>{const m=$(`<div style="position:absolute;left:${x}px;top:${y}px;width:0;height:0"></div>`,ph),r=m.getBoundingClientRect();m.remove();return[r.left,r.top]};
window.render=T0=>{id('stage').style.transform='none';bgd(T0);fx.clearRect(0,0,1080,1920);
 // game: behind the hook, then full screen at the end
 const hook=T0<at('store')-.1,fin=T0>=t.open;show(id('game'),hook||fin);if(hook||fin){Game(fin?T0-t.open+.3:T0+1);id('game').style.opacity=fin?pr(T0,t.open+.12,.2):1;id('game').style.filter=hook?'brightness(.72) saturate(1.3)':'saturate(1.25)'}
 // phones
 const isIp=T0>=at('store')-.1&&T0<t.swap+.22,isAp=T0>=t.swap+.22&&T0<t.open+.4;show(ip,isIp);show(ap,isAp);const [z,fx0,fy0,ry,rx]=camAt(T0);
 let sp=0;if(T0>=t.swap&&T0<t.swap+.55){const q=pr(T0,t.swap,.55);sp=q<.4?q/.4*90:-90+out((q-.4)/.6)*90}
 const ent=back(pr(T0,at('store')-.1,.45)),sway=Math.sin(T0*1.7)*2.2,cy=1230;
 [ip,ap].forEach(p=>{p.style.transformOrigin='0 0';p.style.transform=`translate3d(${195}px,${cy-900+(1-ent)*1300}px,0) rotateX(${rx}deg) rotateY(${ry+sway+sp}deg) rotateZ(${Math.sin(T0*1.1)*.8}deg) scale(${z}) translate(${-fx0}px,${-fy0}px)`;p.style.opacity=p===ap?1-pr(T0,t.open+.2,.2):1});
 // iPhone screens
 const o=out(pr(T0,t.openAS+.06,.3));id('is').style.transform=`scale(${mix(.16,1,o)})`;id('is').style.transformOrigin='240px 781px';id('is').style.borderRadius=mix(200,0,o)+'px';show(id('is'),T0>t.openAS+.06);
 const n=K.filter((c,i)=>T0>=typ+i*.14).length,kin=out(pr(T0,t.sb+.05,.25))*(1-out(pr(T0,t.ent+.08,.25)));id('ty').textContent='';id('ty').innerHTML=(n?'Roblox'.slice(0,n):(T0>t.sb?'':'<span style="color:#888">Games, Apps and More</span>'))+(T0>t.sb&&T0<t.ent&&(T0*3%1<.6)?'<span style="color:#1a7cff">|</span>':'');
 id('sb').style.boxShadow=T0>t.sb&&T0<t.ent?'0 0 0 4px #1a7cff':'none';id('kb').style.transform=`translateY(${(1-kin)*260}px)`;
 document.querySelectorAll('[data-k]').forEach(k=>{const i=K.findIndex((c,j)=>c==k.dataset.k&&T0>=typ+j*.14&&T0<typ+j*.14+.12);k.style.background=i>=0?'#ffe14d':'#fff'});
 show(id('sug'),T0<t.ent+.15);const rs=out(pr(T0,t.ent+.15,.35));show(id('res'),rs>0);id('res').style.opacity=rs;id('res').style.transform=`translateY(${(1-rs)*120}px)`;
 const dl=T0>t.get+.1;show(id('gb'),!dl);show(id('ring'),dl);const p=.1+.24*out(pr(T0,t.get+.2,1.6));id('rc').style.strokeDashoffset=126*(1-p);id('rc').style.stroke=T0>t.stuck?'#ff1f3d':'#1a7cff';id('gb').style.transform=`scale(${1+.07*Math.sin(T0*9)})`;
 // Android screens
 show(id('pop'),T0>t.hold+.4&&T0<t.un+.15);id('pop').style.transform=`scale(${back(pr(T0,t.hold+.4,.22))})`;id('pop').style.transformOrigin='90px 0';id('un').style.background=T0>t.un-.02?'#ffd5da':'none';
 const d=T0>t.un+.15&&T0<t.gone;show(id('dim'),d);show(id('dlg'),d);id('dlg').style.transform=`scale(${back(pr(T0,t.un+.15,.22))})`;
 const al=T0<t.gone;show(id('ari'),al);show(id('arl'),al);id('ari').style.transform=`rotate(${T0>t.hold?Math.sin(T0*34)*5:0}deg) scale(${T0>t.hold?1.16:1})`;id('ari').style.filter=T0<t.hold?'grayscale(.75)':'none';id('arl').textContent=T0<t.hold?'Waiting...':'Roblox';
 const q=out(pr(T0,t.ps+.06,.28));show(id('pl'),T0>t.ps+.06);id('pl').style.transform=`scale(${mix(.16,1,q)})`;id('pl').style.transformOrigin='240px 731px';
 const ins=T0>t.ins+.05,dn=T0>t.done,ip2=io(pr(T0,t.ins+.1,t.done-t.ins-.1));id('itx').textContent=dn?'Open':ins?Math.round(ip2*100)+'%':'Install';id('ifl').style.width=(ins&&!dn?ip2*100:0)+'%';id('pst').textContent=dn?'Installed':ins?'Downloading...':'Free';id('ib').style.transform=`scale(${dn?1+.05*Math.sin(T0*16):1})`;
 // hero icon
 const hi=hook;show(big,hi);if(hi){const k=back(pr(T0,at('hook',3)-.12,.4));big.style.transform=`translateY(${Math.sin(T0*3)*14}px) rotateY(${(1-out(pr(T0,at('hook',3)-.12,.9)))*-260+Math.sin(T0*2)*13}deg) rotateZ(${Math.sin(T0*1.6)*5}deg) scale(${k*1.1})`;big.style.opacity=1-pr(T0,at('store')-.25,.15)}
 // finger
 let tp=null;taps.forEach((a,i)=>{if(T0>a[0]-.45&&T0<a[0]+(a[4]||0)+.22)tp=tp&&Math.abs(tp[0]-T0)<Math.abs(a[0]-T0)?tp:a});show(touch,!!tp);show(rip,false);
 if(tp&&(tp[1]===ip?isIp:isAp)){const i=taps.indexOf(tp),[x,y]=scrn(tp[1],tp[2],tp[3]);const k=i>1&&i<9?1:out(pr(T0,tp[0]-.45,.4)),dn2=T0>=tp[0]-.05&&T0<tp[0]+(tp[4]||.1);touch.style.left=x-37+(1-k)*190+'px';touch.style.top=y-37+(1-k)*260+'px';touch.style.opacity=k;touch.style.transform=`scale(${dn2?.8:1.15})`;const rq=pr(T0,tp[0],.22);if(rq>0&&rq<1){show(rip,true);const s=70+rq*170;Object.assign(rip.style,{left:x-s/2+'px',top:y-s/2+'px',width:s+'px',height:s+'px',opacity:1-rq})}}else show(touch,false);
 // particles
 if(T0>=t.gone&&T0<t.gone+1.1){const[x,y]=scrn(ap,150,223);burst(T0,t.gone,x,y,70,['#3f8cff','#0a3fe0','#fff','#ff1f3d'],1100,1.1)}
 if(T0>=t.done&&T0<t.done+.9){const[x,y]=scrn(ap,195,297);burst(T0,t.done,x,y,40,['#00c98a','#ffe019','#fff'],900,.9)}
 [t.open+.1,at('boom',2),at('boom',5)].forEach((b,i)=>burst(T0,b,540,[700,500,600][i],110,['#ffe019','#ff3d6e','#3fe0ff','#8dff3a','#fff'],1500,2,1300));
 // text
 let shake=0;groups.forEach(g=>{const on=T0>=g.t0-.04&&T0<g.t1-.04;show(g.el,on);if(!on)return;const ex=pr(T0,g.t1-.16,.12);g.el.style.opacity=1-ex;g.el.style.transform=`translateY(${-ex*160}px) scale(${1+ex*.35}) rotateX(${7+Math.sin(T0*2.3)*4}deg) rotateY(${Math.sin(T0*1.6)*9}deg) rotateZ(-3deg)`;
  g.ws.forEach((w,i)=>{const q=T0-w.t+.04,k=pr(q,0,.26);show(w.e,true);w.e.style.visibility=q<0?'hidden':'';const s=w.hit?mix(2.6,1,back(k)):back(k),beat=w.hit?.035*Math.exp(-((T0*2.3)%1)*5):0,jit=w.p===PAL.r?Math.sin(T0*70)*5:0;
   w.e.style.transform=`translate(${jit}px,${w.hit?0:(1-out(k))*90}px) rotate(${w.hit?(1-out(k))*-14:0}deg) scale(${s+beat})`;w.e.style.opacity=pr(q,0,.07);
   w.e.style.filter=w.hit?`drop-shadow(0 0 ${26+20*Math.exp(-q*3)}px ${w.p[2]})`:'';
   const sx=((q*.75)%1.5)*200-60;w.e.lastChild.style.backgroundImage=`linear-gradient(105deg,#fff0 ${sx-16}%,#fffffff2 ${sx-5}%,#fffffff2 ${sx}%,#fff0 ${sx+9}%)`;
   if(w.hit&&q>.07&&q<.4)shake=Math.max(shake,(1-(q-.07)/.33)*16)})});
 if(T0>t.stuck&&T0<t.stuck+.7)shake=Math.max(shake,14);id('stage').style.transform=`translate(${Math.sin(T0*91)*shake}px,${Math.cos(T0*77)*shake}px) scale(${1+shake/500})`;
 const fl=Math.max(...[[t.open+.05,1],[t.swap+.2,.8],[t.done,.4],[at('store')-.1,.7]].map(([a,s])=>T0>=a-.03?s*(1-pr(T0,a,.28)):0)),red=T0>t.stuck&&T0<t.swap?.35+.3*Math.sin((T0-t.stuck)*16):0;
 id('flash').style.background=fl>.01?`rgba(255,255,255,${fl})`:'none';id('flash').style.boxShadow=red>0?`inset 0 0 230px rgba(255,0,40,${red+.3})`:'none';
};
window.ready=document.fonts.load('100px LG').then(()=>{build();return true});
