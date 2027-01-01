extends RefCounted
const N=preload("res://game/art/nature.gd")
## Painted scenery outside the rails. Shared opaque batches for each surface.
var world
var origin:Vector3
var axes:Basis
var rng:=RandomNumberGenerator.new()
const LIME:=Color("ebd3a3")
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

func stone(p:Vector3,size:Vector3,tint:Color,turn:=Basis.IDENTITY):
    world._put("ragstone",origin+axes*p,size,tint,axes*turn)

func roof(half:float,depth:float,eaves:float,angle:float,tint:Color):
    var run:=half+.42
    var ridge:=eaves+half*tan(angle)
    for side in [-1,1]:
        var pitch:=Basis(Vector3.BACK,-side*angle)
        var centre:=Vector3(side*run*.5,ridge-.5*run*tan(angle),0)
        for i in 7:
            var t:=(i-3)/3.0
            var sag:=.12*(t*t-1)
            var tile:=centre+Vector3(0,sag,t*(depth+.78)*3/7)
            world._put("slates",origin+axes*tile,Vector3(run/cos(angle),.2,(depth+.82)/7),tint.lightened(.025*(i%3)),axes*pitch)
        block(centre+Vector3.BACK*(depth*.5+.41),Vector3(run/cos(angle),.21,.1),LIME,pitch)
        block(Vector3(side*run,ridge-run*tan(angle)-.1,0),Vector3(.14,.21,depth+.88),OAK)
        for row in 5:
            var x:=run*(row+.5)/5
            block(Vector3(x*side,ridge-x*tan(angle)+.11,0),Vector3(.08,.05,depth+.72),tint.lightened(.14),pitch)
    for i in 11:
        var t:=(i-5)/5.0
        block(Vector3(0,ridge+.125*t*t,t*(depth+.9)*5/11),Vector3(.33,.25,(depth+.92)/11),tint.lightened(.18))
    for j in 12:
        var dy:=(ridge-eaves)/12
        block(Vector3(0,eaves+dy*(j+.5),0),Vector3(2*half*(1-j/12.0),dy+.02,depth),OAK.lightened(.05*(j%2)))

const BARN_OFFSET:=Vector3(-3.1,0,-3.3)
const BARN_YAW:=-.14

func barn(p:Vector3):
    site(p+BARN_OFFSET,BARN_YAW)
    if world.winter:
        load("res://game/art/paddock/winter.gd").new().build(self)
        return
    if world.painted:
        load("res://game/art/paddock/village.gd").new().build(self)
        stacks()
        return
    # A real recess with a back wall and hay just inside the doors.
    block(Vector3(0,2.1,-3.65),Vector3(10,4.2,.7),Color("392735"))
    block(Vector3(0,3.98,3.6),Vector3(10,.46,.8),Color("d4b68f"))
    for s in [-1,1]:
        block(Vector3(4.5*s,2.1,0),Vector3(1,4.2,8),Color("d5bd98"))
        block(Vector3(3.55*s,1.9,3.52),Vector3(2.9,3.8,.96),Color("ad937f"))
        for j in 10:
            var shade:=.23*(1-smoothstep(0,3,j))+.27*smoothstep(7,9,j)
            var x:=2.1
            for i in 4:
                # Offset the interior joints, keeping the jamb and corner fixed.
                var end:=2.1+(i+1)*.725
                if i<3: end+=.16*sin(j*2.72+i*.86+s)
                var c:=Color("b89b80").lerp(Color("d5bd98"),rng.randf()).darkened(shade)
                stone(Vector3(s*(x+end)*.5,.21+j*.414,4.01),Vector3(end-x+.025,.427,.21),c)
                x=end
            var z:=-4.0
            while z<3.96:
                var span:=minf(4-z,rng.randf_range(.8,1.6))
                var c:=Color("d5bd98").darkened(shade+rng.randf_range(.03,.16))
                stone(Vector3(s*4.98,.21+j*.414,z+span*.5),Vector3(.17,.43,span+.02),c)
                z+=span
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
    hay()

