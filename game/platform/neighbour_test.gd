extends SceneTree
## Inspect the live steering cache against an ordered exhaustive search.
## Test boundary movement and changes to the physical occupancy snapshot.
const Flock=preload("res://game/sim/flock.gd")

func inspect(sim)->bool:
	for ewe in sim.sheep:
		var cell:=Vector2i((ewe.p/sim.CELL).floor())
		var actual:Array=sim.local_group(cell)
		var i:=0
		for x in range(cell.x-1,cell.x+2):
			for y in range(cell.y-1,cell.y+2):
				for other in sim.sheep:
					if Vector2i((other.p/sim.CELL).floor())!=Vector2i(x,y): continue
					if i>=actual.size() or actual[i]!=other: return false
					i+=1
		if i!=actual.size() or ewe.in_pen!=sim.occupancy.has(ewe.id): return false
	return true

func _initialize():
	var animals:=0
	var passes:=0
	for file in DirAccess.get_files_at("res://content/levels"):
		if not file.ends_with(".json"): continue
		var sim:=Flock.new()
		if not sim.setup(JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/"+file))): quit(2);return
		for phase in 3:
			# Synthetic coordinates for indexing only. No movement or wins.
			if phase>0:
				for i in sim.sheep.size():
					var x:=float((i%10)-5)*sim.CELL
					var y:=float(floori(i/10.0)-5)*sim.CELL
					sim.sheep[i].p=Vector2(x,y)+Vector2(.001,-.001)*(1 if phase==1 else -1)
					if phase==1: sim.occupancy[sim.sheep[i].id]=true
					else: sim.occupancy.erase(sim.sheep[i].id)
			sim.grid()
			if not inspect(sim):
				print("FAIL neighbours ",file," phase ",phase)
				quit(1);return
			animals+=sim.sheep.size()
			passes+=1
	print("NEIGHBOURS ordered queries ",animals," passes ",passes)
	quit(0 if passes>0 else 1)
