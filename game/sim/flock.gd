extends RefCounted
## Fixed-step XZ world. Only this module writes animal transforms and pen occupancy.
const DT := 1.0/60.0
const DOG := 0.29
const EWE := 0.40
const CELL := 5.0
const WOOL_CORE := 0.875
const CONTACT_RANGE := 1.36
# Her presence alone moves sheep inside about 7 m. A bark has to reach well past
# that, or pressing it changes nothing a player can see.
const BARK_RANGE := 15.0
const BARK_TICKS := 80
const NIP_RANGE := 1.70
# Chase, bark or nip and the flock runs. Walk quietly and it still walks.
# A bark carries for a couple of seconds, so timing beats hammering it.
const CHASE_AT:=5.3
const FLOCK_PACE:=6.2
const FLOCK_TOP:=6.9
const TROT_AT:=1.75
const RUN_AT:=3.65
const SPRINT_AT:=5.55
const SPEEDS := {"idle":0.0,"walk":1.25,"trot":2.8,"run":5.0,"sprint":7.5,"crouch":0.85}

class Animal:
	var id:String
	var p:Vector2
	var v := Vector2.ZERO
	var target := Vector2.ZERO
	var yaw:float
	var alert := 0.0
	var hurry := 0.0
	var impulse := Vector2.ZERO
	var heard := 0
	# The action number of the last bark this one heard.
	var answered := -1
	var trait_scale := 1.0
	var regroup := Vector2.ZERO
	var scan_tick := 0
	var escape_ticks:=0
	var escape_axis:=Vector2.ZERO
	var in_pen := false
	# A steering sample depends on the nine cells around this animal.
	# Keep indices for contacts so cached neighbours cannot form ref cycles.
	var resting:=false
	var slot:int
	var cell:Vector2i
	var sampled_p:=Vector2.INF
	var sampled_v:=Vector2.ZERO
	var close:Array[int]=[]
	var avoid:=Vector2.ZERO
	var centre:=Vector2.ZERO
	var align:=Vector2.ZERO
	var neighbours:=0
	var state := "graze"
	var speed := 0.0
	# Only used where a level has mounds. Height above the grass, vertical
	# speed, and ticks since leaving the ground.
	var air := 0.0
	var rise := 0.0
	var flown := 0
	var gait := "idle"
	# Breakaway only. Running for it, which way, and ticks of running back.
	var bolting:=false
	var run:=Vector2.ZERO
	var returning:=0
	# Fence sense only. The way it last chose to go.
	var choice:=Vector2.ZERO
	func _init(data:Dictionary):
		id = str(data.get("id","tess"))
		p = Vector2(data.p[0],data.p[1])
		yaw = data.get("yaw",0.0)
	func forward() -> Vector2:
		return Vector2.UP.rotated(-yaw)

var dog:Animal
var sheep:Array[Animal] = []
var walls:Array[PackedVector2Array] = []
var gaps:Array[PackedVector2Array] = []
var stones:Array[Vector3] = []
var pen := PackedVector2Array()
var pen_bounds:=Rect2()
# Static field geometry only. Direct moving contacts still run every tick.
const TILE:=3.0
var occupied_tiles:={}
var sight_tiles:={}
var indexed_counts:=Vector2i.ZERO
var bins := {}
var neighbourhoods:={}
var cache_groups:=false
var max_pressure_sq:=0.0
var changed:={}
var refresh:={}
var level:Dictionary
var occupancy := {}
var passed := {}
var ticks := 0
# The clock for stars. It waits for the player's first move.
var clock := 0
var dwell_ticks := 0
var won := false
var practice := false
var bark_wait := 0
var nip_wait := 0
var action := ""
var action_id := 0
var last_action := -1000
var path_length := 0.0
# Crazy Fields. Round grassy humps as x, y, radius, height. The ordinary jobs
# have none, and then nothing below changes a single movement.
var mounds:Array[Vector4]=[]
# Shallow ellipses packed as centre and inverse radii. Only the grip
# changes. Gates, collisions and the flock's chosen direction still apply.
var mud:Array[Vector4]=[]

func wet(p:Vector2)->bool:
	for patch in mud:
		var offset:=Vector2((p.x-patch.x)*patch.z,(p.y-patch.y)*patch.w)
		if offset.length_squared()<1.: return true
	return false

# Only a level with a "breakaway" entry has one. See breakaway.gd.
var trouble
# Only a level with "fence_sense". Chased at a fence, a sheep looks for the
# open way out instead of sliding along the rail into the corner.
var wise:=false
const NOTICE:=3.2
const LOOK:=6.0

var landing:=0.0
var landed:=0
const FALL:=7.0
const CLEARS:=.55

