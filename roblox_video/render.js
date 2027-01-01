// node render.js stills 1.2,3.4   |   node render.js all   (4 browsers side by side)
const {chromium}=require('playwright'),fs=require('fs'),{spawnSync}=require('child_process');
const FPS=30,N=4,dir=__dirname+'/work/';fs.writeFileSync(dir+'lines.js','const LINES='+fs.readFileSync(dir+'lines.json','utf8'));
(async()=>{const mode=process.argv[2],b=await chromium.launch({args:['--allow-file-access-from-files','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const open=async()=>{const p=await b.newPage({viewport:{width:1080,height:1920}});p.on('pageerror',e=>{console.log('ERR',e.message);process.exitCode=1});p.on('console',m=>m.type()=='error'&&console.log(m.text()));await p.goto('file://'+__dirname+'/film.html');await p.evaluate(()=>ready);return p};
const shot=async(p,t,f)=>{await p.evaluate(t=>render(t),t);await p.screenshot({path:f,type:'jpeg',quality:94})};
if(mode=='stills'){const p=await open();fs.writeFileSync(dir+'events.json',JSON.stringify(await p.evaluate(()=>EV())));for(const t of process.argv[3].split(',')){const s=Date.now();await shot(p,+t,`${dir}still_${t}.jpg`);console.log(t,Date.now()-s)}}
else{fs.mkdirSync(dir+'f',{recursive:true});const total=Math.floor(JSON.parse(fs.readFileSync(dir+'lines.json')).total*FPS);let next=0;
await Promise.all([...Array(N)].map(async()=>{const p=await open();while(next<total){const i=next++;await shot(p,i/FPS,`${dir}f/${String(i).padStart(5,'0')}.jpg`)}}));console.log('frames',total)}
await b.close()})();
