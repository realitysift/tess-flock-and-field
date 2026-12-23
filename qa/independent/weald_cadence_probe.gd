extends SceneTree
# Physics stays at 60Hz. Refresh joystick axis only every N physics ticks.
# Point arrival evaluated every tick, exactly stock route conditions; no dog/score writes.
const Flock=preload("res://game/sim/flock.gd")
const Routes=preload("res://game/sim/routes.gd").ROUTES
func _initialize():
	var divisor:=1
	if OS.get_environment("FIELDS_AXIS_DIVISOR")!="": divisor=maxi(1,int(OS.get_environment("FIELDS_AXIS_DIVISOR")))
	var wins:=0
	var ids:=["valley_gathering","streamside_drive","hill_and_hollow"]
	for id in ids:
		var cfg=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/"+id+".json"))
		var sim=Flock.new()
		if not sim.setup(cfg): quit(2);return
		var axis:=Vector2.ZERO
		var closest:=INF
		var close_ticks:=0
		var closest_tick:=0
		var first_pen:=-1
		var event_count:=0
		for pt in Routes[id]:
			var dest:=Vector2(pt[0],pt[1])
			var strength:float=pt[2] if pt.size()>2 else .4
			for i in 1300:
				var delta:Vector2=dest-sim.dog.p
				if delta.length()<.23: break
				if sim.ticks%divisor==0:
					var pad:=Vector2(170,530)
					var yaw:float=cfg.dog.yaw
					var raw:=(pad+delta.normalized().rotated(yaw)*84*(.085+.915*strength)-pad)/84
					axis=(raw.normalized()*clampf((raw.length()-.085)/.915,0,1)).rotated(-yaw)
				if sim.step(axis): event_count+=1
				if first_pen<0 and not sim.occupancy.is_empty(): first_pen=sim.ticks
				if divisor==1 and sim.ticks%30==0:
					var near:=false
					for j in sim.sheep.size():
						for k in j:
							var d:float=sim.sheep[j].p.distance_to(sim.sheep[k].p)
							if d<closest:
								closest=d
								closest_tick=sim.ticks
							near=near or d<.46
					if near: close_ticks+=1
				if sim.won: break
			if sim.won: break
		if sim.won and event_count==1 and sim.occupancy.size()==sim.sheep.size() and sim.dwell_ticks>=ceili(cfg.dwell*60): wins+=1
		print("CADENCE divisor=",divisor," ",id," pen=",sim.occupancy.size(),"/",sim.sheep.size()," event=",event_count," tick=",sim.ticks," dwell=",sim.dwell_ticks," first_pen=",first_pen," closest_sample=",closest," closest_tick=",closest_tick," samples_under_.46=",close_ticks)
	print("CADENCE ",divisor," wins ",wins," / ",ids.size())
	quit()
