"""AJ Labs Tess. Original lofts, painted coat and sagittal gait solve."""
import os,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import pilot as P
import bpy as b, math, random
from math import sin,cos,pi,atan2,hypot,acos,exp
from mathutils import Vector
P.rig_start()
P.rig.name='TessRig'
def bone(n,start,end,parent=None):
    P.bone(n,start,end,parent)
    d=Vector(end)-Vector(start)
    if abs(d.x)<1e-6:P.bones[n].align_roll(Vector((0,-d.z,d.y)))
bone('root',(0,0,0),(0,0,.08))
bone('spine',(0,-.21,.407),(0,.16,.407),'root')
bone('chest',(0,.16,.407),(0,.25,.47),'spine')
bone('neck',(0,.214,.455),(0,.34,.555),'chest')
bone('head',(0,.34,.555),(0,.455,.558),'neck')
bone('muzzle',(0,.455,.558),(0,.576,.547),'head')
bone('jaw',(0,.414,.513),(0,.55,.498),'head')
tail=[(-.273,.435),(-.343,.335),(-.379,.221),(-.437,.118),(-.472,.086)]
for i in range(4):
    bone('tail'+(str(i) if i else ''),(0,*tail[i]),(0,*tail[i+1]),'spine' if i==0 else ('tail' if i==1 else 'tail'+str(i-1)))
legs={}
for s in [-1,1]:
    tag='l' if s<0 else 'r'
    bone('ear_'+tag,(s*.063,.377,.61),(s*.154,.35,.665),'head')
    for front in [True,False]:
        n=('f' if front else 'b')+tag
        pts=[(.225,.438),(.159,.267),(.218,.089),(.229,.035)] if front else [(-.212,.43),(-.132,.285),(-.267,.145),(-.238,.035)]
        x=s*(.074 if front else .078)
        legs[n]=(x,pts)
        par='spine'
        for i in range(3):
            name=['upper_','lower_','ankle_'][i]+n
            bone(name,(x,*pts[i]),(x,*pts[i+1]),par)
            par=name
        bone('paw_'+n,(x,*pts[3]),(x,pts[3][0]+.067,.024),par)
P.finish()
V=[];F=[];W=[];C=[]
ink=(.026,.025,.031)
cream=(.77,.697,.60)
slate=(.24,.224,.212)
nose=(.009,.007,.009)
def clamp(t):return min(1,max(0,t))
def mix(a,b,t):return tuple(u+(v-u)*clamp(t) for u,v in zip(a,b))
def dark(c,t):return tuple(u*t for u in c)
def add(v,col,weights):
    V.append(v)
    C.append(col if not callable(col) else col(*v))
    W.append({weights:1} if isinstance(weights,str) else weights)
