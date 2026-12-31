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
def smudge(x,y,z,spots):
    return sum(exp(-((x-a)/r)**2-((y-u)/r)**2-((z-h)/r)**2) for a,u,h,r in spots)
def segment(y,z,a,c):
    # Distance to a segment, and how far along it the nearest point is.
    dy,dz=c[0]-a[0],c[1]-a[1]
    t=clamp(((y-a[0])*dy+(z-a[1])*dz)/(dy*dy+dz*dz))
    return hypot(y-a[0]-t*dy,z-a[1]-t*dz),t
def stroke(y,z,points):
    # Signed inside distance of a tapered brush line: y, z, half width.
    best=-1
    for a,c in zip(points,points[1:]):
        d,t=segment(y,z,a,c)
        best=max(best,a[2]+(c[2]-a[2])*t-d)
    return best
# Tess's own markings. Right flank: a white crook that climbs the front of the
# haunch, curls forward over a black oval and ends in a broad tip. Left flank:
# one tapered white stripe. The collar runs right round the neck.
CROOK=[(-.026,.268,.030),(-.066,.322,.021),(-.103,.366,.0155),(-.128,.404,.0155),(-.134,.446,.016),(-.112,.474,.018),(-.072,.476,.023),(-.046,.459,.017)]
STRIPE=[(-.028,.262,.032),(-.082,.330,.020),(-.110,.384,.014),(-.118,.432,.007)]
FINGER=[(-.004,.262,.018),(-.022,.312,.013),(-.030,.348,.003)]
def coat(x,y,z):
    ripple=.0024*sin(120*y+52*z)+.0014*sin(170*z+32*y)
    # The saddle leans: further forward at the withers than at the elbow.
    edge=y-.108-.36*(z-.25)+ripple
    belly=.254+.082*clamp((.06-y)*7)-.105*clamp((-.055-y)*14)-z+ripple
    white=max(clamp(edge*170+.5),clamp(belly*120+.5))
    if x>.018:white=max(white,clamp((stroke(y,z,CROOK)+ripple*.8)*170+.5),clamp((stroke(y,z,FINGER)+ripple)*170+.5))
    if x<-.018:white=max(white,clamp((stroke(y,z,STRIPE)+ripple*.8)*170+.5))
    return mix(dark(ink, .62+.88*clamp((z-.32)*5)+.14*sin(z*123+y*39)+.09*sin(x*226+y*61)),cream,white)
def ruff(x,y,z):
    # Soft grey ticking over the nape, a little right of centre.
    tick=smudge(x,y,z,[(.012,.262,.60,.026),(.034,.236,.565,.02),(-.018,.292,.605,.017),(.052,.285,.575,.013),(.07,.30,.53,.01),(-.066,.268,.55,.011)])
    return mix(cream,slate,tick*(.72+.28*sin(410*y+260*x)))
tube([(0,y,z,r*1.125,q,n) for y,z,r,q,n in [
(-.327,.377,.004,.011,'spine'),(-.30,.378,.066,.088,'spine'),(-.241,.380,.101,.125,'spine'),(-.166,.388,.101,.120,'spine'),(-.076,.396,.090,.109,'spine'),(.012,.387,.097,.124,'spine'),(.104,.367,.108,.155,'spine'),(.179,.366,.112,.168,{'chest':.5,'spine':.5}),(.236,.376,.106,.162,'chest'),(.298,.394,.084,.120,'chest'),(.345,.405,.008,.021,'chest')]],coat,46,8)
tube([(0,y,z,r,q,n) for y,z,r,q,n in [(.163,.44,.040,.05,'chest'),(.212,.455,.090,.088,'chest'),(.269,.478,.098,.122,'neck'),(.327,.512,.084,.104,'neck'),(.375,.546,.070,.076,'head'),(.404,.56,.034,.045,'head')]],ruff,24,3)
def mask(x,y,z):
    # Black over each eye, ear and cheek. White muzzle, brow blaze and crown.
    wave=.0022*sin(z*155)+.0016*sin(y*190+x*70)
    blaze=.0185+.025*clamp((.452-y)*11)+.004*clamp((z-.61)*30)+wave
    front=.480-.95*clamp(.572-z)+wave
    under=.494+.26*clamp(y-.385)+wave
    back=.338-.35*clamp(abs(x)-.05)
    patch=min(clamp((abs(x)-blaze)*230+.5),clamp((front-y)*150+.5),clamp((z-under)*130+.5),clamp((y-back)*90+.5))
    shade=exp(-((abs(x)-.060)/.030)**2-((z-.566)/.036)**2)+.5*exp(-((y-.452)/.03)**2-((z-.525)/.03)**2)
    brow=exp(-((abs(x)-.041)/.015)**2-((y-.446)/.016)**2-((z-.610)/.010)**2)
    base=mix(ink,slate,shade*(.52+.24*sin(390*z+87*x))+brow*1.15)
    tick=smudge(x,y,z,[(.008,.40,.645,.007),(-.014,.375,.650,.006),(.02,.36,.642,.007)])
    return mix(mix(cream,slate,tick*.8),base,patch)
