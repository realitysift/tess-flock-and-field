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

func frames(dt:float,count:int):
	for i in count: feel.pressure(dt)

func check(step:int,label:String):
	if feel.relief+int(feel.strain)!=step:
		push_error(label)
		failures+=1

func timing():
	frames(1./60.,60)
	feel.pressure(.16)
	frames(1./60.,120)
	check(0,"An isolated hitch should leave full detail alone")
	feel.pressure(0.)
	frames(1./30.,36)
	check(1,"Sustained 30 fps should ease the load within 1.2 seconds")
	frames(1./30.,72)
	check(3,"Sustained overload should reach the last step within 3.6 seconds")
	frames(1./60.,19*60)
	check(3,"Do not try to recover too soon")
	frames(1./60.,3*60)
	check(2,"A steady run should restore one step")
	frames(1./60.,43*60)
	check(0,"A long steady run should recover fully")
	# Alternating frames of 8 and 28 ms can mask repeated hitches.
	feel.pressure(0.)
	for i in 55:
		feel.pressure(1./120.)
		feel.pressure(.028)
	check(1,"Repeated long frames should count even above 51 fps")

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
	# A fresh field remembers the working detail, but can try to go higher.
	feel.free()
	feel=preload("res://game/core/feel.gd").new()
	check(1,"Do not jump straight to full detail on a field change")
	expect(60,10,0)
	# If another level is slow later, it is not a failed recovery here.
	feel.free()
	feel=preload("res://game/core/feel.gd").new()
	expect(30,1,1)
	expect(60,10,0)
	feel.free()
	feel=preload("res://game/core/feel.gd").new()
	timing()
	print("Detail recovery failures ",failures)
	feel.free()
	quit(1 if failures else 0)
