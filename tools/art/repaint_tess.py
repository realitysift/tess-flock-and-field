"""Apply tess.py's current shape and markings to the shipped tess.glb.

    python3 tools/art/repaint_tess.py

No Blender needed. It runs the geometry half of tess.py, which lists the
vertices in the same order as the glb, then writes positions, normals and
colours over the old ones. The topology, rig, weights and clips are kept, so
this only works while the rows and segment counts in tess.py stay the same.
"""
import hashlib,json,math,pathlib,struct,sys
import numpy as np
ROOT=pathlib.Path(__file__).resolve().parents[2]
class Vector(tuple):
    def __new__(c,v): return tuple.__new__(c,(float(q) for q in v))
    def __add__(a,b): return Vector(p+q for p,q in zip(a,b))
    def __sub__(a,b): return Vector(p-q for p,q in zip(a,b))
    def __mul__(a,k): return Vector(p*k for p in a)
    def normalized(s):
        size=math.sqrt(sum(q*q for q in s));return Vector(q/size for q in s)
    def cross(a,b): return Vector((a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]))
    def orthogonal(v):
        x,y,z=map(abs,v)
        if x>y and x>z: return Vector((-v[1]-v[2],v[0],v[0]))
        if y>z and y>=x: return Vector((v[1],-v[0]-v[2],v[1]))
        return Vector((v[2],v[2],-v[0]-v[1]))
class Skip:
    def __getattr__(s,k): return Skip()
    def __call__(s,*a,**k): return Skip()
def shape(text):
    text=text.split("mesh=b.data.meshes.new('TessCoat')")[0]
    for line,new in [("import pilot as P",""),("import bpy as b, math, random","import math, random"),("from mathutils import Vector","")]:
        assert line in text;text=text.replace(line,new)
    a=text.index("    d=Vector(end)");b=text.index("bone('root'");text=text[:a]+text[b:]
    g={"P":Skip(),"Vector":Vector,"__file__":str(ROOT/"tools/art/tess.py")}
    exec(compile(text,"tess.py","exec"),g)
    return np.array(g["V"]),np.array(g["C"]),g["F"]
def normals(V,F):
    N=np.zeros_like(V)
    for f in F:
        p=V[list(f)];n=sum(np.cross(p[i]-p[0],p[i+1]-p[0]) for i in range(1,len(f)-1));N[list(f)]+=n
    return N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-12)
if __name__=="__main__":
    path=ROOT/"assets/tess.glb";data=bytearray(path.read_bytes())
    size=struct.unpack_from("<I",data,12)[0];doc=json.loads(data[20:20+size]);start=28+size
    V,C,F=shape((ROOT/"tools/art/tess.py").read_text())
    attr=doc["meshes"][0]["primitives"][0]["attributes"]
    def view(name):
        a=doc["accessors"][attr[name]];b=doc["bufferViews"][a["bufferView"]]
        assert a["componentType"]==5126 and a["type"]=="VEC3" and "byteStride" not in b
        return a,np.frombuffer(data,"<f4",a["count"]*3,start+b.get("byteOffset",0)+a.get("byteOffset",0)).reshape(-1,3)
    a,pos=view("POSITION");_,nor=view("NORMAL");_,col=view("COLOR_0")
    assert len(V)==len(pos),"vertex count changed: re-export from Blender instead"
    new=np.stack([V[:,0],V[:,2],-V[:,1]],1).astype("f4")
    moved=np.abs(new-pos).max(1)>1e-5
    N=normals(V,F);N=np.stack([N[:,0],N[:,2],-N[:,1]],1)
    N*=np.sign((N*nor).sum(1,keepdims=True)+1e-9) # keep the shipped winding
    pos[moved]=new[moved];nor[moved]=N[moved];col[:]=C
    a["min"]=[float(x) for x in pos.min(0)];a["max"]=[float(x) for x in pos.max(0)]
    text=json.dumps(doc,separators=(",",":")).encode();text+=b" "*(-len(text)%4)
    body=bytes(data[20+size:])
    path.write_bytes(struct.pack("<4sII",b"glTF",2,20+len(text)+len(body))+struct.pack("<I4s",len(text),b"JSON")+text+body)
    m=ROOT/"assets/manifest.json";raw=m.read_text();old=next(x for x in json.loads(raw)["assets"] if x["id"]=="tess")["sha256"]
    m.write_text(raw.replace(old,hashlib.sha256(path.read_bytes()).hexdigest()))
    print("painted",len(V),"moved",int(moved.sum()))
