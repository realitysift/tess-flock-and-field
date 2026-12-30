extends CanvasLayer
## Presentation only. All simulation, progression and settings persistence are lead-owned.
signal command(name: String, value: Variant)
signal slide(id: int, relative: Vector2, down: bool)

const CREAM := Color("#fff7e5")
const MOSS := Color("#365a40")
const INK := Color("#152c22")
const GOLD := Color("#ffda82")
const ACTION_IDLE := Color("#263d35")
const ACTION_HELD := Color("#415a32")
var snapshot: Dictionary = {}
var screen := ""
var local_page := ""
var root: Control
var body: Control
var objective: Label
var count_label: Label
var pace_bar: ProgressBar
var pace_label: Label
var hint: Label
var hint_row: HBoxContainer
var timer_label: Label
var bark: Button
var nip: Button
var nip_disabled_label := "Nip • wait"
var held := {"sprint": false, "crouch": false}
var action_buttons: Dictionary = {}
var action_touches: Dictionary = {}
# Thumbs that landed on a button that is waiting or already pressed.
var resting: Dictionary = {}
var glyph_textures: Dictionary = {}

func _ready() -> void:
	layer = 10
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	present({"screen":"title"})

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_release_held()

func _release_held() -> void:
	for key in action_touches.values():
		_set_action_visual(key,false)
	action_touches.clear()
	resting.clear()
	for key in held:
		if held[key]:
			held[key] = false
			_set_action_visual(key,false)
			command.emit(key, false)


## Only consumes touches that START on the four action controls. Joystick and
## camera remain lead-owned; their pointer IDs are never captured here.
func _set_action_visual(key:String, active:bool) -> void:
	if action_buttons.has(key):
		var b: Button = action_buttons[key]
		b.add_theme_stylebox_override("normal", _action_style(active, b.icon != null))
		b.add_theme_color_override("font_color", GOLD if active else CREAM)
		b.add_theme_color_override("font_hover_color", GOLD if active else CREAM)
		_update_action_glyph(b,active)

