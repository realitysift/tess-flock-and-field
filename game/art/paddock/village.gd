extends RefCounted
## Two static surfaces for farm buildings. Use metre coordinates
## across adjoining faces so the stone courses survive the window cutouts.
const N=preload("res://game/art/nature.gd")
const Cells=preload("res://game/art/paddock/cells.gd")
const STONE:=0
const TILE:=1
const BOARD:=2
const LIME:=3
const GLASS:=4
const MORTAR:=Color("e6decb")
const CHALK:=Color("ffe6ba")
const SLATE:=Color("667790")
var shell:=SurfaceTool.new()
var vines:=SurfaceTool.new()
var site:Transform3D
var village

func panel(a:Vector3,b:Vector3,c:Vector3,d:Vector3,kind:int,tint:Color):
    var n:=(b-a).cross(d-a).normalized()
    var side:=absf(n.x)>.7
    for p:Vector3 in [a,d,b,b,d,c]:
        var uv:=Vector2(p.z if side else p.x,-p.y)
        if kind==TILE or absf(n.y)>.75: uv=Vector2(p.x,p.z)
        shell.set_uv(uv)
        shell.set_uv2(Vector2(kind,0))
        shell.set_normal(site.basis*n)
        shell.set_color(tint)
        shell.add_vertex(site*p)

func face(x:float,y:float,w:float,h:float,z:float,kind:int,tint:Color):
    var a:=Vector3(x,y,z)
    var r:=Vector3.RIGHT*w
    var u:=Vector3.UP*h
    panel(a,a+r,a+r+u,a+u,kind,tint)

func trim(p:Vector3,size:Vector3,color:Color,turn:=Basis.IDENTITY):
    village.world._put("masonry",site*p,size,color,site.basis*turn)

func ivy(x:float,top:float,z:float,width:float,length:float):
    for i in 3:
        var offset:=Vector3(x+.28*width*sin(x+i*2.4),top-.31*length*i,z+.037*i)
        for j:int in [0,2,1,1,2,3]:
            var uv:=Vector2(j%2,1 if j>1 else 0)
            var p:=offset+Vector3((uv.x-.5)*width,-uv.y*length*.69,uv.y*.11)
            if i%2: uv.x=1.-uv.x
            vines.set_uv(Vector2(.51,.434)+uv*Vector2(.485,.528))
            vines.set_normal(site.basis*Vector3(0,.63,.78))
            vines.set_color(Color("c4cb88").darkened(i*.12))
            vines.add_vertex(site*p)

func recess(x:float,y:float,z:float,w:float,h:float,door:=false):
    var a:=Vector3(x-w*.5,y,z)
    var r:=Vector3.RIGHT*w
    var u:=Vector3.UP*h
    var back:=Vector3.FORWARD*.22
    for p:Vector3 in [a,a+r]:
        panel(p,p+back,p+u+back,p+u,STONE,MORTAR.darkened(.42))
    panel(a+u,a+u+r,a+u+r+back,a+u+back,STONE,MORTAR.darkened(.64))
    face(a.x,y,w,h,z-.22,BOARD if door else GLASS,Color("5e8782") if door else Color("29404f"))
    trim(Vector3(x,y,z-.04),Vector3(w+.24,.12,.45),MORTAR)
    trim(Vector3(x,y+h+.055,z),Vector3(w+.29,.14,.19),Color("b5a188"))
    if door: return
    for off in [-.47,0,.47]:
        trim(Vector3(x+w*off,y+h*.5,z-.13),Vector3(.064,h,.11),CHALK)
    for off in [.05,.55,.96]:
        trim(Vector3(x,y+h*off,z-.13),Vector3(w,.065,.11),CHALK)

