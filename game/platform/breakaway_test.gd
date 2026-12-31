extends SceneTree
## Two pretend players on Breakaway, with a stick, Sprint and Bark only. One
## reacts to bolters and one never does. Being good at it has to matter.
const Flock=preload("res://game/sim/flock.gd")
const Pace=preload("res://game/core/pace.gd")

func play(cfg:Dictionary,react:int)->Dictionary:
	var sim=Flock.new()
	if not sim.setup(cfg): return {}
	var brain=sim.trouble
	var gate:=Vector2(0,-10)
	var top:=0.0
	var fast:=0.0
	for t in 60*200:
		var group:Array=brain.bunch(sim)
		var c:=Vector2.ZERO
		for s in group: c+=s.p
		if not group.is_empty(): c/=group.size()
		var want:Vector2=sim.dog.p
		var bark:=false
		var chasing:bool=brain.who!=null and brain.since>react
		if chasing:
			var d:float=sim.dog.p.distance_to(brain.who.p)
			want=brain.who.p+brain.dir*(5.3*clampf(d/7.5,.3,2.4)+2.0)
			bark=(sim.dog.p-brain.who.p).dot(brain.dir)>.2 and d<6.6
		elif not group.is_empty():
			var far=group[0]
			for s in group:
				if s.p.distance_to(c)>far.p.distance_to(c): far=s
			if far.p.distance_to(c)>5.0 and group.size()>1: want=far.p+(far.p-c).normalized()*3.0
			else: want=c+(c-gate).normalized()*(2.4+.8*sqrt(group.size()))
		want=want.clamp(Vector2(-24.3,-21.8),Vector2(24.3,21.8))
		if not sim.unobstructed(sim.dog.p,want):
			var best:=want
			var least:=INF
			for q:Vector2 in [Vector2(-9.5,-9),Vector2(9.5,-9),Vector2(-9.5,-21),Vector2(9.5,-21),Vector2(0,-8)]:
				if not sim.unobstructed(sim.dog.p,q) or q.distance_to(sim.dog.p)<.8: continue
				var l:float=q.distance_to(sim.dog.p)+q.distance_to(want)+(0.0 if sim.unobstructed(q,want) else 14.0)
				if l<least:
					least=l
					best=q
			want=best
		want+=Vector2(sin(t*.031),cos(t*.043))*.9
		var axis:Vector2=(want-sim.dog.p).normalized()
		if not chasing:
			for s in group:
				var q:Vector2=s.p-sim.dog.p
				if q.length()<4.5 and q.normalized().dot(axis)>.7 and want.distance_to(sim.dog.p)>q.length()+1:
					axis=(axis+axis.orthogonal()*(-1.0 if q.cross(axis)>0 else 1.0)).normalized()
					break
		sim.step(axis,true,false,bark)
		top=maxf(top,brain.flow)
		for s in sim.sheep: fast=maxf(fast,s.v.length())
		if sim.won: break
	return {"won":sim.won,"seconds":snappedf(sim.clock/60.0,.1),"made":brain.made,"caught":brain.caught,"lost":brain.lost,"flow":snappedf(top,.01),"fast":fast,"stars":Pace.stars(cfg.id,sim.clock),"end":sim.dog.p}

func _initialize():
	var cfg=JSON.parse_string(FileAccess.get_file_as_string("res://content/trials/the_breakaway.json"))
	var good:=play(cfg,30)
	var same:=play(cfg,30)
	var idle:=play(cfg,999999)
	print("good ",good)
	print("idle ",idle)
	var ok:bool=good.won and good.made>=2 and good.caught>=good.made-1 and good.flow>.7 and good.fast<7.5 and good==same and idle.lost>good.lost
	var plain=Flock.new()
	plain.setup(JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/first_paddock.json")))
	ok=ok and plain.trouble==null
	print("PASS breakaway" if ok else "FAIL breakaway")
	quit(0 if ok else 1)