func stacks():
    # Tight group in the open barn and five rolls drying outside.
    for n in [3,5]:
        for k in n:
            var offset:=N.sunflower(k,1.43,.68)
            var seat:=Vector3(.0,0,1.21) if n==3 else Vector3(7.85,0,1.62)
            var r:=.88 if k==0 else .60+.13*N.spread(k)
            var p:=origin+axes*(seat+Vector3(offset.x,r,offset.y*1.35))
            var turn:=axes*Basis(Vector3.UP,.23*N.meander(k,4.7))*Basis(Vector3.RIGHT,PI*.5)
            var hue:=Color("eab354") if n==5 else Color("be8645")
            world._put("bale",p,Vector3(r*2,1.62,r*2),hue,turn)
            world._put("bale",p+turn.y*.819,Vector3(r,.024,r),hue.darkened(.21),turn)

func hay():
    for i in 8:
        var outside:=i>=3
        var k:=i-3 if outside else i
        var upper:=k>=(3 if outside else 2)
        var x:=5.95+(k%3)*1.48 if outside else -.98+k*1.45
        if upper: x=6.68+(k-3)*1.48 if outside else -.25
        var pos:=Vector3(x,2.0 if upper else .73,3.1 if outside else 2.58)
        var turn:=axes*Basis(Vector3.RIGHT,PI*.5)
        world._put("bale",origin+axes*pos,Vector3(1.48,1.94,1.48),Color("eab354") if outside else Color("c18843"),turn)
        world._put("bale",origin+axes*(pos+Vector3.BACK*.98),Vector3(.66,.05,.66),Color("bd7732") if outside else Color("995630"),turn)

# Only the outer face of each course is needed at village distance.
# Stagger joints, shade the lowest stones and tuck the top row under the eaves.
func courses(size:Vector3,bottom:float,tone:Color):
    var mortar:=tone.darkened(.29)
    block(Vector3.UP*(bottom+size.y*.5),size,mortar)
    var rows:=ceili((size.y+bottom)/.46)
    var rise:=(size.y+bottom)/rows
    var pattern:=RandomNumberGenerator.new()
    pattern.seed=rows*227
    for side in 4:
        var facing:=axes*Basis(Vector3.UP,PI*.5*side)
        var span:=size.x if side%2==0 else size.z
        var depth:=size.z if side%2==0 else size.x
        for row in rows:
            var x:=-span*.5
            var y:=(row+.5)*rise
            var shade:=.25*(1-smoothstep(.0,1.42,y))+.26*smoothstep(size.y+bottom-1.,size.y+bottom,y)
            while x<span*.5-.07:
                var width:=minf(span*.5-x,pattern.randf_range(.66,1.38))
                var c:=tone.lerp(Color("ebca91"),pattern.randf_range(.02,.23))
                c=c.darkened(shade+pattern.randf_range(.01,.14))
                var pos:=Vector3(x+width*.5,y,depth*.5+.024)
                world._put("courses",origin+facing*pos,Vector3(width-.028,rise-.023,1),c,facing)
                x+=width

func cottage(p:Vector3,yaw:float,tiles:Color):
    site(p,yaw)
    courses(Vector3(7.6,5.2,5.4),-1,Color("d8bb91") if yaw>0 else Color("d3a279"))
    block(Vector3(0,.27,0),Vector3(7.85,.56,5.62),Color("977f65"))
    block(Vector3(0,4.08,0),Vector3(7.92,.28,5.65),OAK)
    for s in [-1,1]:
        block(Vector3(s*3.68,2.1,2.74),Vector3(.22,4.2,.19),OAK)
        for z in [-1.4,1.4]:
            block(Vector3(s*3.82,2.73,z),Vector3(.16,1.57,1.07),GLASS)
            block(Vector3(s*3.93,2.73,z),Vector3(.11,.12,1.22),LIME)
    if yaw>0:
        block(Vector3(0,2.25,2.81),Vector3(7.6,.18,.17),OAK)
        for x in [-1.1,1.1]:
            block(Vector3(x,2.07,2.81),Vector3(.16,4.17,.16),OAK)
        for s in [-1,1]:
            block(Vector3(s*1.54,4.97,2.76),Vector3(2.46,.14,.15),LIME,Basis(Vector3.BACK,-s*.59))
    block(Vector3(0,2.27,3.04),Vector3(1.95,.16,1.22),SLATE,Basis(Vector3.RIGHT,.28))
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
    courses(Vector3(5,14,5),-2,Color("bdab93"))
    for y in [6.8,11.8]:
        block(Vector3(0,y,0),Vector3(5.45,.42,5.45),Color("d3bb94"))
    for side in 4:
        axes=Basis(Vector3.UP,.33+side*PI*.5)
        for i in [-1,0,1]:
            block(Vector3(i*1.58,12.41,2.25),Vector3(.82,.92,.6),Color("e5c7a2"))
            block(Vector3(i*.94,9.43,2.51),Vector3(.58,2.46,.14),GLASS)
        block(Vector3(2.36,5.75,2.36),Vector3(.75,14.4,.75),Color("c7ae8d"))
    for i in 4:
        axes=Basis(Vector3.UP,.33+i*PI*.5)
        for x in [-.81,.81]:
            block(Vector3(x,4.23,2.53),Vector3(.84,2.75,.16),GLASS)
            block(Vector3(x,4.23,2.64),Vector3(.11,2.82,.12),LIME)
    site(p+Vector3(4,0,-2),.33)
    courses(Vector3(6,6,9),-1,Color("c7b397"))
    roof(3,9,5,.65,SLATE)
    for x in [-1.12,0,1.12]:
        block(Vector3(x,2.84,4.51),Vector3(.77,2.49,.18),GLASS)
        block(Vector3(x,2.84,4.61),Vector3(.1,2.52,.11),LIME)

