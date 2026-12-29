extends RefCounted
## Locations in the opening view. Level geometry stays in the simulation.
const N=preload("res://game/art/nature.gd")
var barn:Vector3
var landmark:Vector3
var cottages:Array[Vector3]=[]
var gap:float
var job:String
var sun_angles:=Vector3(-28,-88,0)
var spawn:Vector2
var flowers:=PackedVector3Array()
var walls:Array[Vector3]=[] # x, z, length
var b:Rect2

# Keep the new sheets local to First Paddock during the art review.
func materials()->Texture2D:
    return load("res://game/art/paddock/ragstone.webp" if job=="first_paddock" else "res://game/art/paddock/surfaces.webp")

func foliage()->Texture2D:
    return load("res://game/art/paddock/hawthorn.webp" if job=="first_paddock" else "res://game/art/paddock/sprays.webp")

func _init(world,level:Dictionary):
    b=world.bounds
    job=level.id
    if job=="first_paddock": sun_angles=Vector3(-20,-122,0)
    spawn=Vector2(level.dog.p[0],level.dog.p[1])
    var north:=b.position.y
    # Perspective makes the visible width grow with depth. Use the two
    # golden divisions for the skyline and subdivide the space between.
    var width:=(spawn.y-north+16.)*1.86
    var left:=spawn.x-width*.5+N.golden(width)
    var right:=spawn.x-width*.5+N.golden(width,false)
    barn=Vector3(left,0,north-9.3)
    landmark=Vector3(right,0,north-24.)
    cottages.assign([Vector3(left+N.golden(right-left,false),0,north-13.6),
        Vector3(right+14.2,0,north-10.5)])
    if job=="meadow_gate":
        barn.x+=4.
        cottages[0].x+=2.
        cottages[1].x+=2.6
    if level.get("environment","")=="mereworth":
        sun_angles=Vector3(-42,72,0)
        landmark.z=north-19.8
        # Outside the full sprint and survey camera sweep, including the bales.
        barn=Vector3(left+2.,0,north-21.7)
        cottages[0]=Vector3(left+N.golden(right-left),0,north-19.3)
        cottages[1]=landmark+Vector3(14.3,0,-1.)
        if job=="orchard_edge":
            cottages[0].z-=4.
        if job=="long_meadow":
            barn.x-=4.2
            cottages[0].x-=3.5
        if job=="hedge_bend":
            cottages[0].x+=2.6
            barn.z-=4.1
    if job=="market_garden":
        # Low sun over the left shoulder. The farm is a long walk away.
        sun_angles=Vector3(-15,-38,0)
        landmark=Vector3(3.,0,north-60.)
        barn=landmark+Vector3(-14.,0,5.)
        cottages.clear()
    gap=clampf(right+25.,b.position.x+9.,b.end.x-6.)
    if cottages.is_empty(): return
    walls.append(Vector3(cottages[0].x+3.6,north-1.72,10.))
    walls.append(Vector3(spawn.x-6.,b.end.y+1.85,13.))

func grove(world,centre:Vector2,n:int,turn:float,h:float,blossom:=false):
    for k in n:
        var q:Vector2=centre+N.sunflower(k,3.55,turn)
        var foot:=Vector3(q.x,world._height(q),q.y)
        if k==0 and blossom:
            world.border.apple_site=foot
        else:
            world._tree(foot,h*(1. if k==0 else .54+.29*N.spread(k,turn)))

# Bare trees round the farm and scattered along the far headlands.
func december(world):
    world.border.apple_site=landmark
    grove(world,Vector2(landmark.x+15.,landmark.z-6.),8,.4,1.12)
    grove(world,Vector2(landmark.x-27.,landmark.z-2.),7,1.9,1.0)
    grove(world,Vector2(landmark.x-3.,landmark.z-19.),5,.9,1.25)
    grove(world,Vector2(landmark.x+42.,landmark.z-12.),7,2.6,1.1)
    grove(world,Vector2(b.position.x-34.,b.position.y-30.),5,1.2,1.05)
    grove(world,Vector2(b.end.x+22.,4.),3,.7,1.2)
    grove(world,Vector2(b.position.x-20.,14.),3,2.2,1.15)
    grove(world,Vector2(-2.,b.end.y+24.),5,1.4,1.2)