# Native Button icons share the text layout, pointer target and focus.
# Keep the longest dynamic label fully visible, including the waiting state.
func _add_action_glyph(b: Button, key: String) -> void:
	if not glyph_textures.has(key):
		var paths := {
			"sprint":"M3 4 L9 8 L3 12 M9 4 L15 8 L9 12",
			"crouch":"M2 8 H5 M11 8 H14 M8 2 V5 M8 11 V14 M5 5 H11 V11 H5 Z",
			"bark":"M2 6 H5 L9 3 V13 L5 10 H2 Z M11 5 Q15 8 11 11",
			"nip":"M2 4 L7 8 L2 12 M14 4 L9 8 L14 12",
			"pause":"M5 3 V13 M11 3 V13",
			"recenter":"M3 6 V3 H6 M10 3 H13 V6 M13 10 V13 H10 M6 13 H3 V10 M8 7 V9"
		}
		if not paths.has(key): return
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 16 16"><path d="%s" fill="none" stroke="white" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/></svg>' % paths[key]
		var image := Image.new()
		if image.load_svg_from_string(svg,2.0) != OK: return
		glyph_textures[key] = ImageTexture.create_from_image(image)
	b.icon = glyph_textures[key]
	b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.expand_icon = false
	b.add_theme_constant_override("icon_max_width",20)
	b.add_theme_constant_override("h_separation",6)
	b.add_theme_font_size_override("font_size",17)
	for state in ["normal","hover","pressed","disabled"]:
		var style := b.get_theme_stylebox(state).duplicate() as StyleBoxFlat
		if style != null:
			style.content_margin_left = 8
			style.content_margin_right = 8
			b.add_theme_stylebox_override(state,style)
	# Reserve space for the longest label so eligibility cannot move the thumb target.
	var longest := nip_disabled_label if key == "nip" else b.text
	var text_width := b.get_theme_font("font").get_string_size(longest,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
	b.custom_minimum_size.x = maxf(b.custom_minimum_size.x,ceilf(text_width + 20.0 + 6.0 + 16.0))
	if b.get_parent() is GridContainer:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_color_override("icon_pressed_color",GOLD)
	b.add_theme_color_override("icon_disabled_color",Color("#819087"))
	_update_action_glyph(b,false)

func _update_action_glyph(b: Button, active: bool) -> void:
	if b.icon != null:
		var tint := Color("#819087") if b.disabled else (GOLD if active else Color("#b9db85"))
		b.add_theme_color_override("icon_normal_color",tint)
		b.add_theme_color_override("icon_hover_color",tint)

func _input(event: InputEvent) -> void:
	if screen != "active":
		return
	if event is InputEventScreenTouch:
		var index: int = event.index
		if not event.pressed or event.canceled:
			slide.emit(index, Vector2.ZERO, false)
			resting.erase(index)
			if action_touches.has(index):
				var key: String = action_touches[index]
				action_touches.erase(index)
				_set_action_visual(key,false)
				if held.has(key) and held[key]:
					held[key] = false
					_send(key,false)
				get_viewport().set_input_as_handled()
			return
		# Duplicate/reordered down for an owned ID must never replace its original action.
		if action_touches.has(index):
			get_viewport().set_input_as_handled()
			return
		for key in action_buttons:
			var b: Button = action_buttons[key]
			if b.get_global_rect().has_point(event.position):
				get_viewport().set_input_as_handled()
				if b.disabled or action_touches.values().has(key):
					resting[index] = true
					return
				action_touches[index] = key
				_set_action_visual(key,true)
				if held.has(key):
					held[key] = true
				_send(key,true)
				return
	elif event is InputEventScreenDrag and (action_touches.has(event.index) or resting.has(event.index)):
		slide.emit(event.index, event.relative, true)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
		# Avoid duplicate synthetic mouse edges when a physical touch was handled.
		for b in action_buttons.values():
			if b.get_global_rect().has_point(event.position) or not action_touches.is_empty():
				get_viewport().set_input_as_handled()
				return

func _send(name: String, value: Variant = true) -> void:
	command.emit(name, value)

func _label(txt: String, size: int = 18) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", CREAM)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _box_color(color: Color, radius: int = 12) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = color
	b.set_corner_radius_all(radius)
	# Explicit content margins keep existing compact-screen hit geometry unchanged.
	b.set_border_width_all(2)
	b.border_color = Color(0.67,0.75,0.57,0.28)
	b.shadow_color = Color(0.02,0.06,0.04,0.42)
	b.shadow_size = 3
	b.shadow_offset = Vector2(0,2)
	b.content_margin_left = 14
	b.content_margin_right = 14
	b.content_margin_top = 8
	b.content_margin_bottom = 8
	return b

func _action_style(active: bool, glyph := false) -> StyleBoxFlat:
	var style := _box_color(ACTION_HELD if active else ACTION_IDLE, 16)
	style.border_color = GOLD if active else Color("#77917d")
	if glyph:
		style.content_margin_left = 8
		style.content_margin_right = 8
	return style

func _button(txt: String, parent: Node, callback: Callable, primary := false) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(112, 56)
	b.add_theme_font_size_override("font_size", 19)
	b.add_theme_color_override("font_color", CREAM)
	var face := _box_color(MOSS if primary else ACTION_IDLE)
	if primary:
		face.border_color = GOLD
	b.add_theme_stylebox_override("normal", face)
	b.add_theme_stylebox_override("hover", _action_style(false))
	b.add_theme_stylebox_override("pressed", _action_style(true))
	b.add_theme_stylebox_override("disabled", _box_color(Color("#26322b")))
	b.add_theme_color_override("font_pressed_color", GOLD)
	b.add_theme_color_override("font_hover_color", CREAM)
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(b)
	b.pressed.connect(callback)
	return b

func _panel(parent: Control, a: Vector4, offsets: Vector4) -> PanelContainer:
	var p := PanelContainer.new()
	parent.add_child(p)
	p.anchor_left = a.x
	p.anchor_top = a.y
	p.anchor_right = a.z
	p.anchor_bottom = a.w
	p.offset_left = offsets.x
	p.offset_top = offsets.y
	p.offset_right = offsets.z
	p.offset_bottom = offsets.w
	p.add_theme_stylebox_override("panel", _box_color(Color(0.07,0.15,0.11,0.9)))
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	return p

func _column(parent: Node) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	parent.add_child(v)
	return v

func _clear() -> void:
	_release_held()
	action_buttons.clear()
	for child in root.get_children():
		root.remove_child(child)
		child.queue_free()
	objective = null
	count_label = null
	pace_bar = null
	pace_label = null
	hint = null
	hint_row = null
	timer_label = null
	bark = null
	nip = null

func present(data: Dictionary) -> void:
	snapshot = data.duplicate(true)
	if not is_instance_valid(root):
		return
	var new_screen := str(data.get("screen", "title"))
	if new_screen != screen:
		screen = new_screen
		local_page = ""
		_rebuild()
	elif screen == "active" and not is_instance_valid(count_label):
		_rebuild()
	if screen == "active":
		_present_coach(data)
		# Stars still on offer. The bar empties, then the next star down takes
		# over. One star is always safe and its bar never moves.
		var pace:Dictionary=data.get("pace",{})
		pace_bar.visible = not bool(data.get("practice",false))
		pace_label.visible = pace_bar.visible
		pace_bar.value = clampf(float(pace.get("left",1)),0,1)
		var offer := int(pace.get("stars",3))
		pace_label.text = "1 star" if offer==1 else "%d stars" % offer
		timer_label.visible = bool(data.get("settings",{}).get("timer",false))
		var seconds := maxi(0,int(data.get("seconds",0)))
		timer_label.text = "%d:%02d" % [seconds/60,seconds%60]
		bark.disabled = not bool(data.get("can_bark",true))
		nip.disabled = not bool(data.get("can_nip",false))
		nip.text = "Nip" if not nip.disabled else nip_disabled_label
		_update_action_glyph(bark,action_touches.values().has("bark"))
		_update_action_glyph(nip,action_touches.values().has("nip"))

func _present_coach(data: Dictionary) -> void:
	count_label.text = "%d / %d sheep" % [int(data.get("count",0)), int(data.get("total",0))]
	objective.text = str(data.get("objective", "Guide the flock into the pen"))
	hint.text = str(data.get("hint",""))
	hint_row.visible = not hint.text.is_empty()

# Browsers offer no system font fallback and the bundled font has no star
# glyphs, so draw them. Native builds keep the original text.
func _add_star_row(parent: Node, earned: int) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",6)
	parent.add_child(row)
	for i in 3:
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="36" height="36" viewBox="0 0 24 24"><path d="M12 2.6 L14.9 8.7 L21.6 9.6 L16.7 14.3 L17.9 21 L12 17.7 L6.1 21 L7.3 14.3 L2.4 9.6 L9.1 8.7 Z" fill="%s" stroke="#ffda82" stroke-width="1.6" stroke-linejoin="round"/></svg>' % ("#ffda82" if i < earned else "none")
		var image := Image.new()
		if image.load_svg_from_string(svg,2.0) != OK: return
		var star := TextureRect.new()
		star.texture = ImageTexture.create_from_image(image)
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		star.custom_minimum_size = Vector2(40,40)
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(star)

func _go(page: String) -> void:
	local_page = page
	_rebuild()

func _rebuild() -> void:
	_clear()
	if screen == "active":
		_build_hud()
		return
	# Menu floats over the real game scene; the engine owns backdrop and dog preview.
	var p := _panel(root, Vector4(0.04,0.07,0.52,0.93), Vector4.ZERO)
	var menu_parent: Control = p
	if local_page in ["jobs","settings"]:
		menu_parent = _column(p)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu_parent.add_child(scroll)
	var v := _column(scroll)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if local_page == "jobs":
		v.add_child(_label("Choose a job", 32))
		var jobs: Array = snapshot.get("jobs",[])
		var done := 0
		var available := 0
		for j in jobs:
			if not j is Dictionary or str(j.get("id","")).is_empty(): continue
			available += 1
			if bool(j.get("completed",false)): done += 1
		v.add_child(_label("%d / %d jobs complete" % [done,available],19))
		v.add_child(_label("Swipe or use Up / Down • finish each job to unlock the next.",16))
		if available == 0:
			v.add_child(_label("No jobs available yet."))
		var farm := ""
		var chapter := 0
		for j in jobs:
			if not j is Dictionary: continue
			var id := str(j.get("id",""))
			if id.is_empty(): continue
			var group := str(j.get("farm","Countryside"))
			if chapter == 0 or group != farm:
				farm = group
				chapter += 1
				if chapter > 1: v.add_child(HSeparator.new())
				var heading := _label("%02d  /  %s" % [chapter,farm],20)
				heading.add_theme_color_override("font_color",Color("#cbdc9c"))
				v.add_child(heading)
			var unlocked := bool(j.get("unlocked", false))
			var completed := bool(j.get("completed",false))
			var name := str(j.get("title",id))
			var status := "  • Locked" if not unlocked else ("  • %d/3 stars" % int(j.get("stars",0)) if completed else "  • Ready")
			var job_button := _button(name + status,v,func(): _send("select_job",id),unlocked and not completed)
			job_button.disabled = not unlocked
		# Keep navigation accessible even with the full 21-job campaign.
		var footer := HBoxContainer.new()
		menu_parent.add_child(footer)
		var up := _button("Up",footer,func(): scroll.scroll_vertical -= maxi(1,int(scroll.size.y*0.8)))
		var down := _button("Down",footer,func(): scroll.scroll_vertical += maxi(1,int(scroll.size.y*0.8)))
		var back := _button("Back",footer,func(): _go(""))
		for b in [up,down,back]:
			b.custom_minimum_size.x = 72
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bar := scroll.get_v_scroll_bar()
		var refresh := func():
			up.disabled = bar.value <= bar.min_value
			down.disabled = bar.value >= bar.max_value-bar.page-0.5
		bar.value_changed.connect(func(_value): refresh.call())
		bar.changed.connect(refresh)
		refresh.call_deferred()
	elif local_page == "confirm_practice":
		v.add_child(_label("Start unscored practice?",32))
		v.add_child(_label("This restarts the current job without scoring. Your completed jobs and best stars stay saved."))
		_button("Confirm",v,func(): _send("practice"),true)
		_button("Cancel",v,func(): _go(""))
	elif local_page == "confirm_retry" or local_page == "confirm_title":
		v.add_child(_label("Leave this attempt?",32))
		v.add_child(_label("Your current attempt will be lost. If a save warning is visible, cancel and follow its instructions before leaving."))
		var action := "retry" if local_page == "confirm_retry" else "title"
		_button("Confirm",v,func(): _send(action),true)
		_button("Cancel",v,func(): _go(""))
	elif local_page == "confirm_settings_reset":
		v.add_child(_label("Restore default settings?",32))
		v.add_child(_label("Only sound, camera, hints, timer and graphics settings change. Your jobs and best stars stay saved."))
		_button("Restore defaults",v,func():
			# Defaults mirror Profile v1; do not send progression or hidden keys.
			var defaults := {"master":0.85,"ambience":0.55,"sfx":0.8,"sensitivity":0.6,"quality":"balanced","mute":false,"hints":true,"timer":false}
			var patch := {}
			for key in defaults:
				if snapshot.get("settings",{}).has(key): patch[key] = defaults[key]
			_send("settings",patch)
			_go("settings"),true)
		_button("Cancel",v,func(): _go("settings"))
	elif local_page == "settings":
		v.add_child(_label("Settings",32))
		var settings: Dictionary = snapshot.get("settings",{})
		# No music stream is shipped. Avoid presenting an inaudible slider.
		for key in ["master","ambience","sfx","sensitivity"]:
			if not settings.has(key): continue
			v.add_child(_label({"master":"Volume","ambience":"Countryside sounds","sfx":"Bark and sheep","sensitivity":"Camera speed"}[key]))
			var slider := HSlider.new()
			slider.min_value = 0.3 if key == "sensitivity" else 0
			slider.max_value = 1 if key != "sensitivity" else 2
			slider.step = 0.05
			slider.value = float(settings[key])
			slider.custom_minimum_size.y = 38
			v.add_child(slider)
			slider.value_changed.connect(func(value): _send("settings",{key:value}))
		if settings.has("quality"):
			v.add_child(_label("Graphics quality"))
			var quality := OptionButton.new()
			var presets := ["low","balanced","high"]
			for preset in presets:
				quality.add_item(preset.capitalize())
			quality.custom_minimum_size.y = 56
			quality.add_theme_font_size_override("font_size",19)
			quality.select(maxi(0,presets.find(str(settings["quality"]))))
			v.add_child(quality)
			quality.item_selected.connect(func(index): _send("settings",{"quality":presets[index]}))
		for key in ["mute","hints","timer"]:
			if not settings.has(key): continue
			var toggle := CheckButton.new()
			toggle.text = key.capitalize()
			toggle.button_pressed = bool(settings[key])
			toggle.custom_minimum_size.y = 48
			v.add_child(toggle)
			toggle.toggled.connect(func(value): _send("settings",{key:value}))
		_button("Reset settings",v,func(): _go("confirm_settings_reset"))
		_button("Back",menu_parent,func(): _go(""))
	elif local_page == "dogs":
		v.add_child(_label("Your working dog",32))
		v.add_child(_label("Tess • Border Collie",24))
		_button("Select Tess",v,func(): _send("dog","tess"); _go(""),true)
		_button("Back",v,func(): _go(""))
	elif screen == "paused":
		v.add_child(_label("Paused",36))
		_button("Resume",v,func(): _send("resume"),true)
		_button("Settings",v,func(): _go("settings"))
		var practicing := bool(snapshot.get("practice",false))
		_button("Restart practice" if practicing else "Retry job",v,func(): _go("confirm_retry"))
		_button("Main menu",v,func(): _go("confirm_title"))
		if bool(snapshot.get("can_practice",false)) and not practicing:
			_button("Practice this job",v,func(): _go("confirm_practice"))
	elif screen == "results" or screen == "summary":
		v.add_child(_label("Job complete" if screen == "results" else "Campaign summary",36))
		var earned := clampi(int(snapshot.get("stars",0)),0,3)
		v.add_child(_label("%s\n%d / %d sheep • %d stars" % [str(snapshot.get("title","")),int(snapshot.get("count",0)),int(snapshot.get("total",0)),earned],22))
		var best := earned
		var done := 0
		var available := 0
		for j in snapshot.get("jobs",[]):
			if not j is Dictionary or str(j.get("id","")).is_empty(): continue
			available += 1
			if bool(j.get("completed",false)): done += 1
			if str(j.get("id","")) == str(snapshot.get("job_id","")):
				best = maxi(earned,int(j.get("stars",0)))
		if OS.has_feature("web"):
			_add_star_row(v,earned)
		else:
			v.add_child(_label("★".repeat(earned) + "☆".repeat(3-earned),34))
		v.add_child(_label("Best: %d / 3 stars • %d / %d jobs complete" % [best,done,available],18))
		v.add_child(_label("All sheep home. "+pace_note(earned),18))
		if bool(snapshot.get("settings",{}).get("timer",false)):
			var elapsed := maxi(0,int(snapshot.get("seconds",0)))
			v.add_child(_label("Time: %d:%02d" % [elapsed/60,elapsed%60],18))
		if screen == "summary":
			v.add_child(_label("You finished the available campaign. Replay jobs to improve your stars.",18))
		if screen == "results":
			_button("Next job",v,func(): _send("next"),true)
		if bool(snapshot.get("can_practice",false)) and not bool(snapshot.get("practice",false)):
			var replay := HBoxContainer.new()
			replay.add_theme_constant_override("separation",8)
			v.add_child(replay)
			_button("Retry",replay,func(): _send("retry")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_button("Practice this job",replay,func(): _send("practice")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			_button("Retry",v,func(): _send("retry"))
		_button("Job map",v,func(): _go("jobs"))
		_button("Main menu",v,func(): _send("title"))
	else:
		var masthead := _label("FIELDS",54)
		masthead.add_theme_color_override("font_color", GOLD)
		masthead.add_theme_color_override("font_outline_color", INK)
		masthead.add_theme_constant_override("outline_size", 2)
		v.add_child(masthead)
		v.add_child(_label("With Tess the border collie",23))
		v.add_child(_label("A countryside adventure",19))
		_button("Play / Continue",v,func(): _send("play"),true)
		_button("Choose a job",v,func(): _go("jobs"))
		_button("Dogs",v,func(): _go("dogs"))
		_button("Settings",v,func(): _go("settings"))

static func clock_text(seconds:float)->String:
	var whole:=maxi(0,int(seconds))
	return "%d:%02d" % [whole/60,whole%60]

func pace_note(earned:int)->String:
	var goals:Array=snapshot.get("pace",{}).get("goals",[])
	var time:=clock_text(float(snapshot.get("seconds",0)))
	if earned>=3 or goals.is_empty(): return "Your time: %s." % time
	return "Your time: %s. Beat %s for %d stars." % [time,clock_text(goals[2-earned]),earned+1]

func _build_hud() -> void:
	# The lead owns lower-left joystick and remaining open-space camera input.
	var p := _panel(root,Vector4(0.02,0.025,0.49,0.025),Vector4.ZERO)
	var fit_header := func():
		p.anchor_right=clampf(0.02+600.0/maxf(root.size.x,1.0),0.49,0.65)
	p.resized.connect(fit_header)
	fit_header.call()
	p.add_theme_stylebox_override("panel", _box_color(Color(0.07,0.15,0.11,0.84)))
	var v := _column(p)
	v.add_theme_constant_override("separation",5)
	objective = _label("",19)
	v.add_child(objective)
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation",10)
	v.add_child(stats)
	count_label = _label("",22)
	# Inline statistics must retain their natural width: smart wrapping here
	# can collapse a label to one pixel and block the joystick with the panel.
	count_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	count_label.add_theme_color_override("font_color", GOLD)
	stats.add_child(count_label)
	pace_label = _label("3 stars",15)
	pace_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	stats.add_child(pace_label)
	pace_bar = ProgressBar.new()
	pace_bar.max_value = 1
	pace_bar.show_percentage = false
	pace_bar.custom_minimum_size = Vector2(72,8)
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#263d35")
	track.set_corner_radius_all(4)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#ffd166")
	fill.set_corner_radius_all(4)
	pace_bar.add_theme_stylebox_override("background", track)
	pace_bar.add_theme_stylebox_override("fill", fill)
	pace_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pace_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.add_child(pace_bar)
	timer_label = _label("",16)
	timer_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	stats.add_child(timer_label)
	hint_row = HBoxContainer.new()
	v.add_child(hint_row)
	hint = _label("",17)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_row.add_child(hint)
	var skip := _button("Skip hint",hint_row,func(): _send("skip"))
	skip.custom_minimum_size = Vector2(92,48)
	skip.add_theme_font_size_override("font_size",16)
	var top := _panel(root,Vector4(0.72,0.025,0.98,0.025),Vector4.ZERO)
	# Expand toward the centre instead of clipping off the right edge.
	top.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var controls := HBoxContainer.new()
	top.add_child(controls)
	_add_action_glyph(_button("Recenter",controls,func(): _send("reset_camera")),"recenter")
	_add_action_glyph(_button("Pause",controls,func(): _send("pause")),"pause")
	# Bottom-anchor the panel to its two rows, rather than reserving empty space.
	var actions := _panel(root,Vector4(0.73,0.97,0.98,0.97),Vector4(0,-136,0,0))
	actions.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	actions.grow_vertical = Control.GROW_DIRECTION_BEGIN
	actions.add_theme_stylebox_override("panel", _box_color(Color(0.07,0.15,0.11,0.84)))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation",8)
	g.add_theme_constant_override("v_separation",8)
	actions.add_child(g)
	for pair in [["Sprint","sprint"],["Focus","crouch"]]:
		var key: String = pair[1]
		var b := _button(pair[0],g,func(): pass)
		action_buttons[key] = b
		b.add_theme_stylebox_override("normal", _action_style(false))
		_add_action_glyph(b,key)
		b.button_down.connect(func(): held[key] = true; _set_action_visual(key,true); _send(key,true))
		b.button_up.connect(func(): held[key] = false; _set_action_visual(key,false); _send(key,false))
	bark = _button("Bark",g,func(): _send("bark"))
	nip = _button("Nip",g,func(): _send("nip"))
	action_buttons["bark"] = bark
	action_buttons["nip"] = nip
	_add_action_glyph(bark,"bark")
	_add_action_glyph(nip,"nip")
	for b in [bark,nip]:
		b.add_theme_stylebox_override("normal", _action_style(false,true))