func wall(p:Vector3,yaw:float,length:float):
    site(p,yaw)
    block(Vector3(length*.5,.41,0),Vector3(length,.87,.38),Color("716559"))
    for row in 5:
        var x:=0.0
        while x<length-.04:
            var width:=minf(length-x,rng.randf_range(.32,.8))
            var tint:=Color("968578").lerp(Color("e4cba2"),rng.randf())
            if row==4: tint=tint.lerp(Color("869544"),rng.randf()*.7)
            var offset:=.04*sin(x*1.3)+rng.randf_range(-.02,.02)
            var pos:=Vector3(x+width*.5,.12+row*.226+offset,rng.randf_range(-.05,.05))
            stone(pos,Vector3(width+.025,.27,rng.randf_range(.51,.7)),tint,Basis(Vector3.BACK,rng.randf_range(-.12,.12)))
            if row==4 and rng.randf()<.64:
                stone(pos+Vector3.UP*.11,Vector3(width,.15,.61),Color("7e943a"))
            x+=width

func village(bounds:Rect2):
    var north:=Vector3(bounds.get_center().x,0,bounds.position.y)
    if world.painted: return
    cottage(north+Vector3(3,0,-15),.53,Color("9f4935"))
    cottage(north+Vector3(23,0,-12),-.09,SLATE)
    church(north+Vector3(13,-.45,-28))
    wall(north+Vector3(-3,0,-1.7),0,17)
    wall(Vector3(-12,0,bounds.end.y+1.57),0,18)

# Shared world-space mask. Red is sun, green is wear. The same samples
# tint the ground vertices and shorten the moving grass at either gate.
var stain:Image
var area:Rect2

