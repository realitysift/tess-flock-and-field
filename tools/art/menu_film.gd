extends "res://game/core/play_test.gd"
## Same eight seconds, same viewport taps, before and after a menu change.
## Use the isolated test profile. Run headlessly too to check target placement.
func tap(label:String):
	for b in game.hud.root.find_children("*","Button",true,false):
		if b.text==label and b.is_visible_in_tree():
			var box:Rect2=b.get_global_rect()
			print("TARGET ",label," ",box)
			verify(game.hud.root.get_global_rect().encloses(box),label+" fits")
			touch(5,box.get_center(),true)
			touch(5,box.get_center(),false)
			return
	verify(false,"missing "+label)

func run():
	if "--test-profile" not in OS.get_cmdline_user_args():
		quit(2)
		return
	if DisplayServer.get_name()=="headless":
		var dims:=OS.get_environment("FIELDS_TEST_SIZE").split("x")
		root.size=Vector2i(int(dims[0]),int(dims[1])) if dims.size()==2 else Vector2i(1280,720)
	game=preload("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	for frame in 192:
		await process_frame
		match frame:
			24: tap("Choose a job")
			48:
				verify(game.hud.local_page=="jobs","map open")
				tap("Down")
			80: tap("Back")
			103: tap("Dogs")
			132:
				verify(game.hud.local_page=="dogs","dogs open")
				tap("Moss")
			150:
				verify(game.profile.selected_dog=="moss","preview changed")
				tap("Bracken")
			174: tap("Back")
	verify(game.hud.local_page=="" and game.profile.selected_dog=="tess","Back keeps Tess")
	verify(game.sim.ticks==0,"menu never starts a drive")
	print("MENU FILM failures ",failures)
	quit(failures)
