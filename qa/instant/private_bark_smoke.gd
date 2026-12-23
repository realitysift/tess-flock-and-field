extends SceneTree
# Private fixture may be staged in a DISPOSABLE checkout only; recordings must
# never be added to public source, logs, or CI artifacts.
var failed := 0
func check(ok:bool, label:String) -> void:
	print("PASS " if ok else "FAIL ", label)
	if not ok: failed += 1
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var a = load("res://game/audio/audio.gd").new()
	root.add_child(a)
	var expected := OS.get_environment("FIELDS_QA_REQUIRE_PRIVATE_BARK") == "1"
	check(a.private_barks.size() == (4 if expected else 0), "bank state matches requested fixture")
	if expected:
		var streams: Array = []
		for i in 4:
			a.cue("bark", {"event_id": "test-%d" % i, "pitch": 1.14})
			var active = a.voices.filter(func(p): return p.playing)
			check(active.size() == 1, "single accepted bark voice %d" % i)
			if not active.is_empty():
				var p = active[0]
				streams.append(p.stream)
				check(p.stream == a.private_barks[i] and is_equal_approx(p.pitch_scale,1.0), "real slot and original pitch %d" % i)
			a.cue("reset",{})
			await create_timer(0.06).timeout
		check(streams.size()==4 and streams[0]!=streams[1] and streams[1]!=streams[2] and streams[2]!=streams[3], "four distinct stream resources")
		var cursor: int = a.private_bark_cursor
		a.cue("settings",{"mute":true})
		a.cue("bark",{"event_id":"muted"})
		check(a.private_bark_cursor==cursor,"mute does not advance variation")
		a.cue("settings",{"mute":false})
		a.cue("pause",{})
		a.cue("bark",{"event_id":"paused"})
		check(a.private_bark_cursor==cursor,"pause blocks bark")
		a.cue("resume",{})
		a.cue("bark",{"event_id":"same"})
		var after: int = a.private_bark_cursor
		a.cue("bark",{"event_id":"same"})
		check(a.private_bark_cursor==after,"duplicate bark does not advance")
	else:
		check(a._voice_for("bark") == a.clips.bark,"missing bank uses procedural fallback")
	a.cue("pause",{})
	await create_timer(0.3).timeout
	a.queue_free()
	await process_frame
	quit(1 if failed else 0)
