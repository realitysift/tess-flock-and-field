extends SceneTree
## Imperfect players. Every recorded drive is a perfect run, so this asks what
## happens to someone learning. A report, not a pass mark: these are guesses at
## how people play, and no substitute for watching one.
##   godot --headless -s game/platform/beginner_test.gd -- [level ...] [tries=4]
const Flock=preload("res://game/sim/flock.gd")
const Pace=preload("res://game/core/pace.gd")
const LAUNCH:=["first_paddock","market_garden","meadow_gate","hedge_bend","orchard_edge","long_meadow","mud_slide","the_humps","the_breakaway"]
const LIMIT:=60*360
# late: ticks before a decision takes effect. wobble: aim error in metres.
# bark: chance per second near sheep. rush: how often they hold Sprint.
# drift: chance per second of wandering off for two seconds.
const PLAYERS:={
	"careful":{"late":18,"wobble":.6,"bark":.10,"rush":.15,"drift":.0},
	"new":{"late":36,"wobble":1.8,"bark":.30,"rush":.45,"drift":.02},
	"child":{"late":48,"wobble":2.8,"bark":.90,"rush":.85,"drift":.07},
}
var grid:AStarGrid2D

func map(sim,cfg):
	grid=AStarGrid2D.new()
	var b:Array=cfg.bounds
	grid.region=Rect2i(int(floorf(b[0])),int(floorf(b[1])),int(ceilf(b[2]-b[0])),int(ceilf(b[3]-b[1])))
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in range(grid.region.position.x,grid.region.end.x):
		for y in range(grid.region.position.y,grid.region.end.y):
			var p:=Vector2(x,y)+Vector2(.5,.5)
			if sim.constrained(p,.40)!=p: grid.set_point_solid(Vector2i(x,y))

func cell(p:Vector2)->Vector2i:
	var c:=Vector2i(p.floor()).clamp(grid.region.position,grid.region.end-Vector2i.ONE)
	if not grid.is_point_solid(c): return c
	for r in range(1,5):
		for x in range(-r,r+1):
			for y in range(-r,r+1):
				var q:=c+Vector2i(x,y)
				if grid.is_in_boundsv(q) and not grid.is_point_solid(q): return q
	return c

func heading(sim,to:Vector2)->Vector2:
	if sim.unobstructed(sim.dog.p,to): return to
	var path:=grid.get_id_path(cell(sim.dog.p),cell(to))
	if path.size()<2: return to
	return Vector2(path[mini(3,path.size()-1)])+Vector2(.5,.5)

# Fetch the furthest stray, or get behind the bunch and push.
func plan(sim)->Vector2:
	var loose:=[]
	var stage:=99
	for s in sim.sheep:
		if sim.occupancy.has(s.id): continue
		loose.append(s)
		stage=mini(stage,int(sim.passed.get(s.id,0)))
	if loose.is_empty(): return sim.dog.p
	var group:=loose.filter(func(s): return int(sim.passed.get(s.id,0))==stage)
	var centre:=Vector2.ZERO
	for s in group: centre+=s.p
	centre/=group.size()
	var last:bool=stage>=sim.gaps.size()-1
	var gap:PackedVector2Array=sim.gaps[mini(stage,sim.gaps.size()-1)]
	var goal:Vector2=(gap[0]+gap[1])*.5
	if last and centre.distance_to(goal)<5.0: goal=goal.lerp(sim.pen_bounds.get_center(),.6)
	var far=null
	var reach:=2.2+1.1*sqrt(group.size())
	for s in group:
		if s.p.distance_to(centre)>reach:
			reach=s.p.distance_to(centre)
			far=s
	var at:Vector2=centre
	var aim:=goal
	var back:=2.6+.75*sqrt(group.size())
	if far!=null and group.size()>1:
		at=far.p
		aim=centre
		back=2.4
	var push:Vector2=(aim-at).normalized()
	# Nobody keeps pushing a sheep at a fence. Follow the open way to the goal
	# and stay on the sheep's own side of the rails.
	if not sim.unobstructed(at,aim):
		var way:=grid.get_id_path(cell(at),cell(aim))
		if way.size()>2: push=(Vector2(way[mini(4,way.size()-1)])+Vector2(.5,.5)-at).normalized()
	var behind:Vector2=at-push*back
	for turn in [0.,.5,-.5,1.,-1.,1.5,-1.5,2.2,-2.2]:
		var spot:Vector2=at-push.rotated(turn)*back
		if sim.unobstructed(at,spot) and sim.constrained(spot,.3)==spot:
			behind=spot
			break
	# Walk round them, not through them.
	var to:Vector2=behind-sim.dog.p
	var side:Vector2=at-sim.dog.p
	if to.length()>2.0 and side.length()<to.length() and absf(to.normalized().cross(side))<back*.8:
		var turn:float=-signf(to.cross(side))
		if turn==0: turn=1.
		return at+to.normalized().rotated(turn*PI*.5)*back*1.35
	return behind

