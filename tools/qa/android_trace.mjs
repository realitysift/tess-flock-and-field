// TF-04: independent log evidence validator, not a substitute for Android playtesting.
import { readFileSync } from "node:fs";
function validateTrace(log, expectedJob="first_paddock", requireResult=true) {
  const rows = [];
  for (const line of log.split(/\r?\n/)) {
    const m = line.match(/Fields screen (title|active|paused|results|summary) job ([A-Za-z0-9_-]+) ticks (\d+) distance ([0-9]+(?:\.[0-9]+)?)(?:\s|$)/);
    if (m) {
      const pid = line.match(/\b[VDIWEAF]\/godot\s*\(\s*(\d+)\):/i);
      rows.push({screen:m[1],job:m[2],tick:Number(m[3]),distance:Number(m[4]),pid:pid?Number(pid[1]):null});
    }
  }
  const fail = reason => ({ok:false,reason,rows:rows.length});
  if (/FATAL EXCEPTION|SCRIPT ERROR|Fatal signal|ANR in uk\.ajlabs\.tess/i.test(log)) return fail("runtime error in trace");
  if (rows.length<4 || rows[0].screen!=="title") return fail("missing initial title evidence");
  const pid=rows[0].pid;
  let start=null, pause=null, resume=null, result=null;
  for (const r of rows.slice(1)) {
    if (result) break; // a later cold relaunch does not negate the completed attempt
    if (r.pid!==pid) return fail("changed or incomplete process identity before results");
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
  return {ok:true,reason:result?"same attempt reached results":"same attempt resumed; victory not required",rows:rows.length,pid,pidContinuity:pid===null?"unverified (no brief-log PID)":"verified through required checkpoint",pause,resume,result};
}
function parseArgs(args) {
  const positional = args.filter(a=>a!=="--resume-only");
  if (positional.length<1 || positional.length>2 || positional.some(a=>a.startsWith("--"))) return null;
  return {path:positional[0],job:positional[1]||"first_paddock",requireResult:!args.includes("--resume-only")};
}
function selfTest(){
 const row=(screen,tick,distance,job="first_paddock",pid=null)=>`${pid===null?"I godot:":`I/godot  ( ${pid}):`} Fields screen ${screen} job ${job} ticks ${tick} distance ${distance}`;
 const title=row("title",0,0), start=row("active",0,0), pause=row("paused",548,14.889), resume=row("active",548,14.889), result=row("results",782,21.1);
 const valid=[title,start,pause,resume,result];
 const withPid=valid.map(l=>l.replace("I godot:","I/godot  ( 2140):"));
 const cases=[
 ["valid",valid,true,true],
 ["cold relaunch after result",[...valid,title],true,true],
 ["reset masquerading as resume",[title,start,pause,title,start,result],false,true],
 ["wrong resumed job",[title,start,pause,row("active",548,14.889,"market_garden"),result],false,true],
 ["wrong resumed tick",[title,start,pause,row("active",0,14.889),result],false,true],
 ["wrong resumed distance",[title,start,pause,row("active",548,0),result],false,true],
 ["no victory",[title,start,pause,resume],false,true],
 ["explicit resume-only",[title,start,pause,resume],true,false],
 ["not moved",[title,start,row("paused",548,0),row("active",548,0),result],false,true],
 ["retry before result",[title,start,pause,resume,start,result],false,true],
 ["crash",[...valid,"FATAL EXCEPTION"],false,true],
 ["no title",[start,pause,resume,result],false,true],
 ["stale result",[title,start,pause,resume,row("results",500,21)],false,true],
 ["distance regression",[title,start,pause,resume,row("results",782,3)],false,true],
 ["continuous PID",withPid,true,true],
 ["changed PID on resume",withPid.map((l,i)=>i===3?l.replace("2140","9999"):l),false,true],
 ["changed PID on results",withPid.map((l,i)=>i===4?l.replace("2140","9999"):l),false,true],
 ["missing PID on pause",withPid.map((l,i)=>i===2?pause:l),false,true],
 ["PID first appears mid-attempt",withPid.map((l,i)=>i===0?title:l),false,true],
 ["cold new process allowed",[...withPid,row("title",0,0,"first_paddock",2423)],true,true],
 ["resume only with continuous PID",withPid.slice(0,4),true,false]
 ];
 for(const [name,lines,expected,requireResult] of cases){
   if(validateTrace(lines.join("\n"),"first_paddock",requireResult).ok!==expected) throw Error("FAIL "+name);
 }
 const argsCases=[
  [["log","--resume-only"],{path:"log",job:"first_paddock",requireResult:false}],
  [["log","first_paddock","--resume-only"],{path:"log",job:"first_paddock",requireResult:false}],
  [["log","market_garden"],{path:"log",job:"market_garden",requireResult:true}],
  [["log","--bad"],null],
  [[],null]
 ];
 for(const [args,expected] of argsCases) if(JSON.stringify(parseArgs(args))!==JSON.stringify(expected)) throw Error("CLI "+args);
 if(validateTrace(valid.join("\n")).pidContinuity!=="unverified (no brief-log PID)"||validateTrace(withPid.join("\n")).pid!==2140)throw Error("PID disclosure");
 return cases.length+argsCases.length+1;
}
if(process.argv[2]==="--self-test"){console.log("PASS "+selfTest()+" synthetic trace and argument fixtures");}else{const args=parseArgs(process.argv.slice(2));if(!args){console.error("Usage: node tools/qa/android_trace.mjs LOG [JOB] [--resume-only]");process.exit(2);}const report=validateTrace(readFileSync(args.path,"utf8"),args.job,args.requireResult);console.log(JSON.stringify(report,null,2));process.exitCode=report.ok?0:1;}
