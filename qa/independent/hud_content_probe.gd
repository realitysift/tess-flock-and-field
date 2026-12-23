extends SceneTree
## Actual installed level objective/hint copy, explicit logical landscape geometry.
## No physical device DPI or real image/raster claim.
var failures:=0
var cases:=0
func _initialize():
	run.call_deferred()
func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	for resolution in [Vector2i(1280,720),Vector2i(1600,720)]:
		root.size=resolution
		await process_frame
		var hud=load("res://game/ui/hud.gd").new()
		root.add_child(hud)
		await process_frame
		var tallest:=0.0
		for file in DirAccess.get_files_at("res://content/levels"):
			if not file.ends_with(".json"): continue
			var level=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/"+file))
			var texts:Array=["","Hold back while the flock settles.","Circle wide and guide them towards the pen."]
			for step in level.tutorial: texts.append(step.text)
			for t in texts:
				hud.present({"screen":"active","objective":level.objective,"count":level.sheep.size()-1,"total":level.sheep.size(),"calm":0.8,"hint":t,"settings":{"timer":true},"seconds":365,"can_bark":true,"can_nip":true})
				for i in 12: await process_frame
				var header:Rect2=hud.root.get_child(0).get_global_rect()
				var actions:Rect2=hud.root.get_child(2).get_global_rect()
				tallest=maxf(tallest,header.size.y)
				var ok=header.size.y<=resolution.y*.28 and not header.intersects(actions)
				for p in [Vector2(145,575),Vector2(180,540),Vector2(170,350)]:
					ok=ok and not header.has_point(p)
				if not ok:
					failures+=1
					print("FAIL ",resolution," ",level.id," hint=",t," header=",header)
				cases+=1
		print("VIEWPORT ",resolution," max header height=",tallest)
		hud.queue_free()
		for i in 3:await process_frame
	print("HUD CONTENT CASES ",cases," FAILURES ",failures)
	quit(1 if failures else 0)
