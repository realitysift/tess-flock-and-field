// TF-04 isolated original sheep timbre prototype; no external recordings or private inputs.
// Run: node tools/qa/bleat_prototype.mjs --self-test
// Optional audition: node tools/qa/bleat_prototype.mjs --out /tmp/fields-bleats
// Generated clips are provisional, NOT real recordings or listening-approved.
// No production mixer, cooldown, distance, or save changes. Lead owns core selection.
import {mkdirSync, writeFileSync} from 'node:fs';
import {join} from 'node:path';
function renderBleat(variant) {
  const specs = [[0.64,228,182,5.9,0.06,1],[0.83,275,198,6.7,0.075,2],[0.53,195,159,5.3,0.046,3],[0.94,248,169,7.2,0.065,4]];
  if (!Number.isInteger(variant)||variant<0||variant>=specs.length) throw Error("variant outside 0..3");
  const [duration,f0,f1,vib,depth,seed]=specs[variant], rate=22050, n=Math.round(duration*rate), samples=new Int16Array(n);
  let state=seed*7919+1412, phase=0, smooth=0, peak=0;
  const work=new Float64Array(n);
  for(let i=0;i<n;i++){
    const t=i/rate,u=i/(n-1), freq=(f0+(f1-f0)*u+18*Math.sin(Math.PI*u))*(1+depth*Math.sin(2*Math.PI*vib*t));
    phase+=2*Math.PI*freq/rate;
    state=(Math.imul(state,1664525)+1013904223)>>>0;
    const noise=state/2147483648-1;
    smooth+=0.12*(noise-smooth);
    const attack=Math.min(1,t/0.045), release=Math.min(1,(duration-t)/0.11);
    const envelope=attack*release*(0.75+0.25*Math.sin(Math.PI*u))*(0.88+0.12*Math.sin(2*Math.PI*vib*t+0.5));
    let voiced=0;
    for(let h=1;h<=12;h++){
      const hz=h*freq, nasal=Math.exp(-0.5*((hz-(800+variant*65))/300)**2), throat=Math.exp(-0.5*((hz-1550)/510)**2);
      voiced+=Math.sin(h*phase+0.13*h)*(0.34/h+0.16*nasal+0.055*throat);
    }
    const y=envelope*(voiced+0.12*smooth);
    work[i]=y;peak=Math.max(peak,Math.abs(y));
  }
  for(let i=0;i<n;i++)samples[i]=Math.round(work[i]/peak*0.48*32767);
  samples[0]=0;samples[n-1]=0;
  return {rate,samples};
}
function wavBytes(rate,samples) {
  const b=new Uint8Array(44+samples.length*2),v=new DataView(b.buffer);
  const tag=(offset,s)=>{for(let i=0;i<s.length;i++)b[offset+i]=s.charCodeAt(i);};
  tag(0,"RIFF");v.setUint32(4,b.length-8,true);tag(8,"WAVE");tag(12,"fmt ");v.setUint32(16,16,true);v.setUint16(20,1,true);v.setUint16(22,1,true);v.setUint32(24,rate,true);v.setUint32(28,rate*2,true);v.setUint16(32,2,true);v.setUint16(34,16,true);tag(36,"data");v.setUint32(40,samples.length*2,true);
  for(let i=0;i<samples.length;i++)v.setInt16(44+2*i,samples[i],true);
  return b;
}
function selfTest() {
  const tests=[],check=(name,ok)=>{if(!ok)throw Error(name);tests.push(name);};
  const hashes=new Set();
  for(let variant=0;variant<4;variant++){
    const {rate,samples}=renderBleat(variant), b=wavBytes(rate,samples), repeat=renderBleat(variant).samples, v=new DataView(b.buffer);
    let peak=0,sum=0,hash=2166136261;
    for(let i=0;i<samples.length;i++){peak=Math.max(peak,Math.abs(samples[i]));sum+=samples[i]**2;hash=Math.imul(hash^samples[i],16777619)>>>0;}
    hashes.add(hash);
    check(`v${variant}: duration and 22.05 kHz`,rate===22050&&samples.length/rate>=0.5&&samples.length/rate<1);
    check(`v${variant}: bounded peak and audible RMS`,peak<=Math.ceil(0.48*32767)&&peak>15000&&Math.sqrt(sum/samples.length)>1000);
    check(`v${variant}: zero endpoints`,samples[0]===0&&samples.at(-1)===0);
    check(`v${variant}: deterministic`,samples.every((x,i)=>x===repeat[i]));
    check(`v${variant}: PCM mono WAV header and length`,v.getUint32(4,true)===b.length-8&&v.getUint16(20,true)===1&&v.getUint16(22,true)===1&&v.getUint16(34,true)===16&&v.getUint32(40,true)===samples.length*2);
  }
  check("four different waveform hashes",hashes.size===4);
  let threw=false;try{renderBleat(4);}catch{threw=true;}check("invalid variant rejected",threw);
  return tests;
}
const results=selfTest();
console.log(results.join('\n'));console.log(results.length+' checks passed');
const i=process.argv.indexOf('--out');
if(i>=0){const target=process.argv[i+1];if(!target)throw Error('missing output directory');mkdirSync(target,{recursive:true});for(let v=0;v<4;v++){const {rate,samples}=renderBleat(v);writeFileSync(join(target,'bleat-'+(v+1)+'.wav'),wavBytes(rate,samples));}}
