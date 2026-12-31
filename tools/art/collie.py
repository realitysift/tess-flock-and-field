"""The working dogs, sculpted from scratch.

    python3 tools/art/collie.py

Muscle and bone are blended solid shapes, not tubes. A skin is wrapped round
them, painted, then covered in tapered locks of hair. The rig and clips in
tess.glb are used as they are. Writes assets/dogs.bank. Needs numpy, scipy
and scikit-image. x is the dog's right, y forward, z up, in metres.
"""
import json,pathlib,struct,sys,zlib
import numpy as np
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes
A=lambda *v:np.array(v,float)
def clamp(t):return np.clip(t,0,1)
def step(a,b,t):
    t=clamp((t-a)/(b-a));return t*t*(3-2*t)
def lerp(a,b,t):return a+(b-a)*t
def mixc(a,b,t):return np.asarray(a)*(1-t[:,None])+np.asarray(b)*t[:,None]
def ell(P,c,r):
    q=(P-A(*c))/A(*r);k=np.linalg.norm(q,axis=1);g=np.linalg.norm(q/A(*r),axis=1)
    return k*(k-1)/np.maximum(g,1e-6)
def cone(P,a,b,ra,rb,flat=1.):
    a,b=A(*a),A(*b);d=b-a;t=clamp(((P-a)@d)/(d@d));q=P-a-t[:,None]*d
    q=q*A(1/flat,1,1)
    return (np.linalg.norm(q,axis=1)-(ra+(rb-ra)*t))*min(1,flat)
def smin(a,b,k):
    h=np.maximum(k-np.abs(a-b),0)/k;return np.minimum(a,b)-h*h*k*.25
def smax(a,b,k):return -smin(-a,-b,k)
def mir(P):
    Q=P.copy();Q[:,0]=np.abs(Q[:,0]);return Q
def tab(y,rows,j):
    r=np.array(rows,float);return np.interp(y,r[:,0],r[:,j])

DROP=.19
MO,MR=(0,.527,.501),(.0250,.070,.0130)
OPEN=(.0106,.0078)
LEGS={}
for s,side in ((-1,'l'),(1,'r')):
    LEGS['f'+side]=(s*.074,[(.225,.438),(.159,.267),(.218,.089),(.229,.035)])
    LEGS['b'+side]=(s*.078,[(-.212,.43),(-.132,.285),(-.267,.145),(-.238,.035)])
TAIL=[(-.273,.435),(-.343,.335),(-.379,.221),(-.437,.118),(-.472,.086)]
EYE=A(.0345,.4600,.5800);EYE_R=.0112
LOOK=A(.46,.87,.10);LOOK/=np.linalg.norm(LOOK)