static func rise_at(hills:Array[Vector4],p:Vector2)->float:
	var h:=0.0
	for m in hills:
		var d:=Vector2(m.x,m.y).distance_to(p)
		if d<m.z: h+=m.w*(.5+.5*cos(PI*d/m.z))
	return h

func slope_at(p:Vector2)->Vector2:
	var g:=Vector2.ZERO
	for m in mounds:
		var to:=p-Vector2(m.x,m.y)
		var d:=to.length()
		if d<m.z and d>.001: g-=to/d*(m.w*.5*PI/m.z*sin(PI*d/m.z))
	return g

# Fast over a crest and the ground falls away faster than she does. Returns
# true on the tick a real jump comes down.
func fly(a:Animal,prev:Vector2)->bool:
	var g0:=rise_at(mounds,prev)
	var g1:=rise_at(mounds,a.p)
	var ground:=(g1-g0)/DT
	if a.air<=0.0:
		var next:=a.rise-FALL*DT
		var above:=g0+next*DT-g1
		if above>.0005 and a.speed>5.3:
			a.air=above
			a.rise=next*1.32+.55
			a.flown=1
		else: a.rise=ground
		return false
	a.rise-=FALL*DT
	a.air+=a.rise*DT-(g1-g0)
	a.flown+=1
	if a.air>0.0: return false
	a.air=0.0
	a.rise=ground
	return a.flown>14

# She lands like a sack of spuds. Every sheep nearby jumps and bolts.
func thump():
	landed+=1
	landing=5.5
	for s in sheep:
		var to:=s.p-dog.p
		var d:=to.length()
		if d>=landing or not unobstructed(dog.p,s.p): continue
		s.impulse+=to.normalized()*(1.0-d/landing)*3.4
		s.hurry=1.0
		if s.air<=0.0:
			s.air=.001
			s.rise=lerpf(2.6,1.3,d/landing)
			s.flown=1

static func point(a:Array) -> Vector2:
	return Vector2(a[0],a[1])

# Set before setup for another dog. Tess keeps 1.0 throughout.
var traits:={"speed":1.0,"turn":1.0,"bark":1.0,"gentle":1.0}

func setup(data:Dictionary) -> bool:
	if data.get("version") != 1 or data.get("sheep",[]).is_empty() or data.get("pen",[]).size()<3:
		return false
	level=data
	if data.has("breakaway"):
		trouble=preload("res://game/sim/breakaway.gd").new()
		trouble.setup(data.breakaway)
	wise=data.get("fence_sense",false)
	dog=Animal.new(data.dog)
	var rng:=RandomNumberGenerator.new()
	rng.seed=int(data.seed)
	var seen:={}
	var distributed:=false
	for def in data.sheep:
		distributed=distributed or def.has("start_stage")
		if not def.has("id") or str(def.id).is_empty() or seen.has(def.id): return false
		seen[def.id]=true
		var s:=Animal.new(def)
		s.trait_scale=rng.randf_range(0.95,1.05)
		s.slot=sheep.size()
		s.scan_tick=s.slot%15
		sheep.append(s)
	for def in data.fences:
		walls.append(PackedVector2Array([point(def.a),point(def.b)]))
	for def in data.gates:
		var ends:=PackedVector2Array([point(def.a),point(def.b)])
		if def.open: gaps.append(ends)
		else: walls.append(ends)
	for def in data.obstacles:
		stones.append(Vector3(def.p[0],def.p[1],def.r))
	for pool in data.get("mud",[]):
		mud.append(Vector4(pool.p[0],pool.p[1],1./pool.r[0],1./pool.r[1]))
	for def in data.get("mounds",[]): mounds.append(Vector4(def.p[0],def.p[1],def.r,def.h))
	for pt in data.pen: pen.append(point(pt))
	if absf(signed_area())<=1 or gaps.is_empty(): return false
	index_field()
	return not distributed or seed_guidance()

