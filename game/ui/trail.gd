extends Control
## Painted chapter selector. The route and the buttons share the same
## centres on any aspect ratio. Only the three jobs at one stop are shown.
const HEIGHTS:=[.41,.265,.41,.265,.41,.265,.41]
const MARKS:=[
	# Offham • barn
	"<path d='M9 29L32 10 55 29V53H9Z' fill='#d96336'/><path d='M5 30L15 16 32 8 49 16 59 30' fill='none' stroke-width='6'/><path d='M21 53V33H43V53M21 33L43 53M43 33L21 53' stroke='#fff1ca' fill='#8e3924'/><circle cx='32' cy='21' r='5' fill='#fff1ca'/>",
	# Mereworth • oxeye daisy
	"<path d='M32 29V56Q18 57 11 44Q25 39 32 52Q37 37 53 38Q48 56 32 55' fill='#619451'/><path d='M22 17C17 1 43 1 39 17C55 8 60 32 44 31C56 45 33 51 31 37C27 53 6 40 18 30C2 30 9 10 22 17Z' fill='#fff7e2'/><circle cx='31' cy='25' r='9' fill='#ffbc2d'/>",
	# Faversham • apple
	"<path d='M32 23Q29 2 50 7Q48 22 32 18M32 23L26 7' fill='#679b41'/><path d='M32 22C1 7 6 54 25 55L32 53 39 55C56 55 66 8 32 22Z' fill='#e94b35'/><path d='M18 35Q18 27 24 28' fill='none' stroke='#fffac4' stroke-width='4'/>",
	# Weald • stream
	"<path d='M4 35L20 12 33 29 44 16 60 35' fill='#78933a'/><path d='M28 34Q8 38 32 42T12 55H51Q62 44 39 41T37 34' fill='#60bed5'/><path d='M29 48L42 49' stroke='#fff4bc'/>",
	# North Downs • chalk escarpment
	"<path d='M6 48L15 27 54 17 58 48Z' fill='#fff4db'/><path d='M7 35Q12 10 34 15Q52 10 56 20Q27 21 7 35Z' fill='#84aa42'/><path d='M25 47L29 32M37 46L41 28M48 46L50 35M6 51H57' stroke='#a6734b'/>",
	# Estate • oak
	"<path d='M28 28L24 55H41L35 25' fill='#b56e39'/><path d='M16 40C1 42 1 20 13 21C9 12 21 6 25 12C29 1 47 7 45 16C58 12 64 36 50 38Q42 47 32 35Q21 46 16 40Z' fill='#679442'/><path d='M15 27Q17 17 27 21Q30 12 36 15' fill='none' stroke='#bcd75a' stroke-width='5'/>",
	# Romney • reeds
	"<path d='M8 49Q32 41 56 49L52 55H11Z' fill='#6dbece'/><path d='M28 49Q23 19 10 23Q18 47 28 49L23 10M32 48Q40 20 55 22L37 49L41 10' fill='#83ac40'/><path d='M23 20L22 9M40 23L42 10' stroke-width='8' stroke='#a65321'/>"
]
var hud
var farms:Array=[]
var selected:=0
var next:=-1
var markers:Array[Button]=[]
var jobs_row:HBoxContainer
var title:Label
var arrows:Array[Button]=[]
var start:=Vector2.ZERO

func centre(i:int)->Vector2:
	return Vector2(size.x*(.095+i*.81/6),size.y*HEIGHTS[i])

func layout():
	for i in markers.size():
		markers[i].position=centre(i)-markers[i].size*.5
	queue_redraw()

