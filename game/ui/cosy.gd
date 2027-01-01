extends "res://game/core/field_hud.gd"
## Warm farmyard theme. Pages, texts and commands match the base HUD, so
## saves, touch routing and tests are unchanged.
const BARK_BROWN:=Color("4a2a17")
const PLANK:=Color("94592f")
const PLANK_EDGE:=Color("5d3318")
const SUNSET:=Color("ff8f2e")
const SUNSET_EDGE:=Color("c4560d")
const BUTTER:=Color("ffdf8a")
const PAW_PATH:="<ellipse cx='32' cy='43' rx='15' ry='12.5'/><ellipse cx='11.5' cy='28' rx='6.2' ry='8.4' transform='rotate(-24 11.5 28)'/><ellipse cx='24' cy='15.5' rx='6.6' ry='9.4' transform='rotate(-7 24 15.5)'/><ellipse cx='40' cy='15.5' rx='6.6' ry='9.4' transform='rotate(7 40 15.5)'/><ellipse cx='52.5' cy='28' rx='6.2' ry='8.4' transform='rotate(24 52.5 28)'/>"
static var art:={}
var face:Font=preload("res://assets/fonts/Poppins-Bold.ttf")
var viewed:=""

static func picture(body:String,scale_:=2.0)->ImageTexture:
	if art.has(body): return art[body]
	var image:=Image.new()
	if image.load_svg_from_string("<svg xmlns='http://www.w3.org/2000/svg' width='64' height='64' viewBox='0 0 64 64'>"+body+"</svg>",scale_)!=OK: return null
	image.generate_mipmaps()
	art[body]=ImageTexture.create_from_image(image)
	return art[body]

static func paw(fill:Color,line:=Color("4a2a17"))->ImageTexture:
	return picture("<g fill='#%s' stroke='#%s' stroke-width='3'>%s</g>" % [fill.to_html(false),line.to_html(false),PAW_PATH])

func _label(txt:String,size:int=18)->Label:
	var l:=super._label(txt,size)
	if screen!="active":
		l.add_theme_font_override("font",face)
		l.add_theme_color_override("font_outline_color",BARK_BROWN)
		l.add_theme_constant_override("outline_size",clampi(size/4,4,14))
		if size>=30: l.add_theme_color_override("font_color",BUTTER)
	return l

# Turn the base greens into warm wood without touching any measurement.
func _box_color(color:Color,radius:int=12)->StyleBoxFlat:
	if color.g>color.r:
		var depth:=clampf(color.get_luminance()*2.6,.35,1.15)
		color=Color(.42*depth+.06,.24*depth+.03,.125*depth+.02,color.a)
	var b:=super._box_color(color,radius)
	b.border_color=Color("e0a75c8c")
	if screen=="active":
		b.bg_color.a*=.68
		b.border_color.a*=.6
	b.set_corner_radius_all(maxi(radius,16))
	return b

func _action_style(active:bool,glyph:=false)->StyleBoxFlat:
	var b:=super._action_style(active,glyph)
	b.bg_color=Color("e07a22") if active else Color("4a2c1aa8")
	b.border_color=BUTTER if active else Color("f0d2a088")
	b.shadow_color=Color("2a140a40")
	return b

func plank(color:Color,edge:Color,pressed:=false)->StyleBoxFlat:
	var b:=StyleBoxFlat.new()
	b.bg_color=color
	b.set_corner_radius_all(22)
	b.set_border_width_all(3)
	b.border_width_bottom=3 if pressed else 8
	b.border_color=edge
	b.shadow_color=Color("2a140a66")
	b.shadow_size=2 if pressed else 6
	b.shadow_offset=Vector2(0,1 if pressed else 4)
	b.content_margin_left=16
	b.content_margin_right=16
	b.content_margin_top=11 if pressed else 7
	b.content_margin_bottom=7 if pressed else 11
	return b

