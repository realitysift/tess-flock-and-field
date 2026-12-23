extends SceneTree
## Artificial congestion at the rail. Separate from installed-job wins.
const Flock=preload("res://game/sim/flock.gd")
func pressure(n:int,mirror:int)->bool:
	var level=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/first_paddock.json"))
	level.sheep=[]
	level.dog.p=[mirror*5.7,4]
	for i in n:
		level.sheep.append({"id":"rail-%03d"%i,"p":[mirror*(4.3+i%4*.98),-9.45+floori(i/4.0)*.97],"yaw":0})
	var sim=Flock.new()
	if not sim.setup(level): return false
	var closest:=INF
	var min_dog:=INF
	var count:=0
	var peak:=0.0
	var pressure_ticks:=0
	for tick in 360:
		var drive:=Vector2.UP if tick<112 else (Vector2.DOWN if tick<238 else Vector2.ZERO)
		sim.step(drive,true,false,tick==73)
		var close:=false
		for i in n:
			var a=sim.sheep[i]
			if not a.p.is_finite() or not a.v.is_finite(): return false
			if sim.constrained(a.p,.399).distance_to(a.p)>.001: return false
			peak=maxf(peak,a.v.length()/60.0)
			min_dog=minf(min_dog,a.p.distance_to(sim.dog.p))
			for j in i:
				var dist:float=a.p.distance_to(sim.sheep[j].p)
				closest=minf(closest,dist)
				if dist<.87:
					close=true
					count+=1
		if close: pressure_ticks+=1
	print("RAIL ",n," mirror ",mirror," min ",closest," compressed pairs-ticks ",count," ticks ",pressure_ticks," max step ",peak," dog min ",min_dog)
	return pressure_ticks==0 and peak<=.126 and min_dog>.68
func _initialize():
	var failures:=0
	for count in [8,16,32]:
		for sign_ in [-1,1]:
			if not pressure(count,sign_): failures+=1
	print("Rail failures ",failures)
	quit(failures)
