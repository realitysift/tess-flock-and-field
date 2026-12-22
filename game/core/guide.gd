extends Control
# Project a real world location to the screen. Use camera axes behind the eye
# because perspective would point to the opposite side of the screen there.
var game
const INK:=Color("193b2e")
const GOLD:=Color("ffdc82")
const CREAM:=Color("fff7e5")
func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(_dt):
	if game and game.screen=="active": queue_redraw()

func _draw():
	if not game or game.screen!="active" or not game.profile.settings.hints: return
	var world=game.sim
	var survey:bool=game.camera_pitch>.7
	var farthest:float=0.0
	var stray
	for ewe in world.sheep:
		if world.occupancy.has(ewe.id): continue
		var distance:float=ewe.p.distance_squared_to(world.dog.p)
		if distance>farthest:
			farthest=distance
			stray=ewe
	if not stray: return
	var out:int=world.sheep.size()-world.occupancy.size()
	if survey or out<=maxi(2,world.sheep.size()/4) or (world.ticks>240 and farthest>324):
		pin(stray.p,1.18,CREAM,"Sheep",survey or out<=2)
	if survey and not world.gaps.is_empty():
		var gap=world.gaps[-1]
		pin((gap[0]+gap[1])*.5,1.85,GOLD,"Pen",true)

func pin(p:Vector2,h:float,tint:Color,what:String,in_view:bool):
	var cam:Camera3D=game.get_node("View")
	var target:=Vector3(p.x,game.height(p)+h,p.y)
	var local:=cam.to_local(target)
	var mid:=size*.5
	var point:=cam.unproject_position(target) if local.z<-.1 else mid+Vector2(local.x,local.z+.4).normalized()*size.length()
	var clip:=Rect2(60,size.y*.33,size.x-120,size.y*.31)
	var outside:=not Rect2(34,42,size.x-68,size.y-105).has_point(point) or local.z>=-.1
	if not outside and not in_view: return
	var angle:=PI/2
	if outside:
		var dir:=(point-mid).normalized()
		angle=dir.angle()
		point=mid+dir*minf((mid.x-60)/maxf(absf(dir.x),.001),(.137*size.y)/maxf(absf(dir.y),.001))
	elif not clip.has_point(point):
		if point.y<clip.position.y and point.x<size.x*.62: point.y=clip.position.y
	var dist:float=game.sim.dog.p.distance_to(p)
	var label:=what+"  "+str(roundi(dist))+" m"
	var f:=ThemeDB.fallback_font
	var span:=f.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
	var center:=point-Vector2.RIGHT.rotated(angle)*(18.0+absf(cos(angle))*span*.5)
	var box:=Rect2(center-Vector2(span*.5+7,13),Vector2(span+14,26))
	draw_rect(box,INK)
	draw_string(f,box.position+Vector2(7,19),label,HORIZONTAL_ALIGNMENT_LEFT,-1,17,tint)
	var tri:=PackedVector2Array()
	for q in [Vector2(9,0),Vector2(-4,6),Vector2(-4,-6)]: tri.append(point+q.rotated(angle))
	draw_circle(point,11,INK)
	draw_colored_polygon(tri,tint)
