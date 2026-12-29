extends SceneTree
## Who can open which Crazy Fields hole. A mistake here would shut players out.
const Profile=preload("res://game/core/profile.gd")
func _initialize():
	var cases:=[
		["new player",{},false,false],
		["two jobs",{"first_paddock":3,"market_garden":3},false,false],
		["three jobs, one star each",{"first_paddock":1,"market_garden":1,"meadow_gate":1},false,true],
		["two stars on Orchard Rows",{"meadow_gate":3,"orchard_rows":2},false,true],
		["three stars on Orchard Rows",{"meadow_gate":1,"orchard_rows":3},true,true],
		["older save that finished The Humps",{"orchard_rows":3,"the_humps":1},true,true],
	]
	var bad:=0
	for c in cases:
		var ok:bool=Profile.hole_open(c[1],"the_humps")==c[2] and Profile.hole_open(c[1],"mud_slide")==c[3]
		print("PASS " if ok else "FAIL ",c[0])
		bad+=int(not ok)
	for hole in Profile.crazy():
		if not Profile.hole_open({"meadow_gate":3,"orchard_rows":3,"the_humps":3},hole.id):
			print("FAIL no way to open ",hole.id)
			bad+=1
	quit(1 if bad else 0)
