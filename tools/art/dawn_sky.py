"""Paint game/art/paddock/dawn.webp: a soft morning over the downs, all round.

    python3 tools/art/dawn_sky.py game/art/paddock/dawn.webp

Drawn from noise and small brush marks; nothing is copied. Same layout as
winter.webp: south at both ends, north in the middle, 9 degrees below the
horizon to 51 above. Needs numpy and opencv.
"""
import sys,numpy as np,cv2
W,H=4096,682;LOW,HIGH=-9.,51.
rng=np.random.default_rng(355)
A=lambda *v:np.array(v,float)
def step(a,b,t):t=np.clip((t-a)/(b-a),0,1);return t*t*(3-2*t)
def mix(a,b,t):return a+(b-a)*np.asarray(t)[...,None]
grid=[rng.random((256,256)).astype('f4') for _ in range(9)]
def noise(x,y,octaves=5,gain=.52,first=0):
    x,y=np.broadcast_arrays(np.asarray(x,float),np.asarray(y,float));out=np.zeros(x.shape);amp=1.;total=0
    for i in range(octaves):
        g=np.pad(grid[(i+first)%9],((0,1),(0,1)),mode='wrap');u=(x*2**i+17.3*i)%256;v=(y*2**i+9.1*i)%256
        a=u.astype(int);b=v.astype(int);f=u-a;h=v-b;f=f*f*(3-2*f);h=h*h*(3-2*h);a%=256;b%=256
        out+=amp*((g[b,a]*(1-f)+g[b,a+1]*f)*(1-h)+(g[b+1,a]*(1-f)+g[b+1,a+1]*f)*h);total+=amp;amp*=gain
    return out/total
az=(np.arange(W)+.5)/W*2*np.pi-np.pi;deg1=HIGH-(np.arange(H)+.5)/H*(HIGH-LOW);el=np.radians(deg1)
AZ,EL=np.meshgrid(az,el);deg=np.degrees(EL);full=lambda c:np.broadcast_to(c,(H,W,3))
dx,dy,dz=np.sin(AZ)*np.cos(EL),np.sin(EL),-np.cos(AZ)*np.cos(EL)
sun=A(-.797,.342,-.498)
sky=mix(full(A(.925,.905,.855)),A(.825,.865,.885),step(2,14,deg));sky=mix(sky,A(.665,.755,.835),step(11,32,deg));sky=mix(sky,A(.54,.655,.775),step(28,52,deg))
glow=np.clip(dx*sun[0]+dy*sun[1]+dz*sun[2],0,1);sky=sky+A(.13,.085,.01)*(glow**4)[...,None]+A(.10,.08,.04)*(glow**22)[...,None]
h=.16+np.maximum(dy,0);px,pz=dx/h,dz/h
veil=noise(px*.7+30,pz*1.5+11,6,.58,2);sky=mix(sky,A(.94,.935,.92),.55*step(.42,.70,veil)*step(1,12,deg))
def cloud(ox,oy,scale,lo,hi):
    warp=noise(px*scale*1.4+90,pz*scale*1.4+33,3)-.5
    x=px*scale+ox+warp*.8;y=pz*scale*1.3+oy+warp*.5
    d=noise(x,y,7,.55);t=noise(x+sun[0]*.16,y+sun[2]*.20,7,.55);return step(lo,hi,d),d-t
for ox,oy,scale,lo,hi,k in ((14,40,.85,.53,.65,.92),(71,23,1.7,.565,.675,.8)):
    a,lit=cloud(ox,oy,scale,lo,hi)
    body=mix(full(A(.735,.765,.80)),A(.985,.965,.925),step(-.05,.07,lit+.06*(1-a)));body=mix(body,A(.915,.905,.875),.5*step(15,1,deg))
    sky=mix(sky,body,a*k*step(-.5,5,deg))
img=np.clip(sky,0,1);a=np.degrees(az)
ring=lambda f,o,n=4:noise(20+f*np.cos(az),o+f*np.sin(az),n)
bump=lambda c,w,p=2:np.exp(-np.abs((((a-c)+180)%360-180)/w)**p)
Y=lambda e:(HIGH-e)/(HIGH-LOW)*H
rows=np.arange(H)[:,None];xs=np.arange(W)[None]
def land(top,colour):
    global img
    img=mix(img,colour,np.clip(rows+1-Y(top)[None],0,1))
