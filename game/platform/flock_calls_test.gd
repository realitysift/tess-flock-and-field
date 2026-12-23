extends SceneTree
const Calls=preload("res://game/core/flock_calls.gd")
const Flock=preload("res://game/sim/flock.gd")
var errors:=0

func check(ok:bool):
	if not ok: errors+=1

func _initialize():
	var gate=Calls.new()
	gate.rng.seed=78
	var ewe=Flock.Animal.new({"p":[0,0]})
	var other=Flock.Animal.new({"p":[0,0]})
	ewe.p=Vector2.RIGHT
	other.p=Vector2.LEFT
	var group:=[ewe,other]
	gate.reset()
	check(gate.next_tick>=210 and gate.next_tick<=420)
	check(gate.advance(500,Vector2.ZERO,group,false).is_empty())
	ewe.alert=.4
	other.alert=.4
	check(gate.advance(530,Vector2(0,10),group,false).is_empty())
	check(gate.advance(560,Vector2.ZERO,group,true).is_empty())
	check(gate.advance(613,Vector2.ZERO,group,false).is_empty())
	var variants:={}
	var intervals:={}
	var last:=-1
	var count:=0
	for t in range(614,36000):
		var before:int=gate.previous
		var note:Dictionary=gate.advance(t,Vector2.ZERO,group,false)
		if note.is_empty(): continue
		check(gate.previous!=before)
		check(note.gain>=.218 and note.gain<=.28)
		check(note.pitch>=.969 and note.pitch<=1.031)
		variants[roundi(note.pitch*1000)]=true
		if last>=0:
			check(t-last>=360 and t-last<=720)
			intervals[t-last]=true
		last=t
		count+=1
	gate.reset()
	check(gate.previous==-1)
	var far:Dictionary=gate.advance(600,Vector2(0,7),group,false)
	check(far.gain<.06 and far.gain>0)
	check(intervals.size()>20 and variants.size()>15)
	print("CALLS events ",count," pitches ",variants.size()," intervals ",intervals.size()," distant gain ",far.gain," failures ",errors)
	quit(errors)
