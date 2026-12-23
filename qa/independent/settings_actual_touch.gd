extends "res://game/core/play_test.gd"
# Independent PR #71 regression: real HUD buttons, real game profile, prior
# earned QA profile in isolated XDG location. No player-data or score writes.
const CUSTOM={"master":0.2,"ambience":0.1,"sfx":0.3,"sensitivity":1.8,"quality":"high","mute":true,"hints":false,"timer":true,"music":0.37}
const DEFAULTS={"master":0.85,"ambience":0.55,"sfx":0.8,"sensitivity":1.0,"quality":"balanced","mute":false,"hints":true,"timer":false,"music":0.37}
func settle():
	for i in 5: await process_frame
func tap(label:String):
	await settle()
	var b:Button
	for child in game.hud.root.find_children("*","Button",true,false):
		if child.text==label and child.is_visible_in_tree(): b=child; break
	verify(b!=null,"button "+label)
	if b==null: return
	for scroll in game.hud.root.find_children("*","ScrollContainer",true,false):
		if scroll.is_ancestor_of(b) and scroll.is_visible_in_tree():
			scroll.ensure_control_visible(b)
			await settle()
			verify(scroll.get_global_rect().encloses(b.get_global_rect()),"scroll reach "+label)
	var point:=b.get_global_rect().get_center()
	verify(root.get_visible_rect().has_point(point),"viewport centre "+label)
	touch(13,point,true)
	touch(13,point,false)
	await settle()
func same_settings(expected:Dictionary)->bool:
	for key in expected:
		var a:Variant=game.profile.settings[key]
		var b:Variant=expected[key]
		if typeof(a)==TYPE_FLOAT or typeof(a)==TYPE_INT:
			if not is_equal_approx(float(a),float(b)): return false
		elif a!=b: return false
	return true
func run():
	if "--test-profile" not in OS.get_cmdline_user_args():quit(2);return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(960,540)
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await settle()
	var earned:Dictionary=game.profile.best.duplicate()
	verify(earned.size()==12,"earned profile loaded")
	if earned.size()!=12: quit(2);return
	for origin in ["title","paused"]:
		if origin=="paused":
			game.command("play")
			game.command("pause")
		game.command("settings",CUSTOM)
		for i in 15:game._physics_process(1.0/60)
		await tap("Settings")
		verify(game.hud.local_page=="settings","settings page "+origin)
		var visible_scrolls:=0
		for s in game.hud.root.find_children("*","ScrollContainer",true,false):
			print("SCROLL ",s.get_path()," visible=",s.is_visible_in_tree())
			if s.is_visible_in_tree(): visible_scrolls+=1
		verify(visible_scrolls==1,"one visible settings scroll")
		await tap("Reset settings")
		await tap("Cancel")
		verify(same_settings(CUSTOM) and game.profile.best==earned,"cancel preserves profile")
		await tap("Reset settings")
		await tap("Restore defaults")
		verify(same_settings(DEFAULTS) and game.profile.best==earned,"reset preserves earned scores and hidden music")
		for i in 15: game._physics_process(1.0/60)
		var disk:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("user://fields-test.json"))
		var same_scores:bool=disk.best.size()==earned.size()
		for id in earned: same_scores=same_scores and int(disk.best.get(id,0))==earned[id]
		verify(same_scores and is_equal_approx(float(disk.settings.music),0.37) and disk.settings.quality=="balanced" and disk.settings.hints,"reset persisted with earned scores")
		await tap("Back")
		verify(game.screen==origin and game.hud.local_page=="","Back returns "+origin)
	game.command("resume")
	game.hud.present({"screen":"active","objective":"Guide every sheep through the final gate into the pen","count":159,"total":160,"hint":"Give the remaining sheep plenty of space. Move wide around the outside, then walk behind the flock towards the gate.","settings":{"timer":true},"seconds":1234})
	await settle()
	var p:=Vector2(145,222)
	var box:Rect2=game.hud.objective.get_parent().get_parent().get_global_rect()
	print("COMPACT objective ",box," joystick origin=",p)
	touch(5,p,true)
	verify(game.stick.touch==5,"floating joystick captured in valid lower-left start band")
	touch(5,p,false)
	touch(6,Vector2(145,395),true)
	verify(game.stick.touch==6,"nominal bottom joystick works")
	touch(6,Vector2(145,395),false)
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(140)
	game.queue_free()
	await settle()
	print("ACTUAL SETTINGS failures ",failures)
	quit(failures)