# Six folds of downland, each nearer one greener and darker. Mist lies thick
# at the foot of every fold, which is what makes the country feel deep.
haze=A(.825,.850,.850)
folds=[(5.6,1.5,2.0,.90,A(.60,.67,.72)),(4.5,1.5,3.1,.76,A(.52,.61,.62)),(3.35,1.25,4.6,.60,A(.45,.545,.50)),(2.25,1.0,6.5,.43,A(.415,.50,.375)),(1.25,.72,9,.27,A(.40,.465,.30)),(.40,.42,13,.13,A(.405,.445,.26))]
big=1+.55*bump(-52,34)+.34*bump(28,30)-.30*bump(-8,20)+.35*bump(120,45)+.25*bump(-150,38)
for i,(base,swing,freq,dist,tone) in enumerate(folds):
    top=(base+swing*(ring(freq,11+19*i,5)-.5)*2.6)*(big if i<4 else 1)
    under=(Y(top)[None]*-1+rows)/(W/360.)            # degrees below the crest
    x=noise(24+freq*6*np.cos(az),40+19*i+freq*6*np.sin(az),3)[None]
    # Woods hang on the upper slopes; pale fields and hedge lines lie below.
    tex=noise(xs*.05*(1+i*.35),rows*.11*(1+i*.2),4,.6);wood=step(.47,.56,noise(xs*.006*(1+i*.3)+i*7,rows*.022,4)+.16*np.exp(-under*1.1))
    field=mix(full(tone*1.10+A(.03,.03,0)),tone*A(1.24,1.16,.98),step(.42,.60,noise(xs*.009+i*31,rows*.05+i,2)))
    trees=mix(full(tone*A(.60,.68,.70)),tone*A(.92,.94,.80),step(.36,.68,tex))
    c=mix(field,trees,wood);hedge=np.abs(((noise(xs*.004+i*3,rows*.045,2)*9)%1)-.5)<.055*(1+.3*i)
    c=mix(c,tone*A(.62,.70,.66),hedge*.65*(1-wood))
    mist=np.clip(dist+.62*step(.15,1.9,under)*(1-i*.10),0,.97)
    c=mix(c,haze+A(.05,.03,-.02)*(np.clip(np.cos(np.radians(a+58)),0,1)**3)[None,:,None],mist);land(top,c)
# Trees along the nearest two crests, painted as soft leaf dabs.
S=3;y0,y1=560,612;canvas=cv2.resize((np.clip(img,0,1)*255).astype('u1')[y0:y1],(W*S,(y1-y0)*S),interpolation=cv2.INTER_CUBIC)
where=ring(15,3,3);x=0.
def dab(x,y,rx,ry,c):
    for w in (0,-W,W):
        if -40<x+w<W+40:cv2.ellipse(canvas,(int((x+w)*S*16),int((y-y0)*S*16)),(int(rx*S*16),int(ry*S*16)),0,0,360,tuple(int(v*255) for v in np.clip(c,0,1)),-1,cv2.LINE_AA,4)
for layer,(e,tall,m) in enumerate(((.62,.85,.36),(.10,1.0,.20))):
    x=0.
    while x<W:
        w=where[int(x)%W]
        if w>.47:
            t=tall*(.5+.8*rng.random())*W/360*.5;c0=mix(A(.30,.385,.225)*(.85+.35*rng.random()),haze,m);yb=Y(e)
            for k in range(26):
                u=rng.normal(0,.42);v=rng.random();dab(x+u*t,yb-t*(.2+1.5*v),t*(.16+.10*rng.random()),t*(.13+.09*rng.random()),c0*(1.12 if u<0 else .88)*(.80+.34*v))
        x+=rng.uniform(4,12)*(1 if w>.47 else 2)
img[y0:y1]=cv2.resize(canvas,(W,y1-y0),interpolation=cv2.INTER_AREA)/255.
m=np.clip((rows-Y(-.6))/7,0,1)*np.ones((1,W));img=mix(img,A(.47,.49,.29),m)
out=(np.clip(img,0,1)*255).astype('u1');wide=np.concatenate([out[:,-32:],out,out[:,:32]],1)
cv2.imwrite(sys.argv[1],cv2.bilateralFilter(wide,5,14,3)[:,32:-32][:,:,::-1],[cv2.IMWRITE_WEBP_QUALITY,88])