class Dog:
    """What makes one dog different from the next."""
    muzzle=1.0   # length of the nose
    skull=1.0    # breadth of the head
    fluff=1.0    # length of the coat
    chest=1.0
    leg=1.0      # thickness of bone
    ears=((1,.0),(1,.0)) # left, right: upright 1 .. folded 0
    ink=A(.020,.019,.024);pale=A(.80,.75,.67);tan=A(.36,.15,.045);iris=0
    seed=7
    def nosey(s,y):  # stretch or shorten the muzzle in front of the eyes
        return np.where(y>.468,.468+(y-.468)/s.muzzle,y)
    def head(s,P):
        Q=mir(P);Q[:,1]=s.nosey(Q[:,1]);X=Q.copy();X[:,0]/=s.skull
        d=ell(X,(0,.402,.588),(.057,.070,.043))                    # flat, broad skull
        d=smin(d,ell(X,(0,.350,.572),(.054,.060,.052)),.04)
        d=smin(d,ell(X,(.036,.410,.553),(.030,.046,.032)),.034)    # cheekbone
        d=smin(d,ell(X,(.032,.385,.530),(.030,.046,.036)),.034)    # jaw muscle
        d=smin(d,cone(Q,(0,.375,.503),(0,.470,.497),.040,.0235),.030)
        # A tapering wedge: deep and wide where it leaves the face, soft at the
        # end, rounder on top than underneath.
        rows=[(.425,.0400,.604,.500),(.452,.0375,.592,.497),(.478,.0345,.5785,.4965),(.505,.0315,.5695,.4975),(.535,.0290,.5630,.4995),(.562,.0268,.5590,.5025),(.582,.0232,.5550,.5080),(.594,.0160,.5480,.5180)]
        y=Q[:,1];w,t,b=[tab(y,rows,i) for i in (1,2,3)]
        m=b+(t-b)*.42;zz=np.where(Q[:,2]>m,(Q[:,2]-m)/(t-m),(Q[:,2]-m)/(m-b))
        w=w*(1-.34*step(.0,1.,zz))
        q=(np.abs(Q[:,0]/w)**2.25+np.abs(zz)**2.25)**(1/2.25)
        h=np.where(Q[:,2]>m,t-m,m-b)
        muz=np.maximum((q-1)*np.minimum(w,h)*.92,np.maximum(y-.592,.43-y))
        d=smin(d,muz,.028)
        d=smin(d,ell(Q,(.0285,.450,.6010),(.0165,.018,.0080)),.016) # brow
        d=smax(d,-ell(Q,(0,.440,.6400),(.010,.050,.022)),.030)      # furrow
        d=smax(d,-ell(Q,(.040,.474,.574),(.014,.018,.012)),.020)    # under the eye
        d=smin(d,ell(Q,(.0205,.556,.5170),(.0145,.030,.0135)),.014) # lip pad
        # Eyelids close round the ball and leave a small almond.
        e=Q-EYE;r=np.linalg.norm(e,axis=1)
        d=smin(d,r-(EYE_R+.0026),.012)
        side=np.cross(A(0,0,1),LOOK);side/=np.linalg.norm(side);up=np.cross(LOOK,side)
        u=e@side;v=e@up;f=e@LOOK
        v=v+.03*u+.0004                       # outer corner sits a touch higher
        al=np.sqrt((u/OPEN[0])**2+(v/np.where(v>0,OPEN[1]*.86,OPEN[1]*.95))**2)
        d=smax(d,-np.maximum((al-1)*OPEN[1],-f+.002),.0025)
        d=smax(d,-ell(Q,MO,MR),.006)
        return d
    def jaw(s,P):
        Q=mir(P);Q[:,1]=s.nosey(Q[:,1]);y=Q[:,1]
        z=Q[:,2]+DROP*np.maximum(y-.44,0)
        w=np.interp(y,[.40,.45,.50,.54,.562,.576],[.028,.0285,.0245,.0190,.0145,.004])
        h=np.interp(y,[.40,.44,.48,.55,.576],[.012,.0150,.0140,.0115,.0080])
        q=(np.abs(Q[:,0]/w)**2.2+np.abs((z-(.5135-h))/h)**2.2)**(1/2.2)
        d=np.maximum((q-1)*np.minimum(w,h),np.maximum(y-.576,.43-y))
        return smax(d,-ell(np.stack([Q[:,0],y,z],1),(0,.515,.5160),(.0205,.062,.0095)),.004)
    def body(s,P):
        Q=mir(P);c=s.chest
        d=ell(Q,(0,.090,.388),(.083*c,.200,.122*c))
        d=smin(d,ell(Q,(0,.215,.405),(.070*c,.092,.108*c)),.06)
        d=smin(d,ell(Q,(0,-.10,.408),(.070*c,.180,.084)),.07)
        d=smin(d,ell(Q,(0,-.235,.402),(.076,.090,.088)),.06)
        d=smin(d,ell(Q,(.02,.150,.475),(.030,.095,.035)),.05)
        d=smin(d,cone(Q,(0,.205,.462),(0,.345,.556),.082*c,.060,.92),.06)
        d=smin(d,ell(Q,(.060,.200,.390),(.036,.060,.090)),.045)      # shoulder
        d=smin(d,ell(Q,(.060,-.205,.365),(.044,.078,.105)),.045)     # thigh
        g=s.leg
        f=[A(.071,.195,.36),A(.072,.158,.268),A(.0735,.212,.092),A(.074,.228,.034)]
        d=smin(d,cone(Q,f[0],f[1],.040,.0295*g,.8),.03)
        l=smin(cone(Q,f[1],f[2],.0265*g,.0172*g,.86),cone(Q,f[2],f[3],.0180*g,.0165*g),.012)
        h=[A(.070,-.190,.34),A(.078,-.135,.280),A(.078,-.262,.142),A(.078,-.240,.034)]
        d=smin(d,cone(Q,h[0],h[1],.060,.040*g,.8),.04)
        l=np.minimum(l,smin(cone(Q,h[1],h[2],.036*g,.0165*g,.82),cone(Q,h[2],h[3],.0170*g,.0165*g),.012))
        d=smin(d,l,.018)
        for x,y in ((.074,.229),(.078,-.238)):
            p=ell(Q,(x,y+.016,.021),(.0255*g,.036,.021))
            for j in (-1.5,-.5,.5,1.5):
                p=smin(p,ell(Q,(x+j*.0122*g,y+.046-.0045*abs(j),.0145),(.0082*g,.0165,.0142)),.0065)
            d=smin(d,p,.012)
        t=1e9*np.ones(len(P));R=[.026,.024,.021,.017,.006]
        for i in range(4):t=np.minimum(t,cone(Q,(0,*TAIL[i]),(0,*TAIL[i+1]),R[i],R[i+1]))
        d=smin(d,t,.03)
        return smax(d,-(P[:,2]-.0005),.003)
    def ear(s,side):
        """A cupped triangle. Rows run from the base to the tip."""
        up=s.ears[0 if side<0 else 1][0];n,m=17,13
        t=np.linspace(0,1,n);G=[]
        # The pricked part, then the tip tumbles forward from the fold.
        fold=lerp(.50,1.,up);bend=np.radians(lerp(150,0,up))*step(fold-.10,min(1.,fold+.35),t)
        lean=np.radians(34+16*(1-up));L=.079
        cx=np.zeros(n);cz=np.zeros(n);cy=np.zeros(n);p=A(.041*s.skull,.392,.612)
        for i in range(n):
            if i:
                a=lean+bend[i]*.62
                p=p+L/(n-1)*A(np.sin(a),.62*np.sin(bend[i])-.10,np.cos(a))
            cx[i],cy[i],cz[i]=p
        half=.0300*np.maximum(1-t**1.55,0)**.80+.0012
        a=np.linspace(-1,1,m)
        for i in range(n):
            w=half[i];cup=.62*(1-.55*t[i])
            tilt=lean*.80
            X=cx[i]+w*a*np.cos(tilt);Z=cz[i]-w*a*np.sin(tilt)
            Y=cy[i]+cup*w*a*a-.006*(1-t[i])
            G.append(np.stack([side*X,Y,Z],1))
        return np.array(G)
    # Markings: 0 dark .. 1 white. Then tan points and ticking.
    def white(s,P):raise NotImplementedError
    def tint(s,P,w):return np.zeros(len(P))
    def length(s,P,part):
        """How long the hair is, in metres, and how much it stands up."""
        x,y,z=np.abs(P[:,0]),P[:,1],P[:,2];f=s.fluff
        if part=='ear':return np.full(len(P),.014*f),np.full(len(P),.25)
        L=.030+.012*step(.10,-.1,y)*0
        L=np.full(len(P),.034)
        ruff=step(.08,.20,y)*step(.27,.36,z)
        L=lerp(L,.066,ruff)
        L=lerp(L,.075,ruff*step(.03,.0,x)*step(.47,.40,z))
        belly=step(.33,.28,z)*step(.18,.10,y)*step(-.20,-.10,y)
        L=lerp(L,.050,belly)
        breech=step(-.215,-.275,y)*step(.17,.24,z)
        L=lerp(L,.072,breech)
        tail=step(-.285,-.33,y);L=lerp(L,.100,tail*step(.50,.40,z))
        low=step(.27,.19,z)*(1-tail)
        L=lerp(L,.0135,low*step(.035,.06,z))
        L=np.where(z<.035,np.minimum(L,.006),L)
        fore=step(.29,.22,z)*step(.09,.13,z)*step(.0,.05,y)*step(.185,.155,y)
        L=np.maximum(L,.046*fore)
        hd=step(.315,.375,y)*np.maximum(step(.49,.52,z),step(.425,.45,y))
        face=step(.355,.475,y)
        L=lerp(L,lerp(.032,.0062,face),hd)
        cheek=step(.030,.055,x)*step(.44,.385,y)*step(.33,.36,y)*step(.60,.565,z)
        L=lerp(L,.070,cheek*hd)
        side_=step(.045,.075,x)*step(.40,.34,y)*step(.24,.30,y)*step(.44,.50,z);L=lerp(L,.080,side_*(1-face))
        L=np.where(part=='jaw',.007,L)
        L*=lerp(1.,f,step(.010,.030,L))
        lift=.20+.26*ruff+.18*tail+.10*breech
        return L,lift*np.ones(len(P))
