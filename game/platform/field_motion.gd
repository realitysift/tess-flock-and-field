extends SceneTree
# External QA: unchanged scene/camera, repeat exact viewport touch on two builds.
const PAD:=Vector2(170,530)
var game
func _initialize(): run.call_deferred()
func touch(id:int,p:Vector2,down:bool):
 var e:=InputEventScreenTouch.new(); e.index=id; e.position=p; e.pressed=down; root.push_input(e,true)
func drag(id:int,p:Vector2,delta:Vector2):
 var e:=InputEventScreenDrag.new(); e.index=id; e.position=p; e.relative=delta; root.push_input(e,true)
func run():
 if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
 game=load("res://game/core/field.tscn").instantiate(); root.add_child(game); game.set_physics_process(false); game.begin(0)
 for i in 6: await process_frame
 var sprint:Vector2=game.hud.action_buttons.sprint.get_global_rect().get_center()
 var out:=OS.get_environment("FIELDS_CAPTURE")
 var drawn:=DisplayServer.get_name()!="headless"
 var last:=Vector2.ZERO
 var focus:Vector2=game.hud.action_buttons.crouch.get_global_rect().get_center()
 if "--hud" in OS.get_cmdline_user_args():
  if not drawn or out=="": quit(2);return
  for state in ["rest","held","lifted"]:
   if state!="rest": touch(2,sprint,state=="held")
   for i in 3: await RenderingServer.frame_post_draw
   if game.sprint!=(state=="held"): quit(3);return
   if root.get_texture().get_image().save_png(out+"/"+state+".png")!=OK: quit(4);return
  game.sound.cue("ambience",{"enabled":false})
  OS.delay_msec(350)
  game.queue_free()
  for i in 4: await process_frame
  quit(0)
  return
 # The optional replay releases Sprint before the stick, then
 # reverses into Focus two ticks after a partial-throw sprint.
 var stagger:="--stagger" in OS.get_cmdline_user_args()
 var reach:=40.0 if stagger else 84.0
 for t in 390:
  if t==0: touch(1,PAD,true)
  var target:=Vector2.UP*24 if t<30 else (Vector2.UP*40 if t<120 else (Vector2.RIGHT*40 if t<150 else Vector2.DOWN*40))
  if t==60: touch(2,sprint,true)
  if t==120: touch(2,sprint,false)
  if t==180: touch(1,PAD+last,false)
  if t<180 and last!=target: drag(1,PAD+target,target-last);last=target
  if t in [210,275]:
   touch(1,PAD,true)
   var run:=Vector2.UP*(84.0 if t==210 else reach)
   drag(1,PAD+run,run)
   touch(2,sprint,true)
  if t==(245 if stagger else 255): touch(2,sprint,false)
  if t==255:
   touch(1,PAD+Vector2.UP*84,false)
  if t==(335 if stagger else 337): touch(2,sprint,false)
  if t==337:
   drag(1,PAD+Vector2.DOWN*reach,Vector2.DOWN*(reach*2))
   touch(3,focus,true)
  if t==365:
   touch(3,focus,false)
   touch(1,PAD+Vector2.DOWN*reach,false)
  game._physics_process(1.0/60)
  if stagger or t in [0,29,59,82,119,149,179,209,254,274,315,336,354,389]:
   print("INPUT_COMPARE tick=%d pose=%s speed=%.4f travel=%.4f sprint=%s axis=%s"%[t,game.hero.pose,game.sim.dog.speed,game.sim.path_length,game.sprint,game.stick.axis])
  var frame:=(t>=246 and t<=300) or (t>=335 and t<=365)
  if not stagger or "--full" in OS.get_cmdline_user_args(): frame=frame or t%3==0 or t in [29,59,82,119,149,179,209]
  if drawn and out!="" and frame:
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png(out+"/frame-%03d.png"%t)
  else: await process_frame
 if game.stick.touch!=-1 or game.sprint or game.sim.dog.speed>.01: quit(1);return
 game.sound.cue("pause",{});game.sound.cue("ambience",{"enabled":false});OS.delay_msec(350);game.queue_free()
 for i in 4: await process_frame
 quit(0)
