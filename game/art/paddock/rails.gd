extends RefCounted
## The instance transforms are the same as in the plain timber batch.
## Only the local section changes. Eight shoulders catch the light, and
## the middle ring can bow without separating the ends from their posts.
const PROFILE:=[Vector2(-.39,-.5),Vector2(.38,-.5),Vector2(.5,-.37),Vector2(.5,.41),
    Vector2(.41,.5),Vector2(-.38,.5),Vector2(-.5,.36),Vector2(-.5,-.39)]

static func section(post:bool)->ArrayMesh:
    var st:=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var orient:=Basis(Vector3.RIGHT,-PI*.5) if post else Basis.IDENTITY
    for i in 8:
        var a:Vector2=PROFILE[i]
        var b:Vector2=PROFILE[(i+1)%8]
        var normal:=(b-a).orthogonal().normalized()
        for j in 2:
            for k:int in [0,2,1,1,2,3]:
                var p:=b if k%2 else a
                var z:=(j+(1 if k>1 else 0))*.5-.5
                st.set_uv(Vector2(z+.5,(i+k%2)*.106))
                st.set_normal(orient*Vector3(normal.x,normal.y,0))
                st.add_vertex(orient*Vector3(p.x,p.y,z))
        for sign_ in [-1,1]:
            for p:Vector2 in [Vector2.ZERO,b,a] if sign_>0 else [Vector2.ZERO,a,b]:
                st.set_uv(p*.1+Vector2(.1,.45))
                st.set_normal(orient*Vector3.BACK*sign_)
                st.add_vertex(orient*Vector3(p.x,p.y,sign_*.5))
    st.index()
    return st.commit()
