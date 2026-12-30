extends RefCounted
# One writer per profile. Keep last readable save if a rename or write fails.
var file:String
var best:={}
var settings:={"master":0.85,"sfx":0.8,"ambience":0.55,"music":0.0,"timer":false,"hints":true,"mute":false,"sensitivity":0.6,"follow":true,"quality":"balanced"}
var selected_dog:="tess"
var warning:=""
var revision:=""
var conflict:=false

# Installed levels define the v1 progression chain. Keep removed or newer
# IDs round-trippable but never use them to unlock an installed job.
static var installed:Array=[]
static func campaign()->Array:
	if installed.is_empty():
		for name in DirAccess.get_files_at("res://content/levels"):
			if not name.ends_with(".json"): continue
			var data=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/"+name))
			if data is Dictionary and data.has("order") and data.has("id"): installed.append(data)
		installed.sort_custom(func(a,b):return a.order<b.order)
	return installed.duplicate()

# Crazy Fields. A separate set, outside the 21 jobs and their unlock chain.
static var silly:Array=[]
static func crazy()->Array:
	if silly.is_empty():
		for name in DirAccess.get_files_at("res://content/crazy"):
			if not name.ends_with(".json"): continue
			var data=JSON.parse_string(FileAccess.get_file_as_string("res://content/crazy/"+name))
			if data is Dictionary and data.has("order") and data.has("id"): silly.append(data)
		silly.sort_custom(func(a,b):return a.order<b.order)
	return silly.duplicate()

# Mud Slide opens with the third job, so a new player meets something daft
# early. The Humps still waits for three stars on Orchard Rows.
static func hole_open(best:Dictionary,id:String)->bool:
	if id=="the_humps": return best.get("orchard_rows",0)>=3
	if id=="mud_slide": return best.has("meadow_gate") or best.has("the_humps")
	return false

# One-off jobs to try an idea out. Never part of the 21 jobs or Crazy Fields.
static func trials()->Array:
	var list:=[]
	for name in DirAccess.get_files_at("res://content/trials"):
		if not name.ends_with(".json"): continue
		var data=JSON.parse_string(FileAccess.get_file_as_string("res://content/trials/"+name))
		if data is Dictionary and data.has("id"): list.append(data)
	return list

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
		for id in best: best[id]=int(best[id])
		patch(raw.settings)
		# The camera was retuned. Move the old untouched default to the new
		# one once, and keep any speed the player chose.
		if not raw.has("look") and settings.sensitivity==1.0: settings.sensitivity=.6
		selected_dog=preload("res://game/core/dogs.gd").find(str(raw.get("dog","tess"))).id
		if src!=file: warning="Recovered the last good save."
		return
	if not warning.is_empty(): warning="Save unreadable. Playing with defaults."

func valid(data:Variant)->bool:
	if not data is Dictionary or data.get("version")!=1 or not data.get("best") is Dictionary or not data.get("settings") is Dictionary: return false
	if not valid_scores(data.best): return false
	return true

func valid_scores(scores:Dictionary)->bool:
	for id in scores:
		if not id is String or id.strip_edges().is_empty(): return false
		var value=scores[id]
		if not (value is float or value is int) or not is_finite(value) or value<1 or value>3 or value!=floor(value): return false
	var gap:=false
	for level in campaign():
		if not scores.has(level.id): gap=true
		elif gap: return false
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
			settings[key]=clampf(v,0.3,2.0) if key=="sensitivity" else clampf(v,0.0,1.0)

func save()->bool:
	conflict=false
	if revision!=(FileAccess.get_sha256(file) if FileAccess.file_exists(file) else ""):
		conflict=true
		warning="Unsaved. Another session changed this save. Reload before continuing."
		return false
	if not valid_scores(best): return false
	var body:=JSON.stringify({"version":1,"best":best,"settings":settings,"dog":selected_dog,"look":2})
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