def table(rows,y):
    # Smooth curve through (y, values...) rows, with no overshoot.
    y=min(max(y,rows[0][0]),rows[-1][0])
    i=max(j for j in range(len(rows)-1) if rows[j][0]<=y)
    a,c=rows[i],rows[i+1];h=c[0]-a[0];t=(y-a[0])/h
    def slope(j,m):
        if j in (0,len(rows)-1):return 0
        p,q,w=rows[j-1],rows[j],rows[j+1]
        d,e=(q[m]-p[m])/(q[0]-p[0]),(w[m]-q[m])/(w[0]-q[0])
        return 0 if d*e<=0 else 2*d*e/(d+e)
    return tuple(a[m]*(1+2*t)*(1-t)**2+c[m]*t*t*(3-2*t)+h*(slope(i,m)*t*(1-t)**2-slope(i+1,m)*t*t*(1-t)) for m in range(1,len(a)))
# A collie's head in planes, not an egg. Each row: y, half width, top, widest
# level, bottom, squareness, how much the top and the underside narrow.
HEAD=[(.293,.004,.574,.562,.552,2,0,0),(.318,.046,.620,.568,.514,2.2,.12,.15),(.345,.070,.6420,.566,.500,2.5,.26,.30),(.385,.0860,.6455,.562,.4900,2.7,.34,.40),
(.420,.0850,.6430,.560,.4885,2.8,.38,.44),(.446,.0750,.6330,.556,.4895,2.8,.38,.42),(.462,.0630,.6100,.551,.4910,2.7,.36,.36),(.478,.0525,.5850,.544,.4925,2.8,.34,.26),
(.500,.0465,.5740,.537,.4940,3.0,.36,.16),(.530,.0430,.5700,.533,.4955,3.1,.36,.12),(.560,.0400,.5670,.531,.4980,3.0,.32,.12),(.578,.0330,.5630,.531,.5040,2.5,.20,.10),(.588,.0140,.5480,.533,.5190,2,0,0)]
RINGS=[.293,.300,.309,.319,.330,.342,.354,.366,.378,.390,.401,.411,.420,.428,.435,.441,.446,.451,.455,.459,.463,.467,.471,.475,.479,.483,.488,.494,.501,.509,.518,.527,.536,.545,.553,.560,.567,.573,.579,.584,.588]
def bump(x,y,z,at,size):
    return exp(-sum(((u-a)/r)**2 for u,a,r in zip((x,y,z),at,size)))
def sculpt(y,theta):
    w,top,mid,low,n,narrow,under=table(HEAD,y)
    c,q=cos(theta),sin(theta)
    side=1 if c>0 else -1
    X=w*abs(c)**(2/n);H=abs(q)**(2/n)
    z=mid+(top-mid)*H if q>0 else mid-(mid-low)*H
    X*=1-(narrow if q>0 else under)*H*H
    # Landmarks, pushed out or pressed in on both sides at once.
    out=lambda at,size:bump(X,y,z,at,size)
    brow=out((.046,.454,.612),(.019,.014,.012))
    socket=out((.058,.474,.578),(.018,.013,.017))
    cheek=out((.078,.430,.566),(.03,.030,.011))
    hollow=out((.060,.460,.533),(.025,.024,.016))
    jaw=out((.076,.385,.522),(.03,.026,.020))
    temple=out((.078,.408,.612),(.022,.026,.016))
    lip=out((.043,.533,.508),(.02,.035,.008))
    furrow=bump(X,y,z,(0,.445,.64),(.011,.036,.03))
    X+=.0085*brow-.0065*socket+.0105*cheek-.0120*hollow+.0050*jaw-.0070*temple+.0030*lip
    z+=.0080*brow-.0070*furrow
    y+=.0085*brow-.0015*socket
    return side*X,y,z
