extends Node
## Original procedural defaults. A local build may supply a verified voice bank.
## The lead invokes cue() only on accepted authoritative gameplay events.
## Synth animal approximations are provisional until listening review.
const RATE := 22050
const MAX_VOICES := 6
const PRIVATE_BARK_DIR := "res://private/bark/"
const PRIVATE_BARK_COUNT := 4
var private_barks: Array[AudioStreamWAV] = []
var private_bark_cursor := 0
var clips: Dictionary = {}
var voices: Array[AudioStreamPlayer] = []
var ambience: AudioStreamPlayer
var levels := {"master":0.8,"sfx":0.75,"ambience":0.45,"music":0.0,"mute":false}
var suspended := false
var wanted_ambience := false
var last_event_ids: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for name in ["wind","bark","bleat","footstep","nip","confirm","click"]:
		clips[name] = _make(name)
	_load_private_barks()
	ambience = AudioStreamPlayer.new()
	ambience.stream = clips.wind
	add_child(ambience)
	for i in MAX_VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		voices.append(p)
	_apply_levels()

func _notification(what:int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		cue("suspend",{})
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		# Explicit gameplay resume reactivates ambience; app focus alone must not resume a paused game.
		pass

func _apply_levels() -> void:
	var master := 0.0 if bool(levels.mute) else float(levels.master)
	if is_instance_valid(ambience):
		ambience.volume_db = linear_to_db(maxf(0.0001,master*float(levels.ambience)))
	for p in voices:
		# Preserve each cue’s relative gain when settings change mid-playback.
		var gain := float(p.get_meta("cue_gain",1.0))
		p.volume_db = linear_to_db(maxf(0.0001,master*float(levels.sfx)*gain))

func cue(name:String,data:Dictionary) -> void:
	if name == "settings":
		for key in levels:
			if data.has(key):
				levels[key] = bool(data[key]) if key=="mute" else clampf(float(data[key]),0,1)
		_apply_levels()
		return
	if name == "ambience":
		wanted_ambience = bool(data.get("enabled",true))
		if not is_instance_valid(ambience): return
		if wanted_ambience and not suspended:
			if not ambience.playing: ambience.play()
		else: ambience.stop()
		return
	if name in ["pause","suspend"]:
		suspended = true
		if is_instance_valid(ambience): ambience.stream_paused = true
		for p in voices: p.stop()
		return
	if name == "resume":
		suspended = false
		if is_instance_valid(ambience):
			ambience.stream_paused = false
			if wanted_ambience and not ambience.playing: ambience.play()
		return
	if name == "reset":
		last_event_ids.clear()
		for p in voices: p.stop()
		return
	if suspended or bool(levels.mute) or not clips.has(name) or name=="wind":
		return
	if data.has("event_id"):
		var event_id := str(data.event_id)
		if last_event_ids.get(name,"") == event_id: return
		last_event_ids[name] = event_id
	var chosen: AudioStreamPlayer
	for p in voices:
		if not p.playing:
			chosen = p
			break
	if chosen == null:
		return # bounded polyphony rather than clipping/voice accumulation
	chosen.stream = _voice_for(name)
	chosen.pitch_scale = 1.0 if name == "bark" and not private_barks.is_empty() else clampf(float(data.get("pitch",1.0)),0.85,1.15)
	var gain := clampf(float(data.get("gain",1)),0,1)
	chosen.set_meta("cue_gain",gain)
	chosen.volume_db = linear_to_db(maxf(0.0001,float(levels.master)*float(levels.sfx)*gain))
	chosen.play()

# Only pick a variation after mute, suspension, duplicate-event and
# available-voice checks. A discarded event cannot advance the sequence.
# Generic private build slot. Source checkout has no recordings; a private,
# listening-approved build stage may supply four imported WAVs. Fail closed
# to procedural fallback when ANY slot is absent or invalid.
func _load_private_barks() -> void:
	private_barks.clear()
	private_bark_cursor = 0
	var bank: Array[AudioStreamWAV] = []
	for i in range(1, PRIVATE_BARK_COUNT + 1):
		var path := PRIVATE_BARK_DIR + "bark_%02d.wav" % i
		if not ResourceLoader.exists(path, "AudioStreamWAV"):
			return
		var stream := ResourceLoader.load(path, "AudioStreamWAV") as AudioStreamWAV
		if stream == null or stream.get_length() < 0.1 or stream.get_length() > 1.5 or stream.loop_mode != AudioStreamWAV.LOOP_DISABLED:
			return
		bank.append(stream)
	private_barks = bank

func _voice_for(name:String) -> AudioStreamWAV:
	if name == "bark" and not private_barks.is_empty():
		var clip := private_barks[private_bark_cursor]
		private_bark_cursor = (private_bark_cursor + 1) % private_barks.size()
		return clip
	return clips[name]

func _make(name:String) -> AudioStreamWAV:
	var length := 12.0 if name=="wind" else 0.18
	match name:
		"bark": length = 0.32
		"bleat": length = 0.76
		"confirm": length = 0.55
		"click": length = 0.07
	var n := int(length*RATE)
	var samples := PackedByteArray()
	samples.resize(n*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1412 + name.hash()
	var smooth := 0.0
	var phase := 0.0
	for i in n:
		var t := float(i)/RATE
		var u := t/length
		var noise := rng.randf_range(-1,1)
		smooth = lerpf(smooth,noise,0.025 if name=="wind" else 0.20)
		var envelope := minf(1.0,t*120.0)*pow(maxf(0,1-u),1.6)
		var s := 0.0
		match name:
			"wind":
				var seam := minf(1,minf(t,length-t)*2)
				var gust := 0.65+0.2*sin(TAU*t/4.0)+0.12*sin(TAU*t/1.7)
				s = smooth*0.22*gust*seam
			"bark":
				var freq := 230.0 - 95.0*u + 22.0*sin(TAU*t*22.0)
				phase += TAU*freq/RATE
				s = (sin(phase)*0.27+sin(2*phase)*0.18+sin(3*phase)*0.09+smooth*0.43)*envelope
			"bleat":
				var freq := (255.0-70.0*u)*(1+0.055*sin(TAU*t*7))
				phase += TAU*freq/RATE
				s = (sin(phase)*0.25+sin(2*phase)*0.14+sin(4*phase)*0.07+smooth*0.06)*envelope
			"footstep","nip":
				s = (smooth*0.25+noise*0.07+sin(TAU*t*72)*0.11)*envelope
			"confirm":
				s = (sin(TAU*t*392)+sin(TAU*t*523)*0.65+sin(TAU*t*659)*0.3)*0.12*envelope
			"click":
				s = (smooth*0.10+sin(TAU*t*430)*0.13)*envelope
		samples.encode_s16(i*2,int(clampf(s,-0.8,0.8)*32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = samples
	if name=="wind":
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = n
	return stream

