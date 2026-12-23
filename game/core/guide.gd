extends Control
# Project a real world location to the screen. Use camera axes behind the eye
# because perspective would point to the opposite side of the screen there.
var game
var plan=preload("res://game/core/survey.gd").new()
var reserved:Array[Rect2]=[]
var labels:Array[Rect2]=[]

func prepare_layout():
	reserved.clear()
	labels.clear()
	for panel in game.hud.root.get_children():
		if panel is Control and panel.visible and panel.size.x<size.x*.96:
			reserved.append(panel.get_global_rect().grow(7))
	var stick=game.stick
	var centre:Vector2=stick.centre if stick.touch!=-1 else Vector2(145,size.y-145)
	reserved.append(Rect2(centre-Vector2(96,96),Vector2(192,192)))

func available(box:Rect2)->bool:
	if not Rect2(Vector2(10,10),size-Vector2(20,20)).encloses(box): return false
	for area in reserved:
		if area.intersects(box): return false
	for area in labels:
		if area.grow(6).intersects(box): return false
	return true

func placement(point:Vector2,extent:Vector2,axis:Vector2)->Rect2:
	var half:=extent*.5
	var origin:=point-axis*(20.0+absf(axis.x)*half.x+absf(axis.y)*half.y)
	for i in 12:
		for direction in [Vector2.ZERO,Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN,Vector2.UP]:
			var center:Vector2=origin+direction*i*32.0
			center=center.clamp(half+Vector2(11,11),size-half-Vector2(11,11))
			var box:=Rect2(center-half,extent)
			if available(box):
				labels.append(box)
				return box
		origin=origin.lerp(size*.5,.14)
	return Rect2()

const INK:=Color("193b2e")
const GOLD:=Color("ffdc82")
const CREAM:=Color("fff7e5")
func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(_dt):
	if game and game.screen=="active": queue_redraw()

func next_opening(world)->int:
	var last:int=world.gaps.size()-1
	if last<1 or world.passed.is_empty(): return 0
	var nearest:=INF
	var target:=last
	for ewe in world.sheep:
		if world.occupancy.has(ewe.id): continue
		var d:float=ewe.p.distance_squared_to(world.dog.p)
		var stage:int=world.passed.get(ewe.id,0)
		if d<nearest or (d==nearest and stage>target):
			nearest=d
			target=stage
	return target

func guide_to_gap(world)->bool:
	return next_opening(world)<world.gaps.size()-1

func show_plan()->bool:
	return game.screen=="active" and game.profile.settings.hints and game.camera_pitch>.7 and game.sim.sheep.size()>=18

func _draw():
	if not game or game.screen!="active" or not game.profile.settings.hints: return
	prepare_layout()
	var world=game.sim
	var survey:bool=game.camera_pitch>.7
	# Pair the sheep marker with the opening for the group Tess can work
	# from here. The map still shows every group beyond the other rails.
	var index:=next_opening(world)
	if show_plan() and plan.layout(world,game.yaw,size,reserved):
		plan.paint(self,world,index)
		reserved.append(plan.area.grow(12))
	var farthest:float=-1.0
	var stray
	for ewe in world.sheep:
		if world.occupancy.has(ewe.id): continue
		if world.passed.get(ewe.id,0)!=index: continue
		var distance:float=ewe.p.distance_squared_to(world.dog.p)
		if distance>farthest:
			farthest=distance
			stray=ewe
	if not stray: return
	var out:int=world.sheep.size()-world.occupancy.size()
	if survey or out<=maxi(2,world.sheep.size()/4) or (world.ticks>240 and farthest>324):
		pin(stray.p,1.18,CREAM,"Sheep",survey or out<=2)
	if survey and not world.gaps.is_empty():
		var gap=world.gaps[index]
		var caption:="Pen"
		if index<world.gaps.size()-1:
			caption="Gap" if world.gaps.size()==2 else "Gap "+str(index+1)
		pin((gap[0]+gap[1])*.5,1.85,GOLD,caption,true)

func pin(p:Vector2,h:float,tint:Color,what:String,in_view:bool):
	var cam:Camera3D=game.get_node("View")
	var target:=Vector3(p.x,game.height(p)+h,p.y)
	var local:=cam.to_local(target)
	var mid:=size*.5
	var point:=cam.unproject_position(target) if local.z<-.1 else mid+Vector2(local.x,local.z+.4).normalized()*size.length()
	var outside:=not Rect2(34,42,size.x-68,size.y-105).has_point(point) or local.z>=-.1
	if not outside and not in_view: return
	var angle:=PI/2
	if outside:
		var dir:=(point-mid).normalized()
		angle=dir.angle()
		point=mid+dir*minf((mid.x-60)/maxf(absf(dir.x),.001),(.137*size.y)/maxf(absf(dir.y),.001))
	var dist:float=game.sim.dog.p.distance_to(p)
	var label:=what+"  "+str(roundi(dist))+" m"
	var f:=ThemeDB.fallback_font
	var span:=f.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
	var box:=placement(point,Vector2(span+18,30),Vector2.RIGHT.rotated(angle))
	if not box.has_area(): return
	var anchor:=point.clamp(box.position,box.end)
	if not outside and anchor.distance_to(point)>14:
		draw_line(anchor,point,INK,4.0,true)
		draw_line(anchor,point,tint,1.6,true)
		angle=(point-anchor).angle()
	if outside:
		point=anchor+Vector2.RIGHT.rotated(angle)*13.0
	draw_rect(box,INK)
	draw_string(f,box.position+Vector2(9,21),label,HORIZONTAL_ALIGNMENT_LEFT,-1,17,tint)
	var tri:=PackedVector2Array()
	for q in [Vector2(9,0),Vector2(-4,6),Vector2(-4,-6)]: tri.append(point+q.rotated(angle))
	draw_circle(point,11,INK)
	draw_colored_polygon(tri,tint)
