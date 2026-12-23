extends SceneTree
## Isolate a single straggler on each actual layout. All movement after
## spawn comes from the same fixed-step axis and bark as normal play.
const Flock=preload("res://game/sim/flock.gd")
var errors:=0
var cases:=0
var worst:=0
var step:=0.0
var clearance:=INF

func scenario(level:Dictionary,side:Vector2,silent:bool)->int:
	var sim=Flock.new()
	var b:Array=level.bounds
	var vertex:=Vector2(b[0] if side.x>0 else b[2],b[1] if side.y>0 else b[3])
	var cfg:=level.duplicate(true)
	cfg.sheep.resize(1)
	var start:=vertex+side*1.5
	var from:=vertex+side*Vector2(7,5)
	if silent:
		start=vertex+side*Flock.EWE
		from=vertex+side*10
	cfg.sheep[0].p=[start.x,start.y]
	cfg.dog.p=[from.x,from.y]
	if not sim.setup(cfg): return -1
	var ewe=sim.sheep[0]
	var pinned:=-1
	for tick in 260:
		var last:Vector2=ewe.p
		var aim:Vector2=vertex+side*3.0-sim.dog.p
		var axis:=aim.normalized()*clampf(aim.length()*.7,0,1)
		sim.step(Vector2.ZERO if silent else axis,false,false,not silent and tick==0)
		var pos:Vector2=ewe.p
		if silent and (pos.distance_to(start)>.001 or ewe.escape_ticks>0): return -2
		if sim.won or not sim.occupancy.is_empty() or not sim.passed.is_empty(): return -3
		var travel:=pos.distance_to(last)
		step=maxf(step,travel)
		if travel>.085 or pos.distance_to(sim.dog.p)<Flock.DOG+Flock.EWE-.001: return -4
		for wall in sim.walls:
			var d:=pos.distance_to(Geometry2D.get_closest_point_to_segment(pos,wall[0],wall[1]))
			clearance=minf(clearance,d)
			if d<Flock.EWE-.001: return -5
		if pos.distance_to(vertex)<.62 and pinned<0: pinned=tick
		if pinned>=0 and pos.distance_to(vertex)>2.5: return tick-pinned
	return 0 if silent else -6

func _initialize():
	var paths:=DirAccess.get_files_at("res://content/levels")
	for path in paths:
		if not path.ends_with(".json"): continue
		var job=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/"+path))
		for side in [Vector2(1,-1),Vector2(1,1),Vector2(-1,-1),Vector2(-1,1)]:
			var active:=scenario(job,side,false)
			var rest:=scenario(job,side,true)
			if active<=0 or active>105 or rest!=0:
				errors+=1
				print("FAIL ",path," ",side," active ",active," rest ",rest)
			worst=maxi(worst,active)
			cases+=1
	print("CORNERS ",cases," pressure + quiet, max ticks ",worst," peak step ",step," min rail clearance ",clearance," failures ",errors)
	quit(0 if cases==60 and errors==0 else 1)
