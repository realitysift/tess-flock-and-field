extends SceneTree
# Isolated route-guidance state probe. Positions are fixtures, not a live flock route or win.
const Flock=preload("res://game/sim/flock.gd")
const Guide=preload("res://game/core/guide.gd")
var failures:=0
func check(ok:bool,description:String):
	print("PASS " if ok else "FAIL ",description)
	if not ok: failures+=1
func _initialize():
	var cfg=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/orchard_edge.json"))
	var sim=Flock.new()
	if not sim.setup(cfg): quit(2);return
	var guide=Guide.new()
	check(guide.guide_to_gap(sim),"fresh flock directs toward first gap")
	var ewe=sim.sheep[0]
	var before=Vector2(34,-2.95)
	var after=Vector2(34,-3.05)
	sim.track_passage(ewe.id,before,after)
	check(sim.passed.has(ewe.id),"legitimate east-end divider bypass recognized")
	ewe.p=Vector2(34,-6)
	sim.dog.p=Vector2(33,-6)
	check(not guide.guide_to_gap(sim),"dog near downstream ewe gets pen guidance")
	sim.dog.p=Vector2(-28,9)
	check(guide.guide_to_gap(sim),"dog near upstream group gets gap guidance")
	sim.track_passage(ewe.id,after,before)
	check(not sim.passed.has(ewe.id),"reverse bypass clears passage")
	sim.track_passage(ewe.id,Vector2(-10,-2.95),Vector2(-10,-3.05))
	check(not sim.passed.has(ewe.id),"disconnected west side cannot assert passage")
	sim.track_passage(ewe.id,before,after)
	ewe.p=Vector2(29,-14)
	sim.score()
	sim.dog.p=Vector2(-28,9)
	print("PARTIAL_GAP_GUIDANCE ",guide.guide_to_gap(sim)," occupancy=",sim.occupancy.size(),"/",sim.sheep.size()," dog=",sim.dog.p," passed=",sim.passed.size())
	check(sim.occupancy.size()==1 and not sim.won,"partial pen does not win")
	# This is a guidance observation rather than a prescribed behavior:
	# one ewe penned changes the pointer to Pen even near the still-upstream group.
	guide.free()
	print("GUIDE FAILURES ",failures)
	quit(1 if failures else 0)
