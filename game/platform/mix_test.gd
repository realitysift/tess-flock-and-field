extends SceneTree
## Capture actual stereo samples after gain, before the output device.
## This can detect missing cues, clipping or leaked playback. It cannot
## verify perceived quality, handset latency or speaker behaviour.
var tap:=AudioEffectCapture.new()
var sound=preload("res://game/core/mobile_audio.gd").new()
var failures:=0

func _initialize(): run.call_deferred()

func probe(tag:String,ms:int,lo:float,hi:float):
	tap.clear_buffer()
	await create_timer(ms*.001).timeout
	var n:=tap.get_frames_available()
	var buf:=tap.get_buffer(n)
	var peak:=0.0
	var square:=0.0
	var valid:=true
	for s in buf:
		if not s.is_finite() or s.x!=s.y: valid=false
		peak=maxf(peak,maxf(absf(s.x),absf(s.y)))
		square+=s.length_squared()
	var power:=sqrt(square/maxi(1,2*n))
	print("MIX ",tag," frames ",n," peak ",peak," rms ",power)
	if not valid or n<1000 or peak<lo or peak>hi: failures+=1

func run():
	root.add_child(sound)
	tap.buffer_length=2
	var bus:=AudioServer.get_bus_index("Master")
	var slot:=AudioServer.get_bus_effect_count(bus)
	AudioServer.add_bus_effect(bus,tap)
	await create_timer(.2).timeout
	sound.cue("settings",{"master":.85,"sfx":.8,"ambience":.55})
	for id in ["bark","bleat","nip","footstep","confirm"]:
		sound.cue(id,{"event_id":7})
		await probe(id,300,.02,.9)
		await create_timer(.62 if id=="bleat" else .38).timeout
		sound.cue(id,{"event_id":7})
		await probe(id+" duplicate",160,0,0)
	sound.cue("ambience",{"enabled":true})
	await create_timer(.8).timeout
	await probe("wind",400,.001,.15)
	sound.cue("bleat",{"event_id":8})
	await create_timer(.1).timeout
	sound.cue("settings",{"mute":true})
	await create_timer(.2).timeout
	sound.cue("bark",{"event_id":8})
	await probe("muted",400,0,0)
	sound.cue("pause",{})
	sound.cue("resume",{})
	await probe("muted resume",300,0,0)
	sound.cue("settings",{"mute":false})
	await create_timer(.2).timeout
	await probe("unmuted",350,.001,.15)
	sound.cue("pause",{})
	await create_timer(.2).timeout
	await probe("paused",350,0,0)
	sound.cue("resume",{})
	await probe("resumed",350,.001,.15)
	sound.cue("settings",{"master":0})
	await create_timer(.2).timeout
	sound.cue("confirm",{"event_id":9})
	await probe("master zero",250,0,0)
	sound.cue("settings",{"master":1.0,"sfx":0,"ambience":0})
	await create_timer(.2).timeout
	sound.cue("footstep",{"event_id":10})
	await probe("sliders zero",250,0,0)
	sound.cue("settings",{"sfx":1.0})
	sound.cue("footstep",{"event_id":11,"gain":0.0})
	await probe("gain zero",250,0,0)
	sound.cue("bark",{"event_id":12})
	sound.cue("footstep",{"event_id":13,"gain":.20})
	sound.cue("bleat",{"event_id":14,"gain":.28})
	sound.cue("confirm",{"event_id":15})
	await probe("overlapping effects",500,.25,.99)
	sound.cue("ambience",{"enabled":false})
	sound.cue("pause",{})
	await create_timer(.2).timeout
	AudioServer.remove_bus_effect(bus,slot)
	sound.queue_free()
	for i in 4: await process_frame
	print("MIX failures ",failures)
	quit(1 if failures else 0)
