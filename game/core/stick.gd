extends Control
var touch:=-1
var orbit:=-1
var centre:=Vector2.ZERO
var axis:=Vector2.ZERO
var delta:=Vector2.ZERO
var radius:=84.0
var pace:=-1
var gallop:=false
var teach_walk:=false:
	set(value):
		if teach_walk==value: return
		teach_walk=value
		queue_redraw()

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

# A held button arms the rim. Fill it from actual motion, so a blocked
# dog never shows full pace. The twin tips require a real sprint stride.
func show_pace(held:bool,speed:float,fast:bool):
	var next:=clampi(roundi(32.0*speed/7.5),0,32) if held else -1
	if pace==next and gallop==(held and fast): return
	pace=next
	gallop=held and fast
	queue_redraw()

func reset():
	show_pace(false,0,false)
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
	if pace>=0:
		var amber:=Color("ffda82")
		draw_arc(p,radius+8,0,TAU,80,Color("173b32"),10,true)
		if pace>0: draw_arc(p,radius+8,-PI/2,-PI/2+TAU*pace/32,80,amber,6,true)
		for i in (2 if gallop else 1):
			var tip:=p+Vector2.UP*(105+i*12)
			var points:=PackedVector2Array([tip+Vector2(-14,8),tip,tip+Vector2(14,8)])
			draw_polyline(points,Color("173b32"),10,true)
			draw_polyline(points,amber,5,true)
	elif teach_walk:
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