func paint(level:Dictionary,barn_anchor:Vector3):
    area=world.bounds.grow(2)
    # Only the first pen faces the barn. The other entrances face east.
    var yard:bool=level.id=="first_paddock"
    var sill:=barn_anchor+BARN_OFFSET+Vector3.BACK.rotated(Vector3.UP,BARN_YAW)*4
    if yard: area=area.expand(Vector2(sill.x,sill.z-2))
    var gates:Array[Vector4]=[]
    for gate in level.gates:
        var a:=Vector2(gate.a[0],gate.a[1])
        var b:=Vector2(gate.b[0],gate.b[1])
        var c:=(a+b)*.5
        var across:=(b-a).normalized()
        gates.append(Vector4(c.x,c.y,across.x,across.y))
    var door:=Vector2(sill.x-gates[0].x,gates[0].y-sill.z) if yard else Vector2.ZERO
    stain=Image.create(128,128,false,Image.FORMAT_RGBA8 if world.winter else Image.FORMAT_RG8)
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
                if along < -9 or along > (door.y+2 if yard else 9): continue
                var bend:=.36*sin(.63*along)+.28*patch
                var fade:=1.0-smoothstep(2.2,8.5,absf(along)+patch)
                var width:=.98+.84*exp(-absf(along)*.56)
                if yard and along>0:
                    # Widen on the bend so the worn strip stays continuous
                    # over the coarser ground vertices beyond the rails.
                    var t:=smoothstep(.6,door.y,along)
                    bend+=door.x*t
                    width+=.9*sin(PI*t)+.64*t
                    fade=1.0-smoothstep(door.y,door.y+2,along)
                var edge:float=world.noise.get_noise_2dv(p*19)
                var across:=absf(d.dot(axis)-bend)
                var scuff:=1.0-smoothstep(width*.43,width+.61,across+.52*edge+.23*patch)
                wear=maxf(wear,fade*scuff)
            # Only December needs blue. Keep crosswise ridges off the track,
            # even where it crosses a strip of ploughed soil.
            var rows:=0.0
            var rut:=0.0
            if world.winter:
                var crop:=plough(p)
                var path:=worn(p)
                var across_path:=absf(p.x-track(p.y))
                rows=crop*(1.-path)*smoothstep(1.7,2.6,across_path)
                # Alpha carries the two wet wheel ruts, separate from plough wear.
                rut=path*(1.-smoothstep(.12,.60,absf(across_path-.84)+patch*.11))
                wear=maxf(wear,maxf(.86*crop,path))
            stain.set_pixel(x,y,Color(sun,wear,rows,rut))

func sample(p:Vector2)->Color:
    var uv:=(p-area.position)/area.size*128
    return stain.get_pixel(clampi(int(uv.x),0,127),clampi(int(uv.y),0,127))

# The track Jay walks: up past the crossing, then away left to the oasts.
func track(z:float)->float:
    var x:=lerpf(-12.4,-9.4,1.-smoothstep(-12.,3.,z))
    x=lerpf(x,-4.6,1.-smoothstep(-29.,-13.,z))
    return lerpf(x,world.layout.landmark.x-3.,1.-smoothstep(-84.,-34.,z))

# Two wheel ruts with grass left standing between them.
func worn(p:Vector2)->float:
    var d:float=absf(p.x-track(p.y))+.30*world.noise.get_noise_2dv(p*15.)
    var crown:float=.62*(1.-smoothstep(.22,.62,d))*smoothstep(-.35,.25,world.noise.get_noise_2dv(p*6.))
    return (1.-smoothstep(1.45,2.15,d))*(1.-crown)

# Strips of bare plough between the winter wheat.
func plough(p:Vector2)->float:
    var z:float=p.y+.05*p.x+.9*world.noise.get_noise_2dv(p*3.)
    if z>-29.: return smoothstep(-21.6,-20.4,z)*(1.-smoothstep(-6.6,-5.4,z))
    var far:float=-z-29.
    return smoothstep(-.12,.12,sin(far*.155-.9))

func december(p:Vector2,grain:float)->Color:
    var mask:=sample(p) if area.has_point(p) else Color(.5,0,0)
    var wheat:=Color("435f38").lerp(Color("90a54b"),.12+.62*mask.r)
    var clod:float=world.noise.get_noise_2dv(p*24.)
    var soil:=Color("63463a").lerp(Color("a07a60"),clampf(.46+grain+.5*clod,0,1))
    var path:=Color("6a5648").lerp(Color("9c8570"),clampf(.45+grain+.45*clod,0,1))
    var c:=wheat.lerp(soil,plough(p)).lerp(path,worn(p))
    if mask.g>.1 and worn(p)<.1 and plough(p)<.1: c=c.lerp(path,mask.g)
    var away:=maxf(0.,world.margin_of(p))
    return c.lerp(Color("a39a86"),.55*smoothstep(25.,130.,away)).lightened(clampf(grain*.16,0,.12))

func pasture(p:Vector2,grain:float)->Color:
    if world.winter: return december(p,grain)
    var mask:=sample(p)
    var grass:=Color("487840").lerp(Color("a6b958"),.2+.58*mask.r)
    if world.mere:
        grass=Color("436237").lerp(Color("a7bb56"),.09+.79*mask.r)
    elif world.wild:
        grass=Color("49583a").lerp(Color("8f945c"),.10+.80*mask.r)
    elif world.painted:
        grass=Color("365f38").lerp(Color("a2b553"),.14+.68*mask.r)
    var grit:float=world.noise.get_noise_2dv(p*32) if mask.g>0 else 0.0
    var soil:=Color("67483a").lerp(Color("ad8966"),clampf(.55+grain+.48*grit,0,1))
    return grass.lerp(soil,mask.g).lightened(clampf(grain*.19,0,.15))

