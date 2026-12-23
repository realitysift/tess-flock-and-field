extends "res://game/platform/group_test.gd"
## A slower controller updates aim only on every third tick. Keep the
## original route and recover strays from the state that actually results.
## All correction targets are ordinary stick commands in field coordinates.
const RECOVER={
	"downland_drive":[
		[-7,-7,1],[-10,7,1],[-18,14,1],[-25,14],[-30,10],[-29,5],[-30,1],
		[-31,-4],[-31,-7],[-31,4,1],[-28,10,1],[-23,10],[-25,6],[-26,2],
		[-24,-1],[-22,4],[-18,6],[-14,4],[-16,1],[-20,-1],[-23,-3],
		[-27,-4],[-27,-9],[-25,-12],[-23,-15],[-22,-12],[-21,-9],[-23,-6],
		[-21,-4],[-17,-4],[-15,-6],[-18,-9],[-19,-13],[-17,-14],[-16,-10],
		[-15,-7],[-12,-4],[-8,-4],[-5,-6],[-6,-9],[-10,-9],[-13,-10],
		[-14,-13],[-11,-11],[-7,-10],[-4,-10],[-1,-12],[-4,-13],[-9,-13],
		[-11,-14],
	],
	"chalk_ridge":[
	],
	"three_gate_trial":[
		[-10,-20,1],[-12,-10,1],[-19,-5,1],[-26,-4,1],[-31,-6],[-31,-10],[-29,-11],
		[-28,-9],[-26,-8],[-24,-9],[-23,-11.5],[-21,-10],[-19,-9],[-17,-10],
		[-18,-13],[-16,-10],[-13,-9],[-11,-9],[-9,-10],[-8,-13],[-10,-14],
		[-8,-16],[-6,-19],[-6,-23],[-5,-26],[-6,-29],
	],
}

func check(_sim): pass

func _initialize():
	var id:=OS.get_cmdline_user_args()[0]
	if not RECOVER.has(id): quit(2);return
	var sim:=Flock.new()
	var level=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/"+id+".json"))
	if not sim.setup(level): quit(2);return
	cast(sim,preload("res://game/sim/routes.gd").ROUTES[id],3)
	for i in 600:
		if sim.won: break
		if sim.step(Vector2.ZERO): wins+=1
	var gathered:=sim.occupancy.size()
	if not sim.won: cast(sim,RECOVER[id],3)
	var out:=[]
	for ewe in sim.sheep:
		if not sim.occupancy.has(ewe.id): out.append([ewe.id,ewe.p])
	print("HELD ",id," first ",gathered," final ",sim.occupancy.size()," wins ",wins," dwell ",sim.dwell_ticks," ticks ",sim.ticks," misses ",misses," out ",out)
	guide.free()
	quit(0 if out.is_empty() and wins==1 and sim.dwell_ticks==60 and misses==0 and sim.action_id==0 else 1)
