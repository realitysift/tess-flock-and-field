extends Control
## A folded course picture, with a single tap target for each illustration
## and its caption. The 3D dog still has the right side of the screen.
const Nature=preload("res://game/art/nature.gd")
const STOPS:=[Vector2(.18,.305),Vector2(.495,.35),Vector2(.79,.295),
	Vector2(.795,.734),Vector2(.494,.69),Vector2(.18,.745)]
const SHEEP:="""<path d="M-11 5l-6 5m23-4 5 5" stroke-width="4"/>
<path d="M-13 5Q-22 0-14-5Q-14-13-5-10Q1-16 7-10Q17-11 15-3Q21 5 11 7Q5 13 0 8Q-8 12-13 5" fill="#fff9db"/>
<path d="M8-7Q1-14 3-6L9-3M17-6Q25-12 21-4L16-2" fill="#352a2a"/>
<ellipse cx="13" cy="-1" rx="7" ry="8" fill="#493337"/>
<path d="M10-3v1m6-1v1" stroke="#fff9d8" stroke-width="3"/>"""
const SCENES:=[
	"""<path d="M3 51Q17 13 37 44Q51 25 61 51Z" fill="#98c44a"/>
	<path d="M11 45Q20 29 30 43M43 44Q49 38 53 43" fill="none" stroke="#e1ed81"/>
	<path d="M4 20L11 17M6 27L13 24" stroke="#b26230"/><g transform="translate(33 19) rotate(-23)">%s</g>""",
	"""<path d="M5 48Q-1 44 14 42L6 29Q15 28 24 40L46 39Q54 28 60 32L54 43Q71 52 43 53L20 54Z" fill="#a4572b"/>
	<g transform="translate(31 30) rotate(25)">%s</g><path d="M12 46Q21 43 26 47T49 48" stroke="#ffbb65" fill="none"/>
	<path d="M5 21l3 2M17 30l1 2M55 22l-2 2M49 10l-1 1" stroke-width="5" stroke="#9e5329"/>""",
	"""<path d="M11 55L18 21H40L48 55Z" fill="#fff4cc"/><path d="M12 23L28 6 46 23Z" fill="#de502d"/>
	<path d="M21 55V44Q26 37 31 44V55" fill="#74412d"/>
	<g transform="translate(29 24) rotate(28)"><path d="M0 0V-22H8V-8L0 0H22V8H9L0 0V22H-8V8L0 0H-22V-8H-9Z" fill="#ffb02d"/><circle r="4" fill="#c94821"/></g>
	<g transform="translate(47 43) scale(.64) rotate(-30)">%s</g>""",
	"""<path d="M6 43Q7 32 19 32H45Q60 33 58 47L56 55H7Z" fill="#f3a322"/>
	<path d="M19 33L17 54M45 33L46 54M26 39H38M23 48H34" stroke="#99511d"/>
	<path d="M10 15L5 9M49 22L56 18M31 29L28 26" stroke="#cb7025"/>
	<g transform="translate(29 14) rotate(16) scale(.9)">%s</g>""",
	"""<path d="M22 56L30 35 42 56Z" fill="#efaa36"/><path d="M4 44L57 23 60 29 7 50Z" fill="#eb623a"/>
	<g transform="translate(17 30) scale(.7) rotate(-20)">%s</g><path d="M46 22Q43 10 54 7" fill="none" stroke-dasharray="2 5"/>
	<circle cx="55" cy="8" r="5" fill="#fff7cf"/>""",
	"""<path d="M3 51Q8 10 33 9Q53 10 61 51Z" fill="#8db839"/>
	<path d="M11 51Q11 20 32 20Q53 20 53 51Z" fill="#f7be78"/><path d="M18 51Q18 28 32 28Q46 28 46 51Z" fill="#493337"/>
	<g transform="translate(36 45) scale(.85)">%s</g><path d="M24 24L27 29M37 24L35 28" stroke="#92532f"/>"""
]
var hud
var holes:Array
var buttons:Array[Button]=[]
var pictures:Array[Texture2D]=[]