# Keep the existing obstacle radius and height. Inset the shoulders and
# tint the upper ledges with lichen, leaving the foot darker in the turf.
static func outcrop_mesh()->ArrayMesh:
    var rock:=SphereMesh.new()
    rock.radial_segments=14
    rock.rings=7
    rock.radius=.5
    rock.height=1.
    var arrays:=rock.get_mesh_arrays()
    var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
    var tones:=PackedColorArray()
    for i in vertices.size():
        var p:=vertices[i]
        var fold:=sin(p.x*14+p.z*8)*cos(p.z*17-p.y*8)
        var ledge:=sin(p.x*6-p.z*4+p.y*12)
        var inset:=.965+.035*fold
        vertices[i]=Vector3(p.x*inset,p.y*(.91+.09*ledge),p.z*inset)
        var c:=Color("928272").lerp(Color("d3be96"),.47+.24*ledge+.22*fold)
        var moss:=smoothstep(.16,.43,p.y+.11*fold-.07*ledge)
        tones.append(c.lerp(Color("8e9b46"),moss).darkened(.38*(1.-smoothstep(-.19,.15,p.y))))
    arrays[Mesh.ARRAY_VERTEX]=vertices
    arrays[Mesh.ARRAY_COLOR]=tones
    var mesh:=ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    return mesh

# Chipped corners and a darker foot on each stone. A single reusable mesh
# keeps the courses readable under grazing light without a second pass.
static func stone_mesh()->ArrayMesh:
    var st:=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var contour:=[Vector2(-.5,-.34),Vector2(-.38,-.5),Vector2(.42,-.49),Vector2(.5,-.4),
        Vector2(.48,.39),Vector2(.34,.5),Vector2(-.41,.48),Vector2(-.5,.36)]
    for ring in 4:
        var w:float=[.82,1.,1.,.79][ring]
        var y:float=[-.5,-.32,.29,.5][ring]
        for j in 8:
            var p:Vector2=contour[j]*w
            st.set_color(Color.WHITE.darkened([.41,.19,.04,.0][ring]))
            st.add_vertex(Vector3(p.x,y+.035*sin(19*j),p.y))
            if ring>0:
                var a:=(ring-1)*8+j
                var b:=(ring-1)*8+(j+1)%8
                for index in [a,b,a+8,b,b+8,a+8]: st.add_index(index)
    for i in range(1,7):
        for index in [0,i+1,i,24,24+i,25+i]: st.add_index(index)
    st.generate_normals()
    return st.commit()

# A single mipmapped pigment texture shared with the leaves and clouds.
# Project in metres so changing the size of a piece never stretches grain.
static var finishes:Dictionary={}
static func finish(batch:MultiMeshInstance3D,grain:Texture2D,wood:bool):
    if finishes.has(wood):
        batch.material_override=finishes[wood]
        return
    var shader:=Shader.new()
    shader.code="""
shader_type spatial;
render_mode specular_disabled;
uniform sampler2D pigment : repeat_enable, filter_linear_mipmap;
uniform bool wood;
varying vec2 tile;
varying float shade;
void vertex(){
    vec3 scale_=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
    vec3 local=VERTEX*scale_;
    vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    tile=vec2(local.x+local.z,local.y+.35*local.z)+MODEL_MATRIX[3].xz;
    if(wood) tile*=scale_.y>scale_.z?vec2(1.7,.19):vec2(.17,1.9);
    else tile*=vec2(.27,.44);
    shade=mix(.8,1.,smoothstep(-.05,1.65,p.y));
    shade*=mix(.72,1.,smoothstep(-.5,-.29,VERTEX.y));
}
void fragment(){
    vec2 g;
    g.x=texture(pigment,tile).r;
    g.y=texture(pigment,tile*.27).r;
    float brush=smoothstep(.22,.80,g.x*.68+g.y*.32);
    ALBEDO=COLOR.rgb*mix(vec3(.61,.60,.63),vec3(.92,.9,.88),brush)*shade;
    ROUGHNESS=1.;
}
"""
    var mat:=ShaderMaterial.new()
    mat.shader=shader
    mat.set_shader_parameter("pigment",grain)
    mat.set_shader_parameter("wood",wood)
    finishes[wood]=mat
    batch.material_override=mat

