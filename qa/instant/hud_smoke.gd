extends SceneTree
# Headless UI contract fixture: not a physical touchscreen or full game test.
var events: Array = []
var failures: Array[String] = []
func check(ok: bool, description: String) -> void:
	if not ok:
		failures.append(description)
		print("FAIL ", description)
	else:
		print("PASS ",description)
func touch(hud, button: Button, index: int, pressed: bool, canceled := false) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = button.get_global_rect().get_center()
	e.pressed = pressed
	e.canceled = canceled
	hud._input(e)
func menu_button(hud, text: String) -> Button:
	for b in hud.root.find_children("*","Button",true,false):
		if b.text == text and b.is_visible_in_tree(): return b
	return null

func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1280,720)
	var hud = load("res://game/ui/hud.gd").new()
	root.add_child(hud)
	hud.command.connect(func(name,value): events.append([name,value]))
	await process_frame
	var state := {"screen":"active","objective":"Gather all sheep","count":2,"total":6,"pace":{"stars":3,"left":0.8},"hint":"Walk around the flock","can_bark":true,"can_nip":false}
	hud.present(state)
	for i in 12: await process_frame
	check(hud.root.size == Vector2(1280,720),"explicit landscape viewport")
	check(hud.count_label.text == "2 / 6 sheep","authoritative occupancy")
	check(hud.nip.disabled,"invalid nip visibly disabled")
	# Layout smoke: actual Godot geometry, not a handset/dp certification.
	var viewport_size: Vector2 = hud.root.size
	var header: Rect2 = hud.root.get_child(0).get_global_rect()
	var actions: Rect2 = hud.root.get_child(2).get_global_rect()
	check(header.size.x <= viewport_size.x * 0.55 and header.size.y <= viewport_size.y * 0.28,"compact objective panel")
	check(actions.size.y <= 160 and actions.end.y <= viewport_size.y,"bottom action panel has no oversized blank region")
	check(not header.intersects(actions),"HUD panels do not overlap")
	for action in hud.action_buttons.values():
		var rect: Rect2 = action.get_global_rect()
		check(rect.size.x >= 112 and rect.size.y >= 56 and actions.encloses(rect),"action touch target fits: "+action.text)
	state.objective = "Keep 22 sheep clear of the protected margin and guide them into the far holding pen."
	state.hint = "If sheep stall at the crop fence end, circle well around its tip. Approach the strays from behind, then guide them into the pen."
	state.total = 160
	state.count = 159
	state.settings = {"timer":true}
	state.seconds = 365
	hud.present(state)
	for i in 12: await process_frame
	header = hud.root.get_child(0).get_global_rect()
	check(header.size.y <= viewport_size.y * 0.28,"long objective and hint stay compact")
	check(hud.timer_label.visible and hud.timer_label.text == "6:05","optional timer remains readable")
	check(hud.count_label.get_global_rect().size.x > 100,"large count cannot collapse into one-pixel column")
	for origin in [Vector2(145,575),Vector2(180,540),Vector2(170,350)]:
		check(not header.has_point(origin),"hint panel leaves thumb origin open "+str(origin))
	# Actual viewport touch dispatch is exercised by game/platform/thumb_test.gd.
	state.total = 6
	state.count = 2
	state.settings = {}
	hud.present(state)
	var first_button = hud.bark
	state.count = 3
	hud.present(state)
	check(hud.bark == first_button and hud.count_label.text == "3 / 6 sheep","refresh preserves active button ownership")
	hud.bark.pressed.emit()
	check(events.back() == ["bark",true],"bark emits one edge")
	var sprint = hud.bark.get_parent().get_child(0)
	touch(hud,sprint,4,true)
	check(hud.held.sprint and events.back()==["sprint",true],"screen touch owns sprint")
	var before_duplicate = events.size()
	touch(hud,hud.bark,4,true)
	check(events.size()==before_duplicate and hud.action_touches[4]=="sprint","duplicate down cannot steal existing pointer")
	touch(hud,hud.bark,7,true)
	check(hud.held.sprint and events.size()==before_duplicate+1 and events.back()==["bark",true],"second pointer barks exactly once without stealing sprint")
	touch(hud,hud.bark,7,true)
	check(events.size()==before_duplicate+1,"duplicate bark down does not repeat edge")
	touch(hud,hud.bark,7,false)
	check(hud.held.sprint,"separate bark release preserves sprint")
	touch(hud,sprint,4,false,true)
	check(not hud.held.sprint and events.back()==["sprint",false],"cancel clears held action")
	var blocked = events.size()
	touch(hud,hud.nip,5,true)
	check(events.size()==blocked,"invalid nip touch emits no action")
	hud.hint_row.get_child(1).pressed.emit()
	check(events.back()==["skip",true],"skip hint wired")
	var camera_panel = hud.root.get_child(1).get_child(0)
	camera_panel.get_child(0).pressed.emit()
	check(events.back()==["reset_camera",true],"camera recenter wired")
	sprint.button_down.emit()
	check(events.back() == ["sprint",true],"sprint held")
	hud.present({"screen":"paused"})
	check(events.back() == ["sprint",false],"pause clears held state")
	hud.present({"screen":"title","jobs":[{"id":"first_paddock","title":"First Paddock","unlocked":true},{"id":"locked","title":"Later Job","unlocked":false}]})
	hud._go("jobs")
	await process_frame
	var later := menu_button(hud,"Later Job  • Locked")
	var first := menu_button(hud,"First Paddock  • Ready")
	check(later != null and later.disabled,"locked job disabled")
	check(first != null and not first.disabled,"first job available")
	if first != null and not first.disabled: first.pressed.emit()
	check(events.back() == ["select_job","first_paddock"],"job selection emits exact ID")
	hud.present({"screen":"title","settings":{"quality":"balanced","music":0.5}})
	hud._go("settings")
	await process_frame
	var settings_panel = hud.root.get_child(0).get_child(0).get_child(0)
	var quality_options = settings_panel.find_children("*","OptionButton",true,false)
	check(quality_options.size()==1,"graphics quality visible")
	check(settings_panel.find_children("*","HSlider",true,false).is_empty(),"unused music slider hidden")
	if quality_options.size()==1:
		var quality: OptionButton = quality_options[0]
		check(quality.item_count==3 and quality.selected==1,"saved balanced preset displayed")
		quality.item_selected.emit(2)
		check(events.back()==["settings",{"quality":"high"}],"quality setting emits engine patch")
	hud.present({"screen":"summary","title":"Final job","count":6,"total":6,"stars":3})
	await process_frame
	var retry := menu_button(hud,"Retry")
	check(retry != null and not retry.disabled,"retry control enabled")
	if retry != null and not retry.disabled: retry.pressed.emit()
	check(events.back()==["retry",true],"final job replay is available")
	print("HUD fixture failures: ",failures.size())
	quit(0 if failures.is_empty() else 1)
