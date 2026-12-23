extends "res://game/audio/audio.gd"
# Pre-expand mono PCM once. Keep a silent guard region beyond the loop end
# so the Android mixer can interpolate across the final block of wind safely.
func _make(name:String) -> AudioStreamWAV:
	var wav:=super._make(name)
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
