(()=>{const send=t=>{try{fetch('/log',{method:'POST',body:String(t)})}catch(e){}};
for(const k of['log','warn','error','info']){const o=console[k];console[k]=(...a)=>{send(k+': '+a.map(String).join(' '));o.apply(console,a)}}
addEventListener('error',e=>send('EXCEPTION '+e.message+' '+e.filename+':'+e.lineno));addEventListener('unhandledrejection',e=>send('REJECTION '+(e.reason&&(e.reason.stack||e.reason))));
send('UA '+navigator.userAgent+' '+innerWidth+'x'+innerHeight+' dpr '+devicePixelRatio);
if(location.search.includes('portrait'))addEventListener('DOMContentLoaded',()=>{const s=document.createElement('style');s.textContent='#rotate{display:none!important}';document.head.append(s)});
let f=0,gl=null;const gc=HTMLCanvasElement.prototype.getContext;HTMLCanvasElement.prototype.getContext=function(t,a){const c=gc.call(this,t,a);if(t==='webgl2'&&this.id==='canvas')gl=c;return c};
let draws=0;const P=WebGL2RenderingContext.prototype;for(const n of['drawElements','drawArrays','drawElementsInstanced','drawArraysInstanced']){const o=P[n];P[n]=function(...a){draws++;return o.apply(this,a)}}
const cs=P.compileShader;const lp=P.linkProgram,gp=P.getProgramParameter;let bad=0;P.getProgramParameter=function(p,q){const v=gp.call(this,p,q);if(q===this.LINK_STATUS&&!v&&bad++<4)send('LINK FAIL '+this.getProgramInfoLog(p));return v};
const raf=()=>{f++;requestAnimationFrame(raf)};requestAnimationFrame(raf);
const tap=(x,y)=>{const c=document.getElementById('canvas');const mk=()=>new Touch({identifier:7,target:c,clientX:x,clientY:y,pageX:x,pageY:y});
 c.dispatchEvent(new TouchEvent('touchstart',{touches:[mk()],targetTouches:[mk()],changedTouches:[mk()],bubbles:true,cancelable:true}));setTimeout(()=>c.dispatchEvent(new TouchEvent('touchend',{touches:[],targetTouches:[],changedTouches:[mk()],bubbles:true,cancelable:true})),120)};
window.__tap=tap;
setInterval(()=>{const c=document.getElementById('canvas'),s=document.getElementById('status'),r=c&&c.getBoundingClientRect();
 send(`STATE raf ${f} draws ${draws} canvas ${c&&c.width}x${c&&c.height} css ${r&&[r.x,r.y,r.width,r.height].map(Math.round)} status ${s?(s.innerText||'').replace(/\n/g,' | '):'gone'} rotate ${document.getElementById('rotate')&&getComputedStyle(document.getElementById('rotate')).display} lost ${gl&&gl.isContextLost()} glerr ${gl&&gl.getError()}`);f=0;draws=0},8000);
})();
