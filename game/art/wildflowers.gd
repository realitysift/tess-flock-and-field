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

func mesh(kind:String)->ArrayMesh:
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    if kind=="foxglove":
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
