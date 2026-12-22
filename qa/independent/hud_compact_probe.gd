extends SceneTree
# Candidate-specific gate for PR #30, not a claim of physical device rendering.
# Run: godot --headless --fixed-fps 60 -s qa/independent/hud_compact_probe.gd
var failures := 0
func _initialize():
	run.call_deferred()
func run():
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	for landscape in [Vector2i(1280,720),Vector2i(1600,720)]:
		root.size = landscape
		await process_frame
		var hud = load("res://game/ui/hud.gd").new()
		root.add_child(hud)
		await process_frame
		var state := {"screen":"active","objective":"Gather all sheep","count":2,"total":6,"calm":0.8,"hint":"Walk around the flock","can_bark":true,"can_nip":false}
		for variant in ["short","long"]:
			if variant == "long":
				state.objective = "Gather every sheep through the orchard gate and into the final pen"
				state.hint = "Walk around the outside of the flock, then slow down behind the stragglers."
				state.total = 160
				state.count = 159
				state.settings = {"timer":true}
				state.seconds = 365
			hud.present(state)
			for i in 12: await process_frame
			var v:Vector2 = hud.root.size
			var header:Rect2 = hud.root.get_child(0).get_global_rect()
			var actions:Rect2 = hud.root.get_child(2).get_global_rect()
			var count:Rect2 = hud.count_label.get_global_rect()
			var ok:bool = v.is_equal_approx(Vector2(landscape)) and header.size.x <= v.x*.55 and header.size.y <= v.y*.28 and not header.intersects(actions)
			print("PASS " if ok else "FAIL ",variant," viewport=",v," header=",header," actions=",actions," count=",count)
			if not ok: failures+=1
		hud.queue_free()
		for i in 3: await process_frame
	print("COMPACT FAILURES ",failures)
	quit(1 if failures else 0)
