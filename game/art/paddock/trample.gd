extends RefCounted
## World-aligned grass pressure. Red and green store outward lean, blue
## stores compression. One filtered sample serves all animals on both layers.
const SIZE:=80
const SCALE:=4.
const REST:=Color(.5,.5,0.,1.)
const ALL:=Rect2i(0,0,SIZE,SIZE)
var field:=Image.create(SIZE,SIZE,false,Image.FORMAT_RGBA8)
var spare:=Image.create(SIZE,SIZE,false,Image.FORMAT_RGBA8)
var wash:=Image.create(SIZE,SIZE,false,Image.FORMAT_RGBA8)
var stamps:Array[Image]=[]
var origin:=Vector2i.ZERO
var texture:ImageTexture

func _init():
	field.fill(REST)
	texture=ImageTexture.create_from_image(field)
	# Quarter-texel centres keep slow steps from snapping to the grid.
	for k in 16:
		var brush:=Image.create(9,9,false,Image.FORMAT_RGBA8)
		for y in 9:
			for x in 9:
				var d:=Vector2(x-4,y-4)-Vector2(k%4,k>>2)*.25
				var r:=d.length()/SCALE
				var push:=d.normalized()*.5
				brush.set_pixel(x,y,Color(.5+push.x,.5+push.y,1.-smoothstep(.05,.76,r),1.-smoothstep(.56,.8,r)))
		stamps.append(brush)

func stamp(at:Vector3):
	var p:=Vector2i((Vector2(at.x,at.z)*(4.*SCALE)).round())-origin*4
	var corner:=Vector2i(p.x>>2,p.y>>2)-Vector2i(4,4)
	if not ALL.intersects(Rect2i(corner,Vector2i(9,9))): return
	field.blend_rect(stamps[(p.x&3)+4*(p.y&3)],Rect2i(0,0,9,9),corner)

func paint(dog:Vector3,flock:Array,dt:float)->Vector2:
	var next:=Vector2i((Vector2(dog.x,dog.z)*SCALE).round())-Vector2i(SIZE/2,SIZE/2)
	if origin!=next:
		spare.fill(REST)
		spare.blit_rect(field,ALL,origin-next)
		var old:=field
		field=spare
		spare=old
		origin=next
	# Recover 95% in a second, independent of the render rate.
	wash.fill(Color(.5,.5,0.,1.-exp(-3.*dt)))
	field.blend_rect(wash,ALL,Vector2i.ZERO)
	for actor in flock: stamp(actor.get_global_transform_interpolated().origin)
	stamp(dog)
	texture.update(field)
	return Vector2(origin)-Vector2(.5,.5)