def tube(sections,col,N=16,steps=2,vertical=False):
    # Each control ring gives x,y,z, lateral and dorsal radii, bone weights.
    start=len(V)
    for f in range((len(sections)-1)*steps+1):
        i=min(len(sections)-2,f//steps)
        t=f/steps-i
        a,h,k,d=[sections[min(len(sections)-1,max(0,j))] for j in (i-1,i,i+1,i+2)]
        def spline(j):
            return h[j]+.5*t*(k[j]-a[j]+t*(2*a[j]-5*h[j]+4*k[j]-d[j]+t*(3*(h[j]-k[j])+d[j]-a[j])))
        x,y,z,r,q=map(spline,range(5))
        w={}
        for ring,u in [(h,1-t),(k,t)]:
            src=ring[5]
            if isinstance(src,str):src={src:1}
            for n,v in src.items():w[n]=w.get(n,0)+v*u
        for j in range(N):
            theta=j*2*pi/N
            X=x+max(.0002,r)*cos(theta)
            D=max(.0002,q)*sin(theta)
            add((X,y+D,z) if vertical else (X,y,z+D),col,w)
            if f:
                p=start+f*N+j; nxt=start+f*N+(j+1)%N
                F.append((p-N,p,nxt,nxt-N))
    # End caps
    F.append(tuple(range(start,start+N)))
    F.append(tuple(reversed(range(len(V)-N,len(V)))))
def oval(pos,r,col,n,N=12,rows=8):
    x,y,z=pos
    tube([(x,y-r[1]*cos(pi*i/rows),z,r[0]*sin(pi*i/rows),r[2]*sin(pi*i/rows),n) for i in range(rows+1)],col,N,1)
def coat(x,y,z):
    ripple=.0035*sin(166*y+52*z)+.002*sin(270*z+32*y)
    edge=y-.183-.026*sin(17*z)+ripple
    bib=max(clamp(edge*175+.5),clamp((.27-.042*cos(y*19)-z+ripple)*110))
    if x>.023:
        u=y+.108+.004*sin(29*z)
        v=z-.434
        radial=hypot(u/.055,v/.051)+ripple*4
        loop=min(clamp((radial-.61)*6),clamp((1.125+.105*sin(atan2(v,u)*2)-radial)*10))
        stem=clamp((.021-abs(y+.106+.28*(z-.39))+ripple)*180)*clamp((.399-z)*110)
        bib=max(bib,loop,stem)
    return mix(dark(ink, .62+.88*clamp((z-.32)*5)+.14*sin(z*123+y*39)+.09*sin(x*226+y*61)),cream,bib)
tube([(0,y,z,r*1.125,q,n) for y,z,r,q,n in [
(-.327,.377,.004,.011,'spine'),(-.30,.376,.078,.097,'spine'),(-.241,.375,.121,.141,'spine'),(-.166,.382,.121,.14,'spine'),(-.076,.376,.111,.134,'spine'),(.012,.361,.12,.151,'spine'),(.104,.351,.131,.168,'spine'),(.179,.357,.136,.172,{'chest':.5,'spine':.5}),(.236,.371,.129,.172,'chest'),(.298,.392,.101,.128,'chest'),(.345,.405,.008,.021,'chest')]],coat,46,8)
tube([(0,y,z,r,q,n) for y,z,r,q,n in [(.163,.44,.043,.05,'chest'),(.212,.451,.108,.09,'chest'),(.269,.468,.123,.137,'neck'),(.327,.499,.11,.122,'neck'),(.375,.535,.091,.091,'head'),(.404,.55,.04,.052,'head')]],cream,24,3)
def mask(x,y,z):
    blaze=.024+.034*clamp((.594-z)*17)+.011*clamp((z-.61)*30)+.002*sin(z*155)
    shade=exp(-((abs(x)-.067)/.033)**2-((z-.567)/.034)**2)
    base=mix(ink,slate,shade*(.76+.18*sin(390*z+87*x)))
    return mix(base,cream,max(clamp((blaze-abs(x))*250+.5)*clamp((y-.354)*34),clamp((.487-z)*125)))
tube([(0,y,z,r,q,'head') for y,z,r,q in [(.293,.559,.005,.012),(.331,.564,.076,.073),(.372,.565,.107,.095),(.412,.561,.106,.095),(.446,.551,.092,.078),(.47,.539,.074,.055),(.502,.533,.061,.044),(.546,.533,.049,.036),(.564,.538,.023,.022)]],mask,36,5)
oval((0,.508,.502),(.047,.052,.003),nose,'jaw')
oval((0,.503,.493),(.044,.057,.015),cream,'jaw')
oval((0,.556,.546),(.033,.026,.026),(.029,.024,.025),'muzzle',20)
for s in [-1,1]:
    oval((s*.015,.579,.545),(.008,.004,.005),(.001,.001,.001),'muzzle')
    ear='ear_'+('r' if s>0 else 'l')
    for inner in [False,True]:
        rows=[(.157,.328,.67,.005,.006),(.132,.341,.669,.029,.024),(.108,.354,.65,.042,.031),(.091,.365,.613,.039,.027),(.076,.37,.588,.015,.012)]
        tube([(s*x,y+(.024 if inner else 0),z+(.018 if s<0 else 0),r*(.53 if inner else 1),q*(.26 if inner else 1),ear) for x,y,z,r,q in rows],(.059,.039,.035) if inner else ink,12,3,True)
    for y,z,r,c in [(.459,.578,(.020,.014,.017),nose),(.466,.577,(.015,.011,.014),(.28,.116,.035)),(.471,.58,(.010,.007,.011),nose)]:
        oval((s*.054,y+.004,z),r,c,'head',14)
    oval((s*.051,.482,.585),(.0042,.0024,.0042),(1,1,1),'head',8,5)
    for j in range(5):
        oval((s*(.025+.004*(j%2)),.548-j*.006,.526+.003*sin(j*2)),(.0018,.0015,.0017),slate,'head',6,4)
    for j in range(3):
        oval((s*(.073+.012*sin(j*5)),.225-.013*j,.146+.019*j),(.004,.004,.005),slate,'lower_f'+('r' if s>0 else 'l'),6,4)
for n,(x,pts) in legs.items():
    a,bn,c,paw=[m+n for m in ['upper_','lower_','ankle_','paw_']]
    front=n[0]=='f'
    y0,z0=pts[0]; y1,z1=pts[1]; y2,z2=pts[2]; y3,z3=pts[3]
    def legpaint(X,Y,Z):
        if not front:
            sock=clamp((.213+(Y+.22)*.45+.005*sin(Y*86)-Z)*120)
            # Continue the stem across the top of the moving right haunch.
            return mix(coat(X,Y,Z) if X>0 and Y>-.152 else ink,cream,sock)
        dots=sum(exp(-((Z-h)/.008)**2-((Y-u)/.016)**2) for h,u in [(.156,.197),(.185,.199),(.186,.18),(.133,.211),(.2,.178),(.125,.201)])
        return mix(cream,slate,dots*.89)
    tube([(x,y,z,r,q,w) for y,z,r,q,w in [
    (y0,z0+.046,.014,.019,a),(y0,z0-.02,.061,.077 if front else .104,a),((y0+y1)/2,.325,.062,.073 if front else .099,a),(y1,z1,.043,.049 if front else .065,{a:.45,bn:.55}),((y1+y2)/2,(z1+z2)/2,.032 if front else .039,.034 if front else .055,bn),(y2,z2,.027,.032,{bn:.45,c:.55}),((y2+y3)/2,(z2+z3)/2,.023,.024,c),(y3,z3,.022,.023,c),(y3,.023,.012,.015,paw)]],legpaint,12,4,True)
    oval((x,y3+.014,.027),(.035,.046,.027),cream,paw)
    for j in [-1,0,1]:
        oval((x+j*.018,y3+.045-.005*abs(j),.017),(.015,.023,.017),cream,paw,8,6)
tube([(0,y,z,r,q,w) for y,z,r,q,w in [(-.268,.46,.022,.022,'tail'),(-.308,.406,.047,.053,'tail'),(-.344,.339,.048,.051,'tail'),(-.371,.26,.05,.057,'tail1'),(-.398,.195,.05,.053,'tail2'),(-.422,.142,.039,.044,'tail2'),(-.458,.096,.019,.028,'tail3'),(-.481,.081,.002,.003,'tail3')]],lambda x,y,z:mix(ink,cream,clamp((.205-z+sin(87*y)*.006)*110)),16,4,True)
# Short tapered locks, deliberately clustered at the outline. No alpha or extra surfaces.
rng=random.Random(217)
def lock(start,tip,radius,color,joint):
    axis=Vector(tip)-Vector(start)
    u=axis.orthogonal().normalized()
    v=axis.normalized().cross(u)
    base=len(V)
    for t,width in [(0,.8),(.52,1),(.98,.07)]:
        for j in range(6):
            a=j*pi/3
            pos=Vector(start)+axis*t+(u*cos(a)+v*sin(a))*radius*width
            add(tuple(pos),dark(color,.81+.21*t+.04*sin(a)),joint)
            if t:
                i=len(V)-1
                k=i+1 if j<5 else i-5
                F.append((i-6,k-6,k,i))
    F.append(tuple(range(base,base+6)))
    F.append(tuple(range(base+12,base+18)))
for s in [-1,1]:
    for i in range(5):
        y=.318+i*.018
        z=.60-.011*i
        lock((s*.071,y,z),(s*(.106+.004*sin(i)),y-.033,z-.044+rng.uniform(-.01,.01)),.021,ink,'head')
    for i in range(6):
        y=.216+.019*i
        z=.493-.018*i
        lock((s*.087,y,z),(s*(.14+.006*sin(i)),y-.034,z-.068+rng.uniform(-.016,.016)),.029,cream,'chest' if i<3 else 'neck')
    for i in range(6):
        y=.231+.016*i
        z=.52-.022*i
        lock((s*.071,y,z),(s*.132,y-.035,z-.060+rng.uniform(-.01,.01)),.026,cream,'neck')
    for i in range(5):
        x=s*(.009+.017*i)
        y=.324-.34*abs(x)
        lock((x,y,.414),(x*1.4,y+.002,.284+.36*abs(x)+rng.uniform(-.016,.016)),.03,cream,'chest')
    # Short, swept throat locks bridge the jaw and the lower bib.
    for i in range(5):
        x=s*(.011+.018*i)
        y=.376-.44*abs(x)
        lock((x,y,.496),(x*1.38,y-.018,.37+.52*abs(x)+rng.uniform(-.018,.015)),.024,cream,'neck')
    for i in range(5):
        z=.393-.047*i
        y=-.309-.54*(.393-z)
        lock((s*.021,y,z),(s*.047,y-.045,z-.056),.018,ink if i<4 else cream,'tail' if i<2 else 'tail1' if i<4 else 'tail2')
mesh=b.data.meshes.new('TessCoat')
mesh.from_pydata(V,[],F)
mesh.update()
obj=b.data.objects.new('Tess',mesh)
b.context.collection.objects.link(obj)
import bmesh
bm=bmesh.new()
bm.from_mesh(mesh)
bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
bm.to_mesh(mesh);bm.free()
for f in mesh.polygons:f.use_smooth=True
groups={p.name:obj.vertex_groups.new(name=p.name) for p in P.rig.pose.bones}
for i,weights in enumerate(W):
    for n,v in weights.items():
        if v>0:groups[n].add([i],v,'REPLACE')
color=mesh.color_attributes.new(name='Markings',type='BYTE_COLOR',domain='POINT')
for i,c in enumerate(C):color.data[i].color=(*c,1)
mat=P.material('TessSoftCoat',(1,1,1))
nodes=mat.node_tree.nodes
vc=nodes.new('ShaderNodeVertexColor');vc.layer_name='Markings'
mat.node_tree.links.new(vc.outputs[0],nodes['Principled BSDF'].inputs['Base Color'])
mesh.materials.append(mat)
obj.parent=P.rig
obj.modifiers.new('Skin','ARMATURE').object=P.rig
def angle(a,h):return atan2(h[0]-a[0],a[1]-h[1])
def solve(p,n,pts,offset,lift,bob):
    A,B,D,E=pts
    aa=math.dist(A,B);bb=math.dist(B,D)
    end=angle(D,E)+offset*1.25-lift*2
    length=math.dist(D,E)
    dy=E[0]+offset-length*sin(end)-A[0]
    dz=A[1]+bob-E[1]-lift-length*cos(end)
    dist=max(.01,hypot(dy,dz))
    def arc(a,b,c):return acos(max(-1,min(1,(a*a+b*b-c*c)/(2*a*b))))
    sign=-1 if n.startswith('f') else 1
    mid=atan2(dy,dz)
    theta=mid+sign*arc(aa,dist,bb)
    phi=mid-sign*arc(bb,dist,aa)
    prev=0
    for label,rot in zip(['upper_','lower_','ankle_','paw_'],[theta-angle(A,B),phi-angle(B,D),end-angle(D,E),0]):
        p[label+n].rotation_euler.x=rot-prev
        prev=rot
def pose(p,t):
    fast=name in ['run','sprint']
    stalk=name=='crouch'
    move=speed>0
    event=sin(t*.5)**2
    bark=name=='bark'
    nip=name=='nip'
    joy=name=='celebrate'
    bob=(-.045+.013*cos(t-.6)) if fast else (-.025+.008*cos(2*t)) if move else -.002+.002*cos(t)
    if stalk:bob-=.08
    if nip:bob-=.082*event
    if joy:bob+=.071*event
    p['spine'].location.z=bob
    p['chest'].rotation_euler.x=(-.23 if stalk else -.38*event if nip else .05*event if bark else .015*sin(t))
    p['neck'].rotation_euler.x=(-.52 if stalk else -.85*event if nip else .26*event if bark else -.17 if fast else .034*sin(t))
    p['head'].rotation_euler.x=(.29 if stalk else .23*event if nip else .14*event if bark else .023*cos(2*t))
    p['head'].rotation_euler.z=.13*sin(t) if not move else .023*sin(t)
    p['jaw'].rotation_euler.x=(-.45*event if bark else -.23*sin(t)**2 if nip else -.14 if fast else -.07*event if joy else 0)
    for side in ['l','r']:p['ear_'+side].rotation_euler.x=(.165 if fast else .085)*sin(2*t+(.4 if side=='l' else 0))-.18*event*int(bark)
    for i,key in enumerate(['tail','tail1','tail2','tail3']):
        p[key].rotation_euler.z=(.23 if joy else .084)*sin((3 if joy else 1)*t-i*.41)
        p[key].rotation_euler.x=(-.66 if fast else -.37 if move else -.8*event if joy else -.065)+.05*sin(t-i*.4) if i==0 else -.018*sin(t)
    for n,(x,pts) in legs.items():
        offset=lift=0
        if move:
            phases=([0,.12,.51,.63] if fast else [0,.5,.5,0] if name=='trot' else [0,.5,.25,.75])
            phase=(t/(2*pi)+phases[['fl','fr','bl','br'].index(n)])%1
            stance=min(.61,(.34 if fast else .31)/(speed*frames/30))
            sweep=stance*speed*frames/30
            if phase<stance:offset=sweep*(.5-phase/stance)
            else:
                u=(phase-stance)/(1-stance)
                offset=-.5*sweep*cos(pi*u)-speed*frames/30*(1-stance)*(u*exp(-u*22)-(1-u)*exp(-(1-u)*22))
                lift=(.118 if fast else .071 if name=='trot' else .048)*sin(pi*u)**1.2
        if joy:lift=.1*event
        solve(p,n,pts,offset,lift,bob)
for name,frames,speed in [('idle',30,0),('walk',24,1.25),('trot',19,2.8),('run',14,5),('sprint',12,7.5),('crouch',29,.85),('bark',13,0),('nip',12,0),('celebrate',32,0)]:
    P.sc.render.fps=120
    P.clip(name,frames*4,pose,1 if speed else 4)
P.export('tess')