# Optional for flocks distributed over consecutive paddocks at the start.
# Validate the complete authored set before publishing any guidance. Never
# seed occupancy, gate crossings at the pen or time spent inside.
func seed_guidance()->bool:
	if gaps.size()<2 or not level.get("bounds") is Array or level.bounds.size()!=4: return false
	for v in level.bounds:
		if not (v is float or v is int) or not is_finite(v): return false
	var lo_corner:=Vector2(level.bounds[0],level.bounds[1])
	var hi_corner:=Vector2(level.bounds[2],level.bounds[3])
	var field:=Rect2(lo_corner,hi_corner-lo_corner)
	if not field.has_area(): return false
	var side:=1 if gaps[0][0].x==gaps[0][1].x else 0
	var axis:=1-side
	var sign_to_pen:=signf(gaps[-1][0][axis]-gaps[0][0][axis])
	if sign_to_pen==0: return false
	var previous:float=-INF
	for gap in gaps:
		var a:Vector2=gap[0]
		var b:Vector2=gap[1]
		if a[axis]<=lo_corner[axis] or a[axis]>=hi_corner[axis]: return false
		if a[axis]!=b[axis] or a[axis]*sign_to_pen<=previous: return false
		previous=a[axis]*sign_to_pen
		if a[side]>b[side]:
			a=gap[1]
			b=gap[0]
		if b[side]-a[side]<=2*EWE: return false
		var lo:=a
		var hi:=b
		lo[side]=lo_corner[side]
		hi[side]=hi_corner[side]
		if lo[side]>a[side] or hi[side]<b[side]: return false
		if not joined(lo,a) or not joined(b,hi): return false
	var initial:={}
	for i in sheep.size():
		var claimed=level.sheep[i].get("start_stage")
		if not (claimed is int or claimed is float): return false
		var pos:=sheep[i].p
		if not field.grow(-EWE).has_point(pos) or inside(pos): return false
		var stage:=0
		for gap in gaps:
			var delta:float=(pos[axis]-gap[0][axis])*sign_to_pen
			if absf(delta)<EWE: return false
			if delta>0: stage+=1
		if stage>=gaps.size() or claimed!=stage: return false
		if stage: initial[sheep[i].id]=stage
	passed=initial
	return true

func joined(a:Vector2,b:Vector2)->bool:
	if a==b: return true
	for w in walls:
		if (w[0]==a and w[1]==b) or (w[0]==b and w[1]==a): return true
	return false

class Tile:
	var rails:Array[PackedVector2Array]=[]
	var rocks:Array[Vector3]=[]

func mark_tiles(index:Dictionary,reach:float,lo:Vector2,hi:Vector2,wall:PackedVector2Array,rock:Vector3):
	# Padded outward beyond the maximum static collision radius. Floor
	# rather than truncate because all farms span negative coordinates.
	var pad:=Vector2.ONE*(reach+.01)
	var start:=Vector2i(((lo-pad)/TILE).floor())
	var end:=Vector2i(((hi+pad)/TILE).floor())
	for x in range(start.x,end.x+1):
		for y in range(start.y,end.y+1):
			var key:=Vector2i(x,y)
			if not index.has(key): index[key]=Tile.new()
			var tile:Tile=index[key]
			if wall.is_empty(): tile.rocks.append(rock)
			else: tile.rails.append(wall)

func index_field():
	# Small flocks tend to move as one. Tracking still groups costs more there.
	cache_groups=sheep.size()>=20
	occupied_tiles.clear()
	sight_tiles.clear()
	for s in sheep: s.sampled_p=Vector2.INF
	for wall in walls:
		var lo:=wall[0].min(wall[1])
		var hi:=wall[0].max(wall[1])
		mark_tiles(occupied_tiles,EWE,lo,hi,wall,Vector3.ZERO)
		mark_tiles(sight_tiles,CELL,lo,hi,wall,Vector3.ZERO)
	for o in stones:
		var c:=Vector2(o.x,o.y)
		var radius:=Vector2.ONE*o.z
		mark_tiles(occupied_tiles,EWE,c-radius,c+radius,PackedVector2Array(),o)
		mark_tiles(sight_tiles,CELL,c-radius,c+radius,PackedVector2Array(),o)
	indexed_counts=Vector2i(walls.size(),stones.size())
	pen_bounds=Rect2(pen[0],Vector2.ZERO)
	for v in pen: pen_bounds=pen_bounds.expand(v)

func signed_area() -> float:
	var a:=0.0
	for i in pen.size(): a+=pen[i-1].cross(pen[i])
	return a*0.5

func constrained(p:Vector2,r:float) -> Vector2:
	if r>EWE or indexed_counts!=Vector2i(walls.size(),stones.size()): return solve_contacts(p,r)
	var tile:Tile=occupied_tiles.get(Vector2i((p/TILE).floor()))
	if tile==null: return p
	# Test only shapes that could cause the first correction. After any
	# hit, restart with the full solver: a corner can push into a new tile.
	for wall in tile.rails:
		if Geometry2D.get_closest_point_to_segment(p,wall[0],wall[1]).distance_squared_to(p)<r*r:
			return solve_contacts(p,r)
	for o in tile.rocks:
		if Vector2(o.x,o.y).distance_squared_to(p)<(r+o.z)*(r+o.z): return solve_contacts(p,r)
	return p