# A single ridge with a shallow dip, and continuous sloping planes out
# to the overhang. Gables close the ends without stepped horizontal courses.
func roof(w:float,d:float,eaves:float,rise:float,tint:Color):
    var saved:=site
    var span:=w+.36
    var lip:=d+.4
    for s in [1,-1]:
        for i in 10:
            var a:=(i*.2-1.)
            var b:=a+.2
            var r:=Vector3(a*span,eaves+rise+.18*(a*a-1.),0)
            var t:=Vector3(b*span,eaves+rise+.18*(b*b-1.),0)
            var slope:=Vector3(0,-rise*lip/d,s*lip)
            panel(r,r+slope,t+slope,t,TILE,tint)
            trim((r+t)*.5+slope,Vector3(span*.204,.18,.14),Color("664839"),Basis(Vector3.BACK,.075*a))
            if s==1: trim((r+t)*.5,Vector3(span*.204,.16,.23),Color("ac805c"),Basis(Vector3.BACK,.075*a))
        site=saved*Transform3D(Basis(Vector3.UP,s*PI*.5),Vector3.ZERO)
        panel(Vector3(-d,eaves-.18,w),Vector3(d,eaves-.18,w),Vector3(.01,eaves+rise,w),Vector3(-.01,eaves+rise,w),LIME,MORTAR)
        site=saved

func cottage(p:Vector3,yaw:float,tiles:Color):
    site=Transform3D(Basis(Vector3.UP,yaw),p)
    var plaster:=CHALK if yaw>0 else Color("dbceb9")
    var saved:=site
    for i in 4:
        site=saved*Transform3D(Basis(Vector3.UP,i*PI*.5),Vector3.ZERO)
        var w:=4.7 if i%2==0 else 3.0
        var z:=3.0 if i%2==0 else 4.7
        if i!=0:
            face(-w,0,w*2,1.0,z,STONE,MORTAR)
            face(-w,1,w*2,2.72,z,LIME,plaster)
            ivy(-w+.5,3.57,z+.06,2.0,3.4)
            continue
        var cursor:=-w
        for x:float in [-3.1,0.,2.85]:
            var door:=x==0.
            var width:=1.2 if door else 1.44
            var start:=x-width*.5
            var sill:=0. if door else .92
            face(cursor,0,start-cursor,.92,z,STONE,MORTAR)
            face(cursor,.92,start-cursor,2.8,z,LIME,plaster)
            if not door: face(start,0,width,sill,z,STONE,MORTAR)
            recess(x,sill,z,width,2.38-sill,door)
            face(start,2.38,width,1.34,z,LIME,plaster)
            cursor=x+width*.5
        face(cursor,0,w-cursor,.92,z,STONE,MORTAR)
        face(cursor,.92,w-cursor,2.8,z,LIME,plaster)
        ivy(-4.17,3.56,z+.09,1.65,3.35)
        ivy(1.54,3.56,z+.09,1.41,2.93)
        ivy(4.34,3.59,z+.09,1.81,3.24)
        ivy(-2.5,3.55,z+.06,2.96,1.0)
        trim(Vector3(0,2.61,3.4),Vector3(2.12,.13,1.24),SLATE,Basis(Vector3.RIGHT,.29))
    site=saved
    roof(4.7,3.,3.72,2.94,tiles)
    for s in [-1,1]:
        var x:float=s*3.82
        trim(Vector3(x,6.,.25),Vector3(.86,3.61,.81),Color("995336"))
        trim(Vector3(x,7.8,.25),Vector3(1.,.19,.98),Color("75463a"))
        for j in [-1,1]: trim(Vector3(x+j*.21,8.1,.25),Vector3(.25,.57,.26),Color("ab6142"))
        site=saved*Transform3D(Basis.IDENTITY,Vector3(s*2.22,0,2.21))
        face(-.76,4.09,1.52,1.06,.43,LIME,CHALK)
        face(-.51,4.21,1.02,.81,.46,GLASS,Color("30414c"))
        trim(Vector3(0,4.62,.5),Vector3(.07,.86,.07),CHALK)
        trim(Vector3(0,4.62,.5),Vector3(1.06,.075,.08),CHALK)
        for j in [-1,1]:
            trim(Vector3(.41*j,5.37,0),Vector3(1.11,.13,2.02),Color("674536"),Basis(Vector3.BACK,-.58*j))
            panel(Vector3(.76*j,4.1,.43),Vector3(.76*j,4.1,-.83),Vector3(.76*j,5.15,-.83),Vector3(.76*j,5.15,.43),LIME,plaster)
        panel(Vector3(-.76,5.1,.43),Vector3(.76,5.1,.43),Vector3(.01,5.61,.43),Vector3(-.01,5.61,.43),LIME,CHALK)