func build(ui):
	hud=ui
	ui.root.add_child(self)
	# Leave the working dog in the live scene beside the painted route.
	anchor_right=.545
	anchor_bottom=1.0
	var done:=0
	for j in ui.snapshot.get("jobs",[]):
		if farms.is_empty() or farms.back()[0].farm!=j.farm: farms.append([])
		if j.completed: done+=1
		elif j.unlocked and next<0:
			next=j.order
			selected=farms.size()-1
		farms.back().append(j)
	var heading=ui.caption(self,"Choose a job",36)
	heading.anchor_left=.055
	heading.anchor_top=.035
	var back=ui.choice(ui.root,"Back",func(): hud._go(""))
	back.anchor_left=.945
	back.anchor_top=.045
	back.grow_horizontal=Control.GROW_DIRECTION_BEGIN
	back.custom_minimum_size.x=168
	var progress=ui.caption(self,"%d / %d jobs complete" % [done,ui.snapshot.jobs.size()],20)
	progress.anchor_left=.76
	progress.anchor_top=.052
	progress.grow_horizontal=Control.GROW_DIRECTION_BOTH
	if farms.is_empty(): return
	for i in farms.size():
		var marker:=Button.new()
		marker.flat=true
		marker.custom_minimum_size=Vector2(90,90)
		marker.size=marker.custom_minimum_size
		marker.accessibility_name=farms[i][0].farm
		marker.pressed.connect(func(): choose(i))
		markers.append(marker)
		add_child(marker)
		var art=hud.sticker(hud.picture("<g stroke='#65331e' stroke-width='3' stroke-linejoin='round' stroke-linecap='round'>"+MARKS[i]+"</g>"),62)
		marker.add_child(art)
		art.position=Vector2(14,12)
		for state in ["normal","hover","pressed","focus","disabled","hover_pressed"]:
			marker.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		for j in farms[i]:
			if j.order==next:
				var tag=hud.caption(marker,"Next",23)
				tag.anchor_left=.5
				tag.anchor_top=-.29
				tag.grow_horizontal=Control.GROW_DIRECTION_BOTH
				tag.add_theme_color_override("font_color",Color("ffdf73"))
	title=hud.caption(self,"",25)
	title.anchor_left=.50
	title.anchor_top=.571
	title.grow_horizontal=Control.GROW_DIRECTION_BOTH
	for i in 2:
		var b:Button=hud.choice(self,["Up","Down"][i],func(): choose(selected+2*i-1))
		b.anchor_left=.035 if i==0 else .965
		b.grow_horizontal=Control.GROW_DIRECTION_END if i==0 else Control.GROW_DIRECTION_BEGIN
		b.anchor_top=.55
		# Preserve the navigation names and callbacks. The route runs
		# sideways, so paint left and right arrows on the actual signs.
		b.custom_minimum_size.x=92
		b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_font_size_override("font_size",1)
		b.add_theme_constant_override("outline_size",0)
		b.add_theme_constant_override("h_separation",0)
		for state in ["font_color","font_pressed_color","font_hover_color","font_focus_color","font_disabled_color"]:
			b.add_theme_color_override(state,Color.TRANSPARENT)
		b.icon=hud.picture("<path d='M44 9L19 32 44 55' stroke='#ffe5ad' stroke-width='10' stroke-linejoin='round' fill='none'/>" if i==0 else "<path d='M20 9L45 32 20 55' stroke='#ffe5ad' stroke-width='10' stroke-linejoin='round' fill='none'/>")
		b.expand_icon=true
		b.add_theme_constant_override("icon_max_width",60)
		arrows.append(b)
	jobs_row=HBoxContainer.new()
	add_child(jobs_row)
	jobs_row.anchor_left=.028
	jobs_row.anchor_right=.972
	jobs_row.anchor_top=.727
	jobs_row.add_theme_constant_override("separation",8)
	resized.connect(layout)
	layout()
	choose(selected)