func build(ui):
	hud=ui
	holes=ui.snapshot.crazy
	ui.root.add_child(self)
	anchor_right=.545
	anchor_bottom=1.
	clip_contents=true
	var back=ui.choice(ui.root,"Back",func(): hud._go(""))
	back.anchor_left=.945
	back.anchor_top=.045
	back.grow_horizontal=Control.GROW_DIRECTION_BEGIN
	back.custom_minimum_size.x=168
	words(self,"Crazy Fields",45,.5,.057)
	var tip:="Get 3 stars on Orchard Rows to open the gate."
	if ui.crazy_open():
		tip="Pick a hole to play again."
		for h in holes:
			if h.unlocked and not h.completed:
				tip=h.line
				break
	words(self,tip,22,.5,.132)
	for h in holes:
		var b:=Button.new()
		b.flat=true
		b.disabled=not (h.built and h.unlocked)
		b.mouse_default_cursor_shape=CURSOR_ARROW if b.disabled else CURSOR_POINTING_HAND
		b.pressed.connect(func(): hud._send("select_crazy",h.id))
		add_child(b)
		buttons.append(b)
		var art:String=SCENES[buttons.size()-1] % SHEEP
		pictures.append(ui.picture("<g stroke='#562f20' stroke-width='2.5' stroke-linejoin='round' stroke-linecap='round'>"+art+"</g>",3.0))
		for state in ["normal","hover","pressed","focus","disabled","hover_pressed"]:
			b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		for event in [b.button_down,b.button_up,b.focus_entered,b.focus_exited]:
			event.connect(queue_redraw)
		var status:String="Coming soon" if not h.built else "Locked" if not h.unlocked else "Play" if not h.completed else "%d stars"%h.stars
		if h.built and not h.unlocked and ui.crazy_open() and h.order==2:
			status="Finish The Humps"
		b.accessibility_name="%d. %s. %s"%[h.order,h.title,status]
		words(b,h.title,22,.5,.734)
		if not h.completed:
			var tag:=words(b,status,22 if not b.disabled else 20,.5,.887)
			tag.add_theme_color_override("font_color",Color("fff0b7") if b.disabled else Color.WHITE)
	resized.connect(layout)
	layout()

func words(parent:Control,txt:String,points:int,x:float,y:float)->Label:
	var label:Label=hud.caption(parent,txt,points)
	label.anchor_left=x
	label.anchor_top=y
	label.grow_horizontal=GROW_DIRECTION_BOTH
	label.grow_vertical=GROW_DIRECTION_BOTH
	return label

func layout():
	for i in buttons.size():
		var b:=buttons[i]
		b.size=Vector2(size.x*.298,214)
		b.position=size*STOPS[i]-Vector2(b.size.x*.5,76)
	queue_redraw()

func landscape():
	# Paint the same rolling downs as the job trail with a lighter green.
	var w:=size.x
	var h:=size.y
	draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(w,0),size,Vector2(0,h)]),
		PackedColorArray([Color("f7b478"),Color("ffe7a4"),Color("ffefb0"),Color("ffd098")]))
	var sun:=size*Vector2(.81,.106)
	for i in 12: draw_circle(sun,75-i*4,Color("fff7ba16"))
	draw_circle(sun,27,Color("fff6cb"),true,-1,true)
	for j in 4:
		var strip:=PackedVector2Array()
		var tint:=PackedColorArray()
		var c:=Color(["b0b886","8aaa67","a9c45d","7ba84a"][j])
		for k in 81:
			var x:=k/80.
			var y:=h*(.15+.044*j+.036*sin(8*x+j*1.6)+.012*cos(15*x+j))
			if j==3: y+=h*.28
			strip.append(Vector2(x*w,y))
			tint.append(c.lightened(.11+.09*sin(11*x+j)))
			if j<2 and k%2==0:
				draw_circle(strip[-1],5+Nature.spread(k)*11,c,true,-1,true)
		strip.append_array(PackedVector2Array([size,Vector2(0,h)]))
		tint.append_array(PackedColorArray([Color("305f47"),Color("498156")]))
		draw_polygon(strip,tint)
	for k in 350:
		var a:=Vector2(w*Nature.spread(k),h*(.22+.78*Nature.spread(k*37)))
		draw_line(a,a+Vector2(6+22*Nature.spread(k*5),-2+4*sin(k)),Color("fff2a32c") if k%3 else Color("23574126"),2+k%4,true)
	for spot in [Vector2(.016,.54),Vector2(.34,.95),Vector2(.98,.89),Vector2(.63,.525),Vector2(.985,.23)]:
		for k in 17:
			var p:Vector2=size*spot+Nature.sunflower(k,10.)
			draw_line(p,p+Vector2(5,-9),Color("c4d768"),3,true)
			if k%3==0: draw_circle(p+Vector2(4,-9),4,Color("fff4cc") if k%2 else Color("ffbf30"),true,-1,true)
	draw_line(Vector2(w,0),size,Color("f4d18c"),10)
	draw_dashed_line(Vector2(w-10,0),size-Vector2(10,0),Color("fff3c199"),2,9)