func solve_contacts(p:Vector2,r:float)->Vector2:
	# Displacement bounded by 0.125 m per fixed tick, always smaller than radius.
	for iteration in 3:
		var was:=p
		for wall in walls:
			var q:=Geometry2D.get_closest_point_to_segment(p,wall[0],wall[1])
			if q.distance_squared_to(p)<r*r: p=q+(p-q).normalized()*r
		for obs in stones:
			var center:=Vector2(obs.x,obs.y)
			if center.distance_squared_to(p)<(r+obs.z)*(r+obs.z):
				p=center+(p-center).normalized()*(r+obs.z)
		if p.is_equal_approx(was): break
	return p

func unobstructed(a:Vector2,b:Vector2) -> bool:
	# Frequent short sight lines across the pen mouth cannot touch shapes
	# farther than CELL from their start tile. Keep the exact segment tests.
	var rails:=walls
	var rocks:=stones
	if a.distance_squared_to(b)<=CELL*CELL and indexed_counts==Vector2i(walls.size(),stones.size()):
		var tile:Tile=sight_tiles.get(Vector2i((a/TILE).floor()))
		if tile==null: return true
		rails=tile.rails
		rocks=tile.rocks
	for w in rails:
		if Geometry2D.segment_intersects_segment(a,b,w[0],w[1])!=null: return false
	for o in rocks:
		var c:=Vector2(o.x,o.y)
		if Geometry2D.get_closest_point_to_segment(c,a,b).distance_squared_to(c)<o.z*o.z: return false
	return true

func advance_dog(axis:Vector2,sprint:bool,focus:bool):
	if dog.air>0.0:
		# No steering in mid air. She sails on, over any sheep in the way.
		var from:=dog.p
		dog.p=constrained(from+dog.v*DT,DOG)
		dog.v=(dog.p-from)/DT
		dog.speed=dog.v.length()
		path_length+=dog.p.distance_to(from)
		if fly(dog,from): thump()
		return
	var strength:=minf(axis.length(),1.0)
	var prev:=dog.p
	var speed:=strength*(1.05 if focus else SPEEDS.run)
	# A held sprint must reach gallop even at the tutorial ring. Keep a
	# continuous response above the dead zone and the same physical cap.
	if sprint and not focus:
		var slack:=1.0-strength
		speed=SPEEDS.sprint*(1.0-slack*slack*slack)
	speed*=traits.speed
	if trouble!=null: speed*=trouble.boost()
	if not mounds.is_empty() and axis!=Vector2.ZERO: speed*=clampf(1.0-slope_at(dog.p).dot(axis.normalized())*.35,.8,1.0)
	if strength>0.001:
		var desired:=atan2(-axis.x,-axis.y)
		var turn:=lerpf(10.5,3.6,clampf(dog.speed/7.5,0,1))
		dog.yaw=rotate_toward(dog.yaw,desired,turn*traits.turn*DT)
		speed*=maxf(0.0,dog.forward().dot(axis.normalized()))
	# Paws grip at a walk. Near a gallop her weight carries on, about 1 g
	# on grass, so she skids out of a stop and swings wide in a sharp turn.
	var grip:=lerpf(23.0,10.5,smoothstep(3.0,6.0,dog.speed))
	var traction:=grip if speed<dog.speed else 14.5
	if not mud.is_empty() and wet(prev):
		# Keep a little bite when setting off. At speed the paws can
		# turn well before momentum carries her round the bend.
		traction=lerpf(9.,2.85,smoothstep(.6,4.,dog.speed))
	dog.v=dog.v.move_toward(dog.forward()*speed,traction*DT)
	var p:=constrained(prev+dog.v*DT,DOG)
	for s in sheep:
		if s.p.distance_squared_to(p)<(DOG+EWE)*(DOG+EWE):
			p=constrained(s.p+(p-s.p).normalized()*(DOG+EWE),DOG)
	# Landing on top of a sheep nudges them apart instead of firing them off.
	if not mounds.is_empty() or not mud.is_empty(): p=prev+(p-prev).limit_length(.125)
	dog.p=p
	dog.v=(p-prev)/DT
	dog.speed=dog.v.length()
	path_length+=p.distance_to(prev)
	if not mounds.is_empty(): fly(dog,prev)
	dog.gait="crouch" if focus and dog.speed<=SPEEDS.crouch*1.65 else ("idle" if dog.speed<0.055 else ("walk" if dog.speed<TROT_AT else ("trot" if dog.speed<RUN_AT else ("run" if dog.speed<SPRINT_AT else "sprint"))))
	dog.state="brake" if strength<0.01 and dog.speed>0.1 else dog.gait

