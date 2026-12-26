extends RefCounted
## Painted scenery outside the rails. All buildings share one opaque batch.
var world
var origin:Vector3
var axes:Basis
var rng:=RandomNumberGenerator.new()
const LIME:=Color("f4d9a8")
const OAK:=Color("694331")
const SLATE:=Color("46516a")
const GLASS:=Color("354053")

func _init(field):
    world=field
    rng.seed=817

func site(p:Vector3,yaw:float):
    origin=p
    axes=Basis(Vector3.UP,yaw)

func block(p:Vector3,size:Vector3,tint:Color,turn:=Basis.IDENTITY):
    world._put("masonry",origin+axes*p,size,tint,axes*turn)

func roof(half:float,depth:float,eaves:float,angle:float,tint:Color):
    var run:=half+.42
    var ridge:=eaves+half*tan(angle)
    for side in [-1,1]:
        var pitch:=Basis(Vector3.BACK,-side*angle)
        var centre:=Vector3(side*run*.5,ridge-.5*run*tan(angle),0)
        block(centre,Vector3(run/cos(angle),.19,depth+.78),tint,pitch)
        block(centre+Vector3.BACK*(depth*.5+.41),Vector3(run/cos(angle),.21,.1),LIME,pitch)
        block(Vector3(side*run,ridge-run*tan(angle)-.1,0),Vector3(.14,.21,depth+.88),OAK)
        for row in 5:
            var x:=run*(row+.5)/5
            block(Vector3(x*side,ridge-x*tan(angle)+.11,0),Vector3(.08,.05,depth+.72),tint.lightened(.14),pitch)
    block(Vector3(0,ridge+.08,0),Vector3(.32,.23,depth+.9),tint.lightened(.21))
    for j in 12:
        var dy:=(ridge-eaves)/12
        block(Vector3(0,eaves+dy*(j+.5),0),Vector3(2*half*(1-j/12.0),dy+.02,depth),OAK.lightened(.05*(j%2)))

func barn(p:Vector3):
    site(p+Vector3(-2,0,-2.8),.36)
    # A real recess with a back wall and hay just inside the doors.
    block(Vector3(0,2.1,-3.65),Vector3(10,4.2,.7),Color("392735"))
    block(Vector3(0,3.98,3.6),Vector3(10,.46,.8),Color("d4b68f"))
    for s in [-1,1]:
        block(Vector3(4.5*s,2.1,0),Vector3(1,4.2,8),Color("d5bd98"))
        block(Vector3(3.55*s,1.9,3.52),Vector3(2.9,3.8,.96),Color("ad937f"))
        for j in 10:
            for i in 4:
                var c:=Color("cbab8e").lerp(LIME,rng.randf())
                block(Vector3(s*(2.45+i*.72),.21+j*.414,4.01),Vector3(.69,.38,.09),c)
                block(Vector3(s*5,.21+j*.414,-3+i*1.94+(j%2)*.24),Vector3(.09,.38,1.86),c)
        var hinge:=Vector3(s*2.15,0,4.14)
        var turn:=Basis(Vector3.UP,-s*.55)
        for i in 7:
            block(hinge+turn*Vector3((i+.5)*.29*s,1.8,0),Vector3(.285,3.55,.14),Color("813f2e").lightened((i%3)*.035),turn)
        for y in [.35,3.18]:
            block(hinge+turn*Vector3(s,y,.115),Vector3(2.04,.15,.1),Color("d69559"),turn)
        block(hinge+turn*Vector3(s,1.77,.11),Vector3(3.36,.15,.1),Color("d69559"),turn*Basis(Vector3.BACK,s*.96))
        block(Vector3(s*2.09,1.87,4.1),Vector3(.18,3.74,.22),OAK)
    block(Vector3(0,3.8,4.14),Vector3(5.1,.29,.26),OAK)
    roof(5,8,4.2,.49,SLATE)
    block(Vector3(0,5.08,4.02),Vector3(1.48,1.24,.15),GLASS)
    for y in [4.42,5.74]:
        block(Vector3(0,y,4.12),Vector3(1.74,.13,.12),LIME)
    for i in 8:
        var outside:=i>=3
        var k:=i-3 if outside else i
        var upper:=k>=(3 if outside else 2)
        var x:=5.95+(k%3)*1.48 if outside else -.98+k*1.45
        if upper: x=6.68+(k-3)*1.48 if outside else -.25
        var pos:=Vector3(x,2.0 if upper else .73,3.1 if outside else 2.58)
        var turn:=axes*Basis(Vector3.RIGHT,PI*.5)
        world._put("bale",origin+axes*pos,Vector3(1.48,1.94,1.48),Color("ffbf4a"),turn)
        world._put("bale",origin+axes*(pos+Vector3.BACK*.98),Vector3(.95,.05,.95),Color("df9336"),turn)

