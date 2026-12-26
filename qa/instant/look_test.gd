extends SceneTree
## Camera feel: a phone's first drag jump, wobbly swipes, glide and tilt.
var failures:=0
var game
func check(ok:bool,label:String):
	if not ok: failures+=1
	print("PASS " if ok else "FAIL ",label)
func _initialize(): run.call_deferred()
# Returns the largest turn in one tick, in degrees, and the total.
func swipe(moves:Array,rest:=60)->Dictionary:
	game.settle_view()
	game.yaw=0.0
	game.pitch=.355
	game.stick.orbit=9
	var peak:=0.0
	var first:=0.0
	var change:=0.0
	var last:=0.0
	var was:=0.0
	for i in moves.size()+rest:
		if i==moves.size(): game.stick.orbit=-1
		if i<moves.size(): game.stick.delta+=moves[i]
		game.turn_view()
		var step:=rad_to_deg(absf(game.yaw-last))
		last=game.yaw
		if i<3: first=maxf(first,step)
		peak=maxf(peak,step)
		change=maxf(change,absf(step-was))
		was=step
	return {"first":first,"peak":peak,"change":change,"total":rad_to_deg(game.yaw),"pitch":game.pitch}
func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.begin(0)
	for pace in [.3,.6,1.0,2.0]:
		game.profile.settings.sensitivity=pace
		var jump:=[Vector2(-34,3)]
		for i in 30: jump.append(Vector2(-7,1.6*sin(i)))
		var a:=swipe(jump)
		print("LOOK pace ",pace," ",a)
		check(a.first<1.2,"no lurch when the drag starts at "+str(pace))
		check(a.peak<=3.45 and a.change<1.5,"turn eases at "+str(pace))
		check(a.total>0,"turn follows the thumb at "+str(pace))
		check(absf(a.pitch-.355)<.03,"wobbly swipe keeps the height at "+str(pace))
	game.profile.settings.sensitivity=.6
	var fast:=[]
	for i in 6: fast.append(Vector2(-90,0))
	check(swipe(fast).peak<=3.45,"a hard flick cannot spin the view")
	var down:=[]
	for i in 40: down.append(Vector2(.4,9))
	check(swipe(down).pitch>1.0,"pulling down still opens the field map")
	game.settle_view()
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(150)
	game.queue_free()
	for i in 4: await process_frame
	print("LOOK failures ",failures)
	quit(1 if failures else 0)
