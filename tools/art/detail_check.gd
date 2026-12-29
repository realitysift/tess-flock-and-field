extends SceneTree
# Feed the real controller synthetic frame windows without relying on host FPS.
var feel:=preload("res://game/core/feel.gd").new()
var failures:=0

func expect(fps:float,windows:int,step:int):
	for i in windows: feel.sample_quality(fps,2.)
	var actual:int=feel.relief+int(feel.strain)
	if actual!=step:
		push_error("%d fps for %d s gave %d, expected %d" % [fps,windows*2,actual,step])
		failures+=1

func _initialize():
	expect(40,1,1)
	expect(40,1,2)
	expect(40,2,3)
	expect(60,9,3)
	expect(55,1,3)
	expect(60,9,3)
	expect(60,1,2)
	expect(60,10,1)
	expect(60,10,0)
	# If restoring full detail costs too much, never oscillate.
	expect(46,1,1)
	expect(60,30,1)
	expect(38,2,3)
	expect(60,30,1)
	print("Detail recovery failures ",failures)
	feel.free()
	quit(1 if failures else 0)