func nip_target() -> Animal:
	var best:Animal=null
	var limit:=NIP_RANGE
	for s in sheep:
		var to:=s.p-dog.p
		var d:=to.length()
		if d>limit or d<0.5: continue
		var dir:=to/d
		if dog.forward().dot(dir)<0.76 or s.forward().dot(dir)<0.4: continue
		if not unobstructed(dog.p,s.p): continue
		if is_equal_approx(d,limit) and best!=null and s.id>best.id: continue
		best=s
		limit=d
	return best

func actions(bark:bool,nip:bool):
	bark_wait=maxi(0,bark_wait-1)
	nip_wait=maxi(0,nip_wait-1)
	action=""
	if bark and not bark_wait:
		action="bark"
		bark_wait=48
		for s in sheep:
			var to:=s.p-dog.p
			var reach:float=BARK_RANGE*traits.bark
			if to.length()<reach and unobstructed(dog.p,s.p):
				s.impulse+=to.normalized()*lerpf(3.0,1.2,to.length()/reach)
				s.hurry=1.0
				s.heard=0 if s.in_pen else BARK_TICKS
				s.answered=action_id+1
	elif nip and not nip_wait:
		var s:=nip_target()
		if s!=null:
			s.impulse=(s.p-dog.p).normalized()*3.4
			s.hurry=1.0
			# One bolts and the ewes beside it go too.
			for other in sheep:
				if other!=s and other.p.distance_squared_to(s.p)<16.0 and unobstructed(other.p,s.p): other.hurry=maxf(other.hurry,.75)
			nip_wait=45
			action="nip"
	if action!="":
		action_id+=1
		last_action=ticks

func grid():
	var rebuild:=bins.is_empty()
	changed.clear()
	refresh.clear()
	for s in sheep:
		var k:=Vector2i((s.p/CELL).floor())
		var penned:=occupancy.has(s.id)
		if k!=s.cell:
			# Both the cell left behind and the new group must resample.
			rebuild=true
			changed[s.cell]=true
			s.cell=k
		if cache_groups and (s.sampled_p!=s.p or s.sampled_v!=s.v or s.in_pen!=penned):
			changed[k]=true
			s.sampled_p=s.p
			s.sampled_v=s.v
		s.in_pen=penned
	# Membership and ordering stay identical until a cell boundary is crossed.
	if not rebuild: return
	bins.clear()
	neighbourhoods.clear()
	for s in sheep:
		if not bins.has(s.cell): bins[s.cell]=[]
		bins[s.cell].append(s)

# Camera-independent candidates. Keep x,y traversal and stable IDs in
# exactly the order used by the solver to preserve floating-point sums.
func local_group(cell:Vector2i)->Array:
	var group=neighbourhoods.get(cell)
	if group!=null: return group
	var result:=[]
	for x in range(cell.x-1,cell.x+2):
		for y in range(cell.y-1,cell.y+2):
			var bin=bins.get(Vector2i(x,y))
			if bin!=null: result.append_array(bin)
	neighbourhoods[cell]=result
	return result

func needs_sample(cell:Vector2i)->bool:
	if not cache_groups or changed.has(cell): return true
	if refresh.has(cell): return refresh[cell]
	for x in range(cell.x-1,cell.x+2):
		for y in range(cell.y-1,cell.y+2):
			if changed.has(Vector2i(x,y)):
				refresh[cell]=true
				return true
	refresh[cell]=false
	return false

# A stationary ewe driven into two meeting rails cannot go farther
# from Tess on the direct line. Choose a clear flank once, then travel
# along that rail under normal acceleration and collision constraints.
func flank(s:Animal,away:Vector2)->Vector2:
	var first:=Vector2.ZERO
	for wall in walls:
		var offset:=s.p-Geometry2D.get_closest_point_to_segment(s.p,wall[0],wall[1])
		if offset.length_squared()>(EWE+.012)*(EWE+.012): continue
		var normal:=offset.normalized()
		if normal.dot(away)>=-.04: continue
		if first==Vector2.ZERO:
			first=normal
			continue
		if absf(first.dot(normal))>.01: continue
		# The inward normal at one wall runs parallel to the other.
		var best:=-INF
		var lane:=Vector2.ZERO
		for axis:Vector2 in [first,normal]:
			var end:=s.p+axis*2.65
			var near:=Geometry2D.get_closest_point_to_segment(dog.p,s.p,end)
			var clearance:=dog.p.distance_squared_to(near)
			if clearance<(EWE+DOG+.08)*(EWE+DOG+.08): continue
			if not unobstructed(s.p,end): continue
			var quality:=axis.dot(away)+minf(1.0,clearance*.25)
			if quality>best:
				best=quality
				lane=axis
		return lane
	return Vector2.ZERO

