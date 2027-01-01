extends RefCounted
## The painted valley sits beside the live 3D dog.
static func paint(panel:Control):
	var s:=panel.size
	# Inset the picture inside the wooden edge. Keep the text side in shade.
	var w:=s.x-9.
	var h:=s.y-9.
	panel.draw_texture_rect(preload("res://game/ui/weald.svg"),Rect2(9,9,w-9,h-9),false)
	var dark:=Color("193830f8")
	var light:=Color("452d223a")
	panel.draw_polygon(PackedVector2Array([Vector2(9,9),Vector2(w,9),Vector2(w,h),Vector2(9,h)]),
		PackedColorArray([dark,light,light,dark]))
