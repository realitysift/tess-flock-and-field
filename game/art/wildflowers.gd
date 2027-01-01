extends RefCounted
## Tiny, two-sided meadow meshes. The bell, umbel and daisy shapes are
## built once each, then rotated and tinted in their own MultiMeshes.
const LEAF:=Color("528439")
const STEM:=Color("74913f")
var st:=SurfaceTool.new()

func triangle(a:Vector3,b:Vector3,c:Vector3,tint:Color):
    st.set_color(tint)
    st.set_normal(Vector3.UP)
    st.add_vertex(a)
    st.add_vertex(b)
    st.add_vertex(c)

func stalk(a:Vector3,b:Vector3,w:float):
    for dir in [Vector3.RIGHT,Vector3.BACK]:
        var end:Vector3=dir*w*.49
        triangle(a-dir*w,a+dir*w,b+end,STEM)
        triangle(a-dir*w,b+end,b-end,STEM)

func leaves(size:float):
    for i in 8:
        var d:=Vector3(cos(i*2.4),0,sin(i*2.4))*size
        var mid:=d*.53+Vector3.UP*size*.61
        var wing:=d.cross(Vector3.UP)*.2
        var tip:=d+Vector3.UP*size*(.32+.14*(i%4))
        triangle(Vector3.ZERO,mid-wing,mid+wing,LEAF)
        triangle(mid-wing,mid+wing,tip,LEAF.lightened(.045*(i%4)))

func flower(p:Vector3,r:float,tint:Color):
    for i in 6:
        var a:=i*TAU/6
        triangle(p,p+Vector3(cos(a),.28,sin(a))*r,p+Vector3(cos(a+.96),.55,sin(a+.96))*r,tint)
    triangle(p+Vector3(-.34,.23,-.27)*r,p+Vector3(.34,.23,-.27)*r,p+Vector3(0,.35,.4)*r,Color("ffa919"))

# A turned throat and flared lower lip, with progressively shorter buds.
# Spend the extra sides on the broad open flowers, not the tiny buds.
func bells(verge:=false):
    leaves(.26)
    var knee:=Vector3(.048,.64,0)
    var tip:=Vector3(.19,1.22,0)
    stalk(Vector3.ZERO,knee,.016)
    stalk(knee,tip,.012)
    for i in 9:
        var t:=i/8.
        var bud:=knee.lerp(tip,t)
        var size:=1.-.52*t*t
        var outward:=Vector3(cos(i*2.35),0,sin(i*2.35))
        if verge:
            curved_bell(bud,outward,size,t,8 if i<4 else 6)
            continue
        var shoulder:=bud+(outward*.075-Vector3.UP*.012)*size
        var lip:=shoulder+(outward*.056-Vector3.UP*.123)*size
        var axis:=(lip-shoulder).normalized()
        var rim:=axis.cross(Vector3.UP).normalized()*.057*size
        var petal:=Color("ad355e").lerp(Color("ffd1df"),t*.83)
        var sides:=8 if i<4 else 5
        for k in sides:
            var a:=rim.rotated(axis,k*TAU/sides)
            var b:=rim.rotated(axis,(k+1)*TAU/sides)
            var lo:=lip+a-axis*minf(0.,a.y)
            var hi:=lip+b-axis*minf(0.,b.y)
            var side:=petal.lightened(.07+.16*cos(k*TAU/sides))
            triangle(bud,shoulder+a*.72,shoulder+b*.72,petal.lightened(.21))
            triangle(shoulder+a*.72,lo,hi,side)
            triangle(shoulder+a*.72,hi,shoulder+b*.72,side)
            triangle(lip-axis*.056*size,hi,lo,petal.darkened(.42))

# Three rings bend the bell from the stem to a turned-out lip. Neighbouring
# faces share both position and colour, so the shade rolls across the petal.
func curved_bell(bud:Vector3,outward:Vector3,size:float,t:float,sides:int):
    var right:=outward.cross(Vector3.UP)
    var throat:=bud+(outward*.106-Vector3.UP*.063)*size
    var rose:=Color("b85d78").lerp(Color("e5b09d"),t*.84)
    var ring:=PackedVector3Array([bud,throat])
    var colours:=PackedColorArray([rose.lightened(.27),rose.darkened(.52)])
    st.set_normal(Vector3.UP)
    for k in sides:
        var angle:=TAU*k/sides
        var shade:=.10*cos(angle)+.08*sin(angle)
        var edge:=right*cos(angle)
        var arch:=sin(angle)
        colours.append(rose.lightened(.18+shade))
        ring.append(bud+(outward*.054+(edge+Vector3.UP*arch)*.044)*size)
        colours.append(rose.lightened(shade))
        ring.append(throat+(edge+(outward*.78+Vector3.UP*.625)*arch)*.056*size)
        colours.append(rose.lerp(Color("ffe2be"),.37+shade))
        var lip:=outward*(.126+.064*arch)-Vector3.UP*(.133+.022*arch)
        ring.append(bud+(lip+edge*.064)*size)
    for k in sides:
        var a:=2+3*k
        var b:=2+3*((k+1)%sides)
        for index in [0,a,b, a,a+1,b+1, a,b+1,b, a+1,a+2,b+2, a+1,b+2,b+1, 1,b+2,a+2]:
            st.set_color(colours[index])
            st.add_vertex(ring[index])

