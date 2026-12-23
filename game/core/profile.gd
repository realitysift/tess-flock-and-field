extends RefCounted
# One writer per profile. Keep last readable save if a rename or write fails.
var file:String
var best:={}
var settings:={"master":0.85,"sfx":0.8,"ambience":0.55,"music":0.0,"timer":false,"hints":true,"mute":false,"sensitivity":1.0,"quality":"balanced"}
var selected_dog:="tess"
var warning:=""
var revision:=""
var conflict:=false

func _init(path:="user://fields-v1.json"):
	file=path
	revision=FileAccess.get_sha256(file) if FileAccess.file_exists(file) else ""
	for src in [file,file+".bak"]:
		if not FileAccess.file_exists(src): continue
		var raw=read_data(src)
		if not valid(raw):
			warning="Save unreadable. Checking the backup."
			continue
		best=raw.best
		patch(raw.settings)
		if src!=file: warning="Recovered the last good save."
		return
	if not warning.is_empty(): warning="Save unreadable. Playing with defaults."

func valid(data:Variant)->bool:
	if not data is Dictionary or data.get("version")!=1 or not data.get("best") is Dictionary or not data.get("settings") is Dictionary: return false
	for value in data.best.values():
		if not (value is float or value is int) or value<1 or value>3: return false
	return true

func patch(values:Dictionary):
	for key in values:
		if not settings.has(key): continue
		var v=values[key]
		if key=="quality":
			if v is String and v in ["low","balanced","high"]: settings[key]=v
		elif settings[key] is bool:
			if v is bool: settings[key]=v
		elif v is int or v is float:
			settings[key]=clampf(v,0.5,2.0) if key=="sensitivity" else clampf(v,0.0,1.0)

func save()->bool:
	conflict=false
	if revision!=(FileAccess.get_sha256(file) if FileAccess.file_exists(file) else ""):
		conflict=true
		warning="Unsaved. Another session changed this save. Reload before continuing."
		return false
	var body:=JSON.stringify({"version":1,"best":best,"settings":settings,"dog":selected_dog})
	var stream:=FileAccess.open(file+".tmp",FileAccess.WRITE)
	if not stream: return false
	stream.store_string(body)
	stream.flush()
	stream.close()
	if FileAccess.get_file_as_string(file+".tmp")!=body: return false
	if FileAccess.file_exists(file) and valid(read_data(file)):
		if DirAccess.copy_absolute(file,file+".bak")!=OK: return false
	if DirAccess.rename_absolute(file+".tmp",file)!=OK: return false
	revision=FileAccess.get_sha256(file)
	warning=""
	return FileAccess.get_file_as_string(file)==body

func record(id:String,stars:int)->bool:
	best[id]=maxi(best.get(id,0),stars)
	return save()

func read_data(src:String)->Variant:
	var parser:=JSON.new()
	if parser.parse(FileAccess.get_file_as_string(src))!=OK: return null
	return parser.data
