extends "res://game/platform/group_test.gd"
## Independently reconstruct physical crossings and the 60-tick hold on
## the rectangular pens in this campaign. Never modify the live replay.
const Routes=preload("res://game/sim/routes.gd").ROUTES
var previous:=PackedVector2Array()
var lo:=Vector2.ZERO
var hi:=Vector2.ZERO
var a:=Vector2.ZERO
var b:=Vector2.ZERO
var horizontal:=false
var held:=0
var entries:=0
var exits:=0
var bad:=0
var samples:=0

func centre_inside(p:Vector2)->bool:
	return p.x>=lo.x and p.x<=hi.x and p.y>=lo.y and p.y<=hi.y

func check(sim):
	var count:=0
	for i in sim.sheep.size():
		var ewe=sim.sheep[i]
		var p:Vector2=ewe.p
		var old:=previous[i]
		var inside:=centre_inside(p)
		if inside!=centre_inside(old):
			var d:=p-old
			var axis:=d.y if horizontal else d.x
			if axis==0: bad+=1
			else:
				var t:=((a.y-old.y) if horizontal else (a.x-old.x))/axis
				var at:=old+d*t
				var along:float=at.x if horizontal else at.y
				var first:float=a.x if horizontal else a.y
				var last:float=b.x if horizontal else b.y
				if t<0 or t>1 or along<first+.39 or along>last-.39: bad+=1
			if inside: entries+=1
			else: exits+=1
		previous[i]=p
		var entirely_in:bool=inside and minf(minf(p.x-lo.x,hi.x-p.x),minf(p.y-lo.y,hi.y-p.y))>=.39
		if entirely_in: count+=1
		if entirely_in!=sim.occupancy.has(ewe.id): bad+=1
		samples+=1
	held=held+1 if count==sim.sheep.size() else 0
	if held!=sim.dwell_ticks or count!=sim.occupancy.size() or sim.won!=(held==60): bad+=1

# Negative control on a separate scoring fixture. At tick 59 one sheep
# leaves. Returning it must start the entire hold again.
func interrupted(sim)->bool:
	var fixture:=Flock.new()
	if not fixture.setup(sim.level): return false
	var outside:=fixture.sheep[0].p
	for i in fixture.sheep.size(): fixture.sheep[i].p=sim.sheep[i].p
	for i in 59:
		if fixture.score(): return false
	fixture.sheep[0].p=outside
	if fixture.score() or fixture.dwell_ticks!=0 or fixture.occupancy.size()!=sim.sheep.size()-1: return false
	fixture.sheep[0].p=sim.sheep[0].p
	for i in 59:
		if fixture.score(): return false
	return fixture.score() and not fixture.score() and fixture.won

func drive(id:String)->bool:
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/"+id+".json"))
	var sim:=Flock.new()
	if not sim.setup(data) or sim.pen.size()!=4 or data.dwell!=1 or sim.dog.yaw!=0: return false
	lo=sim.pen[0]
	hi=lo
	for p in sim.pen:
		lo=lo.min(p)
		hi=hi.max(p)
	for corner in [lo,hi,Vector2(lo.x,hi.y),Vector2(hi.x,lo.y)]:
		if not sim.pen.has(corner): return false
	a=sim.point(data.gates[-1].a)
	b=sim.point(data.gates[-1].b)
	horizontal=a.y==b.y
	if not horizontal and a.x!=b.x: return false
	previous.clear()
	for ewe in sim.sheep:
		if centre_inside(ewe.p): return false
		previous.append(ewe.p)
	entries=0
	exits=0
	wins=0
	misses=0
	held=0
	bad=0
	samples=0
	cast(sim,Routes[id],1)
	var reset:=interrupted(sim)
	print("PEN ",id," samples ",samples," in ",entries," out ",exits," held ",held," wins ",wins," reset ",reset," misses ",misses," mismatches ",bad)
	return bad==0 and entries-exits==sim.sheep.size() and held==60 and wins==1 and reset and misses==0

func _initialize():
	var ids:Array=Array(OS.get_cmdline_user_args())
	if ids.is_empty(): ids=Routes.keys()
	var failed:=0
	for id in ids:
		if not drive(id):
			failed+=1
			print("FAIL pen ",id)
	guide.free()
	print("PEN drives ",ids.size()," failures ",failed)
	quit(1 if failed else 0)
