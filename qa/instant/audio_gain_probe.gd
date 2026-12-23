extends SceneTree
## Run: godot --headless --path . -s qa/instant/audio_gain_probe.gd
## Audio player state and gain test, not a listening or hardware latency test.
var failures := 0
var checks := 0

func _initialize():
	call_deferred("run")

func check(ok: bool, label: String):
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL " + label)

func run():
	var audio = load("res://game/core/mobile_audio.gd").new()
	root.add_child(audio)
	await process_frame
	audio.cue("settings",{"master":0.8,"sfx":0.75,"ambience":0.45,"mute":false})
	audio.cue("bleat",{"gain":0.25,"event_id":"a"})
	var first: AudioStreamPlayer = audio.voices[0]
	check(first.playing,"bleat accepted")
	check(absf(first.volume_db-linear_to_db(0.15))<0.02,"initial attenuated gain")
	audio.cue("bark",{"gain":1.0,"event_id":"b"})
	var second: AudioStreamPlayer = audio.voices[1]
	check(second.playing,"second independent cue")
	audio.cue("settings",{"master":0.5,"sfx":0.6})
	check(absf(first.volume_db-linear_to_db(0.075))<0.02,"quiet cue stays quiet")
	check(absf(second.volume_db-linear_to_db(0.3))<0.02,"full cue follows mix")
	check(absf(second.volume_db-first.volume_db-12.0412)<0.02,"relative gain preserved")
	audio.cue("settings",{"mute":true})
	check(first.volume_db<=-79.9 and second.volume_db<=-79.9,"mute active voices")
	audio.cue("settings",{"mute":false})
	check(absf(first.volume_db-linear_to_db(0.075))<0.02,"unmute restores quiet gain")
	audio.cue("ambience",{"enabled":true})
	check(audio.ambience.playing,"ambience starts")
	audio.cue("pause",{})
	check(audio.suspended and audio.ambience.stream_paused,"pause suspends ambience")
	check(not first.playing and not second.playing,"pause stops effects")
	audio.cue("bark",{"event_id":"paused"})
	check(not first.playing,"pause rejects effects")
	audio.cue("resume",{})
	check(not audio.suspended and not audio.ambience.stream_paused,"explicit resume")
	audio.cue("reset",{})
	audio.cue("bark",{"gain":1.0,"event_id":"a"})
	check(absf(first.volume_db-linear_to_db(0.3))<0.02,"reused voice overwrites old gain")
	audio.cue("ambience",{"enabled":false})
	check(not audio.ambience.playing,"disable ambience stops loop")
	audio.cue("pause",{})
	OS.delay_msec(160)
	audio.queue_free()
	await process_frame
	print("AUDIO gain probe checks ",checks," failures ",failures)
	quit(1 if failures else 0)