# Three overlapping folds beyond the flat apron. Off-centre ridges keep
# a gap over the church and vary the skyline through a full camera turn.
func hills(p:Vector2,margin:float)->float:
    if world.winter: return 0.
    # Lift the far turf into the painted valley, keeping a level apron
    # under the buildings and a lower saddle opposite the view gap.
    if world.painted:
        var fold:=2.46+1.34*sin(p.x*.081+p.y*.055)+.72*cos(p.x*.14-p.y*.09)
        var notch:=smoothstep(4.,17.,absf(p.x-world.layout.gap)) if p.y<0 else 1.
        return smoothstep(25.,57.,margin)*fold*(.35+.65*notch)
    var bend:=sin(.051*p.x+.033*p.y)*4+cos(.082*p.y-.029*p.x)*3
    var d:=margin+bend
    var near_hill:=smoothstep(14,32,d)*(1-smoothstep(33,50,d))*(4.4+2.2*sin(p.x*.095+p.y*.055))
    var middle:=smoothstep(40,66,d)*(1-smoothstep(66,86,d))*(10.3+3.1*cos(.056*p.x-.074*p.y))
    var far_hill:=smoothstep(68,111,margin)*(19+4*cos(p.x*.04+p.y*.062)+bend*.42)
    var village_floor:=smoothstep(13,26,world.bounds.position.y-p.y)*(1-smoothstep(22,39,absf(p.x-10)))
    return (near_hill+middle+far_hill)*smoothstep(12,21,margin)*(1-village_floor*(1-smoothstep(28,44,margin)))

func distant_colour(p:Vector2,base:Color)->Color:
    if world.winter: return december(p,.4*world.noise.get_noise_2dv(p*2.5))
    var v:Vector2=(p-world.bounds.get_center()).abs()-world.bounds.size*.5
    var d:=maxf(v.x,v.y)
    var x:=p.x+.24*p.y+sin(p.y*.09)*2.8
    var z:=p.y-.17*p.x+sin(p.x*.07)*3.1
    # Subtle field boundaries at the larger grid spacing beyond the rails.
    var strip:=sin(x*.109)*cos(z*.083)+.16*sin(z*.25)
    var crop:=Color("729457").lerp(Color("c5af52"),smoothstep(-.4,.4,strip))
    if world.mere: crop=crop.lerp(Color("527744"),.43)
    if world.wild: crop=Color("7b8a5c").lerp(Color("a59f6d"),smoothstep(-.4,.4,strip))
    crop=crop.lerp(Color("648c77"),smoothstep(34,66,d)*.78)
    crop=crop.lerp(Color("859da5"),smoothstep(62,94,d)*.89)
    crop=crop.lerp(Color("abc1c7"),smoothstep(88,121,d)*.77)
    return base.lerp(crop,smoothstep(2,18,d))

# Connect hedge lines across the slopes. Group crowns at the junctions
# instead of spacing isolated trees evenly along every ridge.
func copse(q:Vector2,grid:PackedVector3Array,width:int,layer:int):
    var colour:Color=[Color("395c36"),Color("516957"),Color("7d9187")][layer]
    for k in 6:
        var a:=2.4*k+q.x*.42
        var root:=q+Vector2(cos(a),sin(a))*(k*.96)
        var y:float=world._surface_y(root,grid,width)
        var h:=6.2-k*.61+.77*sin(a*3.1)
        world._put("belt",Vector3(root.x,y+h*.26,root.y),Vector3(4.4,h,4.7),colour.lightened(.03*k),Basis(Vector3.UP,a))

