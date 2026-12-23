extends "res://game/platform/group_test.gd"
## North Downs has full-width horizontal dividers. Reconstruct every
## crossing from successive body positions and the original endpoints.
## Query the real pin captions independently of the simulation's ledger.
var stage_by_id:={}
var prev:={}
var forward:=[0,0,0]
var reverse:=[0,0,0]
var stages_seen:={}
var errors:=0

func check(sim):
	var nearest:=INF
	var stage:=-1
	var last:int=sim.level.gates.size()-1
	var present:={}
	for ewe in sim.sheep:
		var old:Vector2=prev[ewe.id]
		var pos:Vector2=ewe.p
		prev[ewe.id]=pos
		var index:int=stage_by_id[ewe.id]
		for j in last+1:
			var gate=sim.level.gates[j]
			var z:float=gate.a[1]
			if (old.y<=z)==(pos.y<=z): continue
			var x:=lerpf(old.x,pos.x,(z-old.y)/(pos.y-old.y))
			if x<=gate.a[0] or x>=gate.b[0]: errors+=1
			if pos.y<=z:
				if index!=j: errors+=1
				index+=1
				forward[j]+=1
			else:
				if index!=j+1: errors+=1
				index-=1
				reverse[j]+=1
		stage_by_id[ewe.id]=index
		var step:=mini(index,last)
		if step!=sim.passed.get(ewe.id,0): errors+=1
		if sim.occupancy.has(ewe.id):
			if index!=last+1: errors+=1
			continue
		present[step]=true
		var d:float=pos.distance_squared_to(sim.dog.p)
		if d<nearest or (d==nearest and step>stage):
			nearest=d
			stage=step
	if stage<0: return
	checks+=1
	stages_seen[stage]=true
	if present.size()>1: split+=1
	guide.pins.clear()
	guide._draw()
	var name:="Pen" if stage==last else ("Gap" if last==1 else "Gap "+str(stage+1))
	var gate=sim.level.gates[stage]
	var centre:=Vector2((gate.a[0]+gate.b[0])*.5,gate.a[1])
	if guide.pins.get(name,Vector2.INF)!=centre: mismatches+=1
	var paired:=false
	for ewe in sim.sheep:
		if ewe.p!=guide.pins.get("Sheep",Vector2.INF): continue
		paired=not sim.occupancy.has(ewe.id) and mini(stage_by_id[ewe.id],last)==stage
		break
	if not paired: mismatches+=1

func _initialize():
	var id:=OS.get_cmdline_user_args()[0]
	if id not in ["chalk_ridge","three_gate_trial"]: quit(2);return
	var sim:=Flock.new()
	var level=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/"+id+".json"))
	if not sim.setup(level): quit(2);return
	for ewe in sim.sheep:
		if ewe.p.y<=level.gates[0].a[1]: quit(2);return
		prev[ewe.id]=ewe.p
		stage_by_id[ewe.id]=0
	guide.game={"sim":sim,"screen":"active","camera_pitch":1.15,"profile":{"settings":{"hints":true}}}
	cast(sim,preload("res://game/sim/routes.gd").ROUTES[id],1)
	for i in level.gates.size():
		if forward[i]-reverse[i]!=sim.sheep.size(): errors+=1
	print("DOWNS ",id," forward ",forward," backward ",reverse," checks ",checks," split ",split," bad crossings ",errors," pin mismatches ",mismatches," misses ",misses," wins ",wins)
	guide.free()
	var ok:bool=errors==0 and mismatches==0 and wins==1 and misses==0 and sim.dwell_ticks==60 and split>0 and stages_seen.size()==level.gates.size()
	quit(0 if ok else 1)
