extends SceneTree
# Isolated UI geometry/ownership regression; no save writes.
var hud
var events: Array = []
var failures := 0
var checks := 0
func _initialize():
	call_deferred("run")
func check(ok: bool, message: String):
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL " + message)
func settle():
	for i in 12: await process_frame
func touch(b: Button, index: int, down: bool):
	var e := InputEventScreenTouch.new()
	e.index = index
	e.pressed = down
	e.position = b.get_global_rect().get_center()
	hud._input(e)
func run():
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	hud = load("res://game/ui/hud.gd").new()
	root.add_child(hud)
	hud.command.connect(func(name,value): events.append([name,value]))
	for dims in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1600,720)]:
		root.size = dims
		hud.present({"screen":"title"})
		var state := {"screen":"active","objective":"Guide the flock into the pen","count":159,"total":160,"hint":"Approach from behind and give the flock space.","can_bark":true,"can_nip":false}
		hud.present(state)
		await settle()
		var bounds := Rect2(Vector2.ZERO,hud.root.size)
		var icons := []
		for b in hud.root.find_children("*","Button",true,false):
			if b.text not in ["Sprint","Focus","Bark","Nip • wait","Recenter","Pause"]: continue
			check(b.icon != null,"glyph present "+b.text)
			if b.icon == null: continue
			icons.append(b.icon)
			check(b.icon_alignment == HORIZONTAL_ALIGNMENT_LEFT and b.vertical_icon_alignment == VERTICAL_ALIGNMENT_CENTER,"native centred icon "+b.text)
			check(b.get_node_or_null("ActionGlyph") == null,"no decorative hit target "+b.text)
			check(bounds.encloses(b.get_global_rect()) and b.size.x>=112 and b.size.y>=56,"inside viewport, preserved minimum touch area "+b.text)
			var style: StyleBox = b.get_theme_stylebox("normal")
			var width: float = b.get_theme_font("font").get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,b.get_theme_font_size("font_size")).x
			check(b.get_theme_constant("icon_max_width")==20 and b.size.x>=width+20+6+style.get_margin(SIDE_LEFT)+style.get_margin(SIDE_RIGHT)-0.01,"full icon and text space "+b.text)
		check(icons.size()==6,"six icons")
		var sprint: Button = hud.action_buttons["sprint"]
		var nip_bounds: Rect2 = hud.nip.get_global_rect()
		var action_grid: GridContainer = sprint.get_parent()
		check(absf(hud.nip.get_global_rect().end.x-action_grid.get_global_rect().end.x)<1.1,"action grid fills right edge")
		check(hud.nip.get_theme_color("icon_disabled_color")==Color("#819087"),"disabled nip glyph")
		events.clear()
		touch(sprint,4,true)
		check(hud.held.sprint and sprint.get_theme_color("icon_normal_color")==hud.GOLD,"held sprint gold")
		touch(hud.bark,7,true)
		touch(hud.bark,7,false)
		check(hud.held.sprint and sprint.get_theme_color("icon_normal_color")==hud.GOLD,"separate bark retains sprint")
		touch(sprint,4,false)
		check(not hud.held.sprint and sprint.get_theme_color("icon_normal_color")==Color("#b9db85"),"sprint release")
		check(events==[["sprint",true],["bark",true],["sprint",false]],"exact touch commands")
		state.can_nip = true
		hud.present(state)
		check(hud.nip.get_theme_color("icon_normal_color")==Color("#b9db85"),"eligible nip glyph")
		await settle()
		check(hud.nip.get_global_rect().is_equal_approx(nip_bounds),"eligibility preserves target rectangle")
		sprint.button_down.emit()
		check(sprint.get_theme_color("icon_normal_color")==hud.GOLD,"mouse press visual")
		sprint.button_up.emit()
		check(sprint.get_theme_color("icon_normal_color")==Color("#b9db85"),"mouse release visual")
	hud.queue_free()
	await process_frame
	print("ACTION GLYPH checks ",checks," failures ",failures)
	quit(1 if failures else 0)
