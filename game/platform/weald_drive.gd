extends SceneTree
## Partial pressure and navigation checks only. No unlocks or save writes.
const Flock=preload("res://game/sim/flock.gd")
var guide=preload("res://game/core/guide.gd").new()
const ROUTES={
	"valley_gathering":[[10, 30, 1], [10, 23], [9, 19], [8, 15], [7, 11], [8, 7], [7, 3], [6, -1], [4, -5], [2, -9], [1, -13]],
	"streamside_drive":[[14,33,1],[16,18,1],[18,17],[20,20],[22,24],[24,27],[28,28],[26,36,1],[49,37,1],[53,21,1],[50,20],[48,23],[45,27],[42,31],[39,32],[37,29],[36,26],[35,22],[33,18],[34,14],[33,10],[33,6],[33,2],[33,-3],[34,-7],[35,-11],[35,-14]],
	"hill_and_hollow":[[-48,30,1],[-48,12,1],[-46,8],[-42,9],[-39,12],[-38,16],[-41,22],[-43,24],[-41,28],[-38,31],[-35,33],[-31,32],[-29,28],[-27,24],[-25,20],[-24,15],[-23,11],[-22,7],[-21, 3], [-19, 0], [-18, -4], [-20.7, -5], [-21.7, -8], [-23.5, -10], [-24.5, -13], [-25.5, -17]]
}

func probe(id:String,hold:=1)->bool:
	var name_:=id+".json"
	var path:="res://tools/content/fixtures/candidates/"+name_
	if not FileAccess.file_exists(path): path="res://content/levels/"+name_
	var data=JSON.parse_string(FileAccess.get_file_as_string(path))
	var sim=Flock.new()
	if not sim.setup(data): return false
	var peaks:=[]
	var crossings:=[]
	for g in sim.gaps:
		peaks.append(0)
		crossings.append({})
	var middle:=0
	var prior:=-1
	var switches:=0
	var axis:=Vector2.ZERO
	var last:=PackedVector2Array()
	for a in sim.sheep: last.append(a.p)
	var pad:=Vector2(170,530)
	for pt in ROUTES[id]:
		var dest:=Vector2(pt[0],pt[1])
		var strength:float=pt[2] if pt.size()>2 else .4
		for tick in 1300:
			var delta:Vector2=dest-sim.dog.p
			if delta.length()<.23: break
			var raw:=(pad+delta.normalized()*84*(.085+.915*strength)-pad)/84
			if tick%hold==0: axis=raw.normalized()*clampf((raw.length()-.085)/.915,0,1)
			sim.step(axis)
			var best:=INF
			var next:int=sim.gaps.size()-1
			for i in sim.sheep.size():
				var pos:Vector2=sim.sheep[i].p
				if not pos.is_finite() or pos.distance_to(last[i])>.127: return false
				for k in sim.gaps.size():
					var gap=sim.gaps[k]
					# All three Weald layouts are oriented north.
					if (last[i].y>gap[0].y)==(pos.y>gap[0].y): continue
					var hit:=last[i].lerp(pos,(gap[0].y-last[i].y)/(pos.y-last[i].y))
					if hit.x>gap[0].x and hit.x<gap[1].x:
						if pos.y<=gap[0].y: crossings[k][i]=true
						else: crossings[k].erase(i)
						peaks[k]=maxi(peaks[k],crossings[k].size())
					elif k<sim.gaps.size()-1: return false
				if sim.occupancy.has(sim.sheep[i].id) and not crossings.back().has(i): return false
				if not sim.occupancy.has(sim.sheep[i].id):
					var d:=pos.distance_squared_to(sim.dog.p)
					var stage:=0
					while stage<sim.gaps.size()-1 and crossings[stage].has(i): stage+=1
					if d<best or (d==best and stage>next):
						best=d
						next=stage
				last[i]=pos
			if guide.next_opening(sim)!=next: return false
			if prior>=0 and prior!=next: switches+=1
			prior=next
			if sim.gaps.size()==3:
				if sim.ticks==2600: print("HOLLOW 2600 checked opening ",next+1)
				if next==1: middle+=1
			if sim.won: break
		if sim.won: break
	if sim.gaps.size()==3 and middle==0: return false
	print("WEALD DRIVE ",id," hold ",hold," switches ",switches," middle ticks ",middle," peaks ",peaks," inside ",sim.occupancy.size(),"/",sim.sheep.size()," tick ",sim.ticks," won ",sim.won)
	return peaks.min()>0 and not sim.won and sim.dwell_ticks==0 and sim.occupancy.size()>0 and sim.occupancy.size()<sim.sheep.size()
func _initialize():
	var failures:=0
	for id in ROUTES:
		if not probe(id):
			print("FAIL ",id)
			failures+=1
	for hold in [2,3]:
		if not probe("hill_and_hollow",hold):
			print("FAIL held input ",hold)
			failures+=1
	guide.free()
	quit(failures)
