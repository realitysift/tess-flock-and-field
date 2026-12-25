// Load the exported page in a phone-sized browser and prove it starts.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import {chromium} from 'playwright';
const [root,out]=process.argv.slice(2);
const mime={'.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.png':'image/png'};
const srv=http.createServer((q,r)=>{const f=path.join(root,path.normalize(decodeURIComponent(q.url.split('?')[0])).replace(/^\/$/,'/index.html'));
 fs.readFile(f,(e,b)=>{if(e){r.writeHead(404);return r.end();}r.writeHead(200,{'content-type':mime[path.extname(f)]||'application/octet-stream'});r.end(b);});}).listen(8080);
const b=await chromium.launch({args:['--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']});
const c=await b.newContext({viewport:{width:844,height:390},hasTouch:true,isMobile:true,deviceScaleFactor:1});
const p=await c.newPage(); const errors=[];
p.on('console',m=>{const t=m.text(); console.log('PAGE',t); if(/SCRIPT ERROR|SHADER ERROR|^ERROR/.test(t)) errors.push(t);});
p.on('pageerror',e=>errors.push(String(e)));
await p.goto('http://localhost:8080/');
await p.waitForFunction(()=>!document.getElementById('status'),null,{timeout:180000});
await p.waitForTimeout(8000); await p.screenshot({path:out+'/web-title.png'});
console.log('WEB BOOT errors',errors.length); await b.close(); srv.close(); process.exit(errors.length?1:0);
