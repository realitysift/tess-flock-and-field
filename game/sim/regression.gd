extends SceneTree
const Flock=preload("res://game/sim/flock.gd")
const Profile=preload("res://game/core/profile.gd")
const Stick=preload("res://game/core/stick.gd")
var failed:=0
var data:Dictionary
func check(ok:bool,desc:String):
	print("PASS " if ok else "FAIL ",desc)
	if not ok: failed+=1

func fresh():
	var sim=Flock.new()
	if not sim.setup(data): failed+=1
	return sim

func _initialize():
	data=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/first_paddock.json"))
	var stick=Stick.new()
	stick.size=Vector2(1280,720)
	stick.down(0,Vector2(175,540))
	stick.drag(0,Vector2(180,540),Vector2(5,0))
	check(stick.axis==Vector2.ZERO,"stick ignores 5 pixel drift")
	stick.drag(0,Vector2(280,435),Vector2(100,-105))
	stick.down(2,Vector2(125,540))
	stick.up(2)
	check(stick.touch==0 and is_equal_approx(stick.axis.length(),1.0),"normalized diagonal retains original owner")
	stick.reset()
	check(stick.touch==-1 and stick.axis==Vector2.ZERO,"input reset neutral")
	stick.free()
	var broken=data.duplicate(true)
	broken.sheep[1].id=broken.sheep[0].id
	check(not Flock.new().setup(broken),"duplicate IDs rejected")
	var sim=fresh()
	sim.step(Vector2.RIGHT,true)
	check(sim.dog.speed<=14.5/60+.001,"speed change limited on start")
	for tick in 80: sim.step(Vector2.RIGHT,true)
	check(absf(sim.dog.speed-7.5)<.001,"sprint reaches nominal gait")
	for tick in 60: sim.step(Vector2.ZERO)
	check(sim.dog.speed<.01,"release brakes to rest")
	for tick in 32: sim.step(Vector2.RIGHT,true,true)
	check(sim.dog.speed<=1.051 and sim.dog.gait=="crouch","focus takes priority over sprint")
	sim=fresh()
	for i in 5: sim.sheep[i].p=Vector2(i-2,-13)
	for i in 100: sim.score()
	check(not sim.won and sim.occupancy.size()==5,"five of six never wins")
	sim.sheep[0].p.y=-9.95
	sim.score()
	check(sim.occupancy.size()==4,"exit decrements")
	sim.sheep[0].p.y=-13
	sim.sheep[5].p=Vector2(0,-10.1)
	sim.score()
	check(sim.occupancy.size()==5,"re-entry and edge clearance")
	sim.sheep[5].p.y=-14
	for i in 59: sim.score()
	check(not sim.won and sim.score() and not sim.score(),"60 tick dwell and exactly one victory")
	sim=fresh()
	sim.dog.p=Vector2(5,-4)
	for i in 140: sim.step(Vector2.UP,true)
	check(sim.dog.p.y>-9.72 and sim.dog.p.y<-9.68,"full sprint blocked by rail")
	for i in 80: sim.step(Vector2.DOWN)
	check(sim.dog.p.y>-6,"reverse releases contact")
	sim=fresh()
	sim.dog.p=Vector2(0,-8)
	for i in 50: sim.step(Vector2.UP,true)
	check(sim.dog.p.y<-11,"real opening passable")
	sim=fresh()
	# A sheep well past her own presence runs, and one past the ring does not.
	sim.dog.p=Vector2(0,15)
	sim.sheep[0].p=sim.dog.p+Vector2.UP*(Flock.BARK_RANGE+.5)
	sim.sheep[1].p=sim.dog.p+Vector2.UP*(Flock.BARK_RANGE-1.5)
	sim.step(Vector2.ZERO,false,false,true)
	check(sim.sheep[1].heard>0 and sim.sheep[1].hurry>.9,"bark reaches far sheep")
	check(sim.action=="bark" and sim.sheep[0].impulse==Vector2.ZERO,"bark range")
	sim.step(Vector2.ZERO,false,false,true)
	check(sim.action_id==1,"bark cooldown")
	sim=fresh()
	var s=sim.sheep[1]
	s.yaw=0
	sim.dog.p=s.p+Vector2.DOWN
	sim.dog.yaw=PI
	sim.step(Vector2.ZERO,false,false,false,true)
	check(sim.action=="","facing away blocks nip")
	sim.dog.yaw=0
	sim.step(Vector2.ZERO,false,false,false,true)
	check(sim.action=="nip" and s.impulse.length()>0 and sim.nip_wait>0,"aligned local nip")
	for sign_ in [-1,1]:
		sim=fresh()
		sim.dog.p=sim.sheep[1].p+Vector2(3*sign_,0)
		sim.step(Vector2.ZERO)
		check(sim.sheep[1].v.x*sign_<0,"opposing pressure "+str(sign_))
	for n in [6,20,50,80,100,160]:
		var cfg=data.duplicate(true)
		cfg.sheep=[]
		for i in n:
			cfg.sheep.append({"id":str(i),"p":[(i%16-7.5)*1.6,(int(i/16)-4.5)*1.5],"yaw":0})
		sim=Flock.new()
		var valid:bool=sim.setup(cfg)
		var times:=[]
		for i in 180:
			var start:=Time.get_ticks_usec()
			sim.step(Vector2.UP*0.82)
			times.append(Time.get_ticks_usec()-start)
			for a in sim.sheep:
				if not a.p.is_finite() or not a.v.is_finite() or absf(a.p.x)>25 or absf(a.p.y)>22.5: valid=false
		times.sort()
		check(valid and sim.sheep.size()==n,"bounded "+str(n)+" sheep 180 ticks, simulation us median/p95 "+str(times[90])+"/"+str(times[171]))
	var filename:="user://regression-only.json"
	for ext in ["",".tmp",".bak"]:
		if FileAccess.file_exists(filename+ext): DirAccess.remove_absolute(filename+ext)
	var a=Profile.new(filename)
	var b=Profile.new(filename)
	check(a.record("first",3) and not b.record("first",1),"stale writer rejected")
	check(a.record("first",1) and Profile.new(filename).best.first==3,"replay preserves best")
	var f:=FileAccess.open(filename,FileAccess.WRITE)
	f.store_string("broken")
	f.close()
	check(Profile.new(filename).best.first==3,"corruption recovery")
	print("FAILURES ",failed)
	quit(1 if failed else 0)
