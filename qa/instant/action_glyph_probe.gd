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
			var glyph := b.get_node_or_null("ActionGlyph") as TextureRect
			check(glyph != null,"glyph present "+b.text)
			if glyph == null: continue
			icons.append(glyph.texture)
			check(glyph.texture != null and glyph.mouse_filter==Control.MOUSE_FILTER_IGNORE and glyph.focus_mode==Control.FOCUS_NONE,"noninteractive vector "+b.text)
			check(bounds.encloses(b.get_global_rect()) and b.get_global_rect().encloses(glyph.get_global_rect()),"inside touch target "+b.text)
			var before: Vector2 = b.get_combined_minimum_size()
			b.remove_child(glyph)
			check(before == b.get_combined_minimum_size(),"no minimum-size effect "+b.text)
			b.add_child(glyph)
		check(icons.size()==6,"six icons")
		var sprint: Button = hud.action_buttons["sprint"]
		var sprint_icon := sprint.get_node("ActionGlyph") as TextureRect
		var nip_icon := hud.nip.get_node("ActionGlyph") as TextureRect
		check(nip_icon.self_modulate==Color("#819087"),"disabled nip glyph")
		events.clear()
		touch(sprint,4,true)
		check(hud.held.sprint and sprint_icon.self_modulate==hud.GOLD,"held sprint gold")
		touch(hud.bark,7,true)
		touch(hud.bark,7,false)
		check(hud.held.sprint and sprint_icon.self_modulate==hud.GOLD,"separate bark retains sprint")
		touch(sprint,4,false)
		check(not hud.held.sprint and sprint_icon.self_modulate==Color("#b9db85"),"sprint release")
		check(events==[["sprint",true],["bark",true],["sprint",false]],"exact touch commands")
		state.can_nip = true
		hud.present(state)
		check(nip_icon.self_modulate==Color("#b9db85"),"eligible nip glyph")
		sprint.button_down.emit()
		check(sprint_icon.self_modulate==hud.GOLD,"mouse press visual")
		sprint.button_up.emit()
		check(sprint_icon.self_modulate==Color("#b9db85"),"mouse release visual")
	hud.queue_free()
	await process_frame
	print("ACTION GLYPH checks ",checks," failures ",failures)
	quit(1 if failures else 0)
