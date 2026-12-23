extends SceneTree
## QA only: actual authored 130-ewe geometry, explicit test-only schema mapping.
const Flock=preload("res://game/sim/flock.gd")
var failures:=0
var checks:=0
func check(ok:bool,label:String):
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",label)
func fixture()->Dictionary:
	var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tools/content/fixtures/alternatives/golden_hill_authored_stage_trial.json"))
	for s in raw.sheep:
		s.start_stage=s.initial_stage
		s.erase("initial_stage")
	return raw
func cross(sim, ewe, y:float, sign_y:float, expected:int):
	# Start away from the divider by >EWE. Movement uses actual collision-
	# constrained solver steps, no calls directly to track_passage.
	ewe.target=Vector2(0,sign_y*3)
	ewe.v=ewe.target
	var before:Vector2=ewe.p
	for t in 24:
		sim.move_ewe(ewe)
	check((ewe.p.y-y)*sign_y>0 and (before.y-y)*sign_y<0,"physical crossing "+str(expected))
	check(sim.passed.get(ewe.id,0)==expected,"stage crossing "+str(expected))
	check(not sim.score() and sim.occupancy.is_empty() and sim.dwell_ticks==0 and not sim.won,"no seeded pen/victory")
func controlled_crossing(stage:int, gate_index:int):
	var cfg:=fixture()
	var g:Dictionary=cfg.gates[gate_index]
	var y:float=g.a[1]
	var x:float=(float(g.a[0])+float(g.b[0]))*.5
	cfg.sheep=[{"id":"controlled","p":[x,y-.55],"yaw":0,"start_stage":stage}]
	var sim=Flock.new()
	check(sim.setup(cfg),"one controlled ewe setup")
	if sim.sheep.size()!=1:return
	var ewe=sim.sheep[0]
	cross(sim,ewe,y,1.,stage-1)
	cross(sim,ewe,y,-1.,stage)
	cross(sim,ewe,y,1.,stage-1)
	cross(sim,ewe,y,-1.,stage)
func _initialize():
	var cfg:=fixture()
	var sim=Flock.new()
	check(sim.setup(cfg),"exact authored geometry with explicit key mapping")
	check(sim.sheep.size()==130,"130 sheep")
	var counts:=[0,0,0]
	for i in sim.sheep.size():
		var s=sim.sheep[i]
		var stage:int=cfg.sheep[i].start_stage
		counts[stage]+=1
		check(sim.passed.get(s.id,0)==stage,"initial stage "+s.id)
	check(counts==[44,43,43] and sim.passed.size()==86,"authored counts 44/43/43")
	check(not sim.score() and sim.occupancy.is_empty() and sim.dwell_ticks==0 and not sim.won,"no initial credit or win")
	controlled_crossing(1,0)
	controlled_crossing(2,1)
	# Invalid metadata must not publish partial guidance.
	for case in ["missing","fraction","bool","false_stage","line","pen","closed","reordered","duplicate","rail"]:
		var bad:=fixture()
		match case:
			"missing": bad.sheep[0].erase("start_stage")
			"fraction": bad.sheep[44].start_stage=1.5
			"bool": bad.sheep[44].start_stage=true
			"false_stage": bad.sheep[44].start_stage=2
			"line": bad.sheep[44].p=[0,-2]
			"pen": bad.sheep[44].p=[0,-40]
			"closed": bad.gates[0].open=false
			"reordered": bad.gates.reverse()
			"duplicate": bad.sheep[44].id=bad.sheep[0].id
			"rail": bad.fences.remove_at(4)
		var invalid=Flock.new()
		check(not invalid.setup(bad) and invalid.passed.is_empty(),"reject "+case)
	print("AUTHORED STAGE checks ",checks," failures ",failures," counts ",counts)
	quit(1 if failures else 0)
