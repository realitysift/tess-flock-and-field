extends RefCounted
## The player owns the camera. This only adds a small, slow rise when a rail,
## hedge or bush is directly between the lens and the dog. It never tips the
## view towards the ground: hedges in the way duck instead (see lighting.gd).
const CEILING:=.60
var lift:=0.0
var pace:=0.0

static func clearance(offset:Vector2,back:Vector2,radius:float,reach:float)->float:
	var distance:=offset.length()
	var gap:=distance-radius
	if gap>reach or distance<.001: return 0.0
	# Only what stands behind her counts. Running alongside does nothing.
	var behind:=smoothstep(.25,.85,offset.dot(back)/distance)
	return CEILING*behind*(1.0-smoothstep(reach*.45,reach,gap))

func solve(sim,back:Vector2,requested:float,reach:float,snap:bool)->float:
	var p:Vector2=sim.dog.p
	var limit:=0.0
	for wall in sim.walls:
		var q:=Geometry2D.get_closest_point_to_segment(p,wall[0],wall[1])
		limit=maxf(limit,clearance(q-p,back,0.0,reach))
	for stone in sim.stones:
		limit=maxf(limit,clearance(Vector2(stone.x,stone.y)-p,back,stone.z,reach))
	# On springs, like the rest of the camera, so it never starts with a jerk.
	if snap:
		lift=limit
		pace=0.0
	else:
		pace+=(25.0*(limit-lift)-10.0*pace)/60.0
		lift+=pace/60.0
	return maxf(requested,lift)
