extends SceneTree
var errors: Array[String] = []
func check(ok:bool,why:String) -> void:
	print("PASS " if ok else "FAIL ",why)
	if not ok: errors.append(why)
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var audio = load("res://game/audio/audio.gd").new()
	root.add_child(audio)
	check(audio.clips.size()==7,"all seven procedural clips constructed")
	var peak := 0
	for clip in audio.clips.values():
		var bytes: PackedByteArray = clip.data
		for i in range(0,bytes.size(),2):
			peak = maxi(peak,absi(bytes.decode_s16(i)))
	check(peak>0 and peak<32767,"sample peaks nonzero and bounded")
	audio.cue("ambience",{})
	check(audio.ambience.playing,"ambient loop start requested")
	audio.cue("ambience",{})
	check(audio.get_child_count()==7,"repeated ambience leaves one loop and six voices")
	audio.cue("bark",{"event_id":"one"})
	audio.cue("bark",{"event_id":"one"})
	check(audio.last_event_ids.get("bark")=="one","accepted edge deduplication ledger")
	audio.cue("pause",{})
	check(audio.suspended and audio.ambience.stream_paused,"pause suspends ambience")
	check(audio.voices.all(func(v): return not v.playing),"pause stops transient voices")
	audio.cue("resume",{})
	check(not audio.suspended and not audio.ambience.stream_paused,"explicit resume unpauses")
	audio.cue("settings",{"mute":true})
	check(audio.ambience.volume_db<=-79,"mute applies to ambience")
	audio.cue("settings",{"master":2,"mute":false})
	check(audio.levels.master==1.0,"volume clamped")
	audio.cue("pause",{})
	audio.cue("ambience",{"enabled":false})
	await create_timer(0.3).timeout
	audio.queue_free()
	await process_frame
	await process_frame
	quit(1 if not errors.is_empty() else 0)
