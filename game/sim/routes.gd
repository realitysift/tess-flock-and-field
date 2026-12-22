extends SceneTree
## Input-only replay. Never assign dog, sheep, score, occupancy, clocks or wins.
const Flock=preload("res://game/sim/flock.gd")
const ROUTES={
	"first_paddock":[[0,-14,.43]],
	"market_garden":[[-28,9,1],[-29,-17,1],[-22,-16,0.52],[-17,-9,0.48],[-24,-7,1],[-25,9,1],[-19,7,0.47],[-14,3,0.43],[-17,1],[-17,-4],[-11,-4,0.42],[-3,-5,0.42],[4,-4],[11,-3],[14,-3]],
	"meadow_gate":[[-34,14,1],[-34,-15,1],[-28,-14],[-22,-6,0.43],[-15,-12,0.7],[-13,-7,0.4],[-24,-6,1],[-27,10,1],[-21,11],[-15,6,0.4],[-22,5],[-22,-1],[-15,0,0.43],[-10,-1.55],[-6,-2.2],[-3,-2],[1,-2.5,0.38],[5,-1],[7,-3],[10,-6],[13,-11],[16,-13.5],[21,-15],[24,-15]]
}

func _initialize():
	var failures:=0
	for id in ROUTES:
		var cfg=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/"+id+".json"))
		var sim=Flock.new()
		if not sim.setup(cfg): quit(2);return
		var events:=0
		for pt in ROUTES[id]:
			var dest:=Vector2(pt[0],pt[1])
			var speed:float=pt[2] if pt.size()>2 else 0.4
			for i in 1300:
				var delta:Vector2=dest-sim.dog.p
				if delta.length()<0.23: break
				if sim.step(delta.normalized()*speed):
					events+=1
					break
			if sim.won: break
		var ok:bool=sim.won and events==1 and sim.occupancy.size()==cfg.sheep.size() and sim.action_id==0
		for s in sim.sheep: ok=ok and sim.inside(s.p)
		print("PASS " if ok else "FAIL ",id," sheep ",sim.occupancy.size()," ticks ",sim.ticks," dwell ",sim.dwell_ticks," calm ",sim.calm)
		if not ok: failures+=1
	quit(1 if failures else 0)
