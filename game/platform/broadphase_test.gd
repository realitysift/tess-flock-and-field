extends SceneTree
## Compare the shipping static field index against an exhaustive solver.
## The index rejects empty cells only. Every possible contact still uses
## the full solver in the same order, including its iterative corner passes.
const Flock=preload("res://game/sim/flock.gd")
const Routes=preload("res://game/sim/routes.gd")

class Reference extends "res://game/sim/flock.gd":
	func constrained(p:Vector2,r:float)->Vector2:
		return solve_contacts(p,r)
	func inside(p:Vector2)->bool:
		return inside_polygon(p)

func check_queries(ref,indexed)->bool:
	for wall in ref.walls:
		for point in [wall[0],wall[1],wall[0].lerp(wall[1],.5)]:
			for angle in 16:
				for margin in [.28,.39,.401,.50]:
					var p:Vector2=point+Vector2.RIGHT.rotated(angle*TAU/16)*margin
					for radius in [.29,.40,.53]:
						if ref.constrained(p,radius)!=indexed.constrained(p,radius): return false
					if ref.inside(p)!=indexed.inside(p): return false
	for rock in ref.stones:
		for angle in 36:
			var p:Vector2=Vector2(rock.x,rock.y)+Vector2.UP.rotated(angle*TAU/36)*(rock.z+.39)
			if ref.constrained(p,.4)!=indexed.constrained(p,.4): return false
	return true

func benchmark(id:String)->bool:
	var source=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/"+id+".json"))
	var ref=Reference.new()
	var indexed=Flock.new()
	if not ref.setup(source) or not indexed.setup(source) or not check_queries(ref,indexed): return false
	var ref_us:=PackedInt64Array()
	var index_us:=PackedInt64Array()
	var pad:=Vector2(170,530)
	for pt in Routes.ROUTES[id]:
		var dest:=Vector2(pt[0],pt[1])
		var speed:float=pt[2] if pt.size()>2 else .4
		for i in 1300:
			var delta:Vector2=dest-ref.dog.p
			if delta.length()<.23: break
			var yaw:float=source.dog.yaw
			var raw:=(pad+delta.normalized().rotated(yaw)*84*(.085+.915*speed)-pad)/84
			var axis:Vector2=(raw.normalized()*clampf((raw.length()-.085)/.915,0,1)).rotated(-yaw)
			for k in 2:
				var first:bool=(i+k)%2==0
				var sim=ref if first else indexed
				var start:=Time.get_ticks_usec()
				sim.step(axis)
				var cost:=Time.get_ticks_usec()-start
				if first: ref_us.append(cost)
				else: index_us.append(cost)
			if ref.passed!=indexed.passed or ref.dwell_ticks!=indexed.dwell_ticks or ref.dog.p!=indexed.dog.p or ref.occupancy!=indexed.occupancy or ref.won!=indexed.won: return false
			for j in ref.sheep.size():
				if ref.sheep[j].p!=indexed.sheep[j].p: return false
			if ref.won:
				ref_us.sort()
				index_us.sort()
				var mid:=ref_us.size()>>1
				var p95:=ceili(ref_us.size()*.95)-1
				print("PARITY ",id," ticks ",ref.ticks," median us ",ref_us[mid]," vs ",index_us[mid]," p95 us ",ref_us[p95]," vs ",index_us[p95])
				return true
	return false

func _initialize():
	var failures:=0
	for id in Routes.ROUTES:
		if not benchmark(id):
			print("FAIL broad phase ",id)
			failures+=1
	quit(failures)