func plant(world):
    if world.winter:
        december(world)
        return
    var north:=b.position.y
    # One sheltering group behind each roof, then two uneven wings around
    # the open view. Leave room behind the rail for the returning camera.
    grove(world,Vector2(barn.x-4.,barn.z-10.7),5,.4,1.37)
    grove(world,Vector2(landmark.x+11.,north-30. if world.mere else north-22.),3,2.4,1.24)
    grove(world,Vector2(landmark.x-6.,north-30.),3,1.2,1.18)
    if world.mere:
        grove(world,Vector2(cottages[0].x+6.,north-6.6),3,.91,.77,true)
        grove(world,Vector2(cottages[0].x,cottages[0].z-10.),5,1.26,.91)
        if job=="orchard_edge":
            grove(world,Vector2(b.end.x+6.,0),5,.8,.93)
    else:
        grove(world,Vector2(cottages[1].x-10.,north-6.1),3,.87,.82,true)
    grove(world,Vector2(spawn.x+2.,b.end.y+9.),5,1.85,1.45)
    for s:float in [-1.,1.]:
        var x:=b.get_center().x+s*(b.size.x*.5+9.)
        grove(world,Vector2(x,b.size.y*.32),3,2.+s,1.16)
        grove(world,Vector2(x,-b.size.y*.15),5,1.3+s,1.12 if s<0. else 1.31)
    for side:Vector2 in [Vector2.UP,Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN]:
        var along:=side.orthogonal()
        var edge:=b.get_center()+side*absf(b.size.dot(side))*.5
        var span:=absf(along.dot(b.size))
        for i in ceili(span):
            var q:=edge+along*(i-span*.5)
            var front:=side==Vector2.UP
            var window:=front and absf(q.x-gap)<6.
            if front and q.x>barn.x-6. and q.x<cottages[1].x+5.: continue
            if side==Vector2.DOWN and absf(q.x-spawn.x)<6.5: continue
            var lift:=.55 if window else 1.+.21*N.meander(i,10.4)
            var p:=q+side*(1.43+N.meander(i,16.3,.28))
            var high:=lift*(1.26+.73*N.spread(i))
            world._put("hedge",Vector3(p.x,high*.38,p.y),Vector3(2.,high,1.89),world.canopy)
            if not window and i%3==0:
                p+=along*.47+side*.36
                world._put("hedge",Vector3(p.x,.98,p.y),Vector3(1.6,high,1.68),world.canopy)
        for i in ceili(span/4.):
            var q:=edge+along*(4.*i-span*.5+1.5)
            if side==Vector2.UP and absf(q.x-gap)<6.: continue
            var p:=q+side*(32.+N.meander(i,12.,6.))
            world._put("belt",Vector3(p.x,world._height(p)+.86,p.y),Vector3(8.7,2.4+N.spread(i),7.),world.canopy)
            if i%3!=1:
                var f:=q+side*.56
                flowers.append(Vector3(f.x,0,f.y))
    # Market Garden has thick mixed verges and Meadow Gate a little
    # stone return at the far corner. Both stay beyond the stock line.
    if job=="market_garden":
        for i in 15:
            flowers.append(Vector3(b.position.x-.21,0,spawn.y-6.-i*1.3))
    if job=="meadow_gate":
        walls.append(Vector3(b.end.x-16.,north-1.6,13.))
    # Small drifts beside Tess and across the pasture. _put adds relief once.
    for i in 46:
        var c:=b.position+Vector2.ONE*2.+(b.size-Vector2.ONE*4.)*Vector2(N.spread(i,.19),N.spread(i*i,.46))
        if i<5: c=spawn+Vector2(-1.9 if i%2==0 else 2.1,-.28-i*1.14)+N.sunflower(i,.39)
        for k in (3 if i%2 else 5):
            var q:=c+N.sunflower(k,.58,i*.76)
            if world.village.sample(q).g>.13: continue
            var tint:=Color("ffe065") if i%3==1 else Color("fff7db")
            var size:=1.08 if k==0 else .54+.37*N.spread(k,i*.32)
            world._put("daisy",Vector3(q.x,0,q.y),Vector3.ONE*size,tint,Basis(Vector3.UP,k*N.GOLDEN_ANGLE))
