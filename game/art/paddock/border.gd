extends RefCounted
## The orchard tree, east bank and leafy field margins.
## Separate seed and two static meshes. Only the tips move in the shader.
const N=preload("res://game/art/nature.gd")
const BLOSSOM:=Rect2(.004,.003,.490,.422)
const LEAF:=Rect2(.506,.003,.49,.422)
const FLOWERS:=Rect2(.005,.435,.489,.503)
const IVY:=Rect2(.510,.434,.485,.528)
const BARK:=Rect2(.508,.008,.484,.484)
const STONE:=Rect2(.008,.008,.484,.484)
var rng:=RandomNumberGenerator.new()
var stems:=SurfaceTool.new()
var sprays:=SurfaceTool.new()

var trees:=PackedVector4Array()
var apple_site:Vector3

func plant(world)->ShaderMaterial:
    rng.seed=81346
    stems.begin(Mesh.PRIMITIVE_TRIANGLES)
    sprays.begin(Mesh.PRIMITIVE_TRIANGLES)
    apple(apple_site)
    bank(world)
    for tree in trees:
        oak(Vector3(tree.x,tree.y,tree.z),tree.w)
    for clump in world.batches.get("hedge",[]):
        hawthorn(clump)
    # Distant field divisions need only silhouettes against the painting.
    for clump in world.batches.get("belt",[]):
        var at:Transform3D=clump[0]
        var size:=at.basis.get_scale()
        for j in 3:
            var out:=Vector3.RIGHT.rotated(Vector3.UP,j*2.12+at.origin.x)
            var root:=at.origin-Vector3.UP*size.y*.55+out*.5
            card(root,out*size.x,Vector3.UP*size.y*.99,LEAF,Color(.34,.42,.33),at.origin-Vector3.UP)
    world.batches.erase("belt")
    var wood:=StandardMaterial3D.new()
    wood.albedo_texture=load("res://game/art/paddock/surfaces.webp")
    wood.roughness=1.
    wood.vertex_color_use_as_albedo=true
    wood.cull_mode=BaseMaterial3D.CULL_DISABLED
    var flowers:=ShaderMaterial.new()
    flowers.shader=load("res://game/art/paddock/sprays.gdshader")
    flowers.set_shader_parameter("sprays",load("res://game/art/paddock/sprays.webp"))
    for surface in [stems,sprays]:
        var part:=MeshInstance3D.new()
        part.name="AppleWood" if surface==stems else "BlossomBank"
        surface.index()
        part.mesh=surface.commit()
        part.material_override=wood if surface==stems else flowers
        world.add_child(part)
    return flowers

# Tapered lengths with bark running up the branch. A squat, irregular
# version uses the neighbouring ragstone tile at the foot of the rail.
func limb(a:Vector3,b:Vector3,r:float,end:float,tile:=BARK):
    var axis:=(b-a).normalized()
    var right:=axis.cross(Vector3.BACK if absf(axis.z)<.94 else Vector3.RIGHT).normalized()
    var n:=8 if r>.19 else 5
    for i in n:
        for j in [0,2,1,2,3,1]:
            var u:float=float(i+j%2)/n
            var normal:=right.rotated(axis,TAU*u)
            var top:bool=j>1
            var radius:float=(end if top else r)*(1.+.085*sin(TAU*u*3.+a.x))
            stems.set_color(Color(.92,.93,.86) if tile==STONE else Color(.36,.32,.34))
            stems.set_uv(tile.position+tile.size*Vector2(u,0. if top else 1.))
            stems.set_normal(normal)
            stems.add_vertex((b if top else a)+normal*radius)
        if tile==STONE:
            for j in 3:
                var radial:=Vector3.ZERO if j==2 else right.rotated(axis,TAU*(i+j)/n)
                stems.set_normal(axis)
                stems.set_uv(tile.get_center()+Vector2(radial.x,radial.z)*.22)
                stems.add_vertex(b+radial*end*(1.+.085*sin(TAU*(i+j)/n*3.+a.x)))

