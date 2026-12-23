// TF-04 independent Android gesture evidence diagnosis; no relaxation of lead gate.
import {readFileSync} from "node:fs";
function diagnose(log) {
  const rows=[];
  for(const line of log.split(/\r?\n/)){
    const m=line.match(/\bI\/godot\s*\(\s*(\d+)\): Fields controls market_garden (\d+) (\d+) (\S+) (\S+) (\S+)/);
    if(!m)continue;
    const [pid,tick,mask,axis,yaw,distance]=m.slice(1).map(Number);
    if(![pid,tick,mask,axis,yaw,distance].every(Number.isFinite)||axis<0||axis>1.001||mask<0||mask>7) return {status:"FAIL",reason:"invalid sample"};
    rows.push({pid,tick,mask,axis,yaw,distance});
  }
  if(!rows.length)return {status:"NOT RUN",reason:"no Android PID-tagged control samples"};
  if(new Set(rows.map(r=>r.pid)).size!==1)return {status:"FAIL",reason:"mixed process identity; isolate cold Continue"};
  if(rows.some((r,i)=>i&&r.tick<=rows[i-1].tick))return {status:"FAIL",reason:"nonmonotonic or duplicated tick; isolate original log"};
  const stages=[["walk+orbit",3,.38,.48],["sprint+orbit",7,.96,1.001],["orbit lifted",5,.96,1.001],["sprint lifted",1,.38,.48],["neutral",0,0,0]];
  const matched=[]; let after=-1;
  for(const [stage,mask,lo,hi] of stages){
    const later=rows.filter(r=>r.tick>after&&r.mask===mask);
    const hit=later.find(r=>r.axis>=lo&&r.axis<=hi);
    if(!hit)return {status:"FAIL",stage,reason:later.length?"mask observed but axis band not observed":"mask not observed",expectedAxis:[lo,hi],observed:later.map(r=>({tick:r.tick,axis:r.axis})),matched,neutralLater:rows.some(r=>r.tick>after&&r.mask===0&&r.axis===0)};
    matched.push(hit);after=hit.tick;
  }
  const turn=Math.atan2(Math.sin(matched[2].yaw-matched[0].yaw),Math.cos(matched[2].yaw-matched[0].yaw));
  const travel=matched[2].distance-matched[0].distance;
  if(turn<-.98||turn>-.66||travel<=.25)return {status:"FAIL",reason:"turn or travel outside expected band",turn,travel,matched};
  return {status:"PASS",reason:"ordered gesture samples match strict bands; not a physical-device or full release verdict",turn,travel,matched};
}
export {diagnose};
if(process.argv[1] && import.meta.url===new URL("file:"+process.argv[1]).href){
  if(!process.argv[2]){console.error("Usage: node tools/qa/gesture_diagnose.mjs LOG");process.exitCode=2;}else{const report=diagnose(readFileSync(process.argv[2],"utf8"));console.log(JSON.stringify(report,null,2));process.exitCode=report.status==="PASS"?0:1;}
}