func stone_shell(w:float,d:float,h:float):
    var saved:=site
    for i in 4:
        site=saved*Transform3D(Basis(Vector3.UP,i*PI*.5),Vector3.ZERO)
        var half:=w if i%2==0 else d
        face(-half,0,2*half,h,d if i%2==0 else w,STONE,MORTAR)
    site=saved

func tower(p:Vector3):
    var saved:=Transform3D(Basis(Vector3.UP,.33),p)
    site=saved
    stone_shell(2.5,2.5,12)
    for y in [6.8,11.89]: trim(Vector3.UP*y,Vector3(5.34,.22,5.34),MORTAR)
    for i in 4:
        site=saved*Transform3D(Basis(Vector3.UP,i*PI*.5),Vector3.ZERO)
        for j in range(-2,3):
            trim(Vector3(j*1.08,12.29,2.27),Vector3(.57,.69,.47),MORTAR)
        for x in [-.65,.65]:
            face(x-.38,8.3,.76,2.1,2.515,GLASS,Color("26303b"))
            for step in 6:
                var t:=step/6.
                var lo:=N.arch(t,.76)
                var hi:=N.arch(t+1./6.,.76)
                var a:=Vector3(x,10.4+.658*t,2.516)
                var b:=a+Vector3.UP*.1097
                panel(a-Vector3.RIGHT*lo,a+Vector3.RIGHT*lo,b+Vector3.RIGHT*hi,b-Vector3.RIGHT*hi,GLASS,Color("26303b"))
            trim(Vector3(x,9.38,2.55),Vector3(.08,2.16,.1),MORTAR)
        trim(Vector3(2.39,5.6,2.39),Vector3(.62,13.8,.62),Color("bea98a"))
    site.origin=p+Vector3(4,0,-2)
    stone_shell(4.5,3.,5.)
    roof(4.5,3.,5.,2.34,SLATE)

# Stone coordinates run along a wall, or out from a doorstep.
func paving(length:float,wall:=false):
    var cols:=ceili(length/(.52 if wall else .4))
    var rows:=3 if wall else 4
    for i in cols:
        for j in rows:
            var pts:=Cells.stone(i,j,cols,rows)
            var tone:=N.spread(i+j*7)
            var tint:=Color("ad9f82").lerp(Color("f7e9c9"),tone)
            if wall and j==2: tint=tint.lerp(Color("81834d"),.37)
            var positions:=PackedVector3Array()
            for v in pts:
                var t:=v.x/cols
                var d:=length*t
                if wall:
                    positions.append(Vector3(d,v.y/rows*(.86+.062*sin(d*1.32)),.29+.03*tone))
                else:
                    var bend:=-1.52*(1.-cos(PI*t))+.73*N.meander(t,1.24)
                    positions.append(Vector3((v.y-2.)*.38+bend,.024+.012*tone,d))
            for k in range(1,pts.size()-1):
                for idx in [0,k+1,k]:
                    shell.set_normal(site.basis*(Vector3.BACK if wall else Vector3.UP))
                    shell.set_uv(pts[idx]*.28)
                    shell.set_uv2(Vector2(STONE,0))
                    shell.set_color(tint)
                    shell.add_vertex(site*positions[idx])