func choose(i:int):
	selected=clampi(i,0,farms.size()-1)
	title.text="%02d  /  %s" % [selected+1,farms[selected][0].farm]
	title.reset_size()
	arrows[0].disabled=selected==0
	arrows[1].disabled=selected==farms.size()-1
	for child in jobs_row.get_children():
		jobs_row.remove_child(child)
		child.queue_free()
	for j in farms[selected]:
		var status:="  • Locked" if not j.unlocked else ("  • %d/3 stars"%j.stars if j.completed else "  • Ready")
		var b:Button=hud._button(j.title+status,jobs_row,func(): hud._send("select_job",j.id),j.order==next)
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y=130
		b.disabled=not j.unlocked
		# Keep the accessible button name. Its painted face has two lines.
		b.clip_text=true
		for state in ["font_color","font_pressed_color","font_hover_color","font_focus_color","font_disabled_color","font_outline_color"]:
			b.add_theme_color_override(state,Color.TRANSPARENT)
		var nameplate=hud.caption(b,j.title,21)
		nameplate.anchor_right=1
		nameplate.anchor_top=.115
		nameplate.anchor_bottom=.115
		var fit:=func():
			var full:float=hud.face.get_string_size(j.title,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x
			nameplate.add_theme_font_size_override("font_size",clampi(floori(21*(b.size.x-18)/full),15,21))
			nameplate.offset_left=0
			nameplate.offset_right=0
		b.resized.connect(fit)
		fit.call()
		if j.completed:
			for n in j.stars:
				var star=hud.sticker(hud.medal(),48)
				b.add_child(star)
				star.anchor_left=.5
				star.anchor_top=.49
				star.position.x=b.size.x*.5-24+(n-(j.stars-1)*.5)*50
		else:
			var state=hud.caption(b,"Locked" if not j.unlocked else ("Play next" if j.order==next else "Play"),19)
			state.anchor_top=.52
			state.anchor_left=.55
			state.grow_horizontal=Control.GROW_DIRECTION_BOTH
			var icon=hud.sticker(hud.paw(Color("fff1bf")) if j.unlocked else hud.picture("<path d='M18 34V22A14 14 0 0 1 46 22V34' fill='none' stroke='#ffe6b7' stroke-width='8'/><rect x='9' y='26' width='46' height='31' rx='6' fill='#ffe6b7'/>"),36)
			b.add_child(icon)
			icon.anchor_left=.55
			icon.anchor_top=.52
			icon.offset_left=-state.get_combined_minimum_size().x*.5-46
			icon.offset_right=icon.offset_left+36
	queue_redraw()

func _gui_input(event):
	if event is InputEventScreenTouch:
		if event.pressed: start=event.position
		elif not event.canceled and absf(event.position.x-start.x)>95 and farms.size()>1:
			choose(selected+1 if event.position.x<start.x else selected-1)

func ridge(x:float,layer:int)->float:
	return size.y*(.20+layer*.14+.06*sin(x*8+layer*2)+.018*sin(x*17+layer)+.002*sin(x*108.))

# Translucent strokes run along the fields. All marks have fixed positions
# so the paper stays still while a different farm is selected.
func landscape():
	var w:=size.x
	var h:=size.y
	var dawn:=Color("edb88c")
	var cream:=Color("fff1c1")
	draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(w,0),Vector2(w,h*.41),Vector2(0,h*.41)]),PackedColorArray([dawn,Color("f9dbaa"),cream,cream]))
	var sun:=Vector2(w*.72,h*.17)
	for i in 12: draw_circle(sun,85-i*5,Color("fff5ca18"))
	draw_circle(sun,29,Color("fff8d4"),true,-1,true)
	for j in 30:
		var x:=w*(.15+.66*fposmod(j*.618,1.))
		var y:=h*(.13+.032*sin(j*1.9)+.05*sin(x*.014))
		draw_line(Vector2(x-54,y),Vector2(x+36,y-4),Color("fff1d127"),5+j%6,true)
	for layer in 4:
		var light:=Color(["c7bf94","c0bf72","91ad65","668e51"][layer])
		var shade:=Color(["94a38b","819761","628053","365b48"][layer])
		for i in 15:
			var x:=fposmod(i*.217+layer*.1,1.)
			var top:=Vector2(x*w,ridge(x,layer))
			var r:=(3+2*layer)*(1+.38*sin(i*37.))
			for j in 6:
				var off:=Vector2(sin(j*12.)*r,-r*(.65+.45*cos(j*20.)))
				draw_circle(top+off,r*.82,shade.lerp(light,j*.08),true,-1,true)
		# Draw the sunlit ridge over a deeper green base.
		var strip:=PackedVector2Array()
		var ink:=PackedColorArray()
		for j in 97:
			var x:=j/96.
			strip.append(Vector2(w*x,ridge(x,layer)))
			ink.append(light.lerp(shade,.12+.1*sin(x*19.)))
		strip.append_array(PackedVector2Array([Vector2(w,h),Vector2(0,h)]))
		ink.append_array(PackedColorArray([shade.darkened(.12),shade]))
		draw_polygon(strip,ink)
		for j in 90:
			var x:=fposmod(j*.618,1.)
			var y:=ridge(x,layer)+h*(.01+.14*fposmod(j*.372,1.))
			var length:=minf(7+j%45,w*(1.-x))
			var stroke:=Color("ffec9b25") if j%3 else Color("32583725")
			draw_line(Vector2(w*x,y),Vector2(w*x+length,y+length*.1*sin(8*x+layer)),stroke,1.+j%4,true)
	draw_line(Vector2(w+3,0),Vector2(w+3,h),Color("42250e55"),14)
	draw_line(Vector2(w,0),Vector2(w,h),Color("f5d194"),6)
	draw_dashed_line(Vector2(w-8,0),Vector2(w-8,h),Color("fae7ad96"),2,8)

