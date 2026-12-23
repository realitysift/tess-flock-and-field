extends SceneTree
## Run: godot --headless --path . -s qa/instant/settings_layout_probe.gd
## UI-only synthetic event/layout probe. No save writes or hardware claims.
var hud
var events: Array = []
var checks := 0
var failures := 0
var settings := {"master":0.2,"ambience":0.1,"sfx":0.3,"sensitivity":1.8,"quality":"high","mute":true,"hints":false,"timer":true}
const EXPECTED := {"master":0.85,"ambience":0.55,"sfx":0.8,"sensitivity":1.0,"quality":"balanced","mute":false,"hints":true,"timer":false}

func _initialize():
	call_deferred("run")

func check(ok: bool, msg: String):
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL " + msg)

func button(text: String) -> Button:
	for node in hud.root.find_children("*","Button",true,false):
		if node.text == text and node.is_visible_in_tree(): return node
	return null

func settle():
	for i in 5: await process_frame

func press(text: String):
	var b := button(text)
	check(b != null and not b.disabled,"available " + text)
	if b == null or b.disabled: return
	b.pressed.emit()
	await settle()

func run():
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	hud = load("res://game/ui/hud.gd").new()
	root.add_child(hud)
	hud.command.connect(func(name,value):
		events.append([name,value])
		if name == "settings":
			settings.merge(value,true)
			var data: Dictionary = hud.snapshot.duplicate(true)
			data["settings"] = settings.duplicate()
			hud.present(data))
	for dims in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1600,720)]:
		root.size = dims
		for origin in ["title","paused"]:
			settings = {"master":0.2,"ambience":0.1,"sfx":0.3,"sensitivity":1.8,"quality":"high","mute":true,"hints":false,"timer":true}
			hud.present({"screen":origin,"settings":settings,"can_practice":true})
			hud._go("")
			await settle()
			events.clear()
			await press("Settings")
			var back := button("Back")
			var scrolls: Array = hud.root.find_children("*","ScrollContainer",true,false).filter(func(s): return s.is_visible_in_tree())
			check(back != null and scrolls.size()==1,"settings footer present "+origin)
			if back != null and scrolls.size()==1:
				check(not scrolls[0].is_ancestor_of(back),"Back outside scrolling area")
				check(Rect2(Vector2.ZERO,hud.root.size).encloses(back.get_global_rect()),"Back on screen "+str(dims))
			await press("Reset settings")
			check(events.is_empty(),"opening reset does not change settings")
			await press("Cancel")
			check(events.is_empty() and settings.mute,"cancel preserves settings")
			await press("Reset settings")
			await press("Restore defaults")
			check(events.size()==1 and events[0][0]=="settings" and events[0][1]==EXPECTED,"only expected defaults emitted")
			check(settings==EXPECTED and hud.local_page=="settings","return to updated settings")
			await press("Back")
			check(hud.screen==origin and hud.local_page=="","return to same screen")
		hud.present({"screen":"active","objective":"Guide every sheep through the final gate into the pen","count":159,"total":160,"hint":"Give the remaining sheep plenty of space. Move wide around the outside, then walk behind the flock towards the gate.","settings":{"timer":true},"seconds":1234})
		await settle()
		var bounds := Rect2(Vector2.ZERO,hud.root.size)
		var control_rects: Array[Rect2] = []
		for name in ["Sprint","Focus","Bark","Nip • wait","Pause","Recenter"]:
			var b := button(name)
			check(b!=null,"action exists "+name)
			if b==null: continue
			var rect := b.get_global_rect()
			check(bounds.encloses(rect),"action inside screen "+name+" "+str(dims))
			for other in control_rects:
				check(not rect.intersects(other),"action buttons do not overlap")
			control_rects.append(rect)
		check(hud.count_label.text=="159 / 160 sheep","three digit counter")
		check(hud.count_label.size.x>=hud.count_label.get_minimum_size().x,"counter retains minimum width")
		var objective_panel: Control = hud.objective.get_parent().get_parent()
		check(objective_panel.get_global_rect().end.y <= hud.root.size.y*0.4,"objective leaves joystick start region "+str(dims))
	hud.queue_free()
	await process_frame
	print("SETTINGS/LAYOUT checks ",checks," failures ",failures)
	quit(1 if failures else 0)
