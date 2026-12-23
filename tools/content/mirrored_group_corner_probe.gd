extends SceneTree
## QA ONLY: paired/triple stragglers, all four corners, active or isolated future fixtures.
## Args: <level-id> <2|3> <0|1|2|3> [future]; corner 0 matches the original NW probe.
## Run after copying this script into a disposable exact main checkout:
## godot --headless --path . --script tools/content/mirrored_group_corner_probe.gd -- first_paddock 2 0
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
	if args.size()<3 or args.size()>4 or not args[1] in ["2","3"] or not args[2] in ["0","1","2","3"] or (args.size()==4 and args[3]!="future"):
		quit(2)
		return
	var count := int(args[1])
	var root := "res://tools/content/fixtures/future/" if args.size()==4 else "res://content/levels/"
	var cfg = JSON.parse_string(FileAccess.get_file_as_string(root+args[0]+".json"))
	if not cfg is Dictionary or cfg.sheep.size()<count:
		quit(2)
		return
	var k := int(args[2])
	var signs := Vector2(-1 if k%2==1 else 1, 1 if k>=2 else -1)
	var corner := Vector2(cfg.bounds[0 if signs.x>0 else 2],cfg.bounds[1 if signs.y>0 else 3])
	var offsets := [Vector2(1.5,-1.5),Vector2(2.9,-1.5),Vector2(1.5,-2.9)]
	cfg.sheep.resize(count)
	for j in count:
		var p:Vector2 = corner+offsets[j]*Vector2(signs.x,-signs.y)
		cfg.sheep[j].p=[p.x,p.y]
	var mirror := Vector2(signs.x,-signs.y)
	var start := corner+Vector2(7,-5)*mirror
	if raw_clearance(cfg,start)<Flock.DOG:
		start=corner+Vector2(7,-4.5)*mirror
	if raw_clearance(cfg,start)<Flock.DOG:
		print("INVALID_DOG_GEOMETRY ",args)
		quit(2)
		return
	for j in count:
		var p := Vector2(cfg.sheep[j].p[0],cfg.sheep[j].p[1])
		if raw_clearance(cfg,p)<Flock.EWE:
			print("INVALID_EWE_GEOMETRY ",args," id=",cfg.sheep[j].id)
			quit(2)
			return
	print("GEOMETRY ",args," dog_clearance=",raw_clearance(cfg,start))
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
		var target := corner+Vector2(12,-12)*mirror
		if pushing:
			target=corner+sweep[0 if i<600 else 1+(int((i-600)/600)%5)]*mirror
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
			print("GROUP_TRACE ",args[0]," corner=",k," count=",count," tick=",i+1," ",stats)
	var failures:=0
	var unexercised:=0
	for j in count:
		var st:Dictionary=stats[j]
		var verdict:="UNEXERCISED"
		if st.contact>=CONTACT:
			verdict="FAIL_NOT_SUSTAINED" if st.clear<CLEAR else ("RECOVERED" if st.first_pin>=0 else "PREVENTED")
		if verdict=="UNEXERCISED": unexercised+=1
		elif verdict=="FAIL_NOT_SUSTAINED": failures+=1
		print("GROUP_RESULT ",args[0]," corner=",k," count=",count," id=",sim.sheep[j].id," verdict=",verdict," final_r=",sim.sheep[j].p.distance_to(corner)," stats=",st)
	# No aggregate green if any sheep was not exercised.
	quit(1 if failures>0 else (2 if unexercised>0 else 0))

# Raw segment distance is independent of constrained(): a point exactly on a
# rail may be unchanged by a zero normalized contact vector.
func raw_clearance(cfg:Dictionary,p:Vector2)->float:
	var b:Array=cfg.bounds
	var result:float=minf(minf(p.x-float(b[0]),float(b[2])-p.x),minf(p.y-float(b[1]),float(b[3])-p.y))
	var rails:Array=cfg.fences.duplicate()
	for g in cfg.gates:
		if not g.open:
			rails.append(g)
	for rail in rails:
		var a:=Vector2(rail.a[0],rail.a[1])
		var z:=Vector2(rail.b[0],rail.b[1])
		result=minf(result,p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,z)))
	for o in cfg.obstacles:
		result=minf(result,p.distance_to(Vector2(o.p[0],o.p[1]))-float(o.r))
	return result
