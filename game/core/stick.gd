extends Control
var touch:=-1
var orbit:=-1
var centre:=Vector2.ZERO
var axis:=Vector2.ZERO
var delta:=Vector2.ZERO
# A thumb resting on Sprint, Focus, Bark or Nip can slide to turn the view.
var borrowed:=-1
var slack:=0.0
var sliding:=false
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
	borrowed=-1
	sliding=false
	axis=Vector2.ZERO
	delta=Vector2.ZERO
	queue_redraw()

# The whole left half steers and the right half looks. It used to be only the
# lower left: a thumb that landed higher took the camera, so the dog stood
# still and the other thumb did nothing.
func movement_zone(p:Vector2)->bool:
	return p.x<size.x*0.5 and p.y>size.y*0.2

func down(id:int,p:Vector2):
	if id==touch or id==orbit: return
	if movement_zone(p):
		if touch==-1:
			touch=id
			centre=p
			axis=Vector2.ZERO
			queue_redraw()
	# The newest thumb looks, so a resting finger cannot lock the camera.
	else: orbit=id

func drag(id:int,p:Vector2,d:Vector2):
	if id==touch:
		var raw:=(p-centre)/radius
		axis=raw.normalized()*clampf((raw.length()-0.085)/0.915,0,1)
		queue_redraw()
	elif id==orbit: delta+=d

func looking()->bool:
	return orbit!=-1 or sliding

# The button keeps the touch. A short slide is only an untidy tap, and a
# slide never tilts the view, so holding Sprint cannot open the field map.
func slide(id:int,d:Vector2,held:bool):
	if not held:
		if id==borrowed:
			borrowed=-1
			sliding=false
		return
	if orbit!=-1 or id==touch or (borrowed!=-1 and id!=borrowed): return
	if borrowed==-1:
		borrowed=id
		slack=0.0
		sliding=false
	if sliding: delta.x+=d.x
	else:
		slack+=d.x
		sliding=absf(slack)>14.0

func up(id:int):
	if id==touch:
		touch=-1
		axis=Vector2.ZERO
		queue_redraw()
	elif id==orbit: orbit=-1

func _draw():
	var p:=centre if touch!=-1 else Vector2(145,size.y-145)
	var ivory:=Color("fff4d2")
	var dark:=Color("4a2a17")
	var knob:=p+axis*radius
	draw_circle(p+Vector2.DOWN*4,radius+3,Color("2a140a55"),true,-1,true)
	draw_circle(p,radius,Color("4a2a1788"),true,-1,true)
	draw_arc(p,radius,0,TAU,80,Color("f2e7bbcf"),2.5,true)
	for i in 16:
		var direction:=Vector2.UP.rotated(i*TAU/16.0)
		var major:=i%4==0
		draw_line(p+direction*(65 if major else 72),p+direction*78,ivory if major else Color("e9eed48c"),3 if major else 1.5,true)
	if axis.length()>.1:
		draw_line(p,knob,Color("fff1c559"),10,true)
		var heading:=axis.angle()
		draw_arc(p,radius-4,heading-.30,heading+.30,20,Color("ffdb7e"),5,true)
	# A short throw is walking pace. Keep the target relative to the
	# floating origin so it stays accurate if the player starts elsewhere.
	if pace>=0:
		var amber:=Color("ffda82")
		draw_arc(p,radius+8,0,TAU,80,Color("4a2a17"),10,true)
		if pace>0: draw_arc(p,radius+8,-PI/2,-PI/2+TAU*pace/32,80,amber,6,true)
		for i in (2 if gallop else 1):
			var tip:=p+Vector2.UP*(105+i*12)
			var points:=PackedVector2Array([tip+Vector2(-14,8),tip,tip+Vector2(14,8)])
			draw_polyline(points,Color("4a2a17"),10,true)
			draw_polyline(points,amber,5,true)
	elif teach_walk:
		draw_arc(p,40,0,TAU,64,Color("ffda82"),3,true)
		if touch==-1:
			for offset in [49,61]:
				var tip:Vector2=p+Vector2.UP*offset
				draw_polyline(PackedVector2Array([tip+Vector2(-10,8),tip,tip+Vector2(10,8)]),Color("ffeaaf"),4,true)
	draw_circle(knob+Vector2.DOWN*4,34,Color("2a140aa3"),true,-1,true)
	draw_circle(knob,34,dark,true,-1,true)
	draw_circle(knob,31,Color("ffda82") if gallop else ivory,true,-1,true)
	draw_arc(knob,28,PI,TAU,40,Color("ffffffaa"),2,true)
	# Raised paw on the thumb cap, with separate toes for legibility.
	draw_circle(knob+Vector2(0,6),8,dark,true,-1,true)
	for side in [-1,1]:
		draw_circle(knob+Vector2(side*5,10),5,dark,true,-1,true)
		draw_circle(knob+Vector2(side*5,-11),4.4,dark,true,-1,true)
		draw_circle(knob+Vector2(side*14,-4),4,dark,true,-1,true)

# The input layer is registered after the HUD, so it sees owned touches
# before action hit testing. A duplicate press cannot create a second owner.
func _input(event:InputEvent):
	if not visible or not event is InputEventScreenTouch: return
	var id:int=event.index
	if id!=touch and id!=orbit: return
	if event.canceled or not event.pressed:
		up(id)
	get_viewport().set_input_as_handled()
