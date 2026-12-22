extends SceneTree
## Input-only replay. Never assign dog, sheep, score, occupancy, clocks or wins.
const Flock=preload("res://game/sim/flock.gd")
const ROUTES={
	"first_paddock":[[0,-14,.43]],
	"market_garden":[[-28,9,1],[-29,-17,1],[-22,-16,0.52],[-17,-9,0.48],[-24,-7,1],[-25,9,1],[-19,7,0.47],[-14,3,0.43],[-17,1],[-17,-4],[-11,-4,0.42],[-3,-5,0.42],[4,-4],[11,-3],[14,-3]],
	"meadow_gate":[[-34,14,1],[-34,-15,1],[-28,-14],[-22,-6,0.43],[-15,-12,0.7],[-13,-7,0.4],[-24,-6,1],[-27,10,1],[-21,11],[-15,6,0.4],[-22,5],[-22,-1],[-15,0,0.43],[-10,-1.55],[-6,-2.2],[-3,-2],[1,-2.5,0.38],[5,-1],[7,-3],[10,-6],[13,-11],[16,-13.5],[21,-15],[24,-15]],
	"hedge_bend":[
	[-25,21,1],[-25,10,.45],[-26,-1,.45],[-25,-8,.45],
	[-38,-5,1],[-39,-20,1],[-35,-19,.45],[-32,-15,.45],[-25,-14,.45],
	[-22,-11,.45],[-19,-6,.45],[-15,-8,.45],[-14,-14,.45],[-9,-15,.45],[-5,-13,.45],[-1,-14,.45],
	[-9,-12,1],[-18,-18,1],[-16,-26,1],[-12,-25,.45],[-11,-20,.45],
	[-8,-17,.45],[-5,-15,.45],[-1,-14,.45],[3,-14,.45],
	[1,-22,.85],[8,-24,.8],[9,-18,.45],[9,-13,.45],[9,-7,.45],[10,-3,.45],[13,0,.45],[17,2,.45],[20,3,.45],
	[14,-5,1],[4,-2,1],[4,8,.8],[9,9,.45],[12,8,.45],[14,6,.45],[18,4,.45],[20,3,.45]
]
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
		if id=="hedge_bend":
			print("HEDGE forward crossings ",sim.passed.size())
			ok=ok and sim.passed.size()==18
		for s in sim.sheep: ok=ok and sim.inside(s.p)
		print("PASS " if ok else "FAIL ",id," sheep ",sim.occupancy.size()," ticks ",sim.ticks," dwell ",sim.dwell_ticks," calm ",sim.calm)
		if not ok: failures+=1
	quit(1 if failures else 0)
