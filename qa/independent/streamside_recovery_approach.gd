extends SceneTree
# Independent QA on cf008dfdba6edefa909e4db8775c1b94a4e8a345.
# FIELDS_RECOVERY_HOLD=2 or 3 godot --headless --fixed-fps 60 -s this_script.gd
# Input-only fixed sweep after the standard Streamside route with held joystick.
# No position/occupancy writes; not a human or viewport touch test.
const Flock=preload("res://game/sim/flock.gd")
const Routes=preload("res://game/sim/routes.gd").ROUTES
var events:=0
func cast(sim,points:Array,hold:int):
	var axis:=Vector2.ZERO
	for pt in points:
		var dest:=Vector2(pt[0],pt[1])
		var strength:float=pt[2] if pt.size()>2 else .4
		for i in 1300:
			var d:Vector2=dest-sim.dog.p
			if d.length()<.23: break
			if i%hold==0:
				var raw:=d.normalized()*(.085+.915*strength)
				axis=raw.normalized()*clampf((raw.length()-.085)/.915,0,1)
			if sim.step(axis): events+=1
			if sim.won: return
func report(sim,label:String):
	var stray:=[]
	for s in sim.sheep:
		if not sim.occupancy.has(s.id): stray.append([s.id,s.p])
	print(label," tick=",sim.ticks," pen=",sim.occupancy.size(),"/",sim.sheep.size()," dog=",sim.dog.p," strays=",stray," dwell=",sim.dwell_ticks," wins=",events)
func _initialize():
	var hold:=int(OS.get_environment("FIELDS_RECOVERY_HOLD"))
	if hold<1: hold=2
	var sim=Flock.new()
	var cfg=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/streamside_drive.json"))
	if not sim.setup(cfg): quit(2);return
	cast(sim,Routes.streamside_drive,hold)
	report(sim,"initial hold="+str(hold))
	# Approach well west of stray while staying clear of the pen lip.
	if not sim.won:
		cast(sim,[[34,-2,1],[16,-2,1],[16,-8,1],[20,-9],[21,-8],[23,-8],[25,-8],[27,-8],[29,-8],[31,-7],[32,-5],[34,-7],[34,-10],[34,-14],[34,-16]],hold)
		report(sim,"lateral first approach")
	for i in 600:
		if sim.won: break
		if sim.step(Vector2.ZERO): events+=1
	report(sim,"final")
	quit(0 if sim.won and events==1 and sim.dwell_ticks>=60 else 1)
