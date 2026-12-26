from collie import *
def edge(d,w=.004):return clamp(d/w+.5)
def wob(P,a=.004):return a*(np.sin(P[:,1]*95+P[:,2]*60)+.6*np.sin(P[:,2]*140-P[:,1]*50+P[:,0]*80))/1.6
def segd(y,z,pts):
    best=np.full(len(y),-1.)
    for a,c in zip(pts,pts[1:]):
        dy,dz=c[0]-a[0],c[1]-a[1];t=clamp(((y-a[0])*dy+(z-a[1])*dz)/(dy*dy+dz*dz))
        best=np.maximum(best,a[2]+(c[2]-a[2])*t-np.hypot(y-a[0]-t*dy,z-a[1]-t*dz))
    return best
CROOK=[(-.026,.268,.030),(-.066,.322,.021),(-.103,.366,.0155),(-.128,.404,.0155),(-.134,.446,.016),(-.112,.474,.018),(-.072,.476,.023),(-.046,.459,.017)]
STRIPE=[(-.028,.262,.032),(-.082,.330,.020),(-.110,.384,.014),(-.118,.432,.007)]
FINGER=[(-.004,.262,.018),(-.022,.312,.013),(-.030,.348,.003)]
def is_head(P):return (P[:,1]>.335)&(P[:,2]>.50-.10*(P[:,1]-.335)/.25)&~((P[:,1]<.40)&(P[:,2]<.515))
class Tess(Dog):
    # The runt of her litter: slight, fine boned and long in the nose.
    muzzle=1.07;skull=.95;fluff=.72;chest=.93;leg=.90;ears=((1,0),(.42,0));seed=11
    def dark(s,P):return np.broadcast_to(s.ink,P.shape).copy()
    def white(s,P):
        x,y,z=P.T;w=wob(P)
        saddle=edge(y-.108-.36*(z-.25)+w);belly=edge(.254+.082*clamp((.06-y)*7)-.105*clamp((-.055-y)*14)-z+w)
        body=np.maximum(saddle,belly)
        body=np.maximum(body,np.where(x>.018,np.maximum(edge(segd(y,z,CROOK)+w*.4),edge(segd(y,z,FINGER)+w*.4)),0))
        body=np.maximum(body,np.where(x<-.018,edge(segd(y,z,STRIPE)+w*.4),0))
        sock=edge(.222+(y+.22)*.52-z+w);body=np.where((z<.27)&(y<-.12)&(y>-.33)&(np.abs(x)>.03),sock,body)
        body=np.where((z<.27)&(y>.10),1,body)
        body=np.where(y<-.30,edge(-.405-y+w*1.5),body)
        # Face: broad blaze, white crown, black over eyes and cheeks.
        X=np.abs(x);yy=s.nosey(y)
        blaze=.0135+.40*clamp(.452-yy)*.62+.004*np.sin(z*120)
        front=.4785-.95*clamp(.572-z)+w*.5
        patch=np.minimum(np.minimum(edge(X-blaze),edge(front-yy)),np.minimum(edge(z-(.500+.10*clamp(yy-.385))+w*.6),edge(yy-(.335-.30*clamp(X-.05))+w)))
        return np.where(is_head(P),1-patch,body)
    def earcoat(s,V,t,a,side):
        w=edge(t-(.93 if side<0 else .90)+.03*np.sin(a*9),.08)
        return mixc(np.broadcast_to(s.ink,V.shape),s.pale,w*.9)
class Collie(Dog):
    # A full grown border collie in a proper coat.
    muzzle=.88;skull=1.06;fluff=1.12;chest=1.06;leg=1.14;ears=((1,0),(.72,0))
    collar=.030;blaze=.0085;crown=.002;sock=.30;hind=.10
    def dark(s,P):return np.broadcast_to(s.ink,P.shape).copy()
    def white(s,P):
        x,y,z=P.T;w=wob(P,.005);X=np.abs(x)
        # Bib and collar, then belly, socks and tail tip.
        bib=edge(y-(.200+.9*clamp(z-.36)*.35)+w-.5*clamp(X-.055),.006)
        lean=y-.20-.55*(z-.40)
        ring=edge(s.collar-np.abs(lean-.030)+w,.006)*(z>.36)
        body=np.maximum(bib*edge(.455-z+w,.01),ring)
        body=np.maximum(body,edge(.262+.05*clamp((.04-y)*6)-.12*clamp((-.06-y)*12)-z+w,.006))
        leg=(X>.03)&(z<.30)
        body=np.where(leg&(y>.10),edge(s.sock-z+w,.006),body)
        body=np.where(leg&(y<-.12)&(y>-.33),edge(s.hind-z+w,.006),body)
        body=np.where(y<-.30,edge(-.432-y+w*1.5,.01),body)
        yy=s.nosey(y);up=step(.47,.40,yy)
        half=lerp(s.blaze,s.crown,up)+.046*step(.455,.530,yy+.35*clamp(.56-z))**1.2
        muz=edge(yy-.492+.55*clamp(.545-z)*0+w*.4,.006)*edge(.0275*step(.47,.52,yy)+.004-0*X,.01)
        face=edge(half-X+w*.35)
        face=np.maximum(face,edge(yy-.462+w)*(z<.512))
        return np.where(is_head(P),face,body)
    def points(s,P):
        x,y,z=P.T;X=np.abs(x);yy=s.nosey(y)
        brow=np.exp(-((X-.030)/.0085)**2-((z-.611)/.0065)**2-((yy-.455)/.02)**2)
        ck=np.exp(-((X-.042)/.018)**2-((z-.527)/.012)**2-((yy-.450)/.030)**2)
        leg=(X>.03)*step(s.hind+.09,s.hind+.03,z)*(y<-.12)*(y>-.33)
        return clamp(np.where(is_head(P),clamp(brow*1.3+ck),leg*.95))
    def earcoat(s,V,t,a,side):return s.dark(V)
