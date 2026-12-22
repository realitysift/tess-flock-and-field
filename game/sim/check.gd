extends SceneTree
const Flock=preload("res://game/sim/flock.gd")
func _initialize():
	var world=Flock.new()
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/first_paddock.json"))
	if not world.setup(data): quit(2);return
	for i in 1500:
		var axis=Vector2.UP*0.43 if world.dog.p.y > -10.8 else Vector2.ZERO
		if world.step(axis): break
	print("solve ",world.won," ticks ",world.ticks," dog ",world.dog.p," count ",world.occupancy.size())
	for s in world.sheep: print(s.id," ",s.p)
	quit(0 if world.won else 1)