def flow(P,N,part):
    """Which way the coat is combed."""
    x,y,z=P[:,0],P[:,1],P[:,2];D=np.zeros_like(P);s=np.sign(x)
    D[:]=(0,-1,-.45)
    ruff=step(.10,.22,y)*step(.30,.36,z)
    D=D*(1-ruff[:,None])+np.stack([s*.55,np.full(len(P),-.55),np.full(len(P),-1.)],1)*ruff[:,None]
    front=ruff*step(.03,.6,N[:,1])
    D=D*(1-front[:,None])+np.stack([s*.10,0*y+.05,0*y-1.],1)*front[:,None]
    leg=step(.27,.20,z);D=D*(1-leg[:,None])+np.stack([0*y,0*y-.5,0*y-1.],1)*leg[:,None]
    br=step(-.21,-.27,y)*step(.16,.22,z);D=D*(1-br[:,None])+np.stack([0*y,0*y-.35,0*y-1.],1)*br[:,None]
    tl=step(-.29,-.33,y)
    seg=np.argmin([np.hypot(y-(a[0]+b[0])/2,z-(a[1]+b[1])/2) for a,b in zip(TAIL,TAIL[1:])],0)
    dirs=np.array([(0,b[0]-a[0],b[1]-a[1]) for a,b in zip(TAIL,TAIL[1:])]);dirs/=np.linalg.norm(dirs,axis=1)[:,None]
    td=dirs[seg]+np.array([0,-.10,-.25]);D=D*(1-tl[:,None])+td*tl[:,None]
    hd=step(.33,.37,y)*np.maximum(step(.49,.52,z),step(.425,.45,y))
    back=np.stack([s*.35*step(.52,.42,y)+s*.10,0*y-1.,.30*step(.50,.44,y)*step(.58,.61,z)-.35*step(.60,.55,z)],1)
    D=D*(1-hd[:,None])+back*hd[:,None]
    ck=step(.030,.055,np.abs(x))*step(.44,.385,y)*step(.33,.36,y)*step(.60,.565,z)
    D=D*(1-ck[:,None])+np.stack([s*.95,0*y-.60,0*y-.75],1)*ck[:,None]
    D-=N*np.sum(D*N,1)[:,None]
    return D/np.maximum(np.linalg.norm(D,axis=1),1e-6)[:,None]

