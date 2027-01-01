extends "res://game/core/play_test.gd"
## Tap again while the previous page is still visible. A fading button must
## never take a press, including just before entering the first paddock.
func tap(label:String):
	for b in game.hud.root.find_children("*","Button",true,false):
		if b.text==label:
			var point:Vector2=b.get_global_rect().get_center()
			touch(6,point,true)
			touch(6,point,false)
			return
	verify(false,"missing "+label)

func run():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	root.size=Vector2i(1280,720)
	game=preload("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	for i in 45: await process_frame
	tap("Dogs")
	for i in 3: await process_frame
	var book=game.hud
	verify(book.local_page=="dogs" and book.root.modulate.a>0 and book.root.modulate.a<1,"easing into kennel")
	for b in book.previous.find_children("*","Button",true,false):
		verify(b.get_mouse_filter_with_override()==Control.MOUSE_FILTER_IGNORE,"old "+b.text+" cannot steal a tap")
	for dog in ["Fern","Bracken","Moss"]:
		tap(dog)
		for i in 3: await process_frame
		verify(game.profile.selected_dog==dog.to_lower(),"quick preview "+dog)
	tap("Back")
	for i in 3: await process_frame
	verify(game.profile.selected_dog=="tess" and book.local_page=="","Back restores Tess")
	tap("Choose a job")
	for i in 3: await process_frame
	verify(book.local_page=="jobs","map immediately reachable")
	tap("Back")
	for i in 3: await process_frame
	tap("Play / Continue")
	for i in 16: await process_frame
	verify(game.screen=="active" and not is_instance_valid(book.previous),"no lingering menu")
	verify(book.root.modulate.a==1. and game.stick.touch==-1 and game.stick.orbit==-1,"HUD opaque and inputs clear")
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(160)
	game.queue_free()
	for i in 4: await process_frame
	print("MENU TURN failures ",failures)
	quit(failures)