# Rooted quads with independently pitched axes and a smooth lighting field.
func card(base:Vector3,wide:Vector3,rise:Vector3,tile:Rect2,tint:Color,centre:Vector3):
    var mirror:=rng.randf()<.5
    for j in [0,1,2,2,1,3]:
        var u:=float(j%2)
        var v:=1. if j>1 else 0.
        var pos:=base+wide*(u-.5)+rise*v
        var normal:=(pos-centre).normalized() if tile==LEAF or tile==BLOSSOM else Vector3.UP
        sprays.set_normal(normal)
        sprays.set_uv(tile.position+tile.size*Vector2(1.-u if mirror else u,1.-v))
        sprays.set_uv2(Vector2(base.x,base.z))
        sprays.set_color(Color(tint*(.68+.32*v),v))
        sprays.add_vertex(pos)

func apple(foot:Vector3):
    var knee:=foot+Vector3(-.32,1.35,.04)
    var fork:=foot+Vector3(.04,2.52,.12)
    var centre:=foot+Vector3(-.24,5.25,.25)
    limb(foot-Vector3.UP*.15,knee,.54,.36)
    limb(knee-Vector3.UP*.18,fork,.385,.30)
    for i in 11:
        var a:=2.40*i+.24
        var dir:=Vector3(cos(a),0,sin(a))
        var shoulder:=fork-Vector3.UP*(.88-i*.087)
        var twist:=dir.rotated(Vector3.UP,.47*sin(a*1.35))
        var bend:=shoulder+twist*(1.46-.11*i)+Vector3.UP*(.71+.107*i+.35*cos(a))
        var tip:=fork+dir*(3.18-.21*i)+Vector3.UP*(.78+.32*i+.31*cos(a*3))
        limb(shoulder,bend,.175,.108)
        var elbow:=bend.lerp(tip,.53)+twist*.25-Vector3.UP*.13
        limb(bend,elbow,.121,.092)
        limb(elbow,tip,.099,.049)
        for k in 7:
            var turn:=a+2.4*k+rng.randf_range(-.38,.38)
            var spray:=Vector3(cos(turn),0,sin(turn))
            var root:=tip.lerp(bend,.28)+spray*rng.randf_range(.27,1.04)+Vector3.UP*rng.randf_range(-.42,.75)
            var scale:=rng.randf_range(1.86,2.57)
            var rise:=(Vector3.UP+spray*rng.randf_range(.1,1.38)).normalized()
            var across:=spray.cross(Vector3.UP).rotated(rise,rng.randf_range(-1.,1.))
            var leaf:=k%5==0
            var tint:=Color(.67,.78,.49) if leaf else Color(1.,.87,.96)
            tint*=rng.randf_range(.79,1.)
            limb(tip,root+rise*.23,.065,.022)
            card(root-rise*.32,across*scale,rise*scale*.92,LEAF if leaf else BLOSSOM,tint,centre)
    for i in 5:
        var dir:=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/5.)
        card(knee+dir*.42-Vector3.UP*.71,dir.cross(Vector3.UP)*.71,Vector3(.18,1.08+.42*cos(i*2.4),0),IVY,Color(.42,.52,.52),centre)