def wrap(f,lo,hi,h,relax=6):
    lo,hi=A(*lo),A(*hi);n=np.ceil((hi-lo)/h).astype(int)+1
    ax=[lo[i]+h*np.arange(n[i]) for i in range(3)]
    G=np.stack(np.meshgrid(*ax,indexing='ij'),-1).reshape(-1,3)
    V,F,_,_=marching_cubes(f(G).reshape(n),0);V=lo+V*h
    def grad(p,e=.0008):
        g=np.stack([f(p+A(*(e*(i==j) for i in range(3))))-f(p-A(*(e*(i==j) for i in range(3)))) for j in range(3)],1)/(2*e)
        return g
    # Even the triangles out along the surface, then snap back on to it.
    E=np.unique(np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),1),axis=0)
    deg=np.bincount(E.ravel(),minlength=len(V))[:,None]
    for k in range(relax+2):
        if k<relax:
            S=np.zeros_like(V);np.add.at(S,E[:,0],V[E[:,1]]);np.add.at(S,E[:,1],V[E[:,0]])
            V=V+.5*(S/deg-V)
        g=grad(V);m=np.sum(g*g,1);V=V-np.clip(f(V)/np.maximum(m,.05),-h*.6,h*.6)[:,None]*g
    # Weld slivers.
    N=grad(V);N/=np.maximum(np.linalg.norm(N,axis=1),1e-9)[:,None]
    c=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]])
    if np.sum(np.sum(c*(N[F].mean(1)),1))<0:F=F[:,::-1]
    return V,N,F
