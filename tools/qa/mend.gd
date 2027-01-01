extends SceneTree
## Mends a recorded flat-out drive after the flock's behaviour changes. Keeps
## the old line, and tries small changes a player could make: bark here or not,
## a step to one side, one more sweep. Same rules for a pass as chase.gd.
## godot --headless -s tools/qa/mend.gd -- job_id seconds seed
const Flock=preload("res://game/sim/flock.gd")
const Pace=preload("res://game/core/pace.gd")
const Chase=preload("res://game/sim/chase.gd")
var cfg:Dictionary
func play(route:Array)->Array:
	var sim=Flock.new()
	sim.setup(cfg)
	var yaw:float=cfg.dog.yaw
	var fastest:=0.0
	var fair:=true
	for n in range(0,route.size(),3):
		var dest:=Vector2(route[n],route[n+1])
		var speed:=minf(route[n+2],1.0)
		var held:=0
		for i in 1300:
			var delta:Vector2=dest-sim.dog.p
			if delta.length()<0.23: break
			held+=1
			if held>420: return [1e6,sim]
			var pad:=Vector2(170,530)
			var raw:=(pad+delta.normalized().rotated(yaw)*84*(.085+.915*speed)-pad)/84
			var move:=raw.normalized()*clampf((raw.length()-.085)/.915,0,1)
			var home:bool=sim.step(move.rotated(-yaw),route[n+2]>1.5,false,route[n+2]>2.5)
			for s in sim.sheep:
				fastest=maxf(fastest,s.v.length())
				if s.v.length()/60.0>=.125: fair=false
			if home: break
		if sim.won: break
	if not fair: return [1e6,sim]
	if sim.won and Pace.stars(cfg.id,sim.clock)==3 and fastest>5.0: return [-1.0,sim]
	var mids:=[]
	for g in sim.gaps: mids.append((g[0]+g[1])*.5)
	var total:=0.0
	for s in sim.sheep:
		if sim.inside(s.p): continue
		var k:int=sim.passed.get(s.id,0)
		var d:float=s.p.distance_to(mids[k])
		for n in range(k+1,mids.size()): d+=mids[n-1].distance_to(mids[n])
		total+=10+minf(d,80)
	return [total+1.0+(30.0 if Pace.stars(cfg.id,sim.clock)<3 else 0.0),sim]
func _initialize():
	var a:=OS.get_cmdline_user_args()
	var id:String=a[0]
	var until:=Time.get_ticks_msec()+1000*int(a[1])
	var dice:=RandomNumberGenerator.new()
	dice.seed=int(a[2])
	var folder:="crazy" if FileAccess.file_exists("res://content/crazy/"+id+".json") else "levels"
	cfg=JSON.parse_string(FileAccess.get_file_as_string("res://content/"+folder+"/"+id+".json"))
	var old:Array=Chase.ROUTES[id].duplicate()
	var best:=old
	var mark:float=play(best)[0]
	var first:=mark
	var quiet:=old.duplicate()
	for n in range(2,quiet.size(),3): if quiet[n]>2.5: quiet[n]=2
	var q:float=play(quiet)[0]
	if q<mark: mark=q;best=quiet
	var tries:=0
	while mark>0 and Time.get_ticks_msec()<until:
		tries+=1
		var r:=best.duplicate()
		for m in dice.randi_range(1,4):
			var n:=dice.randi_range(0,r.size()/3-1)*3
			match dice.randi_range(0,5):
				0,1: r[n+2]=3 if r[n+2]<2.5 else 2
				2,3:
					r[n]+=dice.randi_range(-3,3)
					r[n+1]+=dice.randi_range(-3,3)
				4: if r.size()>12: for z in 3: r.remove_at(n)
				5:
					var x=r[n]+dice.randi_range(-6,6)
					var y=r[n+1]+dice.randi_range(-6,6)
					r.insert(n,dice.randi_range(2,3));r.insert(n,y);r.insert(n,x)
		var got:float=play(r)[0]
		if got<=mark: mark=got;best=r
	# A win without barking proves nothing about the bark. Work barks back in
	# wherever the drive still comes home.
	if mark<0:
		var spots:=range(2,best.size(),3).filter(func(n): return best[n]>1.5 and best[n]<2.5)
		for n in range(spots.size()-1,0,-1):
			var swap:=dice.randi_range(0,n)
			var keep=spots[n]
			spots[n]=spots[swap]
			spots[swap]=keep
		for n in spots:
			var got:Array=play(best)
			if got[1].action_id>=10 or Time.get_ticks_msec()>until+240000: break
			var r:=best.duplicate()
			r[n]=3
			if play(r)[0]<0: best=r
		print("BARKS ",id," ",play(best)[1].action_id)
	if mark<0: print("ROUTE ",id," ",JSON.stringify(best).replace(" ","").replace(".0",""))
	else: print("MISS ",id," from ",snappedf(first,1)," quiet ",snappedf(q,1)," to ",snappedf(mark,1)," tries ",tries)
	quit()
