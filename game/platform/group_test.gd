extends SceneTree
## Exercise production pin requests on held joystick samples. No scene,
## transform, unlock, score or sheep edits. Does not measure rendered layout.
const Flock=preload("res://game/sim/flock.gd")
const Route=preload("res://game/sim/routes.gd").ROUTES.streamside_drive

class Requests extends "res://game/core/guide.gd":
	var pins:={}
	func prepare_layout(): pass
	func show_plan()->bool: return false
	func pin(p:Vector2,_h:float,_tint:Color,what:String,_in_view:bool):
		pins[what]=p

var guide:=Requests.new()
var mismatches:=0
var checks:=0
var split:=0
var wins:=0
var misses:=0

func check(sim):
	if sim.occupancy.size()==sim.sheep.size(): return
	guide.pins.clear()
	guide._draw()
	var nearest:=INF
	var goal:=-1
	var marked:=-1
	var other:=false
	for ewe in sim.sheep:
		if sim.occupancy.has(ewe.id): continue
		var d:float=ewe.p.distance_squared_to(sim.dog.p)
		var stage:int=sim.passed.get(ewe.id,0)
		if goal>=0 and goal!=stage: other=true
		if d<nearest or (d==nearest and stage>goal):
			nearest=d
			goal=stage
		if ewe.p==guide.pins.get("Sheep",Vector2.INF): marked=stage
	if other: split+=1
	checks+=1
	var gap=sim.gaps[goal]
	var pin_distance:float=guide.pins.get("Sheep",Vector2.INF).distance_squared_to(sim.dog.p)
	if marked!=goal or not is_equal_approx(pin_distance,nearest) or guide.pins.get("Gap" if goal==0 else "Pen",Vector2.INF)!=(gap[0]+gap[1])*.5:
		if mismatches==0: print("First mismatch tick ",sim.ticks," sheep stage ",marked," destination ",goal)
		mismatches+=1

func cast(sim,points:Array,hold:int):
	var pad:=Vector2(170,530)
	var axis:=Vector2.ZERO
	for pt in points:
		var dest:=Vector2(pt[0],pt[1])
		var strength:float=pt[2] if pt.size()>2 else .4
		for i in 1300:
			var offset:Vector2=dest-sim.dog.p
			if offset.length()<.23: break
			if i%hold==0:
				var raw:=(pad+offset.normalized()*84*(.085+.915*strength)-pad)/84
				axis=raw.normalized()*clampf((raw.length()-.085)/.915,0,1)
			if sim.step(axis): wins+=1
			check(sim)
			if sim.won: return
			if i==1299: misses+=1

func _initialize():
	var hold:=int(OS.get_environment("FIELDS_GROUP_HOLD"))
	if hold!=2: hold=3
	var sim:=Flock.new()
	var level=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/streamside_drive.json"))
	if not sim.setup(level): quit(2);return
	guide.game={"sim":sim,"screen":"active","camera_pitch":1.15,"profile":{"settings":{"hints":true}}}
	cast(sim,Route,hold)
	print("INITIAL hold ",hold," tick ",sim.ticks," in ",sim.occupancy.size()," mismatches ",mismatches)
	for i in 600:
		if sim.won: break
		if sim.step(Vector2.ZERO): wins+=1
		check(sim)
	if not sim.won:
		cast(sim,[[31,-1,1],[17,-1,1],[17,-9,1],[22,-9],[26,-10],[30,-12],[33,-15]],hold)
	if not sim.won:
		cast(sim,[[35,-5,1],[35,13,1],[54.5,13,1],[54.5,2,1],[54.5,.5],[48,.5],[43,1],[40,3],[38,4],[36,3],[35,0],[34,-5],[34,-10],[34,-14]],hold)
	print("GROUP hold ",hold," tick ",sim.ticks," checks ",checks," split ",split," mismatches ",mismatches," misses ",misses," in ",sim.occupancy.size()," dwell ",sim.dwell_ticks," wins ",wins)
	guide.free()
	var ok:=sim.won and wins==1 and sim.dwell_ticks==60 and misses==0 and mismatches==0 and checks>20000 and split>500
	quit(0 if ok else 1)