def ball(c,r,n=14,m=10):
    V=[];F=[]
    for i in range(m+1):
        a=np.pi*i/m
        for j in range(n):
            b=2*np.pi*j/n;V.append((np.sin(a)*np.cos(b),np.sin(a)*np.sin(b),np.cos(a)))
    for i in range(m):
        for j in range(n):
            p,q=i*n+j,i*n+(j+1)%n;F+=[(p,p+n,q+n),(p,q+n,q)]
    V=np.array(V);r=np.ones(3)*r;N=V/r;N/=np.linalg.norm(N,axis=1)[:,None]
    return V*r+A(*c),N,np.array(F)

JOINTS="root spine chest neck head muzzle jaw ear_l ear_r tail tail1 tail2 tail3 upper_fl lower_fl ankle_fl paw_fl upper_bl lower_bl ankle_bl paw_bl upper_fr lower_fr ankle_fr paw_fr upper_br lower_br ankle_br paw_br".split()
def bones():
    B=[('spine',(0,-.24,.40),(0,.13,.40),.112),('chest',(0,.13,.40),(0,.23,.44),.110),('neck',(0,.225,.465),(0,.325,.545),.085),('head',(0,.355,.572),(0,.50,.555),.075)]
    R=[.030,.028,.024,.020]
    for i in range(4):B.append(('tail'+(str(i) if i else ''),(0,*TAIL[i]),(0,*TAIL[i+1]),R[i]))
    for n,(x,p) in LEGS.items():
        fr=n[0]=='f';r=[.050,.028,.019,.022] if fr else [.075,.034,.019,.022]
        for i,k in enumerate(('upper_','lower_','ankle_')):B.append((k+n,(x,*p[i]),(x,*p[i+1]),r[i]))
        B.append(('paw_'+n,(x,p[3][0]+.01,.022),(x,p[3][0]+.055,.016),r[3]))
    return B
def weights(P,part):
    n=len(P);W=np.zeros((n,len(JOINTS)))
    if part in ('jaw','muzzle','ear_l','ear_r','head'):W[:,JOINTS.index(part)]=1
    else:
        BB=bones();D=np.zeros((n,len(BB)))
        for i,(name,a,b,r) in enumerate(BB):
            D[:,i]=np.maximum(cone(P,a,b,0,0)/r,0)
            if '_' in name:
                wrong=(P[:,0]*(-1 if name[-1]=='l' else 1))<-.004
                D[:,i]+=np.where(wrong,9,0)
                if name.startswith('upper'):D[:,i]+=.35+2.5*step(.055,.025,np.abs(P[:,0]))+1.2*step(.38,.46,P[:,2])
        m=D.min(1,keepdims=True);w=np.exp(-((D-m)/.17));w[w<.02]=0
        for i,(name,*_) in enumerate(BB):W[:,JOINTS.index(name)]+=w[:,i]
    order=np.argsort(-W,1)[:,:4];w=np.take_along_axis(W,order,1);w/=w.sum(1,keepdims=True)
    return order,w
def coil(P,f):return np.sin(P[:,0]*f+P[:,2]*f*.7+1.3)*np.sin(P[:,1]*f*.9-P[:,2]*f*.5)

def shade(dog,P,N):
    a=np.ones(len(P))
    for h,k in ((.010,.40),(.030,.45),(.070,.40)):
        Q=P+N*h;d=np.minimum(dog.head(Q),dog.body(Q));a*=1-k*clamp(1-d/(h*.95))
    return .30+.70*a
