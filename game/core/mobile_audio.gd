extends "res://game/audio/audio.gd"
# Optional input added only to a private pack. Fixed length, 3 x 400 ms,
# raw 48 kHz mono s16le, no media decoder or external reads during play.
const BANK_PATH:="res://assets/voice.bank"
const BANK_SHA:="3ded65506693fecaaa13151cb0578cbf249345355a15900ed90d1598e8cc263b"
const BYTES_PER_CALL:=38400
var calls:Array[AudioStreamWAV]=[]
var last_call:=-1
var chooser:=RandomNumberGenerator.new()

func _ready() -> void:
	super._ready()
	if not FileAccess.file_exists(BANK_PATH): return
	var file:=FileAccess.open(BANK_PATH,FileAccess.READ)
	if not file or file.get_length()!=3*BYTES_PER_CALL or FileAccess.get_sha256(BANK_PATH)!=BANK_SHA:
		push_warning("Voice bank mismatch. Using built-in effects.")
		return
	for i in 3:
		var wav:=AudioStreamWAV.new()
		wav.format=AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate=48000
		wav.data=file.get_buffer(BYTES_PER_CALL)
		calls.append(_guarded(wav))
	chooser.randomize()

func _voice_for(name:String) -> AudioStreamWAV:
	if name!="bark" or calls.is_empty(): return super._voice_for(name)
	# Local audio randomness never consumes the simulation's random state.
	var index:=chooser.randi_range(0,calls.size()-1-int(last_call>=0))
	if last_call>=0 and index>=last_call: index+=1
	last_call=index
	return calls[index]

# Pre-expand mono PCM once. Keep a silent guard region beyond the loop end
# so the Android mixer can interpolate across the final block of wind safely.
func _make(name:String) -> AudioStreamWAV:
	return _guarded(super._make(name))

func _guarded(wav:AudioStreamWAV) -> AudioStreamWAV:
	if wav.stereo or wav.format!=AudioStreamWAV.FORMAT_16_BITS: return wav
	var input:=wav.data
	var stereo:=PackedByteArray()
	stereo.resize(input.size()*2+4096)
	for i in range(0,input.size(),2):
		stereo[2*i]=input[i]
		stereo[2*i+1]=input[i+1]
		stereo[2*i+2]=input[i]
		stereo[2*i+3]=input[i+1]
	wav.stereo=true
	wav.data=stereo
	return wav

# Keep the ambience loop in phase through a settings change, but deliver
# digital zero at mute. The gain floor in the general mixer is nonzero.
func _apply_levels() -> void:
	super._apply_levels()
	var silent:bool=levels.mute or levels.master<=0
	if is_instance_valid(ambience) and (silent or levels.ambience<=0):
		ambience.volume_linear=0.0
	for voice in voices:
		if silent or levels.sfx<=0 or voice.get_meta("cue_gain",1.0)<=0:
			voice.volume_linear=0.0

func cue(name:String,data:Dictionary) -> void:
	if clips.has(name) and (levels.master<=0 or levels.sfx<=0 or data.get("gain",1.0)<=0): return
	super.cue(name,data)
