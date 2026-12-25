import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import {webkit,devices} from 'playwright'; import {PNG} from 'pngjs';
const [root,label]=process.argv.slice(2),mime={'.html':'text/html','.js':'text/javascript','.wasm':'application/wasm','.png':'image/png'};
const srv=http.createServer((q,r)=>{if(q.method==='POST'){let b='';q.on('data',d=>b+=d).on('end',()=>{console.log('  [page]',b.slice(0,500));r.writeHead(204);r.end()});return}
 const f=path.join(root,path.normalize(q.url.split('?')[0]).replace(/^\/$/,'/index.html'));fs.readFile(f,(e,b)=>{if(e){r.writeHead(404);return r.end()}r.writeHead(200,{'content-type':mime[path.extname(f)]||'application/octet-stream'});r.end(b)})}).listen(0);
const b=await webkit.launch(),c=await b.newContext({...devices['iPhone 15 landscape']}),p=await c.newPage();await p.addInitScript(fs.readFileSync('ios_hook.js','utf8'));
await p.goto(`http://localhost:${srv.address().port}/`);let prev;
for(let n=1;n<=6;n++){await p.waitForTimeout(10000);const im=PNG.sync.read(await p.screenshot());const set=new Set();let moved=0;for(let i=0;i<im.data.length;i+=64){set.add(im.data.readUIntBE(i,3));if(prev&&Math.abs(prev.data[i+1]-im.data[i+1])>4)moved++}prev=im;console.log(label,'t='+n*10,'colours='+set.size,'changed='+moved)}
for(let y=0;y<8;y++){let l='   ';for(let x=0;x<14;x++){const i=4*(Math.floor((y+.5)*prev.height/8)*prev.width+Math.floor((x+.5)*prev.width/14));l+=prev.data.subarray(i,i+3).toString('hex')+' '}console.log(l)}
await b.close();srv.close();process.exit(0);
