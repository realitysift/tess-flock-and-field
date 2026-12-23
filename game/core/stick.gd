extends Control
var touch:=-1
var orbit:=-1
var centre:=Vector2.ZERO
var axis:=Vector2.ZERO
var delta:=Vector2.ZERO
var radius:=84.0
var teach_walk:=false:
	set(value):
		if teach_walk==value: return
		teach_walk=value
		queue_redraw()

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func reset():
	touch=-1
	orbit=-1
	axis=Vector2.ZERO
	delta=Vector2.ZERO
	queue_redraw()

func movement_zone(p:Vector2)->bool:
	return p.x<size.x*0.42 and p.y>size.y*0.4

func down(id:int,p:Vector2):
	if id==touch or id==orbit: return
	if movement_zone(p):
		if touch==-1:
			touch=id
			centre=p
			axis=Vector2.ZERO
			queue_redraw()
	elif orbit==-1: orbit=id

func drag(id:int,p:Vector2,d:Vector2):
	if id==touch:
		var raw:=(p-centre)/radius
		axis=raw.normalized()*clampf((raw.length()-0.085)/0.915,0,1)
		queue_redraw()
	elif id==orbit: delta+=d

func up(id:int):
	if id==touch:
		touch=-1
		axis=Vector2.ZERO
		queue_redraw()
	elif id==orbit: orbit=-1

func _draw():
	var p:=centre if touch!=-1 else Vector2(145,size.y-145)
	draw_circle(p,radius,Color(0.05,0.16,0.1,0.33),true,-1,true)
	draw_arc(p,radius,0,TAU,72,Color(1,0.98,0.81,0.63),3,true)
	# A short throw is walking pace. Keep the target relative to the
	# floating origin so it stays accurate if the player starts elsewhere.
	if teach_walk:
		draw_arc(p,40,0,TAU,64,Color("ffda82"),3,true)
		if touch==-1:
			for offset in [49,61]:
				var tip:Vector2=p+Vector2.UP*offset
				draw_polyline(PackedVector2Array([tip+Vector2(-10,8),tip,tip+Vector2(10,8)]),Color("ffeaaf"),4,true)
	draw_circle(p+axis*radius,34,Color(0.98,0.96,0.82,0.7),true,-1,true)

# The input layer is registered after the HUD, so it sees owned touches
# before action hit testing. A duplicate press cannot create a second owner.
func _input(event:InputEvent):
	if not visible or not event is InputEventScreenTouch: return
	var id:int=event.index
	if id!=touch and id!=orbit: return
	if event.canceled or not event.pressed:
		up(id)
	get_viewport().set_input_as_handled()
