extends SceneTree
## QA ONLY: paired and triple stragglers on original active level geometry.
## Run after copying this script into a disposable exact main checkout:
## godot --headless --path . --script tools/content/grouped_corner_followthrough_probe.gd -- first_paddock 2
## No runtime state writes after setup; no production changes.
const Flock = preload("res://game/sim/flock.gd")
const PRESSURE := 12000
const RETREAT := 1200
const CONTACT := 60
const CLEAR := 180

func _initialize():
	run.call_deferred()

func run():
	var args := OS.get_cmdline_user_args()
	if args.size()!=2 or not args[1] in ["2","3"]:
		quit(2)
		return
	var count := int(args[1])
	var cfg = JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/"+args[0]+".json"))
	if not cfg is Dictionary or cfg.sheep.size()<count:
		quit(2)
		return
	var corner := Vector2(cfg.bounds[0],cfg.bounds[3])
	var offsets := [Vector2(1.5,-1.5),Vector2(2.9,-1.5),Vector2(1.5,-2.9)]
	cfg.sheep.resize(count)
	for j in count:
		var p:Vector2 = corner+offsets[j]
		cfg.sheep[j].p=[p.x,p.y]
	var start := corner+Vector2(7,-5)
	cfg.dog.p=[start.x,start.y]
	var sim = Flock.new()
	if not sim.setup(cfg):
		quit(2)
		return
	# Refuse accidentally obstructed starts instead of silently moving them.
	for j in count:
		if not sim.constrained(sim.sheep[j].p,Flock.EWE).is_equal_approx(sim.sheep[j].p):
			quit(2)
			return
	if not sim.constrained(sim.dog.p,Flock.DOG).is_equal_approx(sim.dog.p):
		quit(2)
		return
	var sweep := [Vector2(3,-3),Vector2(.8,-3.2),Vector2(3.2,-.8),Vector2(1.7,-1.7),Vector2(5,-.8),Vector2(.8,-5)]
	var stats:Array[Dictionary]=[]
	for j in count:
		stats.append({"contact":0,"first_pin":-1,"last_pin":-1,"clear":0,"escape_ticks_observed":0,"min_r":INF})
	for i in range(PRESSURE+RETREAT):
		var pushing := i<PRESSURE
		var target := corner+Vector2(12,-12)
		if pushing:
			target=corner+sweep[0 if i<600 else 1+(int((i-600)/600)%5)]
		var d:Vector2=target-sim.dog.p
		var axis:=d.normalized()*clampf(d.length()*.7,0,1)
		for j in count:
			var p:Vector2=sim.sheep[j].p
			if pushing and p.distance_to(sim.dog.p)<6.0 and sim.unobstructed(p,sim.dog.p):
				stats[j].contact+=1
		sim.step(axis,false,false,pushing and i%180==0)
		for j in count:
			var s=sim.sheep[j]
			var st:Dictionary=stats[j]
			var r:float=s.p.distance_to(corner)
			st.min_r=minf(st.min_r,r)
			if r<.62:
				if st.first_pin<0: st.first_pin=i
				st.last_pin=i
			st.clear=st.clear+1 if r>2.5 else 0
			if s.escape_ticks>0: st.escape_ticks_observed+=1
		if (i+1)%600==0:
			print("GROUP_TRACE ",args[0]," count=",count," tick=",i+1," ",stats)
	var failures:=0
	var unexercised:=0
	for j in count:
		var st:Dictionary=stats[j]
		var verdict:="UNEXERCISED"
		if st.contact>=CONTACT:
			verdict="FAIL_NOT_SUSTAINED" if st.clear<CLEAR else ("RECOVERED" if st.first_pin>=0 else "PREVENTED")
		if verdict=="UNEXERCISED": unexercised+=1
		elif verdict=="FAIL_NOT_SUSTAINED": failures+=1
		print("GROUP_RESULT ",args[0]," count=",count," id=",sim.sheep[j].id," verdict=",verdict," final_r=",sim.sheep[j].p.distance_to(corner)," stats=",st)
	# No aggregate green if any sheep was not exercised.
	quit(1 if failures>0 else (2 if unexercised>0 else 0))
