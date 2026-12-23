import assert from "node:assert/strict";
import {diagnose} from "../../tools/qa/gesture_diagnose.mjs";
const make=a=>a.map(r=>"I/godot   ( 3221): Fields controls market_garden "+r.join(" ")).join("\n");
const good=[[300,3,.42753,0,.145],[393,7,1,-.208,3.6],[513,5,1,-.832,18.09],[609,1,.42753,-.832,29.87],[705,0,0,-.832,31.56]];
const bad=[...good.slice(0,3),[609,1,1,-.832,29.87],[617,1,.184927,-.832,30.31],good[4]];
const cases=[
 [make(good),"PASS"],[make(bad),"FAIL"],["no control lines","NOT RUN"],[make(good.slice(0,4)),"FAIL"],
 [make(good).replace("( 3221): Fields controls market_garden 513","( 1111): Fields controls market_garden 513"),"FAIL"],
 [make(good).replace("609 1","513 1"),"FAIL"],
 [make(good).replace("0.42753 0","NaN 0"),"FAIL"],
 [make(good.map(r=>[r[0],r[1],r[2],0,r[4]])),"FAIL"]
];
for(const [input,status] of cases)assert.equal(diagnose(input).status,status);
const d=diagnose(make(bad));
assert.ok(d.stage==="sprint lifted"&&d.neutralLater&&d.observed.length===2);
console.log("GESTURE DIAGNOSE: 9 fixtures passed");
