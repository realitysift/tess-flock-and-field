extends SceneTree
## Contact-only synthetic fixture. One sheep starts behind a solid pen rail.
## Never used for progression or as evidence of an earned entrance.
const Flock=preload("res://game/sim/flock.gd")

func trial(side:int,reverse:bool)->bool:
	var scene=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/first_paddock.json"))
	var z:=-16.0
	scene.dog.p=[side*14.0,z]
	scene.sheep=[{"id":"inside","p":[side*7.6,z]},{"id":"outside","p":[side*10.0,z]}]
	if reverse: scene.sheep.reverse()
	var sim:=Flock.new()
	if not sim.setup(scene): return false
	var a=sim.sheep[int(reverse)]
	var b=sim.sheep[1-int(reverse)]
	var origin:Vector2=a.p
	if sim.score() or not sim.occupancy.has(a.id): return false
	var closest:=INF
	var valid:=true
	for tick in 240:
		var axis:=Vector2.LEFT*side*.4 if tick<76 else Vector2.ZERO
		if sim.step(axis) or sim.dwell_ticks!=0 or sim.occupancy.size()!=1: return false
		if not sim.occupancy.has(a.id) or sim.unobstructed(a.p,b.p): return false
		if a.p.distance_to(origin)>.001 or a.alert>.001: valid=false
		closest=minf(closest,a.p.distance_to(b.p))
	print("PEN RAIL ",side," reverse ",reverse," closest ",closest," shielded ",valid," outside ",b.p)
	return valid and closest>=.8749 and closest<.9

func _initialize():
	var failed:=0
	for side in [-1,1]:
		for reverse in [false,true]:
			if not trial(side,reverse): failed+=1
	print("PEN RAIL failures ",failed)
	quit(1 if failed else 0)