func bank(world):
    var east:float=world.bounds.end.x
    var north:float=world.bounds.position.y
    for i in 15:
        var p:=Vector3(east-.14,0,north+1.4+i*1.08)
        world.layout.flowers.append(p)
    var i:=0
    for c:Vector3 in world.layout.flowers:
        var deep:=c.x<east and c.z<north+18. and c.x>east-1.
        for j in (5 if deep or i%2 else 3):
            var delta:=N.sunflower(j,.35,i*.81)
            var q:=Vector2(c.x,c.z)+delta
            var foot:=Vector3(q.x,world.ground_height(q)-.063,q.y)
            var h:=(1.44 if deep else 1.15)*(1. if j==0 else .50+.37*N.spread(j,i*.39))
            var across:=Vector3.BACK.rotated(Vector3.UP,i*.73+j*N.GOLDEN_ANGLE)
            var tint:=Color(.79,.84,1.).lerp(Color(1.,.89,.84),N.spread(i+j))
            card(foot,across*h,Vector3(delta.x*.26,h,delta.y*.2),FLOWERS,tint,foot)
        i+=1
    for j in 5:
        var base:=Vector3(east+.34,-.08,north+2.8+2.4*j)
        limb(base,base+Vector3(-.09,.45+.16*cos(j),.04),.56,.36,STONE)

# Nine forks in a spiral, higher and shorter towards the leader.
# A few sprays cross into the next fork to break up the silhouette.
func oak(foot:Vector3,h:float):
    var angle:=rng.randf_range(-PI,PI)
    var lean:=Vector3.RIGHT.rotated(Vector3.UP,angle)*rng.randf_range(.18,.54)*h
    var knee:=foot+Vector3.UP*1.48*h+lean*.64
    var fork:=knee+Vector3.UP*1.13*h-lean*.21
    var centre:=fork+Vector3.UP*2.09*h+lean
    var span:=rng.randf_range(.85,1.28)*h
    var tint:=Color(.39,.56,.43).lerp(Color(.78,.69,.28),rng.randf())
    limb(foot-Vector3.UP*.15,knee,.46*h,.31*h)
    limb(knee-Vector3.UP*.12,fork,.328*h,.24*h)
    for i in 9:
        var a:=angle+i*N.GOLDEN_ANGLE
        var out:=Vector3(cos(a),0,sin(a))
        var joint:=fork-Vector3.UP*h*(.63-.07*i)
        var bend:=joint+out.rotated(Vector3.UP,.39*sin(a))*span*(1.46-.13*i)+Vector3.UP*h*(.49+i*.11)
        var tip:=fork+out*span*(2.84-.31*i)+Vector3.UP*h*(.42+.36*i+.38*sin(2.2*a))+lean*.12*i
        limb(joint,bend,.165*h,.105*h)
        limb(bend,tip,.12*h,.036*h)
        for j in 8:
            var spray:=Vector3.RIGHT.rotated(Vector3.UP,j*2.4+a)
            var root:=bend.lerp(tip,rng.randf_range(.41,1.07))+spray*span*.43
            var rise:=(Vector3.UP+spray*rng.randf_range(.28,2.26)).normalized()
            var wide:=spray.cross(Vector3.UP).rotated(rise,rng.randf_range(-1.42,1.42))
            var size:=h*rng.randf_range(1.75,2.49)
            var light:=rng.randf_range(.71,1.)*(.80+.024*i)
            card(root-rise*.14*h,wide*size,rise*size,LEAF,tint*light,centre)

func hawthorn(clump:Array):
    # Keep a smaller dark heart in the existing MultiMesh. It continues
    # to fold under the lens while the cutout shoots part independently.
    var transform:Transform3D=clump[0]
    var p:=transform.origin
    var size:=transform.basis.get_scale()
    clump[0]=transform.scaled_local(Vector3(.66,.68,.68))
    clump[1]=Color("253d28")
    var colour:=Color(.43,.56,.36).lerp(Color(.68,.68,.23),rng.randf())
    for k in 6:
        var dir:=Vector3.RIGHT.rotated(Vector3.UP,k*2.4+p.z+.15*p.x)
        var base:=p+dir*size*.22-Vector3.UP*size.y*.35
        var rise:=(Vector3.UP+dir*rng.randf_range(.22,1.2)).normalized()
        var wide:=dir.cross(Vector3.UP)
        var height:=size.y*rng.randf_range(.74,1.03)
        card(base,wide*size.x*.78,rise*height,LEAF,colour*rng.randf_range(.66,.94),p)
