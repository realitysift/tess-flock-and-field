extends SceneTree
func _initialize(): run.call_deferred()
func run():
	var sound=load("res://game/core/mobile_audio.gd").new()
	root.add_child(sound)
	var real:bool="--sheep" in OS.get_cmdline_user_args()
	var bad:=0
	var seen:={}
	var order:=[]
	if sound.bleats.size()!=(3 if real else 0): bad+=1
	for i in 24:
		var last:int=sound.last_bleat
		var cue:={"event_id":i,"gain":.14,"pitch":.91}
		sound.cue("bleat",cue)
		var player:AudioStreamPlayer=sound.voices[0]
		if not player.playing or player.get_meta("cue_gain")!=.14 or cue.pitch!=.91: bad+=1
		if real:
			var pick:int=sound.last_bleat
			if pick==last or player.pitch_scale!=1 or player.stream!=sound.bleats[pick]: bad+=1
			if player.stream.mix_rate!=48000 or player.stream.data.size()!=sound.SHEEP_BYTES[pick]*2+4096: bad+=1
			seen[pick]=true
			order.append(pick)
		elif player.stream!=sound.clips.bleat or not is_equal_approx(player.pitch_scale,.91): bad+=1
		player.stop()
		var before:int=sound.last_bleat
		sound.cue("bleat",cue)
		if player.playing or before!=sound.last_bleat: bad+=1
	var marker:int=sound.last_bleat
	sound.cue("pause",{})
	sound.cue("bleat",{"event_id":99})
	if sound.last_bleat!=marker: bad+=1
	await create_timer(.35).timeout
	sound.queue_free()
	for i in 4: await process_frame
	print("SHEEP calls 24 variants ",seen.size()," order ",order," failures ",bad)
	quit(1 if bad else 0)
