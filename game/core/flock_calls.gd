extends RefCounted
## Sound only. A separate random stream never advances flock decisions.
var rng:=RandomNumberGenerator.new()
var next_tick:=0
var previous:=-1

func reset():
	previous=-1
	next_tick=rng.randi_range(210,420)

func advance(tick:int,listener:Vector2,sheep:Array,action:bool)->Dictionary:
	if action: next_tick=maxi(next_tick,tick+54)
	if tick<next_tick: return {}
	# Scan only when a call is due. Keep searching quietly if the local
	# group is calm. Never pile up a queue of calls from a large flock.
	next_tick=tick+30
	var source:=-1
	var best:=-1.0
	var gain:=0.0
	for i in sheep.size():
		var ewe=sheep[i]
		var d2:=listener.distance_squared_to(ewe.p)
		if ewe.alert<=.08 or d2>=81.0: continue
		var falloff:=1.0-smoothstep(1.0,9.0,sqrt(d2))
		var score:float=falloff*(.6+.4*ewe.alert)*rng.randf_range(.75,1.25)
		if i==previous: score*=.35
		if score>best:
			best=score
			source=i
			gain=.28*falloff
	if source<0: return {}
	next_tick=tick+rng.randi_range(360,720)
	if source==previous: next_tick+=150
	previous=source
	return {"gain":gain*rng.randf_range(.78,1.0),"pitch":sheep[source].trait_scale*rng.randf_range(.97,1.03)}
