"""Three original loops that play together in Breakaway: hooves, strings, lift.
16 beats at 128, 22,050 Hz mono, written back to back to assets/flow.bank."""
import numpy as np
R=22050;BEAT=60/128;N=int(R*BEAT*16);TAIL=256
rng=np.random.default_rng(4)
def add(b,at,s,g=1.):
    i=(int(at*BEAT*R)+np.arange(len(s)))%N;np.add.at(b,i,s*g)
def drum(f=62,d=.30,bend=55,noise=.25):
    t=np.arange(int(R*d))/R;ph=2*np.pi*np.cumsum(f+bend*np.exp(-t*38))/R
    n=np.convolve(rng.normal(size=len(t)),np.ones(9)/9,'same')
    return (np.sin(ph)*np.exp(-t*13)+n*noise*np.exp(-t*60))*np.minimum(1,t*900)
def shake(d=.07):
    t=np.arange(int(R*d))/R;n=rng.normal(size=len(t));return np.diff(n,prepend=0)*np.exp(-t*55)*np.minimum(1,t*300)
def hz(m): return 440*2**((m-69)/12)
def pluck(m,d=1.1,b=.5):
    p=R/hz(m);L=int(p);x=rng.uniform(-1,1,L);x=np.convolve(np.r_[x,x,x],np.ones(3)/3,'same')[L:2*L]
    out=np.empty(int(R*d));
    for k in range(0,len(out),L):
        s=min(L,len(out)-k);out[k:k+s]=x[:s];x=.996*(b*x+(1-b)*np.roll(x,1))
    t=np.arange(len(out))/R;return out*np.exp(-t*2.6)*np.minimum(1,(len(out)-np.arange(len(out)))/900)
def bow(m,beats,g=1.):
    n=int(R*BEAT*beats*1.06);t=np.arange(n)/R;f=hz(m)*(1+.0045*np.sin(2*np.pi*5.4*t)*np.minimum(1,t*3))
    ph=2*np.pi*np.cumsum(f)/R;s=sum(np.sin(ph*h)/h**1.35 for h in range(1,9) if hz(m)*h<8500)
    env=np.minimum(1,t/.07)*np.minimum(1,(n-np.arange(n))/(R*.09));return s*env*g
hoof,strings,lift=[np.zeros(N) for _ in range(3)]
for b in range(16):
    add(hoof,b,drum(58),1.0);add(hoof,b+.5,drum(92,.16,30),.34);add(hoof,b+.75,drum(92,.16,30),.5)
    if b%4==3: add(hoof,b+.25,drum(120,.12,30),.4)
CH=[(50,[62,66,69,74]),(47,[59,62,66,74]),(43,[59,62,67,71]),(45,[61,64,69,73])]
for c,(root,notes) in enumerate(CH):
    for h in range(4): add(strings,c*4+h,pluck(root-0,.9,.6),.8 if h%2==0 else .45)
    for k in range(16):
        if k%8 in(2,): continue
        add(strings,c*4+k*.25,pluck(notes[[0,2,1,3,2,3,1,2][k%8]]+ (12 if k==14 else 0),.7),.42 if k%4 else .62)
for k in range(64): add(lift,k*.25,shake(),.10 if k%4 else .2)
for b in range(16): add(lift,b+.5,drum(180,.12,70,1.6),.38 if b%2 else .16)
for at,m,l in [(0,74,1.5),(1.5,76,.5),(2,78,1),(3,81,1),(4,78,1.5),(5.5,76,.5),(6,74,2),(8,71,1.5),(9.5,74,.5),(10,76,1),(11,78,1),(12,76,2),(14,73,1),(15,76,1)]:
    add(lift,at,bow(m,l),.30);add(lift,at,bow(m-12,l),.13)
out=b''
for x,peak in((hoof,.8),(strings,.62),(lift,.62)):
    x=np.tanh(x/np.abs(x).max()*1.5);x=x/np.abs(x).max()*peak
    out+=(np.r_[x,x[:TAIL]]*32767).astype('<i2').tobytes()
    print(N,round(float(np.sqrt((x**2).mean())),3),'seam',round(float(abs(x[0]-x[-1])),3))
open('assets/flow.bank','wb').write(out);print(len(out))