func _draw():
	if not hud: return
	var w:=size.x
	var h:=size.y
	landscape()
	# A grass and buttercup border, drawn once when the chapter changes.
	for k in 49:
		var base:=Vector2(w*(k+.5)/49,h)
		var tip:=base+Vector2(9*sin(k*7.0),-12-24*absf(sin(k*2.7)))
		draw_line(base,tip,Color("84a347"),4,true)
		draw_line(base,base+Vector2(-7,-22),Color("94b551"),4,true)
		if k%3==0:
			for n in 5: draw_circle(tip+Vector2.UP.rotated(n*TAU/5)*5,4,Color("fff0ba"),true,-1,true)
			draw_circle(tip,4,Color("ffad21"),true,-1,true)
	for i in range(1,markers.size()):
		var from:=centre(i-1)
		var to:=centre(i)
		var lane:=PackedVector2Array()
		for k in 21:
			var t:=k*.05
			lane.append(Vector2(lerpf(from.x,to.x,t),lerpf(from.y,to.y,smoothstep(0,1,t))))
		draw_polyline(lane,Color("847337"),35,true)
		draw_polyline(lane,Color("ffe5a0"),30,true)
		var steps:=[8,12] if from.distance_to(to)<220 else [7,10,13]
		for k in steps:
			draw_set_transform(lane[k],(lane[k+1]-lane[k]).angle()+PI/2)
			draw_texture_rect(hud.paw(Color("955128")),Rect2(-9,-9,18,18),false)
		draw_set_transform(Vector2.ZERO)
	for i in markers.size():
		var p:=centre(i)
		draw_circle(p+Vector2(0,4),47,Color("5d351d"),true,-1,true)
		draw_circle(p,45,Color("ff8b21") if i==selected else Color("89562d"),true,-1,true)
		draw_circle(p,40,Color("ffedb7"),true,-1,true)
		for n in farms[i].size():
			var j=farms[i][n]
			var spot:=p+Vector2((n-1)*21,40-abs(n-1)*4)
			draw_circle(spot,10,Color("63361e"),true,-1,true)
			if j.completed: draw_texture_rect(hud.medal(),Rect2(spot-Vector2.ONE*9,Vector2.ONE*18),false)
			elif j.unlocked: draw_circle(spot,6,Color("ffca4f"),true,-1,true)
