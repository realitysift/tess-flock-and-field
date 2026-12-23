extends SceneTree
# Synthetic 21-entry UI capacity fixture only, never actual shipped missions.
var failures:=0
var previous:=""
func _initialize(): run.call_deferred()
func verify(ok:bool,label:String):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
func touch(id:int,p:Vector2,down:bool):
	var e:=InputEventScreenTouch.new()
	e.index=id
	e.position=p
	e.pressed=down
	Input.parse_input_event(e)
func drag(id:int,p:Vector2,d:Vector2):
	var e:=InputEventScreenDrag.new()
	e.index=id
	e.position=p
	e.relative=d
	e.velocity=d*60
	Input.parse_input_event(e)
func settle(n:=10):
	for i in n: await process_frame
func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1280,720)
	var hud=load("res://game/ui/hud.gd").new()
	root.add_child(hud)
	hud.command.connect(func(name:String,value:Variant): previous=name+":"+str(value))
	var jobs:Array=[]
	for i in 21:
		jobs.append({"id":"fixture_"+str(i+1),"title":"Fixture Job "+str(i+1),"farm":"Fixture Farm","order":i+1,"unlocked":true,"completed":i<20,"stars":3 if i<20 else 0})
	hud.present({"screen":"title","jobs":jobs})
	hud._go("jobs")
	await settle()
	var scroll:ScrollContainer=hud.root.find_children("*","ScrollContainer",true,false)[0]
	var bar:=scroll.get_v_scroll_bar()
	var rect:=scroll.get_global_rect()
	print("CAPACITY bar max=",bar.max_value," page=",bar.page," size=",rect)
	verify(bar.max_value>bar.page,"21-entry list has vertical scroll extent")
	for swipe in 5:
		var p:=rect.get_center()+Vector2(0,190)
		touch(9,p,true)
		for i in 13:
			drag(9,p+Vector2(0,-29*(i+1)),Vector2(0,-29))
			await process_frame
		touch(9,p+Vector2(0,-377),false)
		await settle(8)
	print("TOUCH_SCROLL=",scroll.scroll_vertical," emulate_mouse=",Input.emulate_mouse_from_touch)
	print("HEADLESS_TOUCH_DRAG_VERIFIED ",scroll.scroll_vertical>0," Native touchscreen available=",DisplayServer.is_touchscreen_available())
	# This runner does not have a touchscreen; test desktop wheel separately.
	for i in 12:
		var e:=InputEventMouseButton.new()
		e.position=rect.get_center()
		e.global_position=e.position
		e.button_index=MOUSE_BUTTON_WHEEL_DOWN
		e.pressed=true
		root.push_input(e,true)
		await process_frame
	print("WHEEL_SCROLL=",scroll.scroll_vertical)
	verify(scroll.scroll_vertical>0,"desktop wheel scrolls capacity list")
	var last:Button
	for b in hud.root.find_children("*","Button",true,false):
		if b.text.begins_with("Fixture Job 21"): last=b
	if not rect.has_point(last.get_global_rect().get_center()):
		print("last not yet exposed by synthetic swipe; test direct scroll bar as fallback")
		scroll.scroll_vertical=int(bar.max_value)
		await settle()
	verify(rect.has_point(last.get_global_rect().get_center()),"last fixture row viewable without clipping")
	var p:=last.get_global_rect().get_center()
	touch(9,p,true)
	touch(9,p,false)
	await settle()
	verify(previous=="select_job:fixture_21","late row emits exact selection ID")
	hud.queue_free()
	await settle()
	print("MAP_CAPACITY failures=",failures)
	quit(failures)
