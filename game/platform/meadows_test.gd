extends SceneTree
# Geometry-only diagnostics. No position or result overrides in the campaign.
const Flock=preload("res://game/sim/flock.gd")
const Guide=preload("res://game/core/guide.gd")
var failures:=0
func check(ok:bool,label:String):
	if not ok: failures+=1
	print("PASS " if ok else "FAIL ",label)

func _initialize():
	var sim=Flock.new()
	var guide=Guide.new()
	var cfg=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/orchard_edge.json"))
	if not sim.setup(cfg): quit(2); return
	var id=sim.sheep[0].id
	sim.track_passage(id,Vector2(-14,-2.96),Vector2(-14,-3.04))
	check(sim.passed.is_empty(),"west field is separated by the crop wall")
	sim.track_passage(id,Vector2(34,-2.96),Vector2(34,-3.04))
	check(sim.passed.has(id),"east cast around free tip")
	sim.track_passage(id,Vector2(34,-3.04),Vector2(34,-2.96))
	check(sim.passed.is_empty(),"reverse east cast")
	sim.track_passage(id,Vector2(12,-2.96),Vector2(12,-3.04))
	check(sim.passed.has(id),"direct crossing")
	sim.dog.p=sim.sheep[0].p
	check(not guide.guide_to_gap(sim),"working a far-side group points to pen")
	sim.dog.p=sim.sheep[1].p
	check(guide.guide_to_gap(sim),"working an approach group points to gap")
	sim.occupancy[id]=true
	sim.dog.p=sim.sheep[0].p
	check(guide.guide_to_gap(sim),"penned sheep cannot hide the outstanding gap")
	sim.occupancy.clear()
	for s in sim.sheep: sim.track_passage(s.id,Vector2(34,-2.95),Vector2(34,-3.05))
	check(not guide.guide_to_gap(sim) and not sim.won and sim.occupancy.is_empty(),"all past divider, no false score")
	guide.free()
	quit(1 if failures else 0)
