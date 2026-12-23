// Regression replay, not a new device test. Numeric samples from CI job
// 158404066833, source d46ac33507e334214ca196eacaf4986f9a6a327b,
// isolated BEGIN/END cold Continue controls (08:09 UTC, 23 Dec 2026).
import assert from 'node:assert/strict';
import {diagnose} from '../../tools/qa/gesture_diagnose.mjs';
const samples = `8 0 0.0 0.0 0.0
399 1 0.0 0.0 0.0
415 3 0.41451990604401 0.0 0.14501953125
423 3 0.42753058671951 0.0 0.43003845214844
439 3 0.41451990604401 0.0 0.99140930175781
455 3 0.42753058671951 0.0 1.55278015136719
487 3 0.41451990604401 0.0 2.68418121337891
503 3 0.42753058671951 0.0 3.24554443359375
511 3 0.41451990604401 0.0 3.52188873291016
535 7 1.0 -0.104 4.49521705508232
719 5 1.0 -0.832 26.9568863213062
855 1 0.94795733690262 -0.832 43.6038502007723
863 1 0.84387201070786 -0.832 44.0656551793218
871 1 0.73978662490845 -0.832 44.4293503239751
879 1 0.63570129871368 -0.832 44.7587799504399
887 1 0.53161597251892 -0.832 45.0458295233548
895 1 0.42753058671951 -0.832 45.3282405585051
903 1 0.41451990604401 -0.832 45.604587122798
919 1 0.42753058671951 -0.832 46.1659534722567
927 1 0.41451990604401 -0.832 46.4423019587994
943 1 0.42753058671951 -0.832 47.0036682784557
959 1 0.41451990604401 -0.832 47.5650345981121
967 1 0.42753058671951 -0.832 47.8500492274761
983 1 0.41451990604401 -0.832 48.4114155471325
991 1 0.42753058671951 -0.832 48.6964301764961
1007 1 0.41451990604401 -0.832 49.2577964961529
1015 1 0.42753058671951 -0.832 49.5428111255169
1031 1 0.41451990604401 -0.832 50.1041774451733
1039 0 0.0 -0.832 50.1810538864229`.split('\n');
const make = rows => rows.map(row => 'I/godot   ( 3208): Fields controls market_garden '+row).join('\n');
const original = make(samples);
const pass = diagnose(original);
assert.equal(samples.length,29);
assert.equal(pass.status,'PASS');
assert.deepEqual(pass.matched.map(r=>r.tick),[415,535,719,895,1039]);
assert.ok(Math.abs(pass.turn+0.832)<1e-9);
assert.ok(Math.abs(pass.travel-26.8118667900562)<1e-9);
// CI echoes the tail after the isolated trace: reject duplicate/nonmonotonic ticks.
assert.equal(diagnose(original+'\n'+make(samples.slice(-8))).status,'FAIL');
// A truncated tail cannot stand in for an independent complete trace.
assert.equal(diagnose(make(samples.slice(-8))).status,'FAIL');
// No in-band walk after sprint release must still fail even with eventual neutral.
const missingBand=samples.filter(row=>{const [tick,mask,axis]=row.split(' ').map(Number);return !(tick>719&&mask===1&&axis>=.38&&axis<=.48);});
const fail=diagnose(make(missingBand));
assert.equal(fail.status,'FAIL');
assert.equal(fail.stage,'sprint lifted');
assert.equal(fail.neutralLater,true);
console.log('GESTURE #85 REPLAY: 4 cases PASS; ticks 415/535/719/895/1039, turn',pass.turn,'travel',pass.travel);
