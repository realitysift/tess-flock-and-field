"""Rewrite the run and sprint in assets/tess.glb, in place.

    python3 tools/art/gallop.py assets/tess.glb

Jay, 27 December: Tess "looks like she's having a poo when running". Her back
never bent. Her hips sank and her thighs folded up level with her belly, which
from behind is a squat. So: carry the hips high, let the hind feet land less
far under her and push off further behind, rock the body like a real gallop,
and stream the tail. Everything else in the file is left alone, and paws still
cover ground at exactly the clip's speed while they are down. Needs numpy.
Start from tess.py's `pose`, which this follows.
"""
import json,math,struct,sys
import numpy as np
from math import sin,cos,pi,exp,hypot,atan2,acos
SPEED={'run':(14,5.),'sprint':(12,7.5)}
OLD=dict(bob=-.045,bounce=.013,pitch=0.,rock=0.,back=0.,fore=0.,lift=.118,hlift=.118,hock=1.25,fold=2.,neck=-.17,tail=-.66,flex=.015,phase=(0,.12,.51,.63))
NEW={'sprint':dict(bob=-.030,bounce=.012,pitch=-.045,rock=.045,back=-.045,fore=.0,lift=.118,hlift=.100,hock=1.5,fold=1.2,neck=-.12,tail=-.86,flex=.05,phase=(0,.12,.51,.63)),
     'run':dict(bob=-.028,bounce=.010,pitch=-.035,rock=.030,back=-.045,fore=.0,lift=.118,hlift=.100,hock=1.5,fold=1.2,neck=-.12,tail=-.76,flex=.03,phase=(0,.12,.51,.63))}
FRONT=[(.225,.438),(.159,.267),(.218,.089),(.229,.035)];HIND=[(-.212,.43),(-.132,.285),(-.267,.145),(-.238,.035)]
HIP=(-.21,.407)
def angle(a,h):return atan2(h[0]-a[0],a[1]-h[1])
def pose(name,t,k):
    """Bone turns about x (nose up is positive) and the lift of the body."""
    frames,speed=SPEED[name];p={}
    bob=k['bob']+k['bounce']*cos(t-.6)
    # Front feet down: nose dips and hips rise. Hind feet down: the reverse.
    pitch=k['pitch']-k['rock']*cos(t-2*pi*.17)
    p['spine']=pitch
    p['chest']=k['flex']*sin(t)
    p['neck']=k['neck']-pitch*.6
    p['tail']=k['tail']-pitch*.5+.05*sin(t);p['wag']=.084*sin(t)
    for n,phase in zip(('fl','fr','bl','br'),k['phase']):
        front=n[0]=='f';A,B,D,E=FRONT if front else HIND
        phase=(t/(2*pi)+phase)%1;stride=speed*frames/30
        stance=min(.61,.34/stride);sweep=.34
        if stance>=.61:sweep=stance*stride
        if phase<stance:offset=sweep*(.5-phase/stance);lift=0
        else:
            u=(phase-stance)/(1-stance)
            offset=-.5*sweep*cos(pi*u)-stride*(1-stance)*(u*exp(-u*22)-(1-u)*exp(-(1-u)*22))
            lift=(k['lift'] if front else k['hlift'])*sin(pi*u)**1.2
        offset+=k['fore'] if front else k['back']
        # The hip or shoulder rides on the pitched body.
        y,z=A[0]-HIP[0],A[1]-HIP[1];ay=HIP[0]+y*cos(pitch)-z*sin(pitch);az=HIP[1]+bob+y*sin(pitch)+z*cos(pitch)
        a,b=math.dist(A,B),math.dist(B,D);length=math.dist(D,E)
        end=angle(D,E)+offset*(1.25 if front else k['hock'])-lift*(2 if front else k['fold'])
        dy=E[0]+offset-length*sin(end)-ay;dz=az-E[1]-lift-length*cos(end)
        dist=hypot(dy,dz);reach=dist/(a+b)
        arc=lambda a,b,c:acos(max(-1,min(1,(a*a+b*b-c*c)/(2*a*b))))
        s=-1 if front else 1;mid=atan2(dy,dz);theta=mid+s*arc(a,dist,b);phi=mid-s*arc(b,dist,a)
        prev=pitch
        for label,r in zip(('upper_','lower_','ankle_','paw_'),(theta-angle(A,B),phi-angle(B,D),end-angle(D,E),0)):
            p[label+n]=r-prev;prev=r
        p['reach_'+n]=reach;p['thigh_'+n]=math.degrees(theta)
    return bob,p
class Glb:
    def __init__(s,path):
        s.raw=bytearray(open(path,'rb').read());n=struct.unpack('<I',s.raw[12:16])[0];s.g=json.loads(s.raw[20:20+n]);s.at=28+n
    def array(s,i):
        a=s.g['accessors'][i];v=s.g['bufferViews'][a['bufferView']];c={'SCALAR':1,'VEC3':3,'VEC4':4}[a['type']]
        assert a['componentType']==5126
        return np.frombuffer(s.raw,'<f4',a['count']*c,s.at+v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,c)
def times(q,r):
    a,b=np.array(q[:3]),np.array(r[:3]);return np.append(q[3]*b+r[3]*a+np.cross(a,b),q[3]*r[3]-a@b)
def turned(q,r,wag=0.):
    """Rest turn q, then a wag about the bone's own z, then r about its x."""
    return times(q,times((0,0,sin(wag/2),cos(wag/2)),(sin(r/2),0,0,cos(r/2))))
def rewrite(G,name,k,write=True):
    """Returns the largest difference from what was there."""
    clip=[a for a in G.g['animations'] if a['name']==name][0];N=G.g['nodes'];off={}
    for ch in clip['channels']:
        bone=N[ch['target']['node']];kind=ch['target']['path'];s=clip['samplers'][ch['sampler']]
        time=G.array(s['input'])[:,0];out=G.array(s['output']);end=float(time[-1])
        assert s['interpolation']=='CUBICSPLINE'
        def value(at):
            bob,p=pose(name,2*pi*at/end,k)
            if kind=='rotation' and bone['name'] in p:return turned(bone['rotation'],p[bone['name']],p['wag'] if bone['name']=='tail' else 0.)
            if kind=='translation' and bone['name']=='spine':return np.array([0,HIP[1]+bob,-HIP[0]])
        if value(0) is None:continue
        e=1/960;V=np.array([value(t) for t in time]);T=np.array([(value(t+e)-value(t-e))/(2*e) for t in time])
        sign=np.where(np.sum(V*out[1::3],1)<0,-1,1)[:,None] if kind=='rotation' else 1
        off[bone['name']+' '+kind]=float(np.abs(V*sign-out[1::3]).max())
        if write:out[1::3]=V;out[0::3]=T;out[2::3]=T
    return off
if __name__=='__main__':
    G=Glb(sys.argv[1])
    for name in NEW:rewrite(G,name,NEW[name])
    open(sys.argv[1],'wb').write(G.raw)