func boundary(grid:PackedVector3Array,width:int):
    var b:Rect2=world.bounds
    var centre:=b.get_center()
    for side:Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
        var along:Vector2=side.orthogonal()
        var span:=absf(along.dot(b.size))
        var edge:=centre+side*absf(b.size.dot(side))*.5
        for layer in 3:
            var spacing:=2.54+layer*1.16
            var length:float=span+2.0*[26,55,89][layer]
            for i in ceili(length/spacing):
                var t:=i*spacing-length*.5
                var distance:float=[25,54,89][layer]+4.4*sin(.094*t+layer*3)+2.4*sin(.15*t+side.y)
                var q:=edge+along*t+side*distance
                if side==Vector2.UP and layer==0 and q.x>-6 and q.x<31: continue
                var y:float=world._surface_y(q,grid,width)
                var h:=rng.randf_range(1.28,2.46)
                if (i+layer*5)%17==3:
                    copse(q,grid,width,layer)
                    if layer<2:
                        for k in range(1,8):
                            var link:=q+side*k*4.45+along*(k*(.33+sin(t*.19))+.62*sin(k*.65))
                            var base:float=world._surface_y(link,grid,width)
                            var belt:=Vector3(3.42,2.14,6.83) if side.y!=0 else Vector3(6.83,2.14,3.42)
                            world._put("belt",Vector3(link.x,base+.14,link.y),belt,Color("507042") if layer==0 else Color("687e61"))
                var tint:Color=[Color("43693c"),Color("516f5c"),Color("93a39d")][layer]
                var size:=Vector3(spacing*2.35,h,spacing*1.72)
                world._put("belt",Vector3(q.x,y+h*.11,q.y),size,tint.lightened(rng.randf_range(.0,.11)),Basis(Vector3.UP,rng.randf_range(-.35,.35)+(PI*.5 if side.x!=0 else 0)))
        for j in ceili(span/4):
            var q:=edge+along*(j*4-span*.5+rng.randf_range(.3,2.4))
            var foot:=Vector3(q.x,0,q.y)
            var out:=Vector3(side.x,0,side.y)
            var dir:=Vector3(along.x,0,along.y)
            verge(foot+out*.62,dir,4+j%5)
            if j%3==0:
                rock(foot+out*1.16,rng.randf_range(.59,1.24))
            drift(foot-out*.69,dir,6)
    # Low flowers around the near side of the pasture and beside each
    # entrance. Taller stems and rocks stay behind the outer rails.
    for i in 12:
        var q:=Vector3(rng.randf_range(b.position.x+3,b.end.x-3),0,rng.randf_range(b.position.y+2,b.end.y-2))
        drift(q,Vector3.RIGHT,7)
    for s in [-1,1]:
        var centre_x:float=s*2.22
        drift(Vector3(centre_x,0,b.end.y-7.7+s*.58),Vector3.FORWARD,12 if s<0 else 8)
        verge(Vector3(s*3,0,b.end.y+.61),Vector3.RIGHT,11)
        rock(Vector3(s*4.8,0,b.end.y+1.12),1.18)
    for j in 17:
        var x:=rng.randf_range(-20,25)
        world._put("hedge",Vector3(x,.66,b.position.y-18+sin(x)),Vector3(4.2,3.2,3.6),Color("537536"))
    world._tree(Vector3(-7.3,0,b.end.y+3.6),1.63)

func rock(p:Vector3,r:float):
    var turn:=Basis(Vector3.UP,rng.randf_range(-1,1))*Basis(Vector3.BACK,.18)
    world._put("stone",p+Vector3.UP*.28*r,Vector3(1.57,1.29,1.36)*r,Color("968977"),turn)
    world._put("stone",p+Vector3.UP*.59*r,Vector3(1.31,.72,1.18)*r,Color("819037"),turn)

func verge(p:Vector3,dir:Vector3,count:int):
    for i in count:
        var q:=p+dir*rng.randf_range(-1.06,1.06)
        var size:=rng.randf_range(.61,1.3)
        world._put("parsley" if i%3==0 else "foxglove",q,Vector3.ONE*size,Color.WHITE,Basis(Vector3.UP,i*2.4))

func drift(p:Vector3,dir:Vector3,count:int):
    for i in count:
        var q:=p+dir*rng.randf_range(-1.49,1.49)+dir.cross(Vector3.UP)*rng.randf_range(-.57,.57)
        if not world.bounds.has_point(Vector2(q.x,q.z)) or sample(Vector2(q.x,q.z)).g>.08: continue
        var tint:=Color("ffba2d") if rng.randf()<.45 else Color("fff2d6")
        world._put("daisy",q,Vector3.ONE*rng.randf_range(.59,.98),tint,Basis(Vector3.UP,i*2.4))
