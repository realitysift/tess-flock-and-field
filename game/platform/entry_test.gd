extends SceneTree
## Replay the actual stick routes without setting any positions. Audit the
## last pen separately from score(), inside(), passed and the tutorial.
## Timings cover simulation steps only. They are not rendered frame times.
const Flock=preload("res://game/sim/flock.gd")
const Routes=preload("res://game/sim/routes.gd")

func replay(id:String)->bool:
	return audit(id,Routes.ROUTES[id],"res://content/levels/")

func audit(id:String,route:Array,folder:String)->bool:
	var level=JSON.parse_string(FileAccess.get_file_as_string(folder+id+".json"))
	var sim=Flock.new()
	if not sim.setup(level): return false
	var gate=level.gates.back()
	if not gate.open or gate.id!="pen_entry": return false
	var a:=Vector2(gate.a[0],gate.a[1])
	var b:=Vector2(gate.b[0],gate.b[1])
	var edge:=b-a
	var pen:=PackedVector2Array()
	var centre:=Vector2.ZERO
	for point in level.pen:
		var v:=Vector2(point[0],point[1])
		pen.append(v)
		centre+=v
	centre/=pen.size()
	var side:=signf(edge.cross(centre-a))
	if is_zero_approx(side): return false
	var prev:=PackedVector2Array()
	for ewe in sim.sheep:
		if Geometry2D.is_point_in_polygon(ewe.p,pen): return false
		prev.append(ewe.p)
	var entered:={}
	var exits:=0
	var dwell:=0
	var ticks_needed:=ceili(level.dwell*60)
	var times:=PackedInt64Array()
	var peak_motion:=0.0
	var min_spacing:=INF
	var closest:=""
	var close_ticks:=0
	var run_length:=0
	var longest:=0
	var detail:="--contact-detail" in OS.get_cmdline_user_args()
	var pad:=Vector2(170,530)
	for pt in route:
		var dest:=Vector2(pt[0],pt[1])
		var strength:float=pt[2] if pt.size()>2 else .4
		for tick in 1300:
			var delta:Vector2=dest-sim.dog.p
			if delta.length()<.23: break
			var yaw:float=level.dog.yaw
			var raw:=(pad+delta.normalized().rotated(yaw)*84*(.085+.915*strength)-pad)/84
			var axis:=raw.normalized()*clampf((raw.length()-.085)/.915,0,1)
			var start:=Time.get_ticks_usec()
			var event:bool=sim.step(axis.rotated(-yaw))
			times.append(Time.get_ticks_usec()-start)
			var count:=0
			var compressed:=false
			for i in sim.sheep.size():
				var ewe=sim.sheep[i]
				var old:=prev[i]
				var pos:Vector2=ewe.p
				prev[i]=pos
				peak_motion=maxf(peak_motion,old.distance_to(pos))
				var before:=side*edge.cross(old-a)
				var after:=side*edge.cross(pos-a)
				if (before<=0)!=(after<=0):
					var hit:=old.lerp(pos,before/(before-after))
					var t:float=(hit-a).dot(edge)/edge.length_squared()
					if t>0 and t<1:
						if after>0: entered[ewe.id]=true
						else:
							entered.erase(ewe.id)
							exits+=1
				var inside:=Geometry2D.is_point_in_polygon(pos,pen)
				if inside:
					for j in pen.size():
						if pos.distance_to(Geometry2D.get_closest_point_to_segment(pos,pen[j-1],pen[j]))<.39:
							inside=false
							break
				if inside:
					if not entered.has(ewe.id):
						print("Unwitnessed entry ",id," ",ewe.id," ",pos)
						return false
					count+=1
				if sim.occupancy.has(ewe.id)!=inside: return false
				# A centre distance below the contact floor is
				# a crowding flag, not a rendered mesh intersection measurement.
				if detail or sim.ticks%15==0:
					for j in i:
						var d2:=pos.distance_squared_to(prev[j])
						if d2<min_spacing:
							min_spacing=d2
							closest=str([sim.ticks,ewe.id,sim.sheep[j].id])
						if d2<.87*.87: compressed=true
			if detail:
				run_length=run_length+1 if compressed else 0
				longest=maxi(longest,run_length)
				if compressed: close_ticks+=1
			dwell=dwell+1 if count==sim.sheep.size() else 0
			if sim.dwell_ticks!=dwell or event!=(dwell==ticks_needed): return false
			if event:
				if detail: print("SPACING ",id," under 87cm ticks ",close_ticks," longest run ",longest," closest ",closest)
				times.sort()
				var n:=times.size()
				print("ENTRY ",id," count ",entered.size()," exits ",exits," dwell ",dwell," ticks ",n," step_us median/p95 ",times[(n-1)>>1],"/",times[ceili(n*.95)-1]," peak displacement m ",snappedf(peak_motion,.001)," sampled min spacing m ",snappedf(sqrt(min_spacing),.001))
				if sim.gaps.size()>1:
					for ewe in sim.sheep:
						if sim.passed.get(ewe.id,0)!=sim.gaps.size()-1: return false
				return min_spacing>=.87*.87 and entered.size()==sim.sheep.size() and not sim.step(Vector2.ZERO)
	return false

func _initialize():
	var failures:=0
	for id in Routes.ROUTES:
		if not replay(id):
			print("FAIL pen audit ",id)
			failures+=1
	print("ENTRY failures ",failures)
	quit(failures)
