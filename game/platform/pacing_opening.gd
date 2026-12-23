extends SceneTree
## Compare only the opening drive of the installed levels and archived layouts. The player
## walks a shallow S in camera space down the central line of the first
## gate, stops on its near side and releases pressure. No position writes.
const Flock=preload("res://game/sim/flock.gd")

func trial(id:String,folder:String)->bool:
	var path:="res://"+folder+"/"+id+".json"
	var level=JSON.parse_string(FileAccess.get_file_as_string(path))
	var sim:=Flock.new()
	if not sim.setup(level): return false
	var gate:=sim.gaps[0]
	var mid:Vector2=(gate[0]+gate[1])*.5
	var drive:Vector2=(mid-sim.dog.p).normalized()
	var across:Vector2=(gate[1]-gate[0]).normalized()
	var start:Vector2=sim.dog.p
	var distance:=start.distance_to(mid)
	var first_pressure:=0
	var first_entry:=0
	var maximum:=0
	var through:=0
	var pad:=Vector2(170,530)
	var reached:=false
	for tick in 3300:
		var along:=clampf((sim.dog.p-start).dot(drive)/distance,0,1)
		var target:=start.lerp(mid,minf(1.0,along+4.0/distance))+across*(sin(along*TAU*1.75)*5.0*(1.0-smoothstep(.72,1.0,along)))
		var dir:Vector2=(target-sim.dog.p).normalized().rotated(level.dog.yaw)
		var raw:=(pad+dir*84*(.085+.915*.47)-pad)/84
		var axis:=raw.normalized()*clampf((raw.length()-.085)/.915,0,1)
		reached=reached or sim.dog.p.distance_to(mid)<1.7
		sim.step(Vector2.ZERO if reached else axis.rotated(-level.dog.yaw))
		for ewe in sim.sheep:
			if not ewe.p.is_finite(): return false
			if first_pressure==0 and ewe.alert>.05: first_pressure=sim.ticks
		through=sim.occupancy.size() if sim.gaps.size()==1 else sim.passed.size()
		if through>0 and first_entry==0: first_entry=sim.ticks
		maximum=maxi(maximum,through)
		if sim.won: break
	print("OPENING ",id," ",folder," pressure ",first_pressure," first ",first_entry," peak ",maximum," final ",through," of ",sim.sheep.size()," dog reached ",reached," steps ",sim.ticks)
	return true

func _initialize():
	var failures:=0
	for id in ["downland_drive","chalk_ridge","three_gate_trial"]:
		for folder in ["tools/content/fixtures/long_course","content/levels"]:
			if not trial(id,folder): failures+=1
	quit(failures)