func rail_near(p:Vector2,reach:float)->float:
	var best:=reach
	for w in walls: best=minf(best,p.distance_to(Geometry2D.get_closest_point_to_segment(p,w[0],w[1])))
	return best

# Weigh sixteen ways to run. Best is open ground that leads home, away from
# Tess and never through her. Holding the last choice stops dithering.
func way_out(s:Animal,away:Vector2)->Vector2:
	var gap:PackedVector2Array=gaps[mini(passed.get(s.id,0),gaps.size()-1)]
	var mid:Vector2=(gap[0]+gap[1])*.5
	var front:Vector2=(gap[1]-gap[0]).orthogonal().normalized()
	if front.dot(s.p-mid)<0: front=-front
	# Make for the grass in front of the gate, then the gate itself.
	var goal:=mid+front*4.0 if s.p.distance_to(mid)>6.0 else mid
	var home:=(goal-s.p).normalized()
	var best:=-INF
	var pick:=away
	for n in 16:
		var d:=Vector2.UP.rotated(n*TAU/16)
		var room:=LOOK
		for w in walls:
			var hit=Geometry2D.segment_intersects_segment(s.p,s.p+d*LOOK,w[0],w[1])
			if hit!=null: room=minf(room,s.p.distance_to(hit))
		for o in stones:
			var c:=Vector2(o.x,o.y)
			if Geometry2D.get_closest_point_to_segment(c,s.p,s.p+d*room).distance_to(c)<o.z+EWE: room=minf(room,maxf(0,s.p.distance_to(c)-o.z))
		if room<1.0: continue
		# How close this line passes to Tess, and whether it ends by a rail.
		var pass_by:=Geometry2D.get_closest_point_to_segment(dog.p,s.p+d*.3,s.p+d*4.0).distance_to(dog.p)
		var score:=away.dot(d)*.9+home.dot(d)*.3+room/LOOK*1.1
		score-=maxf(0,2.3-pass_by)*1.5
		score-=(1.0-rail_near(s.p+d*minf(room,2.5),1.6)/1.6)*.9
		score+=s.choice.dot(d)*.5
		if score>best:
			best=score
			pick=d
	return pick

func sample_group(s:Animal,group:Array):
	s.close.clear()
	var avoid:=Vector2.ZERO
	var align:=Vector2.ZERO
	var centre:=Vector2.ZERO
	var neighbours:=0
	# Most bodies in the nine cells fall outside the five-metre circle.
	# Reject those before allocating the directional difference.
	var start:=s.p
	for other:Animal in group:
		var pos:=other.p
		var d2:=start.distance_squared_to(pos)
		if d2>25.0 or other==s: continue
		var diff:=start-pos
		# Wool still occupies space on both sides of the rail. Keep
		# the contact floor, but never seek a flockmate through it.
		if d2<CONTACT_RANGE*CONTACT_RANGE: s.close.append(other.slot)
		if s.in_pen!=other.in_pen and not unobstructed(s.p,other.p): continue
		if d2<1.65*1.65:
			avoid+=diff.normalized()*(1.65-sqrt(d2))*2.2
		centre-=diff
		align+=other.v
		neighbours+=1
	s.avoid=avoid
	s.centre=centre
	s.align=align
	s.neighbours=neighbours

