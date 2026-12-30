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
# Jay, 30 December: "you always undershot because you need to reset your
# finger, or you overshot because you've swiped too much."
func accurate():
	var short:=[]
	for i in 8: short.append(Vector2(-12.5,0))
	var parts:=0.0
	for i in 3: parts+=swipe(short).total
	var whole:float=swipe(short+short+short).total
	print("LOOK three short ",parts," one long ",whole)
	check(absf(parts-whole)<whole*.06,"resetting the thumb loses nothing")
	game.settle_view()
	game.yaw=0.0
	game.stick.orbit=9
	for i in 20:
		game.stick.delta+=Vector2(-8,0)
		game.turn_view()
	var at:=rad_to_deg(game.yaw)
	for i in 30: game.turn_view()
	var drift:=rad_to_deg(game.yaw)-at
	game.stick.orbit=-1
	print("LOOK glide after the thumb stops ",drift)
	check(drift<5.0,"the view stops with the thumb")

# How far the view turns by itself, in degrees, with the dog held at an angle
# to the lens as a steady stick would hold her.
func trail(off:float,speed:float,ticks:=120)->float:
	game.settle_view()
	game.yaw=0.0
	game.pitch=.355
	for i in ticks:
		game.sim.dog.yaw=game.yaw+off
		game.sim.dog.speed=speed
		game.turn_view()
	return rad_to_deg(game.yaw)

func follows():
	game.profile.settings.follow=true
	var side:=trail(PI*.5,7.0)
	print("LOOK follow sideways ",side," slight ",trail(.08,7.0)," toward the lens ",trail(PI,7.0))
	check(side>45.0 and side<90.0,"the view comes round behind a running dog")
	check(absf(trail(-PI*.5,7.0)+side)<.5,"the same both ways")
	check(absf(trail(PI*.5,0.0))<.01,"turning on the spot leaves the view alone")
	check(absf(trail(.08,7.0))<.01,"a wobbly stick leaves the view alone")
	check(absf(trail(PI,7.0))<1.0,"running at the lens does not spin it")
	game.focus=true
	check(absf(trail(PI*.5,2.0))<.01,"Focus holds the view still")
	game.focus=false
	game.settle_view()
	game.yaw=0.0
	game.stick.orbit=9
	for i in 60:
		game.sim.dog.yaw=PI*.5
		game.sim.dog.speed=7.0
		game.turn_view()
	check(absf(game.yaw)<.001,"a resting thumb holds the view")
	game.stick.orbit=-1
	game.profile.settings.follow=false
	check(absf(trail(PI*.5,7.0))<.01,"the setting turns it off")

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
		# The jump is worth 34 pixels. None of it may arrive as a lurch.
		check(a.first<2.0*pace+.02 and a.change<1.2*maxf(pace,.6),"no lurch when the drag starts at "+str(pace))
		check(a.total>0,"turn follows the thumb at "+str(pace))
		check(absf(a.pitch-.355)<.03,"wobbly swipe keeps the height at "+str(pace))
	game.profile.settings.sensitivity=.6
	var fast:=[]
	for i in 6: fast.append(Vector2(-90,0))
	check(swipe(fast).peak<=8.1,"a hard flick cannot spin the view")
	accurate()
	follows()
	var down:=[]
	for i in 40: down.append(Vector2(.4,9))
	check(swipe(down).pitch>1.0,"pulling down still opens the field map")
	check(swipe([Vector2(0,330)]).pitch>.8,"one quick pull raises the view to the map")
	game.settle_view()
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(150)
	game.queue_free()
	for i in 4: await process_frame
	print("LOOK failures ",failures)
	quit(1 if failures else 0)
