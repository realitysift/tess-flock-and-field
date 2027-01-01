extends SceneTree
## Check world anchoring and spring-back independently of rendering.
const Tracks=preload("res://game/art/paddock/trample.gd")

func _initialize():
	run.call_deferred()

func run():
	var failed:=false
	var sheep:=Node3D.new()
	root.add_child(sheep)
	var flock:=[]
	for i in 12:
		var distant:=Node3D.new()
		root.add_child(distant)
		distant.position=Vector3(32+i,0,25)
		flock.append(distant)
	sheep.position=Vector3(-3,0,2)
	flock.append(sheep) # The last sheep in Long Meadow must leave a mark too.
	for hz in [30,60,120]:
		var map:=Tracks.new()
		var dt:float=1./hz
		var offset:=map.paint(Vector3.ZERO,flock,dt)
		var foot:=Vector2(-3,2)*Tracks.SCALE
		var pixel:=Vector2i(foot-offset)
		if map.field.get_pixelv(pixel).b<.99: failed=true
		# Shift through negative coordinates. A mark must stay where it
		# was made even after the sheep is no longer in the local tile.
		var last:=1.
		for i in hz:
			offset=map.paint(Vector3(-4.,0.,-1.),[],dt)
			pixel=Vector2i(foot-offset)
			var pressure:=map.field.get_pixelv(pixel).b
			if pressure>last or absf(pressure-exp(-3.*(i+1)*dt))>.1: failed=true
			last=pressure
		print("Recovery at ",hz," Hz: ",last)
		map.paint(Vector3(50,0,30),[],dt)
		if map.field.get_pixelv(pixel).b!=0.: failed=true
	for actor in flock: actor.free()
	print("FAIL grass contact" if failed else "PASS grass contact")
	quit(1 if failed else 0)