skull=len(V)
tube([(0,y,z,r,q,'head') for y,z,r,q in [(.293,.562,.005,.012),(.331,.567,.068,.066),(.372,.572,.087,.081),(.412,.570,.087,.079),(.446,.558,.076,.067),(.472,.544,.062,.052),(.508,.534,.052,.043),(.560,.530,.043,.0355),(.584,.533,.021,.020)]],mask,36,5)
for i in range(len(V)-skull):
    V[skull+i]=sculpt(RINGS[i//36],(i%36)*2*pi/36)
    C[skull+i]=mask(*V[skull+i])
oval((0,.523,.5030),(.0455,.0605,.0040),nose,'jaw')
oval((0,.516,.4955),(.0385,.060,.0145),cream,'jaw')
oval((0,.581,.5475),(.0275,.0225,.0215),(.029,.024,.025),'muzzle',20)
for s in [-1,1]:
    oval((s*.0125,.6010,.5465),(.0062,.0035,.0042),(.001,.001,.001),'muzzle')
    ear='ear_'+('r' if s>0 else 'l')
    fold=s>0
    def earpaint(x,y,z):
        return mix(ink,cream,clamp((abs(x)-(.152 if fold else .150))*(110 if fold else 60))*.9)
    for inner in [False,True]:
        rows=[(.168,.356,.645,.006,.007),(.148,.352,.669,.027,.018),(.117,.354,.671,.043,.026),(.087,.363,.638,.044,.026),(.064,.37,.603,.022,.014)] if fold else [(.163,.336,.708,.005,.006),(.139,.344,.696,.026,.019),(.109,.353,.673,.042,.027),(.083,.363,.637,.044,.026),(.064,.37,.603,.022,.014)]
        tube([(s*x,y+(.024 if inner else 0),z,r*(.53 if inner else 1),q*(.26 if inner else 1),ear) for x,y,z,r,q in rows],(.075,.048,.043) if inner else earpaint,12,3,True)
    # One smooth eyeball. fur.gd paints pupil, iris and highlight on it. The
    # inner two are spare and tucked inside, to keep the vertex count.
    for y,z,r,c in [(.4500,.5830,(.0185,.0185,.0165),nose),(.4545,.583,(.004,.004,.004),nose),(.4545,.583,(.003,.003,.003),nose)]:
        oval((s*.0440,y+.004,z),r,c,'head',14)
    oval((s*.0500,.4585,.583),(.002,.002,.002),nose,'head',8,5)
    # Spare: these whisker dots read as stitches, so they sit inside the muzzle.
    for j in range(5):
        oval((s*.020,.555-j*.008,.526),(.0018,.0015,.0017),slate,'head',6,4)
    for j in range(3):
        oval((s*(.073+.012*sin(j*5)),.225-.013*j,.146+.019*j),(.004,.004,.005),slate,'lower_f'+('r' if s>0 else 'l'),6,4)
for n,(x,pts) in legs.items():
    a,bn,c,paw=[m+n for m in ['upper_','lower_','ankle_','paw_']]
    front=n[0]=='f'
    y0,z0=pts[0]; y1,z1=pts[1]; y2,z2=pts[2]; y3,z3=pts[3]
    def legpaint(X,Y,Z):
        if not front:
            sock=clamp((.222+(Y+.22)*.52+.005*sin(Y*86)-Z)*120)
            # Carry the flank markings across the top of the moving haunch.
            return mix(coat(X,Y,Z) if Y>-.158 else ink,cream,sock)
        dots=sum(exp(-((Z-h)/.008)**2-((Y-u)/.016)**2) for h,u in [(.156,.197),(.185,.199),(.186,.18),(.133,.211),(.2,.178),(.125,.201),(.235,.165),(.222,.196),(.168,.186),(.108,.214),(.145,.19)])
        return mix(cream,slate,dots*.89)
    tube([(x,y,z,r,q,w) for y,z,r,q,w in [
    (y0,z0+.046,.014,.019,a),(y0,z0-.02,.050,.073 if front else .100,a),((y0+y1)/2,.325,.051,.066 if front else .092,a),(y1,z1,.034,.040 if front else .056,{a:.45,bn:.55}),((y1+y2)/2,(z1+z2)/2,.025 if front else .028,.027 if front else .041,bn),(y2,z2,.021,.026,{bn:.45,c:.55}),((y2+y3)/2,(z2+z3)/2,.0175,.020,c),(y3,z3,.0175,.019,c),(y3,.023,.012,.015,paw)]],legpaint,12,4,True)
    oval((x,y3+.013,.024),(.028,.040,.024),cream,paw)
    for j in [-1,0,1]:
        oval((x+j*.0145,y3+.039-.005*abs(j),.015),(.0122,.020,.015),cream,paw,8,6)
tube([(0,y,z,r,q,w) for y,z,r,q,w in [(-.268,.46,.022,.022,'tail'),(-.308,.404,.034,.038,'tail'),(-.344,.339,.041,.045,'tail'),(-.374,.262,.052,.058,'tail1'),(-.408,.193,.056,.060,'tail2'),(-.452,.143,.046,.050,'tail2'),(-.506,.122,.027,.032,'tail3'),(-.552,.131,.002,.003,'tail3')]],lambda x,y,z:mix(ink,cream,clamp((-.418-y+sin(87*z)*.006)*110)),16,4,True)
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
        lock((s*.058,y,z),(s*(.087+.004*sin(i)),y-.033,z-.044+rng.uniform(-.01,.01)),.021,ink,'head')
    for i in range(6):
        y=.216+.019*i
        z=.493-.018*i
        lock((s*.074,y,z),(s*(.121+.006*sin(i)),y-.034,z-.068+rng.uniform(-.016,.016)),.029,cream,'chest' if i<3 else 'neck')
    for i in range(6):
        y=.231+.016*i
        z=.52-.022*i
        lock((s*.060,y,z),(s*.112,y-.035,z-.060+rng.uniform(-.01,.01)),.026,cream,'neck')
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
