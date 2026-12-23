extends SceneTree
## Synthetic UI contract probe only. The lead's integration tests must establish
## that practice is unscored and the existing save is not modified.
var hud
var events: Array = []
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ",message)

func button(text: String) -> Button:
	for b in hud.root.find_children("*","Button",true,false):
		if b.text == text and b.is_visible_in_tree(): return b
	return null

func show_state(state: Dictionary) -> void:
	hud.present({"screen":"title"})
	hud._go("")
	hud.present(state)
	for i in 5: await process_frame

func press(text: String) -> void:
	var b := button(text)
	check(b != null and not b.disabled,"available button: "+text)
	if b == null or b.disabled: return
	var scrolls: Array = hud.root.find_children("*","ScrollContainer",true,false)
	if not scrolls.is_empty():
		var scroll: ScrollContainer = scrolls[0]
		scroll.ensure_control_visible(b)
		for i in 3: await process_frame
		check(scroll.get_global_rect().encloses(b.get_global_rect()),"reachable in viewport: "+text)
	b.pressed.emit()
	for i in 3: await process_frame

func run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	hud = load("res://game/ui/hud.gd").new()
	root.add_child(hud)
	hud.command.connect(func(name,value): events.append([name,value]))
	for dims in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1600,720)]:
		root.size = dims
		await show_state({"screen":"paused","can_practice":false})
		check(button("Practice this job")==null and button("Retry job")!=null,"unfinished job cannot practice "+str(dims))
		await show_state({"screen":"paused","can_practice":true})
		events.clear()
		await press("Practice this job")
		check(events.is_empty() and hud.local_page=="confirm_practice","pause practice requires confirmation")
		await press("Cancel")
		check(events.is_empty() and hud.local_page=="","cancel preserves active replay")
		await press("Practice this job")
		await press("Confirm")
		check(events==[["practice",true]],"confirmed practice emits once")
		await show_state({"screen":"paused","practice":true,"can_practice":true})
		check(button("Practice this job")==null and button("Restart practice")!=null,"practice restart without nested practice")
		events.clear()
		await press("Restart practice")
		check(events.is_empty() and hud.local_page=="confirm_retry","practice restart confirmation")
		await press("Confirm")
		check(events==[["retry",true]],"restart uses established retry command")
		for result_screen in ["results","summary"]:
			await show_state({"screen":result_screen,"title":"Hill and Hollow","count":70,"total":70,"stars":3,"can_practice":true})
			events.clear()
			await press("Practice this job")
			check(events==[["practice",true]],"completed "+result_screen+" practice callback")
			check(button("Retry")!=null and button("Job map")!=null and button("Main menu")!=null,"existing navigation preserved")
			check((button("Next job")!=null)==(result_screen=="results"),"no fictitious next job on summary")
			await show_state({"screen":result_screen,"can_practice":false})
			check(button("Practice this job")==null,"no premature practice "+result_screen)
	hud.queue_free()
	await process_frame
	print("PRACTICE UI failures ",failures)
	quit(1 if failures else 0)