def build(dog,locks=9000):
    parts=[]  # V,N,F,C,joint weights,kind
    MOUTH=A(.13,.025,.028);SKIN=A(.030,.024,.027)
    def coat(P):
        w=dog.white(P);t=dog.tint(P,w)
        base=dog.dark(P);c=mixc(base,dog.tan,t);return mixc(c,dog.pale,w)
    def add(V,N,F,C,part,kind):
        C=np.broadcast_to(C,V.shape).copy()
        if kind==0:C=C*shade(dog,V,N)[:,None]
        j,w=weights(V,part);parts.append((V,N,F,C,j,w,np.full(len(V),kind)))
    furry=[];tufts=[]
    V,N,F=wrap(dog.body,(-.16,-.52,-.02),(.16,.40,.62),.0112)
    # Hide the neck stump inside the skull.
    C=coat(V);pads=(V[:,2]<.006)&(N[:,2]<-.5);C[pads]=SKIN
    add(V,N,F,C,'body',0);furry.append((V,N,F,C,'body'))
    V,N,F=wrap(dog.head,(-.115,.27,.47),(.115,.27+.36,.67),.0056)
    C=coat(V);e=np.linalg.norm(mir(V)-EYE,axis=1);rim=step(EYE_R+.0060,EYE_R+.0030,e)
    C=mixc(C,SKIN*.5,rim)
    Q=mir(V);Q[:,1]=dog.nosey(Q[:,1])
    inside=(N[:,2]<-.1)&(Q[:,2]<.523)&(Q[:,1]>.425)&(ell(Q,MO,MR)<.0022)
    lip=step(.0088,.0050,ell(Q,MO,MR))*(Q[:,1]>.425)
    C=mixc(C,SKIN*.7,lip);C[inside]=MOUTH
    add(V,N,F,C,'head',0);furry.append((V,N,F,C,'head'))
    V,N,F=wrap(dog.jaw,(-.04,.39,.44),(.04,.63,.535),.0048)
    C=coat(V);Q=mir(V);z=Q[:,2]+DROP*np.maximum(dog.nosey(Q[:,1])-.44,0)
    C=mixc(C,SKIN*.7,step(.5045,.5090,z));C[(N[:,2]>.35)&(z>.503)]=MOUTH
    add(V,N,F,C,'jaw',0);furry.append((V,N,F,C,'jaw'))
    st=lambda y:.468+(y-.468)*dog.muzzle
    # Tongue, teeth, nose, eyes.
    V,N,F=ball((0,0,0),1,14,10);T=V.copy();u=(V[:,1]+1)/2
    T[:,0]=V[:,0]*.0175*(.8+.35*u);T[:,1]=st(.505+V[:,1]*.062);T[:,2]=.5010-DROP*(.500+V[:,1]*.060-.44)+V[:,2]*.0042+.0035*np.abs(V[:,0])**2+.002-.007*step(.8,1.,u)
    add(T,N,F,mixc(A(.62,.20,.20),A(.40,.09,.10),np.exp(-(V[:,0]/.16)**2)),'jaw',0)
    for s in (-1,1):
        for y,x,z,r in ((.550,.0165,.5035,.0055),(.563,.0098,.5050,.0032),(.567,.0035,.5050,.0030)):
            V,N,F=ball((s*x,st(y),z-DROP*(y-.44)+.0065),(.0024,.0026,r),6,5);add(V,N,F,A(.80,.77,.68),'jaw',0)
            V,N,F=ball((s*.0175,st(.560),.5080),(.0024,.0026,.0072),6,5);add(V,N,F,A(.80,.77,.68),'head',0)
    def nose(P):
        Q=mir(P);Q[:,1]=st(0)*0+dog.nosey(Q[:,1])
        d=ell(Q,(0,.586,.5480),(.0165,.0115,.0125));d=smin(d,ell(Q,(.0080,.5900,.5425),(.0102,.0092,.0105)),.006)
        d=smin(d,ell(Q,(0,.5895,.5360),(.0050,.0060,.0085)),.006)
        d=smax(d,-ell(Q,(.0088,.5995,.5425),(.0044,.0066,.0042)),.003)
        return smax(d,-ell(Q,(0,.6010,.537),(.0011,.004,.014)),.002)
    V,N,F=wrap(nose,(-.03,.55,.515),(.03,.63,.58),.0034,3);add(V,N,F,A(.013,.012,.015),'head',1)
    for s in (-1,1):
        V,N,F=ball((s*EYE[0],EYE[1],EYE[2]),EYE_R,22,16);add(V,N,F,A(.02,.01,.01),'head',2)
        G=dog.ear(s);n,m=G.shape[:2];V=G.reshape(-1,3);F=[]
        for i in range(n-1):
            for j in range(m-1):
                p=i*m+j;F+=[(p,p+m,p+m+1),(p,p+m+1,p+1)]
        F=np.array(F);c=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]);N=np.zeros_like(V)
        for k in range(3):np.add.at(N,F[:,k],c)
        N/=np.maximum(np.linalg.norm(N,axis=1),1e-9)[:,None]
        if np.sum(N[:,1])>0:N=-N;F=F[:,::-1]   # outside looks back
        t=np.repeat(np.arange(n)/(n-1),m);a=np.tile(np.abs(np.linspace(-1,1,m)),n)
        name='ear_'+('r' if s>0 else 'l')
        C=dog.earcoat(V,t,a,s);add(V+N*.0012,N,F,C,name,0);furry.append((V,N,F,C,name))
        inC=mixc(A(.075,.043,.040),C,np.maximum(step(.25,.85,a),np.maximum(step(.45,.9,t),step(.22,.02,t))))
        add(V-N*.0012,-N,F[:,::-1],inC,name,0)
        ins=(t<.62)&(a<.75);k=np.flatnonzero(ins)
        tufts.append((V[k],-N[k],C[k],name,s))
    # Locks. Random order, so the first part of the list is a lighter coat.
    rng=np.random.default_rng(dog.seed);L=[]
    PP,NN,CC,LL,UU,JJ,WW,KK=[[] for _ in range(8)]
    share={'body':.56,'head':.345,'jaw':.017,'ear_l':.039,'ear_r':.039}
    for V,N,F,C,part in furry:
        tri=V[F];area=.5*np.linalg.norm(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]),axis=1)
        mid=tri.mean(1);dens=np.ones(len(F))
        if part=='body':
            dens=1.*np.ones(len(F));dens*=lerp(1.,1.05,step(.24,.17,mid[:,2])*(mid[:,1]>-.30))*lerp(.5,1.,step(.02,.04,mid[:,2]))
            dens*=lerp(1.,1.7,step(-.29,-.33,mid[:,1]));dens*=lerp(1.,1.35,step(.10,.2,mid[:,1])*step(.30,.36,mid[:,2]))
            dens*=(dog.head(mid)>-.012)
        if part=='head':
            dens*=lerp(1.,2.1,step(.42,.47,mid[:,1]))
            e=np.linalg.norm(mir(mid)-EYE,axis=1);dens*=e>EYE_R+.0052
            q=mir(mid);q[:,1]=dog.nosey(q[:,1])
            dens*=ell(q,(0,.589,.545),(.022,.015,.0185))>.001;dens*=ell(q,MO,MR)>.0060
            dens*=dog.body(mid)>-.010
        if part=='jaw':dens*=N[F].mean(1)[:,2]<-.1
        pr=area*dens;n=int(locks*share[part]);k=rng.choice(len(F),n,p=pr/pr.sum())
        a,b=rng.random(n),rng.random(n);fl=a+b>1;a[fl],b[fl]=1-a[fl],1-b[fl];bc=np.stack([1-a-b,a,b],1)[:,:,None]
        P=(tri[k]*bc).sum(1);Nn=(N[F[k]]*bc).sum(1);Nn/=np.linalg.norm(Nn,axis=1)[:,None]
        if part.startswith('ear'):
            s=1 if part[-1]=='r' else -1;c=(C[F[k]]*bc).sum(1);edge=np.abs(bc[:,0,0]*0)
            len_=.012+.020*step(.66,.62,P[:,2]);len_*=lerp(1,dog.fluff,.7);lift=np.full(n,.22)
            D=np.stack([np.full(n,s*.55),np.full(n,-.45),np.full(n,.35)],1);D-=Nn*np.sum(D*Nn,1)[:,None];D/=np.linalg.norm(D,axis=1)[:,None]
        else:
            c=coat(P);len_,lift=dog.length(P,part);D=flow(P,Nn,part)
        PP.append(P);NN.append(Nn);CC.append(c);LL.append(np.stack([len_,lift],1));UU.append(D);j,w=weights(P,part);JJ.append(j);WW.append(w)
    for V,N,C,part,s in tufts:
        k=rng.integers(0,len(V),int(locks*.012));Nn=N[k];P=V[k]+rng.normal(0,.0015,(len(k),3))+Nn*.0036;n=len(k)
        D=np.stack([np.full(n,s*.45),np.full(n,.25),np.full(n,.55)],1);D-=Nn*np.sum(D*Nn,1)[:,None];D/=np.linalg.norm(D,axis=1)[:,None]
        PP.append(P);NN.append(Nn);CC.append(C[k]*.8+A(.035,.03,.03));LL.append(np.stack([np.full(n,.024),np.full(n,.30)],1));UU.append(D);j,w=weights(P,part);JJ.append(j);WW.append(w)
    P,N,C,LN,D,J,W=[np.concatenate(q) for q in (PP,NN,CC,LL,UU,JJ,WW)]
    n=len(P);o=rng.permutation(n);P,N,C,LN,D,J,W=[q[o] for q in (P,N,C,LN,D,J,W)]
    C=C*shade(dog,P,N)[:,None]
    len_=LN[:,0]*rng.uniform(.72,1.22,n);lift=LN[:,1]*rng.uniform(.6,1.4,n)
    side=np.cross(N,D);D=D+side*rng.normal(0,.13,n)[:,None]
    d0=D+N*lift[:,None];d0/=np.linalg.norm(d0,axis=1)[:,None]
    long=step(.02,.05,len_)[:,None]
    d1=D+A(0,0,-.55)*long+N*(lift*.15)[:,None]+side*(rng.normal(0,.16,n))[:,None];d1/=np.linalg.norm(d1,axis=1)[:,None]
    root=P-N*np.where(np.isin(J[:,0],[2,3]),-.0016,.0015)[:,None];m=root+d0*len_[:,None]*.5;tip=m+d1*len_[:,None]*.55
    # Hair gathers into wisps.
    k=max(1,n//11);T=cKDTree(P[:k]);_,near=T.query(P)
    same=np.linalg.norm(P-P[near],axis=1)<np.maximum(len_*.55,.006)
    pull=(.62*same*step(.012,.035,len_))[:,None]
    tip=tip+pull*(tip[near]-tip);m=m+pull*.35*(m[near]-m)
    floor=.004;m[:,2]=np.maximum(m[:,2],floor);tip[:,2]=np.maximum(tip[:,2],floor)
    width=np.clip(len_*.062,.0008,.0032)*rng.uniform(.75,1.25,n)
    tone=(rng.normal(0,1,n)*.55+rng.normal(0,1,k)[near]*.65)
    # Whiskers, kept to the very end of the list so only close-ups draw them.
    w=26;sg=np.where(np.arange(w)%2,1.,-1.);q=rng.random((w,3))
    r=np.stack([sg*(.0235+.004*q[:,0]),st(.530+.036*q[:,1]),.519+.018*q[:,2]],1);l=.045+.035*q[:,0]
    dr=np.stack([sg*1.,-.55-.5*q[:,1],.25-.8*q[:,2]],1);dr/=np.linalg.norm(dr,axis=1)[:,None]
    root[-w:]=r;m[-w:]=r+dr*l[:,None]*.5;tip[-w:]=m[-w:]+(dr+A(0,-.12,-.22))*l[:,None]*.5
    width[-w:]=.00028;tone[-w:]=0;C[-w:]=A(.80,.78,.74);J[-w:]=0;J[-w:,0]=JOINTS.index('head');W[-w:]=0;W[-w:,0]=1
    return parts,dict(root=root,mid=m,tip=tip,N=N,C=C,J=J,W=W,width=width,tone=tone,len=len_)
