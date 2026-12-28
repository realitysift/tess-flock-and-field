extends CanvasLayer
## What a breakaway and the flow feel like: music that builds, a heartbeat,
## a warning over the ewe, speed lines and a bar. It never moves an animal.
const BANK:="res://assets/flow.bank"
const FRAMES:=165375
const TAIL:=256
const FACE:=preload("res://assets/fonts/Poppins-Bold.ttf")
const INK:=Color("3a1d0fe0")
const GOLD:=Color("ffd76a")
const ALARM:=Color("ff6a2b")
var game
var brain
var feel
var paper:=Control.new()
var layers:Array[AudioStreamPlayer]=[]
var gains:=[0.0,0.0,0.0]
var heart:=AudioStreamPlayer.new()
var seen:=0
var pop:=0.0
var shown:=0.0
var full:=false
var beat:=0
var flash:=0.0
var pins:=0

func setup(owner_game,owner_feel):
	game=owner_game
	feel=owner_feel
	brain=game.sim.trouble
	name="Thrill"
	add_child(paper)
	paper.mouse_filter=Control.MOUSE_FILTER_IGNORE
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper.draw.connect(picture)
	heart.stream=thud()
	add_child(heart)
	var size:=(FRAMES+TAIL)*2
	var file:=FileAccess.open(BANK,FileAccess.READ)
	if file==null or file.get_length()!=size*3: return
	for i in 3:
		var wav:=AudioStreamWAV.new()
		wav.format=AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate=22050
		wav.data=file.get_buffer(size)
		wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin=0
		wav.loop_end=FRAMES
		var p:=AudioStreamPlayer.new()
		p.stream=wav
		p.volume_linear=0.0
		add_child(p)
		layers.append(p)
	for p in layers: p.play()

func _notification(what):
	if what in [NOTIFICATION_DISABLED,NOTIFICATION_ENABLED]:
		for p in layers: p.stream_paused=what==NOTIFICATION_DISABLED
		visible=what==NOTIFICATION_ENABLED

static func thud()->AudioStreamWAV:
	var rate:=11025
	var n:=int(rate*.24)
	var data:=PackedByteArray()
	data.resize(n*2)
	var phase:=0.0
	for i in n:
		var t:=float(i)/rate
		phase+=TAU*(48.0+70.0*exp(-t*40.0))/rate
		data.encode_s16(i*2,int(sin(phase)*exp(-t*15.0)*minf(1,t*500)*30000))
	var wav:=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=rate
	wav.data=data
	return wav

func loud()->float:
	var s:Dictionary=game.profile.settings
	return 0.0 if s.mute else float(s.master)*float(s.sfx)

func thump(gain:float,pitch:=1.0):
	if loud()<=0: return
	heart.volume_linear=loud()*gain
	heart.pitch_scale=pitch
	heart.play()

func widen()->float:
	return 5.0*brain.flow+(4.0 if brain.who!=null else 0.0)

# After the simulation tick.
func tick():
	if brain.event_id!=seen:
		seen=brain.event_id
		match brain.event:
			"bolt":
				pop=0.0
				beat=0
				game.sound.cue("bleat",{"gain":1.0,"pitch":1.1})
				thump(1.0,.8)
				feel.buzz(90)
			"caught":
				flash=1.0
				feel.ring_bell(minf(1,.35+.13*brain.streak),1.0)
				feel.buzz(45)
				var words:String="Lightning!" if brain.quick else "Turned her!"
				if brain.streak>=3: words=str(brain.streak)+" stopped in a row!"
				game.hud.praise(words,clampf(.35+brain.streak*.15,0,1))
				var at:Vector2=brain.last.p
				feel.kick(Vector3(at.x,game.height(at),at.y),Vector3(-brain.dir.x,0,-brain.dir.y)*2.0,14)
			"lost":
				feel.buzz(30)
				thump(.8,.6)
				full=false
				game.hud.praise("She got away!",.3)
	if brain.who!=null:
		beat+=1
		# The heart quickens as she gets further off.
		var gap:=int(lerpf(17,32,clampf(brain.left/float(brain.run),0,1)))
		if beat>=gap:
			beat=0
			thump(.75)
			feel.buzz(12)
	if brain.flow>=.98 and not full:
		full=true
		game.hud.praise("In the flow!",1.0)
	elif brain.flow<.6: full=false

