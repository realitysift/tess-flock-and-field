// TF-04: independent log evidence validator, not a substitute for Android playtesting.
import { readFileSync } from "node:fs";
function validateTrace(log, expectedJob="first_paddock", requireResult=true) {
  const rows = [];
  for (const line of log.split(/\r?\n/)) {
    const m = line.match(/Fields screen (title|active|paused|results|summary) job ([A-Za-z0-9_-]+) ticks (\d+) distance ([0-9]+(?:\.[0-9]+)?)(?:\s|$)/);
    if (m) rows.push({screen:m[1],job:m[2],tick:Number(m[3]),distance:Number(m[4])});
  }
  const fail = reason => ({ok:false,reason,rows:rows.length});
  if (/FATAL EXCEPTION|SCRIPT ERROR|Fatal signal|ANR in uk\.ajlabs\.tess/i.test(log)) return fail("runtime error in trace");
  if (rows.length<4 || rows[0].screen!=="title") return fail("missing initial title evidence");
  let start=null, pause=null, resume=null, result=null;
  for (const r of rows.slice(1)) {
    if (result) break; // a later cold relaunch does not negate the completed attempt
    if (r.job!==expectedJob) return fail("unexpected job before result");
    if (!start) {
      if (r.screen!=="active" || r.tick!==0 || r.distance!==0) return fail("missing fresh active attempt");
      start=r; continue;
    }
    if (!pause) {
      if(r.screen!=="paused" || r.tick<=start.tick || r.distance<=1) return fail("missing moved pause checkpoint");
      pause=r; continue;
    }
    if (!resume) {
      if(r.screen!=="active" || r.tick!==pause.tick || Math.abs(r.distance-pause.distance)>0.001) return fail("resume changed attempt/tick/distance");
      resume=r; continue;
    }
    if (!["results","summary"].includes(r.screen) || r.tick<=resume.tick || r.distance<resume.distance) return fail("interrupted or invalid post-resume attempt");
    result=r;
  }
  if(!resume) return fail("missing resume evidence");
  if(requireResult&&!result) return fail("missing post-resume results");
  return {ok:true,reason:result?"same attempt reached results":"same attempt resumed; victory not required",rows:rows.length,pause,resume,result};
}
function selfTest(){
 const row=(screen,tick,distance,job="first_paddock")=>`I godot: Fields screen ${screen} job ${job} ticks ${tick} distance ${distance}`;
 const title=row("title",0,0), start=row("active",0,0), pause=row("paused",548,14.889), resume=row("active",548,14.889), result=row("results",782,21.1);
 const cases=[
 ["valid", [title,start,pause,resume,result],true,true],
 ["cold relaunch after result",[title,start,pause,resume,result,title],true,true],
 ["reset masquerading as resume",[title,start,pause,title,start,result],false,true],
 ["wrong resumed job",[title,start,pause,row("active",548,14.889,"market_garden"),result],false,true],
 ["wrong resumed tick",[title,start,pause,row("active",0,14.889),result],false,true],
 ["wrong resumed distance",[title,start,pause,row("active",548,0),result],false,true],
 ["no victory",[title,start,pause,resume],false,true],
 ["explicit resume-only",[title,start,pause,resume],true,false],
 ["not moved",[title,start,row("paused",548,0),row("active",548,0),result],false,true],
 ["retry before result",[title,start,pause,resume,start,result],false,true],
 ["crash",[title,start,pause,resume,result,"FATAL EXCEPTION"],false,true],
 ["no title",[start,pause,resume,result],false,true],
 ["stale result",[title,start,pause,resume,row("results",500,21)],false,true],
 ["distance regression",[title,start,pause,resume,row("results",782,3)],false,true]
 ];
 for(const [name,lines,expected,requireResult] of cases){
   if(validateTrace(lines.join("\n"),"first_paddock",requireResult).ok!==expected) throw Error("FAIL "+name);
 }
 return cases.length;
}
if(process.argv[2]==="--self-test"){console.log("PASS "+selfTest()+" synthetic trace fixtures");}else{const path=process.argv[2];if(!path){console.error("Usage: node tools/qa/android_trace.mjs LOG [JOB] [--resume-only]");process.exit(2);}const report=validateTrace(readFileSync(path,"utf8"),process.argv[3]||"first_paddock",!process.argv.includes("--resume-only"));console.log(JSON.stringify(report,null,2));process.exitCode=report.ok?0:1;}
