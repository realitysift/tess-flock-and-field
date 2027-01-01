extends "res://game/core/play_test.gd"
## Real viewport presses, fixed 60 Hz. Compare identical travel, including
## acceleration, with a second thumb on the camera. No actor reposition.
const START:=Vector2(170,530)
const LOOK:=Vector2(792,300)
const DT:=1.0/60

func trial(px:int,boost:bool):
	game.begin(0)
	for i in 4: await process_frame
	var button:Vector2=game.hud.action_buttons.sprint.get_global_rect().get_center()
	touch(1,START,true)
	drag(1,START+Vector2.UP*px,Vector2.UP*px)
	touch(2,LOOK,true)
	if boost: touch(3,button,true)
	var onset:=-1
	var mismatches:=0
	var peak_accel:=0.0
	var last:=0.0
	for i in 60:
		game._physics_process(DT)
		var speed:float=game.sim.dog.speed
		peak_accel=maxf(peak_accel,(speed-last)/DT)
		last=speed
		if game.sprint!=boost or game.stick.touch!=1 or game.stick.orbit!=2: mismatches+=1
		if game.stick.gallop!=(boost and speed>=5.55) or (game.stick.pace>=0)!=boost: mismatches+=1
		if speed>.055 and absf(speed-game.hero.player.speed_scale*game.hero.speeds[game.hero.pose])>.005: mismatches+=1
		if onset<0 and game.hero.pose=="sprint": onset=i+1
		await process_frame
	var travel:float=game.sim.path_length
	print("THROW ",px," held ",boost," metres ",travel," speed ",last," pose ",game.hero.pose," sprint_tick ",onset," peak_accel ",peak_accel)
	verify(mismatches==0 and peak_accel<14.51,"bounded acceleration, ownership and matching clip speed")
	if boost and px>=40: verify(onset>0 and onset<=24 and last>5.9 and last<7.51,"gold ring or higher reaches gallop")
	if px==5: verify(travel==0,"dead zone")
	if boost and px==84:
		verify(game.hero.gesture.tuck>.9 and game.feel.next_bit>=4,"full sprint reaches forward and kicks turf")
	if not boost: verify(game.hero.gesture.tuck<.01,"normal run keeps natural neck position")
	if boost: touch(3,button,false)
	# Release is immediate. Tess still has momentum. Pin every 60 Hz step
	# to the approved dry-grass braking curve, including the old tick 14.
	var cruise:float=5*game.stick.axis.length()
	var expected:=last
	var clean_release:=true
	for i in 18:
		var grip:=lerpf(23.,10.5,smoothstep(3.,6.,expected))
		expected=move_toward(expected,cruise,grip*DT)
		game._physics_process(DT)
		await process_frame
		if game.sprint or game.stick.pace!=-1 or game.stick.touch!=1 or game.stick.orbit!=2:
			clean_release=false
		if absf(game.sim.dog.speed-expected)>=.01:
			print("Release mismatch at ",px," px, tick ",i+1," expected ",expected," got ",game.sim.dog.speed)
			clean_release=false
	verify(clean_release,"immediate Sprint release, both thumbs retained and exact braking curve")
	verify(not game.sprint and game.stick.pace==-1 and absf(game.sim.dog.speed-5*game.stick.axis.length())<.01,"lift only Sprint to return to normal")
	touch(2,LOOK,false)
	touch(1,START+Vector2.UP*px,false)
	for i in 22:
		game._physics_process(DT)
		await process_frame
	verify(game.hero.pose=="idle" and game.sim.dog.speed<.01,"released")
	verify(game.hero.gesture.tuck<.01,"sprint posture eases back to rest")
	return travel

func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	for px in [5,24,40,64,84]:
		var normal:float=await trial(px,false)
		var fast:float=await trial(px,true)
		if px>=40: verify(fast>normal*1.30,"sprint distance")
		if px==40: verify(fast>normal*2.2,"clear pace change at teaching ring")
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(160)
	game.queue_free()
	for i in 4: await process_frame
	print("SPRINT failures ",failures)
	quit(1 if failures else 0)
