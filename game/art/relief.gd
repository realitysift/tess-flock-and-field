extends RefCounted
## The lie of the land inside a field. Looks only: animals still move on a
## flat plan, so target times and recorded drives never change. Crazy Fields
## humps are the exception, and the simulation knows about those itself.
##
## Four long soft waves. Their lengths are Fibonacci numbers and each is
## turned from the last by the golden angle, the way a sunflower sets its
## seeds, so they never line up and never repeat across a field.
const WAVES:=[34.0,21.0,13.0,8.0]
const SHARE:=[.42,.29,.18,.11]
const GOLDEN:=2.39996323
const CLEAR:=1.3 # flat this close to anything that stands on the ground
const EASE:=6.5  # and back to full rolls by here
const Hills=preload("res://game/sim/flock.gd")
var origin:=Vector2.ZERO
var size:=Vector2i.ZERO
var heights:=PackedFloat32Array()
var top:=0.0

func shape(level:Dictionary,mounds:Array[Vector4]):
	var b:Array=level.bounds
	origin=Vector2(b[0],b[1])
	size=Vector2i(ceili(b[2]-b[0])+1,ceili(b[3]-b[1])+1)
	heights.resize(size.x*size.y)
	heights.fill(0.0)
	top=0.0
	var amount:float=level.get("roll",1.35)
	var turn:=fposmod(float(level.get("seed",1))*.618034,1.0)*TAU
	var lines:=[]
	for seg in level.get("fences",[]): lines.append([Vector2(seg.a[0],seg.a[1]),Vector2(seg.b[0],seg.b[1])])
	for gate in level.get("gates",[]): lines.append([Vector2(gate.a[0],gate.a[1]),Vector2(gate.b[0],gate.b[1])])
	var rounds:=[]
	for ob in level.get("obstacles",[]): rounds.append(Vector3(ob.p[0],ob.p[1],ob.r))
	var axes:=[]
	for k in WAVES.size(): axes.append(Vector2.RIGHT.rotated(turn+GOLDEN*k)*TAU/WAVES[k])
	for y in size.y:
		for x in size.x:
			var p:=origin+Vector2(x,y)
			var h:=0.0
			if not mounds.is_empty(): h=Hills.rise_at(mounds,p)
			else:
				var near:=EASE
				for line in lines:
					near=minf(near,p.distance_to(Geometry2D.get_closest_point_to_segment(p,line[0],line[1])))
					if near<CLEAR: break
				if near>=CLEAR:
					for r in rounds: near=minf(near,p.distance_to(Vector2(r.x,r.y))-r.z)
				var open:=smoothstep(CLEAR,EASE,near)
				if open>0.0:
					for k in WAVES.size(): h+=SHARE[k]*(.5+.5*sin(p.dot(axes[k])+turn*(k+1)))
					h*=amount*open
			heights[y*size.x+x]=h
			top=maxf(top,h)

func at(p:Vector2)->float:
	if heights.is_empty(): return 0.0
	var q:=p-origin
	if q.x<=0.0 or q.y<=0.0 or q.x>=size.x-1 or q.y>=size.y-1: return 0.0
	var x:=int(q.x)
	var y:=int(q.y)
	var u:=q.x-x
	var v:=q.y-y
	var i:=y*size.x+x
	return lerpf(lerpf(heights[i],heights[i+1],u),lerpf(heights[i+size.x],heights[i+size.x+1],u),v)

# How steeply the ground climbs in the way something is facing.
func climb(p:Vector2,way:Vector2)->float:
	return (at(p+way*.45)-at(p-way*.45))/.9

func texture()->ImageTexture:
	var image:=Image.create_from_data(size.x,size.y,false,Image.FORMAT_RF,heights.to_byte_array())
	image.convert(Image.FORMAT_RH)
	return ImageTexture.create_from_image(image)