func steer(s:Animal,focus:bool):
	if s.bolting or s.returning>0 or needs_sample(s.cell):
		sample_group(s,local_group(s.cell))
	elif s.resting and s.hurry==0 and s.impulse==Vector2.ZERO and s.p.distance_squared_to(dog.p)>max_pressure_sq:
		# Still the same zero target. Bark and nip wake the animal above,
		# and move_ewe still resolves any contact in the original order.
		return
	s.resting=false
	if (s.bolting or s.returning>0) and trouble.steer(self,s): return
	var centre:=s.centre
	var align:=s.align
	var neighbours:=s.neighbours
	var away:=s.p-dog.p
	var distance:=away.length()
	var direction:=away.normalized()
	var approach:=maxf(0.0,dog.v.dot(direction))
	var radius:float=s.trait_scale*(5.6 if focus else 7.2)*traits.gentle+approach*0.32
	var pressure:=0.0
	if distance<radius and unobstructed(s.p,dog.p):
		pressure=(1.0-distance/radius)*(0.7 if focus else 1.0)*(1.0+approach*0.15)
	# They keep running from a bark for a moment, even too far off to fear her.
	if s.heard>0:
		pressure=maxf(pressure,.42*s.heard/BARK_TICKS)
		s.heard-=1
	s.alert=move_toward(s.alert,minf(1,pressure+s.impulse.length()*0.35),DT*(2.0 if pressure>s.alert else 0.52))
	if dog.speed>CHASE_AT and pressure>.04 and approach>1.5: s.hurry=move_toward(s.hurry,1.0,DT*3.0)
	else: s.hurry=move_toward(s.hurry,0.0,DT*(1.6 if s.in_pen else .42))
	var v:=direction*minf(5.5,pressure*5.4)+s.impulse
	s.impulse*=0.925
	if neighbours>0:
		centre/=neighbours
		align/=neighbours
		v+=centre.limit_length(2.8)*lerpf(0.16,0.46,minf(1,s.alert*2.8+align.length()*0.45))*(1.0+.7*s.hurry)
		v+=align*0.24
	# A scattered animal seeks the closest visible companion when disturbed.
	# Spread long-range scans over ticks, keep the near field on the spatial grid.
	if neighbours==0 and s.alert>0.025:
		if ticks%15==s.scan_tick:
			var best:=18.0*18.0
			s.regroup=Vector2.ZERO
			for other in sheep:
				var d2:=s.p.distance_squared_to(other.p)
				if s==other or d2>=best or not unobstructed(s.p,other.p): continue
				best=d2
				s.regroup=(other.p-s.p).normalized()
		v+=s.regroup*minf(1.45,pressure*6+s.alert*2.0)
	else: s.regroup=Vector2.ZERO
	# A local gate steers only approaching animals already being driven across it.
	for gap in gaps:
		if pressure<.005: break
		var mid:Vector2=(gap[0]+gap[1])*0.5
		var towards:=mid-s.p
		if towards.length_squared()>225.0: continue
		# Only commit to a visible exit when the dog's line drives towards it.
		# Bias increases near the opening, leaving the player control of the turn.
		var bearing:=towards.normalized()
		var drive:=direction.dot(bearing)
		if drive>.36 and towards.length_squared()>1.0 and unobstructed(s.p,mid):
			var weight:=smoothstep(.36,.81,drive)*lerpf(.72,.92,s.hurry)
			v=v.lerp(bearing*v.length(),weight)
		if towards.length_squared()>55.0: continue
		var tangent:Vector2=(gap[1]-gap[0]).normalized()
		var normal:=tangent.orthogonal()
		var ahead:=towards.dot(normal)
		if ahead*v.dot(normal)>0.0 and absf(ahead)<4.0 and pressure>0.01:
			var lateral:=towards.dot(tangent)
			var width:float=gap[0].distance_to(gap[1])*0.5-0.65
			v+=tangent*clampf(lateral-clampf(lateral,-width,width),-1.25,1.25)*1.7
	if s.in_pen or neighbours>0:
		s.escape_ticks=0
	elif s.escape_ticks==0 and s.speed<.06 and pressure>.05 and occupied_tiles.has(Vector2i((s.p/TILE).floor())):
		s.escape_axis=flank(s,direction)
		if s.escape_axis!=Vector2.ZERO: s.escape_ticks=90
	if s.escape_ticks>0:
		v=s.escape_axis*(2.55*s.trait_scale)
		s.escape_ticks-=1
	if s.hurry>0.0 and s.alert>.05:
		var pace:=v.length()
		if pace>.3: v*=maxf(1.0,FLOCK_PACE*s.hurry/pace)
	if wise:
		if not s.in_pen and (pressure>.03 or s.hurry>.3) and v.length()>.4 and rail_near(s.p,NOTICE)<NOTICE:
			if ticks%6==s.slot%6 or s.choice==Vector2.ZERO: s.choice=way_out(s,direction)
			v=s.choice*maxf(v.length(),3.4)
		else: s.choice=Vector2.ZERO
	v+=s.avoid
	# Sheep would rather go down a hump than up it.
	if not mounds.is_empty() and v.length()>.3: v-=slope_at(s.p)*3.2
	if s.alert>0.73: s.state="flight"
	elif s.alert>0.14: s.state="drive"
	elif v.length()>0.24: s.state="group"
	elif s.alert>0.04: s.state="alert"
	else: s.state="graze"
	if pressure<0.001 and s.alert<0.03 and v.length()<0.22: v=Vector2.ZERO
	s.target=v.limit_length(lerpf(4.6,FLOCK_TOP,s.hurry)*s.trait_scale)
	s.resting=s.v==Vector2.ZERO and s.target==Vector2.ZERO and s.alert==0 and s.hurry==0 and s.impulse==Vector2.ZERO and s.escape_ticks==0

# This is route guidance only. A drive around an open divider tip is
# legitimate. A disconnected paddock beyond the same infinite line is not.
func track_passage(id:String,prev:Vector2,p:Vector2):
	var progress:int=passed.get(id,0)
	# Only the next opening and most recently crossed divider are relevant.
	if progress>0 and passage_crossed(progress-1,prev,p,false):
		if progress==1: passed.erase(id)
		else: passed[id]=progress-1
	elif progress<gaps.size()-1 and passage_crossed(progress,prev,p,true):
		passed[id]=progress+1