func _process(dt:float):
	if not is_instance_valid(game) or brain==null: return
	var live:bool=game.screen=="active"
	paper.visible=live
	shown=lerpf(shown,brain.flow,1.0-exp(-dt*7.0))
	flash=maxf(0,flash-dt*1.8)
	pop=minf(1,pop+dt*4.0)
	var f:float=shown
	var want:=[.34+.30*f,smoothstep(.12,.5,f)*.62,smoothstep(.5,.9,f)*.72]
	# The tune holds its breath while one is loose.
	if brain.who!=null: want=[.8,want[1]*.25,0.0]
	if not live or game.sim.clock==0: want=[0.0,0.0,0.0]
	if game.sim.won and live: want=[.7,.65,.75]
	for i in layers.size():
		gains[i]=lerpf(gains[i],want[i],1.0-exp(-dt*(9.0 if want[i]<gains[i] else 2.6)))
		layers[i].volume_linear=gains[i]*loud()
	if live: paper.queue_redraw()

func picture():
	var size:=paper.size
	var cam:Camera3D=game.get_node("View")
	var rush:=smoothstep(.45,1.0,shown)*smoothstep(4.0,7.0,game.sim.dog.speed)
	if rush>.02:
		var mid:=size*Vector2(.5,.52)
		var step:=int(Time.get_ticks_msec()/55)
		for i in 16:
			var a:=fposmod((i*7+step*5)*.61803,1.0)*TAU
			var out:=Vector2(cos(a)*size.x*.56,sin(a)*size.y*.60)
			var from:float=.80+.14*fposmod((i+step)*.37,1.0)
			paper.draw_line(mid+out*from,mid+out*1.12,Color(1,1,.94,.20*rush),2.5,true)
	if flash>0: paper.draw_rect(Rect2(Vector2.ZERO,size),Color(1,.88,.45,.16*flash))
	# The bar sits low in the middle, clear of both thumbs.
	var wide:=minf(300,size.x*.26)
	var bar:=Rect2(size.x*.5-wide*.5,size.y-40,wide,16)
	var back:=StyleBoxFlat.new()
	back.bg_color=INK
	back.set_corner_radius_all(11)
	paper.draw_style_box(back,bar.grow(4))
	if shown>.02:
		var fill:=StyleBoxFlat.new()
		fill.set_corner_radius_all(8)
		fill.bg_color=Color("9fce6a").lerp(GOLD,smoothstep(.3,.9,shown))
		if full: fill.bg_color=GOLD.lerp(Color.WHITE,.25+.25*sin(Time.get_ticks_msec()*.012))
		paper.draw_style_box(fill,Rect2(bar.position,Vector2(maxf(16,wide*shown),16)))
	words("FLOW",Vector2(size.x*.5,bar.position.y-9),19,GOLD if full else Color("fff3d6"))
	if brain.who!=null: warn(cam,size)

func words(txt:String,at:Vector2,points:int,tint:Color):
	var w:=FACE.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
	at.x-=w*.5
	paper.draw_string_outline(FACE,at,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,points,8,INK)
	paper.draw_string(FACE,at,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,points,tint)

func warn(cam:Camera3D,size:Vector2):
	pins+=1
	var s=brain.who
	var target:=Vector3(s.p.x,game.height(s.p)+1.35,s.p.y)
	var local:=cam.to_local(target)
	var mid:=size*.5
	var point:=cam.unproject_position(target) if local.z<-.1 else mid+Vector2(local.x,.4).normalized()*size.length()
	var outside:=local.z>=-.1 or not Rect2(60,120,size.x-120,size.y-230).has_point(point)
	var aim:=(point-mid).normalized()
	if outside:
		# Keep to the open band between the top panels and the thumbs.
		point=mid+aim*minf((mid.x-84)/maxf(absf(aim.x),.001),size.y*.20/maxf(absf(aim.y),.001))
	var r:=(34.0 if outside else 28.0)*(1.0+.5*sin(pop*PI))
	var time:=clampf(brain.left/float(brain.run),0,1)
	if outside:
		var tip:=PackedVector2Array()
		for q in [Vector2(r+24,0),Vector2(r+4,17),Vector2(r+4,-17)]: tip.append(point+q.rotated(aim.angle()))
		paper.draw_colored_polygon(tip,ALARM)
	paper.draw_circle(point,r+5,INK,true,-1,true)
	paper.draw_circle(point,r,ALARM,true,-1,true)
	paper.draw_arc(point,r+2,-PI/2,-PI/2+TAU*time,40,GOLD,6,true)
	words("!",point+Vector2(0,r*.52),int(r*1.4),Color.WHITE)
