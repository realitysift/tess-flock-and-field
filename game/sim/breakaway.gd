extends RefCounted
## Breakaways and flow. Only for a level with a "breakaway" entry, so nothing
## here can change an ordinary job. One ewe lifts her head, then runs for it.
## Get in front of her, or bark from ahead of her, and she turns back.
## Flow rises while a tight bunch is kept moving, and is lost when one escapes.
const STARTLE:=36
const PACE:=5.3
const TURN_AT:=3.4
var cfg:Dictionary
var next:int
var run:int
var who
var dir:=Vector2.ZERO
var left:=0
var since:=0
var made:=0
var caught:=0
var lost:=0
var streak:=0
var flow:=0.0
# For sound and pictures. "bolt", "caught" or "lost", with a rising number.
var event:=""
var event_id:=0
var quick:=false
var last

func setup(data:Dictionary):
	cfg=data
	next=int(cfg.first*60)
	run=int(cfg.run*60)

func tell(what:String,s):
	event=what
	event_id+=1
	last=s

func boost()->float: return 1.0+.12*flow

func rest(sim):
	next=sim.clock+int(60*maxf(cfg.least,cfg.gap-made*.3))

# The bunch Tess is working: every ewe linked to the one nearest her.
func bunch(sim)->Array:
	var open:=[]
	var near=null
	var best:=INF
	for s in sim.sheep:
		if s==who or sim.occupancy.has(s.id): continue
		open.append(s)
		var d:float=s.p.distance_squared_to(sim.dog.p)
		if d<best:
			best=d
			near=s
	if near==null: return []
	var group:=[near]
	open.erase(near)
	var i:=0
	while i<group.size():
		for s in open.duplicate():
			if s.p.distance_squared_to(group[i].p)<36.0:
				group.append(s)
				open.erase(s)
		i+=1
	return group

func choose(sim,group:Array,centre:Vector2):
	var gate:Vector2=(sim.gaps[-1][0]+sim.gaps[-1][1])*.5
	var drive:=(gate-centre).normalized()
	var side:=drive.orthogonal()
	var field:Rect2=Rect2(sim.level.bounds[0],sim.level.bounds[1],sim.level.bounds[2]-sim.level.bounds[0],sim.level.bounds[3]-sim.level.bounds[1]).grow(-1)
	var best:=-INF
	for s in group:
		if s.p.distance_to(gate)<5.0: continue
		var d:float=s.p.distance_to(sim.dog.p)
		if d<2.5 or d>13.0: continue
		for q in [-1.0,1.0]:
			for back in [0.0,.45]:
				var v:Vector2=(side*q-drive*back).normalized()
				var room:=0.0
				while room<26.0:
					var to:Vector2=s.p+v*(room+1.0)
					if not field.has_point(to) or not sim.unobstructed(s.p,to): break
					room+=1.0
				if room<12.0: continue
				var score:float=room*.3+(s.p-centre).dot(v)*1.5-absf(d-6.0)*.25
				if score>best:
					best=score
					who=s
					dir=v
	if who==null:
		next=sim.clock+20
		return
	left=run+STARTLE
	since=0
	made+=1
	who.bolting=true
	who.run=Vector2.ZERO
	tell("bolt",who)

func advance(sim):
	if sim.clock==0: return
	var group:=bunch(sim)
	var centre:=Vector2.ZERO
	var pace:=0.0
	for s in group:
		centre+=s.p
		pace+=s.speed
	if not group.is_empty():
		centre/=group.size()
		pace/=group.size()
	var tight:=0
	for s in group: tight+=int(s.p.distance_to(centre)<4.5)
	var good:bool=group.size()>=3 and tight>=.8*group.size() and pace>1.5 and sim.dog.p.distance_to(centre)<11.0
	flow=clampf(flow+(1.0/420.0 if good else -1.0/900.0),0,1)
	if who==null:
		if sim.clock>=next and group.size()>=3 and made<cfg.most: choose(sim,group,centre)
		return
	left-=1
	since+=1
	if left>run: return
	who.run=dir
	var to:Vector2=sim.dog.p-who.p
	var ahead:=to.dot(dir)
	if (ahead>.2 and to.length()<TURN_AT) or (sim.action=="bark" and ahead>-.6 and to.length()<sim.BARK_RANGE*sim.traits.bark):
		who.bolting=false
		who.returning=150
		quick=since<STARTLE+84
		caught+=1
		streak+=1
		flow=minf(1,flow+.25)
		tell("caught",who)
	elif left<=0 or (left<run-30 and who.speed<.8) or sim.occupancy.has(who.id):
		who.bolting=false
		if not sim.occupancy.has(who.id):
			lost+=1
			streak=0
			flow=0.0
			tell("lost",who)
	else: return
	who=null
	rest(sim)

# True when this module has set the ewe's target for the tick.
func steer(sim,s)->bool:
	if s.bolting:
		s.alert=1.0
		s.hurry=1.0
		s.target=(s.run*PACE+s.avoid*.35).limit_length(PACE)
		s.state="flight"
		return true
	s.returning-=1
	var goal:=Vector2.ZERO
	var weight:=0.0
	for other in sim.sheep:
		if other==s or sim.occupancy.has(other.id): continue
		var d2:float=other.p.distance_squared_to(s.p)
		if d2>576.0: continue
		goal+=other.p/(4.0+d2)
		weight+=1.0/(4.0+d2)
	if weight>0:
		var to:Vector2=goal/weight-s.p
		if to.length()>2.0:
			s.alert=1.0
			s.hurry=1.0
			s.target=(to.normalized()*6.0+s.avoid).limit_length(6.2)
			s.state="flight"
			return true
	s.returning=0
	return false
