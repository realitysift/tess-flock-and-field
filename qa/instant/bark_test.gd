extends SceneTree
## Tess's recorded barks play, vary and respect repeats and mute.
## 120 barks, so chance alone cannot leave one of the six unheard.
func _initialize(): run.call_deferred()
func run():
	var sound=load("res://game/core/mobile_audio.gd").new()
	root.add_child(sound)
	var bad:=0 if sound.calls.size()==6 else 1
	var seen:={}
	if not bad:
		for i in 120:
			var last:int=sound.last_call
			sound.cue("bark",{"event_id":i})
			var player:AudioStreamPlayer=sound.voices[0]
			if not player.playing or sound.last_call==last or player.stream!=sound.calls[sound.last_call]: bad+=1
			seen[sound.last_call]=true
			player.stop()
			sound.cue("bark",{"event_id":i})
			if player.playing: bad+=1
	if seen.size()!=6: bad+=1
	sound.cue("settings",{"mute":true})
	sound.cue("bark",{"event_id":99})
	if sound.voices[0].playing: bad+=1
	await create_timer(.35).timeout
	sound.queue_free()
	for i in 4: await process_frame
	print("BARK variants ",seen.size()," failures ",bad)
	quit(1 if bad else 0)
