extends "res://game/audio/audio.gd"
# Six of Tess's own barks, approved for the public game. Fixed length, 6 x 620 ms,
# raw 48 kHz mono s16le, no media decoder or external reads during play.
const BANK_PATH:="res://assets/voice.bank"
const BANK_SHA:="96d8b8def6090ac9631c7d4072446cc8a211e72c0f7c25f85952fdb0bd281559"
const BYTES_PER_CALL:=59520
const CALL_COUNT:=6
var calls:Array[AudioStreamWAV]=[]
var last_call:=-1
const SHEEP_PATH:="res://assets/sheep.bank"
const SHEEP_SHA:="1105e19a6b4541cd0bea6271d22d0d86cc9a22eb7fd7b3727c8b4356bc818600"
const SHEEP_BYTES:=[84450,84374,64584]
var bleats:Array[AudioStreamWAV]=[]
var last_bleat:=-1
var chooser:=RandomNumberGenerator.new()

func _ready() -> void:
	super._ready()
	chooser.randomize()
	var sizes:=[]
	sizes.resize(CALL_COUNT)
	sizes.fill(BYTES_PER_CALL)
	load_bank(BANK_PATH,BANK_SHA,sizes,calls)
	load_bank(SHEEP_PATH,SHEEP_SHA,SHEEP_BYTES,bleats)

func load_bank(path:String,pin:String,sizes:Array,target:Array[AudioStreamWAV]):
	if not FileAccess.file_exists(path): return
	var expected:=0
	for size in sizes: expected+=size
	var file:=FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()!=expected or FileAccess.get_sha256(path)!=pin:
		push_warning("Voice bank mismatch. Using built-in effect.")
		return
	for size in sizes:
		var wav:=AudioStreamWAV.new()
		wav.format=AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate=48000
		wav.data=file.get_buffer(size)
		target.append(_guarded(wav))

func choose(count:int,last:int)->int:
	# Independent of simulation randomness. Never immediately repeat.
	var index:=chooser.randi_range(0,count-1-int(last>=0))
	return index+1 if last>=0 and index>=last else index

func _voice_for(name:String) -> AudioStreamWAV:
	if name=="bark" and not calls.is_empty():
		last_call=choose(calls.size(),last_call)
		return calls[last_call]
	if name=="bleat" and not bleats.is_empty():
		last_bleat=choose(bleats.size(),last_bleat)
		return bleats[last_bleat]
	return super._voice_for(name)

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
	# Keep recorded calls at their source pitch. Distance still controls gain.
	if name=="bleat" and not bleats.is_empty():
		data=data.duplicate()
		data.erase("pitch")
	super.cue(name,data)
