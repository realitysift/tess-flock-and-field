// TF-04 tutorial contract audit. Static content checks only; no game or device claims.
// Run: node tools/qa/tutorial_contract.mjs [repository root]
import {readFileSync} from 'node:fs';
import {join} from 'node:path';
function auditTutorial(levels) {
  const allowed = new Set(["move","look","approach","release","gather","focus","bark","nip","gate","win"]);
  const expected = ["first_paddock","market_garden","meadow_gate"];
  const errors = [];
  const seen = new Set();
  for (const id of expected) {
    const level = levels.find(l=>l.id===id);
    if (!level) {errors.push(`${id}: missing mission`);continue;}
    const steps = level.tutorial;
    if (!Array.isArray(steps)||steps.length===0) {errors.push(`${id}: missing tutorial`);continue;}
    const ids = new Set();
    for (const step of steps) {
      if (!step||typeof step.id!=="string"||!step.id.trim()||ids.has(step.id)) errors.push(`${id}: missing or duplicate step ID`);
      ids.add(step?.id);
      if (!allowed.has(step?.trigger)) errors.push(`${id}: unknown trigger ${step?.trigger}`);
      else seen.add(step.trigger);
      if (typeof step?.text!=="string"||!step.text.trim()||step.text.length>140) errors.push(`${id}: invalid hint text`);
      if (["bark","nip"].includes(step?.trigger) && !/\boptional\b/i.test(step.text??"")) errors.push(`${id}: ${step.trigger} must be described as optional`);
    }
    if (steps.at(-1)?.trigger!=="win") errors.push(`${id}: last hint must be win`);
  }
  for (const trigger of allowed) if(!seen.has(trigger)) errors.push(`campaign missing ${trigger}`);
  return errors;
}
const root=process.argv[2]??'.';
const levels=['first_paddock','market_garden','meadow_gate'].map(id=>JSON.parse(readFileSync(join(root,'content','levels',id+'.json'),'utf8')));
const errors=auditTutorial(levels);
for(const error of errors) console.error('FAIL',error);
console.log(errors.length?'Tutorial content gate FAIL':'Tutorial content gate PASS');
process.exitCode=errors.length?1:0;