func passage_crossed(index:int,prev:Vector2,p:Vector2,forward:bool)->bool:
	var gap:=gaps[index]
	var edge:=gap[1]-gap[0]
	var destination:Vector2=(gaps[index+1][0]+gaps[index+1][1])*.5
	var side:=edge.cross(destination-gap[0])
	var before:=edge.cross(prev-gap[0])*side>=0
	var after:=edge.cross(p-gap[0])*side>=0
	if before==after or after!=forward: return false
	var normal:=edge.orthogonal().normalized()
	if normal.dot(destination-gap[0])<0: normal=-normal
	var across:Vector2=(gap[0]+gap[1])*.5+normal*.55
	return unobstructed((p if forward else prev)+normal*.55,across)

func move_ewe(s:Animal):
	var prev:=s.p
	var traction:=lerpf(7.5,13.0,s.hurry)
	if not mud.is_empty() and wet(prev):
		traction=lerpf(6.,2.25,smoothstep(.5,3.8,s.speed))
	var p:=constrained(prev+s.v.move_toward(s.target,traction*DT)*DT,EWE)
	if dog.air<CLEARS and p.distance_squared_to(dog.p)<(DOG+EWE)*(DOG+EWE):
		p=constrained(dog.p+(p-dog.p).normalized()*(DOG+EWE),EWE)
	# Do not crowd a neighbour stuck at a fence. Reject the inward component
	# at the wool core while preserving tangential travel and wall clearance.
	for index in s.close:
		var neighbour:=sheep[index]
		var sep:=p-neighbour.p
		if sep.length_squared()<WOOL_CORE*WOOL_CORE:
			var q:=constrained(neighbour.p+sep.normalized()*WOOL_CORE,EWE)
			if q.distance_squared_to(dog.p)>=(DOG+EWE)*(DOG+EWE):
				p=constrained(prev+(q-prev).limit_length(.10),EWE)
	# A later neighbour or a wall can undo a contact correction. If
	# blocked, do not accept an inward step. Allow separation from an
	# already tight spawn, without ejecting the animal on the first tick.
	for index in s.close:
		var neighbour:=sheep[index]
		if p.distance_squared_to(neighbour.p)+.000001<minf(WOOL_CORE*WOOL_CORE,prev.distance_squared_to(neighbour.p)):
			p=prev
			break
	if not mounds.is_empty() or not mud.is_empty(): p=prev+(p-prev).limit_length(.123)
	if gaps.size()>1 and p!=prev: track_passage(s.id,prev,p)
	s.p=p
	s.v=(p-prev)/DT
	s.speed=s.v.length()
	if not mounds.is_empty(): fly(s,prev)
	if s.speed>0.09: s.yaw=rotate_toward(s.yaw,atan2(-s.v.x,-s.v.y),DT*5.2)
	s.gait=("run" if s.speed>2.0 else "walk") if s.speed>0.09 else ("alert" if s.alert>0.04 else "graze")

func inside(p:Vector2) -> bool:
	return pen_bounds.has_point(p) and inside_polygon(p)

func inside_polygon(p:Vector2)->bool:
	if not Geometry2D.is_point_in_polygon(p,pen): return false
	for i in pen.size():
		if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,pen[i-1],pen[i]))<0.39*0.39: return false
	return true

func score() -> bool:
	if won: return false
	occupancy.clear()
	for s in sheep:
		if inside(s.p): occupancy[s.id]=true
	# Practice keeps the physical live count. No completion latch, even
	# after a perfect hold, so Tess can keep working the same group.
	if practice:
		dwell_ticks=0
		return false
	dwell_ticks=dwell_ticks+1 if occupancy.size()==sheep.size() else 0
	if dwell_ticks>=maxi(1,ceili(level.dwell*60)):
		won=true
		return true
	return false

func step(axis:Vector2,sprint:=false,focus:=false,bark:=false,nip:=false) -> bool:
	if won: return false
	ticks+=1
	if clock>0 or axis.length_squared()>.0001 or bark or nip: clock+=1
	advance_dog(axis.limit_length(),sprint,focus)
	actions(bark,nip)
	if trouble!=null: trouble.advance(self)
	# The largest trait draw is 1.05. Pad the bound for rounding and use
	# actual dog speed, including displacement from contact corrections.
	var reach:float=1.06*7.2*traits.gentle+dog.speed*.33
	max_pressure_sq=reach*reach
	grid()
	for s in sheep: steer(s,focus)
	for s in sheep: move_ewe(s)
	return score()