func cottage(p:Vector3,yaw:float,tiles:Color):
    site(p,yaw)
    block(Vector3(0,1.6,0),Vector3(7.6,5.2,5.4),LIME)
    roof(3.8,5.4,4.2,.57,tiles)
    block(Vector3(2.44,5.67,-.4),Vector3(.88,2.8,.96),Color("ac6141"))
    block(Vector3(2.44,7.06,-.4),Vector3(1.14,.28,1.2),OAK)
    block(Vector3(0,1.05,2.73),Vector3(1.1,2.1,.14),Color("36605b"))
    for s in [-1,1]:
        for y in [1.32,3.28]:
            var window:=Vector3(s*2.25,y,2.77)
            block(window,Vector3(1.28,1.35,.17),GLASS)
            block(window+Vector3.BACK*.1,Vector3(.1,1.36,.08),LIME)
            block(window+Vector3.BACK*.1,Vector3(1.27,.1,.08),LIME)
            block(window+Vector3.DOWN*.71,Vector3(1.54,.15,.29),OAK)

func church(p:Vector3):
    site(p,.33)
    block(Vector3(0,5,0),Vector3(5,14,5),Color("c7ab92"))
    for y in [6.8,11.8]:
        block(Vector3(0,y,0),Vector3(5.45,.42,5.45),LIME)
    for side in 4:
        axes=Basis(Vector3.UP,.33+side*PI*.5)
        for i in [-1,0,1]:
            block(Vector3(i*1.58,12.41,2.25),Vector3(.82,.92,.6),Color("e5c7a2"))
            block(Vector3(i*.94,9.43,2.51),Vector3(.58,2.46,.14),GLASS)
        block(Vector3(2.36,5.75,2.36),Vector3(.75,14.4,.75),LIME)
    site(p+Vector3(4,0,-2),.33)
    block(Vector3(0,2,0),Vector3(6,6,9),LIME)
    roof(3,9,5,.65,SLATE)

func wall(p:Vector3,yaw:float,length:float):
    site(p,yaw)
    block(Vector3(length*.5,.41,0),Vector3(length,.87,.38),Color("716559"))
    for row in 5:
        var x:=0.0
        while x<length-.04:
            var width:=minf(length-x,rng.randf_range(.43,.98))
            var tint:=Color("968578").lerp(Color("e4cba2"),rng.randf())
            if row==4: tint=tint.lerp(Color("869544"),rng.randf()*.7)
            block(Vector3(x+width*.5,.12+row*.226,0),Vector3(width-.018,.214,rng.randf_range(.48,.62)),tint,Basis(Vector3.BACK,rng.randf_range(-.044,.044)))
            x+=width

func village(bounds:Rect2):
    var north:=Vector3(bounds.get_center().x,0,bounds.position.y)
    cottage(north+Vector3(4,0,-12),.12,Color("9f4935"))
    cottage(north+Vector3(20,0,-11),-.45,SLATE)
    church(north+Vector3(13,1,-23))
    wall(north+Vector3(-3,0,-1.7),0,17)
    wall(Vector3(-12,0,bounds.end.y+1.57),0,18)

# Shared world-space mask. Red is sun, green is wear. The same samples
# tint the ground vertices and shorten the moving grass at either gate.
var stain:Image
var area:Rect2

func paint(level:Dictionary):
    area=world.bounds.grow(2)
    var gates:Array[Vector4]=[]
    for gate in level.gates:
        var a:=Vector2(gate.a[0],gate.a[1])
        var b:=Vector2(gate.b[0],gate.b[1])
        var c:=(a+b)*.5
        var across:=(b-a).normalized()
        gates.append(Vector4(c.x,c.y,across.x,across.y))
    stain=Image.create(128,128,false,Image.FORMAT_RG8)
    for y in 128:
        for x in 128:
            var p:=area.position+area.size*Vector2(x+.5,y+.5)/128.0
            var patch:float=world.noise.get_noise_2dv(p*1.72)
            var pool:=sin(p.y*.42+p.x*.18+patch*1.9)+.58*sin(p.x*.62-p.y*.16)
            var sun:=smoothstep(-1.5,1.42,pool+patch*.85)
            var wear:=0.0
            for g in gates:
                var d:=p-Vector2(g.x,g.y)
                var axis:=Vector2(g.z,g.w)
                var along:=d.dot(axis.orthogonal())
                if absf(along)>9: continue
                var across:=absf(d.dot(axis)-.55*sin(.48*along)-.22*patch)
                var width:=1.1+.86*exp(-absf(along)*.53)
                var scuff:=1.0-smoothstep(width*.5,width+.66,across+patch*.52)
                wear=maxf(wear,scuff*(1-smoothstep(2.2,8.5,absf(along)+patch)))
            stain.set_pixel(x,y,Color(sun,wear,0))

func sample(p:Vector2)->Color:
    var uv:=(p-area.position)/area.size*128
    return stain.get_pixel(clampi(int(uv.x),0,127),clampi(int(uv.y),0,127))

func pasture(p:Vector2,grain:float)->Color:
    var mask:=sample(p)
    var grass:=Color("487840").lerp(Color("a6b958"),.2+.58*mask.r)
    var soil:=Color("9c6340").lerp(Color("e0a26e"),.5+grain)
    return grass.lerp(soil,mask.g).lightened(clampf(grain*.19,0,.15))
