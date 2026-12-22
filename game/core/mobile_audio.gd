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
