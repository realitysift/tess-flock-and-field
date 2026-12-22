extends SceneTree
# Input-only robustness probe. Start each run at original mission spawn.
# Lead's route is baseline; mild steering speed/position perturbations are independent variants.
const Flock=preload("res://game/sim/flock.gd")
const Routes=preload("res://game/sim/routes.gd")
func _initialize():
	var setups=[{"label":"control","speed":1.0,"offset":0.0},{"label":"slower","speed":0.9,"offset":0.0},{"label":"faster","speed":1.1,"offset":0.0},{"label":"left_0.35m","speed":1.0,"offset":-0.35},{"label":"right_0.35m","speed":1.0,"offset":0.35}]
	var passes:=0
	for id in Routes.ROUTES:
		var d=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/"+id+".json"))
		for variant in setups:
			var sim=Flock.new()
			if not sim.setup(d): quit(2);return
			var events:=0
			for pt in Routes.ROUTES[id]:
				var dest=Vector2(pt[0]+variant.offset,pt[1])
				var speed:float=clampf((pt[2] if pt.size()>2 else 0.4)*variant.speed,0.0,1.0)
				for i in 1300:
					var delta:Vector2=dest-sim.dog.p
					if delta.length()<0.23: break
					if sim.step(delta.normalized()*speed):
						events+=1
						break
				if sim.won: break
			var ok:bool=sim.won and events==1 and sim.occupancy.size()==d.sheep.size() and sim.action_id==0
			for sheep in sim.sheep: ok=ok and sim.inside(sheep.p)
			if ok: passes+=1
			print("PASS " if ok else "MISS ",id," ",variant.label," occupancy ",sim.occupancy.size(),"/",d.sheep.size()," ticks ",sim.ticks," dwell ",sim.dwell_ticks)
	print("ROBUSTNESS ",passes,"/15 (misses indicate route sensitivity, not universal unsolvability)")
	quit(0)
