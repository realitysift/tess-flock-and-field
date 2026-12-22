extends SceneTree
## Replay independent QA's three missed inputs. Accept a direct win if later
## tuning improves handling. Otherwise use a wide cast behind the upper rail.
const Flock=preload("res://game/sim/flock.gd")
const Routes=preload("res://game/sim/routes.gd")
const CAST=[[-7,2],[-9,-6],[-6,-10],[-2,-8],[-1.8,-4],[1,0],[4,0]]
const CASES=[["market_garden",.35,1.0],["meadow_gate",.0,1.1],["meadow_gate",.35,1.0]]
func steer(sim,dest:Vector2,amount:float):
	for i in 1300:
		var to:Vector2=dest-sim.dog.p
		if to.length()<.23: return
		if sim.step(to.normalized()*amount): return

func _initialize():
	var successes:=0
	for variant in CASES:
		var id:String=variant[0]
		var sim=Flock.new()
		if not sim.setup(JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/"+id+".json"))):
			quit(2)
			return
		for waypoint in Routes.ROUTES[id]:
			var amount:float=clampf((waypoint[2] if waypoint.size()>2 else .4)*variant[2],0,1)
			steer(sim,Vector2(waypoint[0]+variant[1],waypoint[1]),amount)
			if sim.won: break
		var count:int=sim.occupancy.size()
		if not sim.won:
			var gate:Vector2=(sim.gaps[-1][0]+sim.gaps[-1][1])*.5
			for waypoint in CAST:
				steer(sim,gate+Vector2(waypoint[0],waypoint[1]),.45)
				if sim.won: break
		var ok:bool=sim.won and sim.action_id==0 and sim.occupancy.size()==sim.sheep.size()
		for animal in sim.sheep: ok=ok and sim.inside(animal.p)
		if ok: successes+=1
		print("PASS " if ok else "FAIL ",variant," before ",count," after ",sim.occupancy.size()," ticks ",sim.ticks)
	quit(0 if successes==CASES.size() else 1)
