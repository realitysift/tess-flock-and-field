extends SceneTree
# Also runs as an external harness on exported packs. Default expects
# procedural audio. Pass -- --voice-bank to require the pinned input.
var failed:=0

func _initialize(): run.call_deferred()

func run():
	var sound=load("res://game/core/mobile_audio.gd").new()
	root.add_child(sound)
	var expected:=3 if "--voice-bank" in OS.get_cmdline_user_args() else 0
	if sound.calls.size()!=expected:
		print("Unexpected voice bank count ",sound.calls.size())
		quit(1)
		return
	var prev:=-1
	for i in 18:
		sound.cue("bark",{"event_id":i})
		var stream:AudioStreamWAV=sound.voices[0].stream
		if not sound.voices[0].playing: failed+=1
		if expected:
			if sound.last_call==prev or stream!=sound.calls[sound.last_call]: failed+=1
			if stream.mix_rate!=48000 or stream.data.size()!=2*38400+4096: failed+=1
		elif stream!=sound.clips.bark: failed+=1
		prev=sound.last_call
		sound.voices[0].stop()
		sound.cue("bark",{"event_id":i})
		if sound.voices[0].playing or sound.last_call!=prev: failed+=1
	sound.cue("pause",{})
	sound.cue("bark",{"event_id":99})
	if sound.last_call!=prev or sound.voices[0].playing: failed+=1
	await create_timer(.24).timeout
	sound.queue_free()
	for i in 4: await process_frame
	print("BANK variants ",expected," events 18 failures ",failed)
	quit(1 if failed else 0)