func lane(p:Vector3,yaw:float,depth:float,length:float):
    site=Transform3D(Basis(Vector3.UP,yaw),p+Vector3.BACK.rotated(Vector3.UP,yaw)*depth)
    paving(length)

func hedgebank(p:Vector3,length:float):
    site=Transform3D(Basis.IDENTITY,p)
    paving(length,true)
    for i in int(length):
        var h:=.86+.062*sin(i*1.32)
        var next:=.86+.062*sin((i+1)*1.32)
        for z in [-.275,.275]:
            panel(Vector3(i,0,z),Vector3(i+1,0,z),Vector3(i+1,next,z),Vector3(i,h,z),STONE,MORTAR.darkened(.5))
        panel(Vector3(i,h,-.275),Vector3(i,h,.275),Vector3(i+1,next,.275),Vector3(i+1,next,-.275),STONE,Color("939457"))
        if i%3==0: ivy(i+.4,h+.05,.29,1.47,.64)

func build(v):
    village=v
    shell.begin(Mesh.PRIMITIVE_TRIANGLES)
    vines.begin(Mesh.PRIMITIVE_TRIANGLES)
    site=Transform3D(v.axes,v.origin)
    var barn:=site
    for s in [-1,1]:
        face(-5. if s<0 else 2.1,0,2.9,4.2,4.03,STONE,MORTAR)
        ivy(s*4.52,4.,4.11,1.64,3.66)
        var turn:=Basis(Vector3.UP,-s*.55)
        var hinge:=Vector3(s*2.15,0,4.14)
        site=barn*Transform3D(turn,hinge)
        face(-2. if s<0 else 0.,0,2.,3.6,0,BOARD,Color("d18a69"))
        for y in [.32,3.22]: trim(Vector3(s,y,.09),Vector3(2.04,.14,.11),CHALK)
        trim(Vector3(s,1.77,.1),Vector3(3.36,.12,.1),CHALK,Basis(Vector3.BACK,s*.96))
        site=barn*Transform3D(Basis(Vector3.UP,PI*.5*s),Vector3.ZERO)
        face(-4.,0,8.,4.2,5.,STONE,MORTAR)
        site=barn
    face(-5.,0,10.,4.2,-3.97,BOARD,Color("574234"))
    face(-2.1,3.62,4.2,.58,4.03,STONE,MORTAR)
    trim(Vector3(0,3.7,4.09),Vector3(4.75,.25,.32),Color("64402c"))
    site=barn*Transform3D(Basis(Vector3.UP,PI*.5),Vector3.ZERO)
    roof(4.,5.,4.2,2.92,Color("bc643c") if v.world.mere else SLATE)
    site=barn
    face(-.73,4.52,1.46,1.17,4.04,BOARD,Color("775449"))
    var plan=v.world.layout
    lane(plan.barn,v.BARN_YAW,4.,10.8 if v.world.mere else 4.6)
    cottage(plan.cottages[0],.25,Color("f8d6b3"))
    lane(plan.cottages[0],.25,3.,12.8 if v.world.mere else 8.1)
    skyline(plan)
    for w:Vector3 in plan.walls: hedgebank(Vector3(w.x,0,w.y),w.z)
    for st in [shell,vines]:
        st.index()
        var part:=MeshInstance3D.new()
        part.mesh=st.commit()
        part.name="Village" if st==shell else "Ivy"
        var mat:=ShaderMaterial.new()
        if st==shell:
            mat.shader=load("res://game/art/paddock/walls.gdshader")
            mat.set_shader_parameter("sheet",plan.materials())
            mat.set_shader_parameter("painted",plan.job=="first_paddock")
        else:
            mat.shader=load("res://game/art/paddock/sprays.gdshader")
            mat.set_shader_parameter("sprays",plan.foliage())
        if st==vines: part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        part.material_override=mat
        v.world.add_child(part)

func skyline(plan):
    cottage(plan.cottages[1],-.19,SLATE)
    lane(plan.cottages[1],-.19,3.,6.7)
    tower(plan.landmark)
