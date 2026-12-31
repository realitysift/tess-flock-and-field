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

func press(id:int,p:Vector2,down:bool,cancelled:=false):
	var e:=InputEventScreenTouch.new()
	e.index=id
	e.position=p
	e.pressed=down
	e.canceled=cancelled
	root.push_input(e,true)

func pull(id:int,p:Vector2,by:Vector2,steps:int):
	for i in steps:
		var e:=InputEventScreenDrag.new()
		e.index=id
		e.position=p+by*(i+1)
		e.relative=by
		root.push_input(e,true)
		game.turn_view()

# A finger belongs to the control it landed on until it lifts.
func buttons():
	for key in ["sprint","crouch","bark","nip"]:
		game.settle_view()
		game.yaw=0.0
		game.pitch=.355
		var at:Vector2=game.hud.action_buttons[key].get_global_rect().get_center()
		press(4,at,true)
		pull(4,at,Vector2(-10,4),20)
		if key=="sprint": check(game.sprint,"Sprint stays held outside the button")
		press(4,at,false)
		for i in 60: game.turn_view()
		print("LOOK from ",key," ",rad_to_deg(game.yaw))
		check(absf(game.yaw)<.0001,"a swipe from "+key+" leaves the view alone")
		check(absf(game.pitch-.355)<.001,"and keeps the height")
		check(not game.sprint and not game.stick.looking(),"and lets go cleanly")
	game.yaw=0.0
	var spot:Vector2=game.hud.action_buttons.bark.get_global_rect().get_center()
	press(4,spot,true)
	pull(4,spot,Vector2(-3,2),4)
	press(4,spot,false)
	for i in 30: game.turn_view()
	check(absf(game.yaw)<.0001,"an untidy tap on Bark leaves the view alone")
	# With no thumb on the glass, a running dog must not move the view.
	game.sim.dog.yaw=PI*.5
	game.sim.dog.speed=7.0
	for i in 120: game.turn_view()
	check(absf(game.yaw)<.0001,"only the player turns the view")

func together():
	var pad:=Vector2(145,530)
	var sprint:Vector2=game.hud.action_buttons.sprint.get_global_rect().get_center()
	var start:=Vector2(790,300)
	for step in [Vector2(-10,1),Vector2(0,9)]:
		var baseline:=Vector2.ZERO
		for mode in ["alone","sprint first","look first"]:
			game.settle_view()
			game.yaw=0.0
			game.pitch=.355
			if mode!="alone":
				press(1,pad,true)
				pull(1,pad,Vector2(0,-60),1)
			if mode=="sprint first": press(4,sprint,true)
			press(7,start,true)
			if mode=="look first": press(4,sprint,true)
			pull(7,start,step,10)
			if mode!="alone":
				check(game.sprint and game.stick.axis.y<-.5 and game.stick.orbit==7,"three independent fingers, "+mode)
				pull(4,sprint,Vector2(10,-6),6)
				press(4,sprint,false,mode=="look first")
				check(not game.sprint and game.stick.orbit==7 and game.stick.touch==1,"releasing or cancelling Sprint keeps both fingers")
				press(1,pad,false)
			else:
				for i in 6: game.turn_view()
			pull(7,start+step*10,step,10)
			press(7,start+step*20,false)
			for i in 60: game.turn_view()
			var view:=Vector2(game.yaw,game.pitch)
			if mode=="alone":
				baseline=view
				check(view.distance_to(Vector2(0,.355))>.2,"solo swipe moves the camera")
			else: check(view.is_equal_approx(baseline),"same camera travel with "+mode+" for "+str(step))
	# When the stick is already occupied, a new swipe well clear of its
	# ring can start in the lower middle of the phone too.
	press(1,pad,true)
	press(4,sprint,true)
	var middle:Vector2=game.stick.size*Vector2(.40,.60)
	press(7,middle,true)
	pull(7,middle,Vector2(-8,0),3)
	check(game.stick.orbit==7 and game.stick.touch==1 and game.sprint,"free space beside an occupied stick accepts a swipe")
	press(7,middle,false,true)
	check(not game.stick.looking() and game.sprint and game.stick.touch==1,"cancelling look keeps both controls held")
	# The same ID can land again. Even if the platform omits relative
	# movement, the new touch has its own origin and can cross Sprint.
	press(8,start+Vector2(70,-40),true)
	press(7,start,true)
	press(8,start,false)
	check(game.stick.orbit==7,"new look finger takes over from a resting finger")
	var e:=InputEventScreenDrag.new()
	e.index=7
	e.position=sprint
	root.push_input(e,true)
	check(game.stick.delta.is_equal_approx(sprint-start) and game.sprint,"new swipe crosses Sprint without losing travel")
	press(7,sprint,false)
	press(4,sprint,false)
	press(1,pad,false)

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
	for i in 6: await process_frame
	buttons()
	together()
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
