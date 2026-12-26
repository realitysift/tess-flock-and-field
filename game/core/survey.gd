extends RefCounted
## Read-only plan of the physical field. Rotate the whole plan with the
## camera, so a push up on the stick always means up on the page.
const PAPER:=Color("452717f2")
const PASTURE:=Color("789844")
const WOOL:=Color("fff9e8")
const RAIL:=Color("ffe1a0")
const HONEY:=Color("ffcf63")
const FACE=preload("res://assets/fonts/Poppins-Bold.ttf")
var paper:=StyleBoxFlat.new()

func _init():
	paper.bg_color=PAPER
	paper.border_color=Color("ecb35a")
	paper.set_border_width_all(3)
	paper.set_corner_radius_all(18)
	paper.shadow_size=4
	paper.shadow_color=Color("38150899")

var centre:=Vector2.ZERO
var origin:=Vector2.ZERO
var scale_factor:=1.0
var angle:=0.0
var area:=Rect2()
var ground:=Rect2()

func layout(world,yaw:float,viewport:Vector2,occupied:Array[Rect2])->bool:
	area=Rect2()
	var edge:=clampf(viewport.y*.30,165,264)
	var margin:=viewport.x*.035
	for offset in [.18,.20,.22,.24,.26,.30,.38]:
		var slot:=Rect2(viewport.x-edge-margin,viewport.y*offset,edge,edge+28)
		if slot.end.y>viewport.y-10: break
		var clear_slot:=true
		for rect in occupied:
			if rect.intersects(slot.grow(6)):
				clear_slot=false
				break
		if clear_slot:
			area=slot
			break
	if not area.has_area(): return false
	var bounds:Array=world.level.bounds
	ground=Rect2(bounds[0],bounds[1],bounds[2]-bounds[0],bounds[3]-bounds[1])
	centre=ground.get_center()
	origin=area.get_center()-Vector2(0,14)
	# Constant scale through an orbit, including a long diagonal farm.
	scale_factor=(edge-26.0)/ground.size.length()
	angle=yaw
	return true

func project(p:Vector2)->Vector2:
	return origin+(p-centre).rotated(angle)*scale_factor

func polygon(points:PackedVector2Array)->PackedVector2Array:
	var projected:=PackedVector2Array()
	for pt in points: projected.append(project(pt))
	return projected

func paint(layer:Control,world,next:int):
	layer.draw_style_box(paper,area)
	var f:=FACE
	var points:=clampi(int(area.size.x/13),12,18)
	var key:=area.position+Vector2(14,area.size.y-16)
	var step:float=(area.size.x-8.0)/3.0
	var gold_tip:=PackedVector2Array([key+Vector2.UP*6,key+Vector2(5,4),key+Vector2(-5,4)])
	layer.draw_colored_polygon(gold_tip,HONEY)
	layer.draw_string(f,key+Vector2(9,5),"Dog",HORIZONTAL_ALIGNMENT_LEFT,-1,points,WOOL)
	key.x+=step
	layer.draw_circle(key,3.0,WOOL,true,-1.0,true)
	layer.draw_string(f,key+Vector2(7,5),"Sheep",HORIZONTAL_ALIGNMENT_LEFT,-1,points,WOOL)
	key.x+=step
	layer.draw_arc(key,5,0,TAU,20,HONEY,2.0,true)
	layer.draw_string(f,key+Vector2(9,5),"Pen" if next==world.gaps.size()-1 else "Gap",HORIZONTAL_ALIGNMENT_LEFT,-1,points,WOOL)
	var a:=ground.position
	var b:=ground.end
	layer.draw_colored_polygon(polygon(PackedVector2Array([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)])),PASTURE)
	layer.draw_colored_polygon(polygon(world.pen),Color("bd8034"))
	for stone in world.stones:
		layer.draw_circle(project(Vector2(stone.x,stone.y)),maxf(1.6,stone.z*scale_factor),PAPER)
	for wall in world.walls:
		layer.draw_line(project(wall[0]),project(wall[1]),RAIL,1.6,true)
	for i in world.gaps.size():
		var gap=world.gaps[i]
		for end in gap: layer.draw_circle(project(end),2.1,HONEY)
		if i==next:
			var mid:=project((gap[0]+gap[1])*.5)
			layer.draw_arc(mid,7,0,TAU,24,HONEY,2.0,true)
	# Hollow marks separate penned sheep from those still in the field.
	for animal in world.sheep:
		var pt:=project(animal.p)
		if world.occupancy.has(animal.id): layer.draw_circle(pt,1.9,WOOL,false,1.0,true)
		else: layer.draw_circle(pt,2.65,WOOL,true,-1.0,true)
	var dog:=project(world.dog.p)
	var tip:=PackedVector2Array()
	for pt in [Vector2(0,-9),Vector2(6,6),Vector2(0,3),Vector2(-6,6)]:
		tip.append(dog+pt.rotated(angle-world.dog.yaw))
	layer.draw_colored_polygon(tip,HONEY)
	tip.append(tip[0])
	layer.draw_polyline(tip,Color("4a2a17"),1.65,true)