func lane():
	var path:=PackedVector2Array()
	for i in range(1,buttons.size()):
		var a:Vector2=STOPS[i-1]
		var b:Vector2=STOPS[i]
		var bend:=Vector2(.225,0) if i==3 else Vector2(0,.086 if i%2 else -.082)
		for j in 32:
			var t:=j/32.
			path.append(size*a.bezier_interpolate(a+(b-a)*.32+bend,b+(a-b)*.32+bend,b,t))
	draw_polyline(path,Color("53743d"),38,true)
	draw_polyline(path,Color("efd08c"),33,true)
	draw_polyline(path,Color("ffe3a2"),24,true)
	for k in range(0,path.size()-1,4):
		draw_set_transform(path[k],(path[k+1]-path[k]).angle()+PI/2)
		draw_texture_rect(hud.paw(Color("ad7342")),Rect2(-7,-8,14,16),false)
	draw_set_transform(Vector2.ZERO)

func _draw():
	if not hud: return
	landscape()
	lane()
	for i in buttons.size():
		var b:=buttons[i]
		var h:Dictionary=holes[i]
		var p:Vector2=size*STOPS[i]
		var ready:=not b.disabled
		var r:=62. if b.button_pressed else 68. if ready else 60.
		var rim:=Color("f78222") if ready else Color("977042")
		draw_circle(p+Vector2(0,5),r+4,Color("543a25"),true,-1,true)
		draw_circle(p,r+3,rim,true,-1,true)
		draw_circle(p,r-4,Color("fff2c4") if ready else Color("f7dfb0"),true,-1,true)
		if b.has_focus(): draw_circle(p,r+6,Color("fff698"),false,4,true)
		draw_texture_rect(pictures[i],Rect2(p-Vector2.ONE*(r-5),Vector2.ONE*(r-5)*2),false)
		# A numbered pennant at every tee, with a lock for closed holes.
		var pole:=p+Vector2(-67,-10)
		draw_line(pole,pole+Vector2(-6,-62),Color("673c24"),6,true)
		draw_colored_polygon(PackedVector2Array([pole+Vector2(-4,-61),pole+Vector2(49,-46),pole+Vector2(0,-25)]),Color("c94322"))
		draw_string(hud.face,pole+Vector2(5,-36),str(i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,22,Color("fff9dc"))
		if b.disabled:
			var lock:=p+Vector2(63,40)
			draw_circle(lock,23,Color("603a22"),true,-1,true)
			draw_texture_rect(hud.lock(),Rect2(lock-Vector2.ONE*19,Vector2.ONE*38),false)
		elif not h.completed:
			var play:=p+Vector2(0,114)
			draw_line(play-Vector2(39,0),play+Vector2(39,0),Color("693b1c"),35,true)
			draw_line(play-Vector2(36,0),play+Vector2(36,0),Color("f68222"),29,true)
		if h.completed:
			for n in int(h.stars):
				var star:=p+Vector2((n-(h.stars-1)*.5)*34,114)
				draw_texture_rect(hud.medal(),Rect2(star-Vector2.ONE*18,Vector2.ONE*36),false)