class Fern(Collie):
    name='fern';seed=5;collar=.034;fluff=1.05;skull=1.02;muzzle=.90
    def tint(s,P,w):return s.points(P)
class Bracken(Collie):
    name='bracken';ink=A(.150,.042,.015);pale=A(.82,.76,.66);seed=6;ears=((.66,0),(.66,0));blaze=.012;crown=.009;sock=.22
    def dark(s,P):
        x,y,z=P.T;d=step(.30,.46,z)*.35+.12*coil(P,46)
        return mixc(s.ink*1.15,s.ink*.45,clamp(d))
class Moss(Collie):
    name='moss';seed=8;ears=((.55,0),(1,0));collar=.040;fluff=1.22;blaze=.010;crown=.006
    def dark(s,P):
        # Blue merle: soft slate broken by dark torn patches.
        x,y,z=P.T
        n=np.sin(x*31+y*23+1)*np.sin(y*37-z*29+x*13)+.55*np.sin(y*71+z*63+x*40)*np.sin(z*88-x*57)
        t=step(.12,.30,n);return mixc(A(.170,.190,.225),A(.022,.024,.032),t)
    def tint(s,P,w):return s.points(P)*.75
Tess.name='tess'
# ---- the file the game reads ----
def gl(v):return np.stack([v[:,0],v[:,2],-v[:,1]],1)
def eight(w):
    q=np.floor(w*255).astype(int);q[:,0]+=255-q.sum(1);return q.astype('u1')
def tone8(c):return np.round(np.sqrt(clamp(c))*255).astype('u1')
def pad(a,k):
    return np.concatenate([a,np.repeat(a[-1:],k-len(a),0)])
def pack(dog,locks):
    parts,L=build(dog,locks);H=lambda a:a.astype('<f2').tobytes()
    V,N,F,C,J,W,K=[],[],[],[],[],[],[];o=0
    for i,(v,n,f,c,j,w,k) in enumerate(parts):
        c=c.copy();a=np.full(len(v),255)
        if k[0]==2:
            # Eyes are painted by direction in the shader, so keep that instead.
            c=np.round((gl(n)*.5+.5)*255).astype('u1');a[:]=170 if v[0,0]>0 else 140
        else:
            if k[0]==1:a[:]=85
            else:
                body=i<2;bare=1.
                if body:bare=lerp(.92,.55,step(.012,.030,dog.length(v,'body')[0]))[:,None]
                c=c*bare
            c=tone8(c)
        V.append(gl(v));N.append(gl(n));C.append(np.concatenate([c,a[:,None].astype('u1')],1));J.append(j);W.append(eight(w));F.append(f+o);o+=len(v)
    V,N,F,C,J,W=[np.concatenate(q) for q in (V,N,F,C,J,W)]
    F=F[:,::-1]  # Godot winds the other way
    side=1024;n=len(V);m=-(-n//side)*side;k=len(L['root'])//side*side
    V,N,C,J,W=[pad(q,m) for q in (V,N,C,J,W)]
    out=[H(V),H(N),C.astype('u1').tobytes(),J.astype('<i4').tobytes(),W.tobytes(),F.astype('<i4').tobytes()]
    q={a:b[:k] for a,b in L.items()}
    T=q['tip']-q['root'];T/=np.linalg.norm(T,axis=1)[:,None]
    c=np.concatenate([tone8(q['C']*np.exp(q['tone']*.20)[:,None]),np.round(np.clip(q['width']/.008,0,1)*255).astype('u1')[:,None]],1)
    out+=[H(gl(q['root'])),H(gl(q['mid'])),H(gl(q['tip'])),H(gl(q['N'])),H(np.concatenate([gl(T),np.ones((k,1))],1)),c.tobytes(),q['J'].astype('<i4').tobytes(),eight(q['W']).tobytes()]
    return m,len(F)*3,k,b''.join(out)
def bank(path,locks=12600):
    head=[];body=b''
    for D in (Tess,Moss,Bracken,Fern):
        m,f,k,raw=pack(D(),locks);z=zlib.compress(raw,9)
        head.append({"id":D.name,"skin":m,"index":f,"locks":k,"at":len(body),"packed":len(z),"size":len(raw)});body+=z;print(D.name,m,f//3,k,len(raw),len(z))
    h=json.dumps({"joints":JOINTS,"dogs":head}).encode();h+=b' '*(-len(h)%4)
    pathlib.Path(path).write_bytes(struct.pack('<I',len(h))+h+body)
if __name__=='__main__':bank(sys.argv[1])
