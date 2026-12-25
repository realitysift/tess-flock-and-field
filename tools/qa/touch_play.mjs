// Start a job and steer with real touch input, upright and sideways.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import {chromium} from 'playwright';
const root=process.argv[2],mime={'.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.png':'image/png'};
const srv=http.createServer((q,r)=>{const f=path.join(root,path.normalize(q.url.split('?')[0]).replace(/^\/$/,'/index.html'));fs.readFile(f,(e,b)=>{if(e){r.writeHead(404);return r.end()}r.writeHead(200,{'content-type':mime[path.extname(f)]||'application/octet-stream'});r.end(b)})}).listen(0);
const b=await chromium.launch({args:['--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']});let bad=0;
for(const [name,w,h] of [['sideways',844,390],['upright',390,844]]){
 const c=await b.newContext({viewport:{width:w,height:h},hasTouch:true,isMobile:true,deviceScaleFactor:3,userAgent:'Mozilla/5.0 (iPhone; CPU iPhone OS 18_1 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.1 Mobile/15E148 Safari/604.1'}),p=await c.newPage(),log=[];
 p.on('console',m=>{log.push(m.text());console.log(name,m.text())});p.on('pageerror',e=>{log.push('ERROR '+e);console.log(name,'ERROR',e)});
 await p.goto(`http://localhost:${srv.address().port}/`);await p.waitForFunction(()=>!document.getElementById('status'),null,{timeout:180000});await p.waitForTimeout(6000);
 const cdp=await c.newCDPSession(p),L=Math.max(w,h),S=Math.min(w,h),at=(x,y)=>name==='upright'?{x:S-y*S,y:x*L}:{x:x*L,y:y*S};
 const touch=(type,pts)=>cdp.send('Input.dispatchTouchEvent',{type,touchPoints:pts.map((q,i)=>({...q,id:i+1}))});
 for(const y of [.31,.34,.28]){if(log.some(t=>/screen active/.test(t)))break;await touch('touchStart',[at(.27,y)]);await p.waitForTimeout(300);await touch('touchEnd',[]);await p.waitForTimeout(5000)}
 await touch('touchStart',[at(.12,.78)]);for(let i=1;i<=8;i++){await touch('touchMove',[at(.12,.78-.02*i)]);await p.waitForTimeout(60)}
 await p.waitForTimeout(9000);await touch('touchEnd',[]);await p.waitForTimeout(500);await p.keyboard.press('Escape');await p.waitForTimeout(2500);
 const m=log.map(t=>/screen paused .*distance ([\d.]+)/.exec(t)).filter(Boolean).pop(),ok=m&&+m[1]>1&&!log.some(t=>/ERROR/.test(t));
 console.log(ok?'PASS':'FAIL',name,'touch play distance',m&&m[1]);if(!ok)bad++;await c.close()}
await b.close();srv.close();process.exit(bad);
