extends SceneTree
## Standalone UI contract test: synthetic 21-job capacity, not campaign playthrough.
var hud
var failures := 0
var emitted: Array = []

func _initialize():
	run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ",message)

func button(text: String) -> Button:
	for node in hud.root.find_children("*","Button",true,false):
		if node.text == text: return node
	return null

func label_contains(text: String) -> bool:
	for node in hud.root.find_children("*","Label",true,false):
		if node.text.contains(text): return true
	return false

func run():
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	hud = load("res://game/ui/hud.gd").new()
	root.add_child(hud)
	hud.command.connect(func(name,value): emitted.append([name,value]))
	var jobs: Array = []
	for i in range(21):
		jobs.append({"id":"job_%d"%i,"title":"Job %d"%(i+1),"farm":"Farm %d"%(i/3+1),"unlocked":i<20,"completed":i<19,"stars":3 if i<19 else 0})
	for size in [Vector2i(1280,720),Vector2i(1600,720)]:
		root.size = size
		hud.present({"screen":"title","jobs":jobs})
		hud._go("")
		button("Choose a job").pressed.emit()
		for i in range(8): await process_frame
		check(label_contains("01  /  Farm 1") and label_contains("07  /  Farm 7"),"seven chapter headings "+str(size))
		check(label_contains("19 / 21 jobs complete"),"honest progress count "+str(size))
		var locked := button("Job 21  • Locked")
		var ready := button("Job 20  • Ready")
		check(locked != null and locked.disabled and ready != null and not ready.disabled,"locked and ready rows "+str(size))
		var scrolls: Array = hud.root.find_children("*","ScrollContainer",true,false)
		check(scrolls.size()==1,"one scroll view "+str(size))
		if scrolls.size()!=1: quit(1);return
		var scroll: ScrollContainer = scrolls[0]
		var back := button("Back")
		check(back != null and not scroll.is_ancestor_of(back),"Back outside scroll content "+str(size))
		var up := button("Up")
		var down := button("Down")
		check(up != null and down != null and up.disabled and not down.disabled,"initial scroll navigation "+str(size))
		if up==null or down==null: quit(1);return
		for i in range(32):
			if down.disabled: break
			down.pressed.emit()
			await process_frame
		check(scroll.scroll_vertical>0 and down.disabled and not up.disabled,"scroll to final job "+str(size))
		up.pressed.emit()
		await process_frame
		check(not down.disabled,"scroll back toward earlier jobs "+str(size))
		emitted.clear()
		if ready != null: ready.pressed.emit()
		check(emitted==[["select_job","job_19"]],"ready action has correct ID "+str(size))
		back.pressed.emit()
		check(hud.local_page=="","Back returns to title "+str(size))
		hud.present({"screen":"results","jobs":jobs,"job_id":"job_0","title":"Job 1","count":6,"total":6,"stars":1,"pace":{"goals":[30,60]},"seconds":65,"settings":{"timer":true}})
		for i in range(4): await process_frame
		check(label_contains("Best: 3 / 3 stars") and label_contains("Beat 1:00 for 2 stars"),"worse replay preserves displayed best "+str(size))
		check(label_contains("Time: 1:05"),"opt-in result time "+str(size))
		emitted.clear()
		button("Next job").pressed.emit()
		check(emitted==[["next",true]],"next callback "+str(size))
		hud.present({"screen":"summary","jobs":jobs,"job_id":"job_20","title":"Job 21","count":160,"total":160,"stars":3,"pace":{"goals":[30,60]},"seconds":65,"settings":{"timer":false}})
		for i in range(4): await process_frame
		check(button("Next job")==null and button("Retry")!=null and button("Job map")!=null,"summary replay, no nonexistent next job "+str(size))
		check(not label_contains("Time:") and label_contains("finished the available campaign"),"summary and optional time "+str(size))
	hud.queue_free()
	await process_frame
	print("MAP RESULTS FAILURES ",failures)
	quit(1 if failures else 0)