func _button(txt:String,parent:Node,callback:Callable,primary:=false)->Button:
	var b:=super._button(txt,parent,callback,primary)
	if screen=="active": return b
	b.custom_minimum_size.y=88
	var tone:=SUNSET if primary else PLANK
	var edge:=SUNSET_EDGE if primary else PLANK_EDGE
	b.add_theme_stylebox_override("normal",plank(tone,edge))
	b.add_theme_stylebox_override("hover",plank(tone.lightened(.06),edge))
	b.add_theme_stylebox_override("pressed",plank(tone.darkened(.08),edge,true))
	b.add_theme_stylebox_override("disabled",plank(Color("6d5a4b"),Color("4c3d32")))
	b.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	b.add_theme_font_override("font",face)
	b.add_theme_color_override("font_color",Color("fff6e2"))
	b.add_theme_color_override("font_outline_color",edge.darkened(.35))
	b.add_theme_constant_override("outline_size",6)
	b.draw.connect(grain.bind(b))
	b.button_down.connect(func(): squash(b,.94))
	b.button_up.connect(func(): squash(b,1.0))
	return b

# Catch the sun along the bevel and run the grain around a knot near the end.
# Draw on the actual button so there is no second touch surface.
static func grain(b:Button):
	var w:=b.size.x
	var h:=b.size.y
	if w<125 or h<60: return
	var top:=10. if b.is_pressed() else 7.
	b.draw_line(Vector2(21,top),Vector2(w-21,top),Color("fff1b969"),3,true)
	for k in 2:
		var y:=h-16.-k*6
		var stroke:=PackedVector2Array()
		for i in 33:
			var x:=lerpf(23.,w-23.,i/32.)
			var bend:=maxf(0.,1.-absf(x-w+52.)/29.)
			stroke.append(Vector2(x,y+sin(x*.036+k)*1.9-bend*bend*k*6))
		b.draw_polyline(stroke,Color("4d240f36"),2,true)
	if w>200:
		b.draw_set_transform(Vector2(w-52,h-22),-.04,Vector2(1.,.36))
		b.draw_circle(Vector2.ZERO,10,Color("55221754"),true,-1,true)
		b.draw_set_transform(Vector2.ZERO)

