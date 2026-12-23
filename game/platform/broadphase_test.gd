extends SceneTree
## Test-only comparison. The APK never loads this scene or alternative query.
## The index rejects empty cells only. Every possible contact still uses
## the full solver in the same order, including its iterative corner passes.
const Flock=preload("res://game/sim/flock.gd")
const Routes=preload("res://game/sim/routes.gd")

class Indexed extends "res://game/sim/flock.gd":
	var occupied:={}
	var bounds:=Rect2()
	const WIDTH:=3.0
	func cover(lo:Vector2,hi:Vector2):
		var start:=Vector2i(((lo-Vector2.ONE*.41)/WIDTH).floor())
		var end:=Vector2i(((hi+Vector2.ONE*.41)/WIDTH).floor())
		for x in range(start.x,end.x+1):
			for y in range(start.y,end.y+1): occupied[Vector2i(x,y)]=true

	func setup(data:Dictionary)->bool:
		if not super.setup(data): return false
		for wall in walls:
			cover(wall[0].min(wall[1]),wall[0].max(wall[1]))
		for o in stones:
			var c:=Vector2(o.x,o.y)
			cover(c-Vector2.ONE*o.z,c+Vector2.ONE*o.z)
		bounds=Rect2(pen[0],Vector2.ZERO)
		for v in pen: bounds=bounds.expand(v)
		return true

	func constrained(p:Vector2,r:float)->Vector2:
		if r<=.4 and not occupied.has(Vector2i((p/WIDTH).floor())): return p
		return super.constrained(p,r)

	func inside(p:Vector2)->bool:
		return bounds.has_point(p) and super.inside(p)

func benchmark(id:String)->bool:
	var source=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/"+id+".json"))
	var ref=Flock.new()
	var indexed=Indexed.new()
	if not ref.setup(source) or not indexed.setup(source): return false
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
			if ref.dog.p!=indexed.dog.p or ref.occupancy!=indexed.occupancy or ref.won!=indexed.won: return false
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