func play(id:String,cfg:Dictionary,who:Dictionary,seed_:int)->Dictionary:
	var sim=Flock.new()
	sim.setup(cfg)
	map(sim,cfg)
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_
	var queue:Array[Vector2]=[]
	var aim:Vector2=sim.dog.p
	var rush:=false
	var lost:=0
	var astray:=Vector2.ZERO
	var best:=0
	var since:=0
	var longest:=0
	var stuck_at:=Vector2.ZERO
	var alone:=0
	var barks:=0
	for t in LIMIT:
		if t%12==0:
			queue.append(plan(sim)+Vector2(rng.randfn(0,who.wobble),rng.randfn(0,who.wobble)))
			if queue.size()>who.late/12: aim=queue.pop_front()
		if t%60==0:
			rush=rng.randf()<who.rush
			if lost<=0 and rng.randf()<who.drift:
				lost=120
				astray=sim.dog.p+Vector2.RIGHT.rotated(rng.randf()*TAU)*9.0
		lost-=1
		var near:=INF
		for s in sim.sheep:
			if not sim.occupancy.has(s.id): near=minf(near,s.p.distance_to(sim.dog.p))
		alone+=int(near>12.0)
		var bark:bool=near<7.0 and rng.randf()<who.bark/60.0
		barks+=int(bark)
		var delta:Vector2=heading(sim,astray if lost>0 else aim)-sim.dog.p
		var move:=delta.limit_length(1.0) if delta.length()>.25 else Vector2.ZERO
		var home:bool=sim.step(move,rush and near>3.0,false,bark)
		var now:int=sim.occupancy.size()*4
		for s in sim.sheep: now+=int(sim.passed.get(s.id,0))
		since+=1
		if now>best:
			best=now
			since=0
		if since>longest:
			longest=since
			stuck_at=sim.dog.p
		if OS.has_environment("BOT_TRACE") and t%600==0:
			var ps:=[]
			for s in sim.sheep: ps.append(s.p.snapped(Vector2.ONE*.1))
			print("T ",t/60," dog ",sim.dog.p.snapped(Vector2.ONE*.1)," aim ",aim.snapped(Vector2.ONE*.1)," in ",sim.occupancy.size()," ",ps)
		if home: break
	return {"won":sim.won,"secs":sim.ticks/60.0,"stars":Pace.stars(id,sim.clock) if sim.won else 0,"home":sim.occupancy.size(),"quiet":longest/60.0,"alone":100.0*alone/maxf(1,sim.ticks),"barks":barks,"where":stuck_at}

func _initialize():
	var ids:=[]
	var tries:=4
	for a in OS.get_cmdline_user_args():
		if a.begins_with("tries="): tries=int(a.trim_prefix("tries="))
		else: ids.append(a)
	if ids.is_empty(): ids=LAUNCH
	for id in ids:
		var cfg
		for folder in ["levels","crazy","trials"]:
			var path:String="res://content/"+folder+"/"+id+".json"
			if FileAccess.file_exists(path): cfg=JSON.parse_string(FileAccess.get_file_as_string(path))
		for who in PLAYERS:
			var won:=0
			var secs:=[]
			var stars:=[]
			var quiet:=0.0
			var alone:=0.0
			var stuck:=[]
			for n in tries:
				var r:=play(id,cfg,PLAYERS[who],n*97+13)
				won+=int(r.won)
				secs.append(int(r.secs))
				stars.append(r.stars)
				quiet=maxf(quiet,r.quiet)
				alone+=r.alone/tries
				if not r.won: stuck.append("%d/%d home at %s"%[r.home,cfg.sheep.size(),r.where.snapped(Vector2.ONE)])
			print("BEGINNER %s %s finished %d/%d seconds %s stars %s longest_wait %d far_from_sheep %d%% %s"%[id,who,won,tries,secs,stars,quiet,alone,stuck])
	quit()