func squash(c:Control,to:float):
	if not is_instance_valid(c) or not c.is_inside_tree(): return
	c.pivot_offset=c.size*.5
	c.create_tween().tween_property(c,"scale",Vector2.ONE*to,.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func pop_in(c:Control,delay:float):
	# Scale only: the button is in place and can be pressed at once.
	c.scale=Vector2(.86,.86)
	c.resized.connect(func(): c.pivot_offset=c.size*.5)
	var t:=c.create_tween()
	t.tween_interval(delay)
	t.tween_property(c,"scale",Vector2.ONE,.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func sticker(tex:Texture2D,size_:float)->TextureRect:
	var r:=TextureRect.new()
	r.texture=tex
	r.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.custom_minimum_size=Vector2(size_,size_)
	r.size=Vector2(size_,size_)
	r.pivot_offset=Vector2(size_,size_)*.5
	r.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return r

func _rebuild()->void:
	if local_page=="jobs":
		_clear()
		preload("res://game/ui/trail.gd").new().build(self)
		return
	if screen=="title" and local_page=="":
		_clear()
		front()
		return
	if local_page=="crazy":
		_clear()
		if ResourceLoader.exists("res://game/ui/crazy.gd"): load("res://game/ui/crazy.gd").new().build(self)
		else: crazy()
		return
	if local_page=="dogs":
		_clear()
		kennel()
		return
	if local_page=="" and screen=="summary":
		_clear()
		homecoming()
		return
	if local_page=="" and screen in ["paused","results"]:
		_clear()
		intermission()
		return
	super._rebuild()
	trim()


# Sliders and switches from the base pages, in the same warm set.
func trim():
	if screen=="active": return
	for s in root.find_children("*","HSlider",true,false):
		s.custom_minimum_size.y=88
		var rail:=StyleBoxFlat.new()
		rail.bg_color=Color("3a2012")
		rail.set_corner_radius_all(9)
		rail.content_margin_top=8
		rail.content_margin_bottom=8
		var full:=rail.duplicate()
		full.bg_color=SUNSET
		s.add_theme_stylebox_override("slider",rail)
		s.add_theme_stylebox_override("grabber_area",full)
		s.add_theme_stylebox_override("grabber_area_highlight",full)
		for key in ["grabber","grabber_highlight"]: s.add_theme_icon_override(key,small_paw())
	for b in root.find_children("*","Button",true,false):
		if b is OptionButton or b is CheckButton:
			b.custom_minimum_size.y=88
			b.add_theme_font_override("font",face)
			b.add_theme_color_override("font_color",Color("fff6e2"))
			if b is OptionButton:
				b.add_theme_stylebox_override("normal",plank(PLANK,PLANK_EDGE))
				b.add_theme_stylebox_override("hover",plank(PLANK,PLANK_EDGE))
				b.add_theme_stylebox_override("pressed",plank(PLANK,PLANK_EDGE,true))

static var little:ImageTexture
static func small_paw()->ImageTexture:
	if little==null:
		var image:=Image.new()
		if image.load_svg_from_string("<svg xmlns='http://www.w3.org/2000/svg' width='38' height='38' viewBox='0 0 64 64'><g fill='#fff1c9' stroke='#8a4a1c' stroke-width='5'>"+PAW_PATH+"</g></svg>",1.0)!=OK: return null
		little=ImageTexture.create_from_image(image)
	return little

func front():
	var side:=Control.new()
	root.add_child(side)
	side.mouse_filter=Control.MOUSE_FILTER_IGNORE
	side.anchor_left=.045
	side.anchor_right=.47
	side.anchor_top=.05
	side.anchor_bottom=.95
	var v:=_column(side)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.mouse_filter=Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation",12)
	var sign_:=HBoxContainer.new()
	sign_.add_theme_constant_override("separation",10)
	sign_.mouse_filter=Control.MOUSE_FILTER_IGNORE
	v.add_child(sign_)
	var logo:=_label("FIELDS",92)
	logo.autowrap_mode=TextServer.AUTOWRAP_OFF
	logo.add_theme_color_override("font_color",Color("fff3cf"))
	logo.add_theme_constant_override("outline_size",26)
	logo.add_theme_color_override("font_shadow_color",SUNSET_EDGE)
	logo.add_theme_constant_override("shadow_offset_y",7)
	logo.add_theme_constant_override("shadow_offset_x",0)
	logo.add_theme_constant_override("shadow_outline_size",26)
	logo.add_theme_constant_override("line_spacing",0)
	sign_.add_child(logo)
	var print_:=sticker(paw(SUNSET),84)
	print_.rotation=.28
	print_.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	sign_.add_child(print_)
	var beat:=print_.create_tween().set_loops()
	beat.tween_property(print_,"rotation",.12,1.1).set_trans(Tween.TRANS_SINE)
	beat.tween_property(print_,"rotation",.34,1.1).set_trans(Tween.TRANS_SINE)
	var play:=_button("Play / Continue",v,func(): _send("play"),true)
	play.custom_minimum_size=Vector2(320,88)
	play.add_theme_font_size_override("font_size",32)
	play.icon=paw(Color("fff1c9"),SUNSET_EDGE)
	play.expand_icon=true
	play.add_theme_constant_override("icon_max_width",46)
	var row:=0
	var rows:=[["Choose a job","jobs"],["Crazy Fields","crazy"],["Dogs","dogs"],["Settings","settings"]]
	var small:HBoxContainer
	# A trial sits on the shared preview only. Two buttons pair up to make room.
	if OS.has_feature("preview"):
		var try_:=_button("New! Breakaway",v,func(): _send("select_crazy","the_breakaway"),true)
		try_.custom_minimum_size=Vector2(300,88)
		try_.add_theme_font_size_override("font_size",26)
	for item in rows:
		if item[1]=="jobs" and OS.has_feature("preview"): small=pair(v)
		# The last two share a line, so the menu is no taller than before.
		if item[1]=="dogs": small=pair(v)
		var b:=_button(item[0],small if small else v,func(): _go(item[1]))
		b.custom_minimum_size=Vector2(140 if small else 300,88)
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		if item[1]=="crazy":
			b.icon=lock() if not crazy_open() else picture(FLAG)
			b.expand_icon=true
			b.add_theme_constant_override("icon_max_width",40)
		b.add_theme_font_size_override("font_size",24)
		pop_in(b,.08+.06*row)
		row+=1
	pop_in(play,0)
	trail()

const FLAG:="<path d='M20 58V8' stroke='#6a3a1c' stroke-width='7' stroke-linecap='round'/><path d='M22 8L54 20 22 33Z' fill='#ffdf8a' stroke='#6a3a1c' stroke-width='4' stroke-linejoin='round'/><ellipse cx='26' cy='58' rx='18' ry='5' fill='#6a3a1c'/>"
static func lock()->ImageTexture:
	return picture("<path d='M18 34V22A14 14 0 0 1 46 22V34' fill='none' stroke='#ffe6b7' stroke-width='8'/><rect x='9' y='26' width='46' height='31' rx='6' fill='#ffe6b7'/>")

func crazy_open()->bool:
	var list:Array=snapshot.get("crazy",[])
	return list.any(func(hole): return hole.unlocked)

# The plain Crazy Fields page. game/ui/crazy.gd replaces it once painted.
func crazy():
	var p:=_panel(root,Vector4(.04,.05,.52,.95),Vector4.ZERO)
	var v:=_column(p)
	v.add_theme_constant_override("separation",8)
	caption(v,"Crazy Fields",44)
	var open:=crazy_open()
	caption(v,"Silly shapes, daft jumps, same sheep." if open else "Finish the first three jobs to open Mud Slide.",20)
	var row:HBoxContainer
	for job in snapshot.get("crazy",[]):
		if (int(job.order)-1)%2==0: row=pair(v)
		var status:=("Coming soon" if not job.built else "Locked" if not job.unlocked else "%d/3 stars"%job.stars if job.completed else "Play")
		var b:=_button("%d  %s\n%s" % [job.order,job.title,status],row,func(): _send("select_crazy",job.id),job.unlocked and not job.completed)
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y=112
		b.add_theme_font_size_override("font_size",20)
		b.disabled=not job.unlocked or not job.built
	var gap:=Control.new()
	gap.size_flags_vertical=Control.SIZE_EXPAND_FILL
	gap.mouse_filter=Control.MOUSE_FILTER_IGNORE
	v.add_child(gap)
	_button("Back",v,func(): _go(""))

# Paw prints cross the grass, one step at a time.
func trail():
	for i in 7:
		var step:=sticker(paw(Color("fff1c9"),Color("8a5a2c")),30)
		root.add_child(step)
		step.anchor_left=.50+.065*i
		step.anchor_right=step.anchor_left
		step.anchor_top=.945 if i%2 else .90
		step.anchor_bottom=step.anchor_top
		step.offset_right=30
		step.offset_bottom=30
		step.rotation=PI*.5
		step.modulate.a=0
		var t:=step.create_tween().set_loops()
		t.tween_interval(.01+.28*i)
		t.tween_property(step,"modulate:a",.85,.18)
		t.tween_interval(1.6)
		t.tween_property(step,"modulate:a",0.0,.7)
		t.tween_interval(.01+.28*(7-i))

func kennel():
	var Dogs=preload("res://game/core/dogs.gd")
	if viewed=="": viewed=str(snapshot.get("selected_dog","tess"))
	var dog:Dictionary=Dogs.find(viewed)
	var p:=_panel(root,Vector4(.04,.05,.52,.95),Vector4.ZERO)
	var book=preload("res://game/ui/working_dogs.gd")
	p.draw.connect(book.paint.bind(p))
	var v:=_column(p)
	v.add_theme_constant_override("separation",7)
	var names:=HBoxContainer.new()
	names.add_theme_constant_override("separation",8)
	v.add_child(names)
	for d in Dogs.ALL:
		var b:=_button(d.name,names,func(): meet(d.id),d.id==viewed)
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	v.add_child(_label(dog.name,44))
	var what:=_label(dog.title,24)
	what.add_theme_color_override("font_color",SUNSET.lightened(.35))
	v.add_child(what)
	v.add_child(_label(dog.line,19))
	for key in dog.pips:
		var line:=HBoxContainer.new()
		line.add_theme_constant_override("separation",5)
		v.add_child(line)
		var tag:=_label(key,20)
		tag.autowrap_mode=TextServer.AUTOWRAP_OFF
		tag.custom_minimum_size.x=128
		line.add_child(tag)
		for i in 5:
			var pip:=sticker(paw(SUNSET if i<dog.pips[key] else Color("6d4a33")),34)
			line.add_child(pip)
			if i<dog.pips[key]: pop_in(pip,.05*i)
	var gap:=Control.new()
	gap.size_flags_vertical=Control.SIZE_EXPAND_FILL
	gap.mouse_filter=Control.MOUSE_FILTER_IGNORE
	v.add_child(gap)
	_button("Select "+dog.name,v,func():
		_send("dog",dog.id)
		viewed=""
		_go(""),true)
	_button("Back",v,func():
		_send("dog",kept)
		viewed=""
		_go(""))

# The outgoing page is paint only. Live controls and their rectangles are
# available from the first frame, including when Back is tapped twice quickly.
var previous:Control
var page_tween:Tween

func end_turn():
	if page_tween:
		page_tween.kill()
		page_tween=null
		root.modulate.a=1.
	if is_instance_valid(previous):
		previous.hide()
		previous.queue_free()
		previous=null

func _clear()->void:
	end_turn()
	super._clear()

func lift_page()->Control:
	end_turn()
	var sheet:=Control.new()
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_behavior_recursive=Control.MOUSE_BEHAVIOR_DISABLED
	sheet.focus_behavior_recursive=Control.FOCUS_BEHAVIOR_DISABLED
	add_child(sheet)
	for child in root.get_children():
		child.reparent(sheet,false)
	return sheet

func turn_page(sheet:Control,changing_dog:=false):
	previous=sheet
	page_tween=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not changing_dog:
		root.modulate.a=0.
		page_tween.tween_property(root,"modulate:a",1.,.22)
		page_tween.parallel()
	page_tween.tween_property(sheet,"modulate:a",0.,.16)
	page_tween.tween_callback(sheet.queue_free)

var kept:="tess"
func _go(page:String)->void:
	if page=="dogs": kept=str(snapshot.get("selected_dog","tess"))
	var sheet:=lift_page() if screen=="title" and page!=local_page else null
	super._go(page)
	if sheet: turn_page(sheet)

func meet(id:String):
	if id==viewed: return
	var sheet:=lift_page()
	viewed=id
	_send("dog",id)
	_rebuild()
	turn_page(sheet,true)

# Leave the field visible. Both screens keep their buttons in reach without
# scrolling, including the extra practice and timer options on a replay.
func sign_column()->VBoxContainer:
	var side:=CenterContainer.new()
	root.add_child(side)
	side.anchor_left=.055
	side.anchor_right=.43 if screen=="paused" else .49
	side.anchor_bottom=1.0
	side.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var v:=_column(side)
	v.custom_minimum_size.x=454 if screen=="paused" else 530
	v.add_theme_constant_override("separation",10)
	return v

func caption(parent:Node,txt:String,points:int)->Label:
	var l:=_label(txt,points)
	l.autowrap_mode=TextServer.AUTOWRAP_OFF
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("outline_size",maxi(8,points/3))
	parent.add_child(l)
	return l

func choice(parent:Control,txt:String,callback:Callable,primary:=false)->Button:
	var b:=_button(txt,parent,callback,primary)
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y=90 if primary else 88
	b.add_theme_font_size_override("font_size",30 if primary else 24)
	if primary:
		b.icon=picture("<path d='M18 10L50 32 18 54Z' fill='#fff4ce' stroke='#9c4213' stroke-width='5' stroke-linejoin='round'/>")
		b.expand_icon=true
		b.add_theme_constant_override("icon_max_width",52)
		pop_in(b,0)
	return b

func pair(v:Control)->HBoxContainer:
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",12)
	v.add_child(row)
	return row

static func medal()->Texture2D:
	return picture("<path d='M32 5L41 21 59 25 46 39 49 58 32 49 15 58 18 39 5 25 23 21Z' fill='#ffb123' stroke='#673112' stroke-width='6' stroke-linejoin='round'/><path d='M32 6L41 22 58 25 45 38 48 56 32 48 16 56 19 38 6 25 23 22Z' fill='#ffcb32' stroke='#fff1ab' stroke-width='2' stroke-linejoin='round'/><path d='M32 7L32 33 8 26 24 23Z' fill='#fff599'/><path d='M32 33L45 38 48 55 32 47 17 55Z' fill='#f69218'/>")

func awards(v:Control,earned:int):
	var row:=pair(v)
	row.alignment=BoxContainer.ALIGNMENT_CENTER
	for i in earned:
		var star:=sticker(medal(),122 if i==1 else 104)
		star.name="EarnedStar"+str(i)
		star.size_flags_vertical=Control.SIZE_SHRINK_END
		row.add_child(star)
		star.rotation=(i-(earned-1)*.5)*.16
		star.scale=Vector2.ZERO
		var t:=star.create_tween()
		t.tween_interval(.12+.26*i)
		t.tween_property(star,"scale",Vector2(1.2,1.2),.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		t.tween_property(star,"scale",Vector2(1.12,.84),.07)
		t.tween_property(star,"scale",Vector2.ONE,.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func intermission():
	var v:=sign_column()
	var practice:bool=bool(snapshot.get("can_practice",false)) and not snapshot.get("practice",false)
	if screen=="paused":
		caption(v,"Paused",62)
		caption(v,snapshot.get("title",""),28)
		choice(v,"Resume",func(): _send("resume"),true)
		choice(v,"Settings",func(): _go("settings"))
		choice(v,"Restart practice" if snapshot.get("practice",false) else "Retry job",func(): _go("confirm_retry"))
		if practice: choice(v,"Practice this job",func(): _go("confirm_practice"))
		choice(v,"Main menu",func(): _go("confirm_title"))
		return
	var earned:=clampi(snapshot.get("stars",0),0,3)
	var best:=earned
	var done:=0
	var jobs:Array=snapshot.get("jobs",[])
	for j in jobs:
		if j.get("completed",false): done+=1
		if j.id==snapshot.get("job_id",""): best=maxi(best,j.stars)
	var silly:=false
	var following:=false
	for j in snapshot.get("crazy",[]):
		if j.id!="" and j.id==snapshot.get("job_id",""):
			silly=true
			best=maxi(best,j.stars)
		elif silly and j.built: following=true
	v.add_theme_constant_override("separation",6)
	caption(v,"Job complete",52)
	awards(v,earned)
	var line:="%s   •   %d sheep" % [snapshot.get("title",""),snapshot.get("total",0)]
	caption(v,line,26)
	var trial:Array=snapshot.get("trial",[])
	var score:="Best: %d / 3 stars" % best
	if done>0 and not silly: score+="   •   %d / %d jobs" % [done,jobs.size()]
	if not trial.is_empty(): score="Stopped %d of %d bolters" % trial
	var timed:=bool(snapshot.get("settings",{}).get("timer",false)) or not trial.is_empty()
	if timed:
		var elapsed:=int(snapshot.get("seconds",0))
		score+="   •   Time: %d:%02d" % [elapsed/60,elapsed%60]
	var stats:=caption(v,score,21 if timed else 24)
	var wood:=_box_color(Color("4a2717eb"))
	stats.add_theme_stylebox_override("normal",wood)
	var praise:String="Well done, "+preload("res://game/core/dogs.gd").find(snapshot.get("selected_dog","tess")).name+"!"
	praise=praise+" "+pace_note(earned) if earned>=3 else pace_note(earned)
	if earned>=3 and snapshot.get("job_id","")=="orchard_rows": praise="The Humps is open! Find it in Crazy Fields."
	elif earned>0 and snapshot.get("job_id","")=="meadow_gate": praise="Mud Slide is open! Find it in Crazy Fields."
	caption(v,praise,26)
	# Campaign jobs with bolters still need Next job.
	var standalone:bool=snapshot.get("job_id","")=="the_breakaway"
	if standalone: choice(v,"Another go!",func(): _send("retry"),true)
	elif following or (not silly and (jobs.is_empty() or snapshot.get("job_id","")!=jobs.back().id)):
		choice(v,"Next job",func(): _send("next"),true)
	var row:=pair(v)
	if not standalone: choice(row,"Retry",func(): _send("retry"))
	if practice: choice(row,"Practice this job",func(): _send("practice"))
	row=pair(v)
	if silly: choice(row,"Crazy Fields",func(): _go("crazy"))
	else: choice(row,"Job map",func(): _go("jobs"))
	choice(row,"Main menu",func(): _send("title"))

func homecoming():
	var v:=sign_column()
	var jobs:Array=snapshot.get("jobs",[])
	var done:=0
	var total:=0
	var farms:={}
	for j in jobs:
		if j.completed:
			done+=1
			total+=j.stars
			farms[j.farm]=true
	var earned:=clampi(snapshot.get("stars",0),0,3)
	caption(v,"All home",62)
	caption(v,"That’ll do, Tess.",32)
	awards(v,earned)
	var line:=str(snapshot.get("title",""))
	if snapshot.get("settings",{}).get("timer",false):
		var elapsed:=int(snapshot.get("seconds",0))
		line+="   •   Time: %d:%02d" % [elapsed/60,elapsed%60]
	caption(v,line,24)
	if done>0:
		var score:=caption(v,"%d farms   •   %d jobs   •   %d / %d stars" % [farms.size(),done,total,jobs.size()*3],25)
		score.add_theme_stylebox_override("normal",_box_color(Color("4a2717eb")))
	choice(v,"Job map",func(): _go("jobs"),true)
	var row:=pair(v)
	choice(row,"Retry",func(): _send("retry"))
	if snapshot.get("can_practice",false): choice(row,"Practice this job",func(): _send("practice"))
	choice(v,"Main menu",func(): _send("title"))

var count_pop:Tween
func cheer():
	if not is_instance_valid(count_label): return
	if count_pop: count_pop.kill()
	# Keep both horizontal edges inside the space reserved by the HBox.
	count_label.pivot_offset=count_label.size*.5
	count_pop=count_label.create_tween()
	count_pop.tween_property(count_label,"scale:y",1.15,.075)
	count_pop.parallel().tween_property(count_label,"self_modulate",Color(1.,1.18,1.48),.075)
	count_pop.tween_property(count_label,"scale:y",1.,.21).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	count_pop.parallel().tween_property(count_label,"self_modulate",Color.WHITE,.21)

# A cheer across the middle of the field when a run of sheep goes in.
var praise_label:Label
var praise_move:Tween
func praise(words:String,size_:float):
	if str(snapshot.get("screen",""))!="active": return
	if not is_instance_valid(root): return
	if not is_instance_valid(praise_label) or not praise_label.is_inside_tree():
		praise_label=_label("",40)
		praise_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
		praise_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		praise_label.autowrap_mode=TextServer.AUTOWRAP_OFF
		praise_label.add_theme_font_override("font",face)
		praise_label.add_theme_color_override("font_color",GOLD)
		praise_label.add_theme_color_override("font_outline_color",BARK_BROWN)
		praise_label.add_theme_constant_override("outline_size",14)
		root.add_child(praise_label)
	if praise_move: praise_move.kill()
	praise_label.text=words
	praise_label.add_theme_font_size_override("font_size",int(lerpf(34,54,size_)))
	praise_label.reset_size()
	var spot:=Vector2((root.size.x-praise_label.size.x)*.5,root.size.y*.21)
	praise_label.position=spot
	praise_label.pivot_offset=praise_label.size*.5
	praise_label.scale=Vector2.ONE*.6
	praise_label.modulate.a=1
	praise_move=praise_label.create_tween()
	praise_move.tween_property(praise_label,"scale",Vector2.ONE,.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	praise_move.tween_interval(.75)
	praise_move.tween_property(praise_label,"modulate:a",0.0,.35)
	praise_move.parallel().tween_property(praise_label,"position:y",spot.y-26,.35)
