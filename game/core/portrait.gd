extends Label
## Drag only on the field beside the selector. Orbit the actual camera,
## leaving Tess, her idle animation and all game state untouched.
var owner_id:=-1
var angle:=0.0
var pending:=0.0

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	visible=false
	text="Tess selected   •   Drag to look around"
	horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	add_theme_font_size_override("font_size",20)
	add_theme_color_override("font_color",Color("fff7e5"))
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("5a341ce6")
	style.set_corner_radius_all(18)
	style.content_margin_top=9
	style.content_margin_bottom=9
	add_theme_stylebox_override("normal",style)
	anchor_left=.57
	anchor_right=.95
	anchor_top=.85
	anchor_bottom=.85

func cancel():
	owner_id=-1
	pending=0.0

func close():
	visible=false
	cancel()
	angle=0.0

func pointer(e:InputEvent,width:float)->bool:
	var id:=-1
	var pressed:=false
	var down:=false
	var x:=0.0
	var dx:=0.0
	if e is InputEventScreenTouch:
		id=e.index
		pressed=true
		down=e.pressed and not e.canceled
		x=e.position.x
	elif e is InputEventScreenDrag:
		id=e.index
		dx=e.relative.x
	elif e is InputEventMouseButton and e.device!=InputEvent.DEVICE_ID_EMULATION and e.button_index==MOUSE_BUTTON_LEFT:
		id=1000
		pressed=true
		down=e.pressed
		x=e.position.x
	elif e is InputEventMouseMotion and e.device!=InputEvent.DEVICE_ID_EMULATION:
		id=1000
		dx=e.relative.x
	else: return false
	if pressed and down and owner_id==-1 and x>width*.54:
		owner_id=id
		pending=0.0
	if id!=owner_id: return false
	if pressed:
		if not down: owner_id=-1
	else:
		if dx*pending<0: pending=0.0
		pending=clampf(pending+dx*TAU/width,-PI,PI)
	return true

func advance():
	visible=true
	text="Drag to look around"
	var step:=clampf(pending*.45,-.18,.18)
	if absf(pending)<.001: step=pending
	angle=wrapf(angle+step,-PI,PI)
	pending-=step
