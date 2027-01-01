const {chromium}=require('playwright');const fs=require('fs');const out=process.argv[2];
const F=n=>'data:font/woff2;base64,'+fs.readFileSync(__dirname+'/node_modules/@fontsource/'+n).toString('base64');
const css=`@font-face{font-family:R;src:url(${F('aref-ruqaa/files/aref-ruqaa-arabic-700-normal.woff2')})}@font-face{font-family:A;src:url(${F('amiri/files/amiri-arabic-400-normal.woff2')})}
*{margin:0}body{width:1280px;height:720px;background:transparent;display:flex;flex-direction:column;align-items:center;justify-content:center;direction:rtl;text-align:center}`;
const card=(h)=>`<style>${css}</style>${h}`;
const t=(a,b)=>card(`<div style="font:44px/1.9 A;color:#cfcac0">${a}</div>${b?`<div style="font:30px/1.9 A;color:#8d877c">${b}</div>`:''}`);
const rough=`<svg width=0 height=0 style="position:absolute"><filter id=r x=-20% y=-20% width=140% height=140%><feTurbulence baseFrequency=".035 .02" numOctaves=4 seed=4 /><feDisplacementMap in=SourceGraphic scale=16 /></filter></svg>`;
let drips='';let s=7;const R=()=>(s=(s*16807)%2147483647)/2147483647;
for(let i=0;i<26;i++){const x=170+R()*940,l=60+R()*230;drips+=`<div style="position:absolute;left:${x}px;top:${300+R()*50}px;width:${3+R()*5}px;height:${l}px;border-radius:0 0 9px 9px;background:#3a0303"></div>`}
let claws='';for(let g=0;g<2;g++)for(let i=0;i<4;i++){const x=170+g*520+i*105,y=60+Math.abs(i-1.5)*40+g*70;claws+=`<path d="M${x} ${y} q ${60+i*8} 250 ${10-g*150} ${520-Math.abs(i-1.5)*50} q ${104+g*150+i*8} -270 ${-10+g*150} -${520-Math.abs(i-1.5)*50} z" fill="#050302"/>`}
const pages={
 card1:t('عُثر على هذا الشريط في قبو البيت رقم ٧','صاحب الكاميرا ما زال مفقودًا'),
 card2:t('البطارية دامت ستّ ساعات بعد آخر صوتٍ بشري','ولم يكن الضوء وحده هناك'),
 title:card(`${rough}<div style="font:210px/1.35 R;color:#a30d0d;filter:url(#r)">لا تُضِئ</div><div style="font:32px/2 A;color:#8d877c">فيلم رعب قصير</div>`),
 end:t('الوحش: موركهايد','من عالم لعبة Murkhide'),
 writing:card(`${rough}<div style="filter:url(#r);position:absolute;inset:0"><div style="font:215px/440px R;color:#3a0303;white-space:nowrap">إنه يرى الضوء</div>${drips}</div>`),
 claws:card(`${rough}<svg width=1280 height=720 style="filter:url(#r)">${claws}</svg>`)};
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:1280,height:720}});
for(const k in pages){await p.setContent(pages[k]);await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(150);await p.screenshot({path:`${out}/${k}.png`,omitBackground:true})}await b.close()})();