func mesh(kind:String)->ArrayMesh:
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    if kind in ["bells","verge_bells"]:
        bells(kind=="verge_bells")
    elif kind=="foxglove":
        leaves(.28)
        stalk(Vector3.ZERO,Vector3(.14,1.26,0),.023)
        for i in 14:
            var t:=i/14.0
            var bud:=Vector3(.052+.082*t,.5+.74*t,0)
            var d:=Vector3(cos(i*2.4),0,sin(i*2.4))
            var lip:=bud+(d*.12-Vector3.UP*.097)*(1-.48*t)
            var tint:=Color("ae256d").lerp(Color("ffd1f2"),t)
            var rim:=(d+Vector3.UP).normalized()*.066*(1-.5*t)
            for k in 5:
                var a:=rim.rotated((lip-bud).normalized(),k*TAU/5)
                var b:=rim.rotated((lip-bud).normalized(),(k+1)*TAU/5)
                triangle(bud,lip+a,lip+b,tint.lightened(.07*(k%3)))
                triangle(lip,lip+a,lip+b,tint.darkened(.3))
    elif kind=="parsley":
        leaves(.21)
        var fork:=Vector3(.05,.52,0)
        stalk(Vector3.ZERO,fork,.019)
        for i in 6:
            var head:=fork+Vector3(cos(i*2.4)*.17,.23+.08*(i%2),sin(i*2.4)*.17)
            stalk(fork,head,.009)
            flower(head,.092,Color("fff6df"))
    elif kind=="bluebell":
        # A small, nodding bluebell head, grouped along the woodland edge.
        leaves(.13)
        for i in 3:
            var d:=Vector3(cos(i*2.4),0,sin(i*2.4))
            var foot:=d*.045
            var arch:=foot+d*.065+Vector3.UP*(.23+.034*i)
            stalk(foot,arch,.007)
            for j in 3:
                var bud:=arch+d*(.026*j)-Vector3.UP*(.018*j)
                var lower:=bud+d*.020-Vector3.UP*.052
                var axis:=(lower-bud).normalized()
                var rim:=axis.cross(Vector3.UP).normalized()*.026
                var tint:=Color("5664b5").lerp(Color("9fafe5"),float(j)*.22)
                for k in 5:
                    var a:=rim.rotated(axis,k*TAU/5.)
                    var b:=rim.rotated(axis,(k+1)*TAU/5.)
                    triangle(bud,lower+a,lower+b,tint.lightened(.08*cos(k*2.)))
                    triangle(lower+axis*.009,lower+b,lower+a,tint.darkened(.27))
    elif kind in ["chalk_poppy","oxeye"]:
        leaves(.13)
        for i in 3:
            var d:=Vector3(cos(i*2.4),0,sin(i*2.4))
            var foot:=d*(.064+i*.078)
            var head:=foot*1.36+Vector3.UP*(.30+.062*i)
            stalk(foot,head,.005)
            var poppy:=kind=="chalk_poppy"
            var petals:=4 if poppy else 10
            var r:=.076+.013*i
            for k in petals:
                var dir:=Vector3(cos(k*TAU/petals+i),0,sin(k*TAU/petals+i))
                var side:=dir.cross(Vector3.UP)
                var mid:=head+dir*r*.63+Vector3.UP*r*.16
                var tint:=Color("d73c27").lerp(Color("f47642"),.15*(k%3)) if poppy else Color("fff8da")
                var a:=mid-side*r*(.48 if poppy else .16)
                var b:=mid+side*r*(.48 if poppy else .16)
                var tip:=head+dir*r+Vector3.UP*r*(.38 if poppy else .065)
                triangle(head,a,b,tint.darkened(.12))
                triangle(a,tip,b,tint)
            var eye:=Color("492c26") if poppy else Color("ecc13d")
            for k in 6:
                var a:=Vector3(cos(k*TAU/6),.19,sin(k*TAU/6))*r*.27
                var b:=Vector3(cos((k+1)*TAU/6),.19,sin((k+1)*TAU/6))*r*.27
                triangle(head+Vector3.UP*r*.23,head+a,head+b,eye)
    elif kind=="clover":
        # Tiny cupped heads on stems, with five petals joined to a gold eye.
        for i in 3:
            var foot:=Vector3(cos(i*2.4),0,sin(i*2.4))*(.07+i*.088)
            var p:=foot*1.23+Vector3.UP*(.145+.038*i)
            stalk(foot,p,.004)
            for j in 5:
                var d:=Vector3(cos(j*TAU/5),0,sin(j*TAU/5))
                var mid:=p+d*.028+Vector3.UP*.01
                var side:=d.cross(Vector3.UP)*.014
                triangle(p,mid-side,mid+side,Color.WHITE)
                triangle(mid-side,mid+d*.011,mid+side,Color.WHITE)
            triangle(p+Vector3(-.013,.007,-.012),p+Vector3(.013,.007,-.012),p+Vector3(0,.008,.015),Color("e68627"))
    else:
        for i in 4:
            var foot:=Vector3(cos(i*2.4),0,sin(i*2.4))*(.04+i*.062)
            var p:=foot*1.2+Vector3.UP*(.19+.037*i)
            stalk(foot,p,.005)
            flower(p,.046,Color.WHITE)
    st.index()
    return st.commit()
