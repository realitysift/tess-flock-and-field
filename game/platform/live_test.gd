extends "res://game/core/play_test.gd"
## Run only after campaign_test.gd has really unlocked all jobs. Drive the
## normal field loop with two touches. Never substitute fixed FPS for live
## wall time or treat a headless dry run as a rendering measurement.
const PAD:=Vector2(170,530)
const LOOK:=Vector2(820,320)

func drive(job:int,seconds:float,rendered:bool):
	var load_start:=Time.get_ticks_usec()
	game.begin(job)
	if game.index!=job or game.screen!="active":
		verify(false,"campaign unlocked before profiling")
		return
	if rendered: await RenderingServer.frame_post_draw
	else: await process_frame
	var open_us:=Time.get_ticks_usec()-load_start
	for i in 8: await process_frame
	var sprint:Vector2=game.hud.action_buttons.sprint.get_global_rect().get_center()
	var start:=Time.get_ticks_usec()
	var last:=start
	var base:int=game.sim.ticks
	var frames:=PackedInt64Array()
	var first_motion:=-1
	var first_delay:=-1
	var long_frames:=0
	var draws:=0
	var running:=false
	var turning:=false
	var prev:=LOOK
	var peak:=0.0
	var max_turn:=0.0
	var initial_yaw:float=game.yaw
	touch(11,PAD,true)
	touch(12,LOOK,true)
	while last-start<seconds*1000000:
		var t:=(last-start)/1e6
		var position:=LOOK+Vector2(145*sin(t*.76),110*sin(t*.43))
		drag(12,position,position-prev)
		prev=position
		# Walk in, loop around the flock and reverse. Move in camera space.
		var stick:=Vector2.UP.rotated(.62*t+sin(t*.58)*.37)*(39 if fmod(t,7.0)<3 else 82)
		drag(11,PAD+stick,stick)
		var sprinting:=fmod(t,7.0)>5
		if sprinting!=running:
			running=sprinting
			touch(13,sprint,running)
		turning=turning or (game.stick.touch==11 and game.stick.orbit==12 and game.sprint)
		if rendered: await RenderingServer.frame_post_draw
		else: await process_frame
		var now:=Time.get_ticks_usec()
		frames.append(now-last)
		if now-last>33333: long_frames+=1
		last=now
		if first_motion<0 and game.sim.path_length>0.0:
			first_motion=frames.size()
			first_delay=now-start
		peak=maxf(peak,game.sim.dog.speed)
		max_turn=maxf(max_turn,absf(angle_difference(initial_yaw,game.yaw)))
		draws=maxi(draws,int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	if running: touch(13,sprint,false)
	touch(11,PAD,false)
	touch(12,prev,false)
	verify(game.stick.touch==-1 and game.stick.orbit==-1 and not game.sprint,"release after overlapping controls")
	verify(game.sim.path_length>1 and first_motion>0 and max_turn>.1 and turning,"motion, orbit and simultaneous sprint")
	if not rendered:
		print("HEADLESS control rehearsal only ",game.sim.level.id)
		return
	frames.sort()
	var n:=frames.size()
	print("LIVE_GL ",game.sim.level.id," sheep ",game.flock.size()," ",game.profile.settings.quality," size ",root.size," wall_us ",last-start," ticks ",game.sim.ticks-base," frames ",n," p50_us ",frames[(n-1)>>1]," p95_us ",frames[ceili(n*.95)-1]," p99_us ",frames[ceili(n*.99)-1]," over33ms ",long_frames," open_to_draw_us ",open_us," first_state_draw ",first_motion," delay_us ",first_delay," peak_mps ",peak," max_turn ",max_turn," max_draw_calls ",draws," static_bytes ",OS.get_static_memory_usage())

func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	for i in 4: await process_frame
	var rendered:=DisplayServer.get_name()!="headless"
	if not game.jobs.back().unlocked or game.profile.best.size()!=game.jobs.size():
		print("FAIL run the campaign first")
		quit(2)
		return
	for job in [0,game.jobs.size()-1]:
		await drive(job,30.0 if rendered else 6.0,rendered)
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(150)
	game.queue_free()
	for i in 4: await process_frame
	print("LIVE failures ",failures)
	quit(failures)
