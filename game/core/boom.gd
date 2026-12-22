extends RefCounted
## Fixed tick camera boom. Raise the arc over low obstacles instead of cutting
## to a close-up inside the rail. A narrow angular skirt anticipates an orbit.
var lift:=0.0

static func clearance(offset:Vector2,back:Vector2,radius:float,rise:float,reach:float)->float:
	var distance:=offset.length()
	var gap:=distance-radius
	if gap>reach+.65 or distance<.001: return 0.0
	# A wall parallel to the view needs no lift. Blend into the clearance
	# envelope before the sightline reaches an endpoint or a round stone.
	var side:=offset.dot(back)/distance
	var weight:=smoothstep(-.78,.0,side)
	var fade:=1.0-smoothstep(reach,reach+.65,gap)
	return atan2(rise,maxf(.085,gap-.16))*weight*fade

func solve(sim,back:Vector2,requested:float,reach:float,snap:bool)->float:
	var p:Vector2=sim.dog.p
	var limit:=0.0
	for wall in sim.walls:
		var q:=Geometry2D.get_closest_point_to_segment(p,wall[0],wall[1])
		limit=maxf(limit,clearance(q-p,back,0.0,.96,reach))
	for stone in sim.stones:
		var offset:=Vector2(stone.x,stone.y)-p
		limit=maxf(limit,clearance(offset,back,stone.z,maxf(.5,stone.z*1.45-.30),reach))
	# Never ease through geometry on approach. Dampen the return independently
	# of the player's pitch so a temporary lift cannot trigger survey zoom.
	lift=limit if snap or limit>=lift else lerpf(lift,limit,.105)
	return maxf(requested,lift)
