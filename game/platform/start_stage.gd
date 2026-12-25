extends SceneTree
# Synthetic divider metadata only. Use the real solver and count against
# physical positions. No production content, saves or actor edits.
const Flock=preload("res://game/sim/flock.gd")
var failures:=0
var checks:=0
func check(ok:bool,label:String):
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",label)

func layout()->Dictionary:
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/three_gate_trial.json"))
	data.bounds=[-12,-12,12,12]
	data.fences=[]
	data.gates=[]
	data.obstacles=[]
	data.dog.p=[0,10]
	data.pen=[[-3,-9],[3,-9],[3,-11],[-3,-11]]
	data.sheep=[]
	for i in 3:
		var y:int=3-i*6
		data.gates.append({"a":[-3,y],"b":[3,y],"open":true})
		data.fences.append({"a":[-12,y],"b":[-3,y]})
		data.fences.append({"a":[12,y],"b":[3,y]})
		data.sheep.append({"id":"test"+str(i),"p":[0,y+3],"start_stage":i})
	return data

func _initialize():
	var data:=layout()
	var sim=Flock.new()
	check(sim.setup(data),"complete distributed start")
	check(sim.passed=={"test1":1,"test2":2},"contiguous starting stages")
	check(not sim.score() and sim.occupancy.is_empty() and sim.dwell_ticks==0,"no pen credit")
	for i in [1,0]:
		var y:int=3-i*6
		sim.track_passage("test2",Vector2(0,y-.1),Vector2(0,y+.1))
		check(sim.passed.get("test2",0)==i,"reverse one divider")
	for i in [0,1]:
		var y:int=3-i*6
		sim.track_passage("test2",Vector2(0,y+.1),Vector2(0,y-.1))
		check(sim.passed.get("test2",0)==i+1,"re-enter one divider")
	check(not sim.won and not sim.dwell_ticks,"no crossing victory")
	for label in ["negative","missing","pen","fraction","boolean","wrong","partial","tip","line","bounds","off","unrelated"]:
		var bad:=layout()
		match label:
			"negative": bad.sheep[0].start_stage=-1
			"missing": bad.sheep[1].erase("start_stage")
			"pen": bad.sheep[2].p=[0,-10]
			"fraction": bad.sheep[2].start_stage=1.5
			"boolean": bad.sheep[1].start_stage=true
			"wrong": bad.sheep[1].start_stage=2
			"partial": bad.fences.pop_front()
			"tip": bad.fences[0].a[0]=-11
			"line": bad.sheep[1].p=[0,3]
			"bounds": bad.bounds[0]=12
			"off": bad.sheep[0].p=[-19,7]
			"unrelated": bad.gates[1].a[1]=2
		var invalid=Flock.new()
		check(not invalid.setup(bad) and invalid.passed.is_empty(),"reject "+label)
	for g in data.gates:
		var a=g.a
		g.a=g.b
		g.b=a
	var opposite=Flock.new()
	check(opposite.setup(data) and opposite.passed==sim.passed,"reversed endpoints")
	for group in [data.gates,data.fences]:
		for g in group:
			g.a.reverse()
			g.b.reverse()
	for s in data.sheep: s.p.reverse()
	for p in data.pen: p.reverse()
	var sideways=Flock.new()
	check(sideways.setup(data) and sideways.passed==sim.passed,"vertical dividers")
	var count:=0
	for file in DirAccess.get_files_at("res://content/levels"):
		if not file.ends_with(".json"): continue
		var old=Flock.new()
		check(old.setup(JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/"+file))) and old.passed.size()==old.level.sheep.filter(func(e):return e.get("start_stage",0)>0).size() and old.occupancy.is_empty(),file)
		count+=1
	check(count==21,"installed campaign")
	print("INITIAL STAGES ",checks," failures ",failures)
	quit(1 if failures else 0)
