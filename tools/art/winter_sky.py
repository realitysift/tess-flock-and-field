"""Paint game/art/paddock/winter.webp: a winter evening all the way round.

    python3 tools/art/winter_sky.py game/art/paddock/winter.webp

Everything is drawn here from noise and small brush marks. No photograph is
read. Azimuth runs left to right from south, north in the middle; the bottom
edge is 9 degrees below the horizon and the top 51 above. Needs numpy, opencv.
"""
import sys,numpy as np,cv2
W,H=4096,682;LOW,HIGH=-9.,51.
rng=np.random.default_rng(1227)
A=lambda *v:np.array(v,float)
def step(a,b,t):t=np.clip((t-a)/(b-a),0,1);return t*t*(3-2*t)
def mix(a,b,t):return a+(b-a)*t[...,None]
grid=[rng.random((256,256)).astype('f4') for _ in range(9)]
def noise(x,y,octaves=5,gain=.52,first=0):
    out=np.zeros(x.shape,'f4');amp=1.;total=0
    for i in range(octaves):
        g=np.pad(grid[(i+first)%9],((0,1),(0,1)),mode='wrap');u=(x*2**i+17.3*i)%256;v=(y*2**i+9.1*i)%256
        a=u.astype(int);b=v.astype(int);f=u-a;h=v-b;f=f*f*(3-2*f);h=h*h*(3-2*h)
        a%=256;b%=256
        out+=amp*((g[b,a]*(1-f)+g[b,a+1]*f)*(1-h)+(g[b+1,a]*(1-f)+g[b+1,a+1]*f)*h);total+=amp;amp*=gain
    return out/total
az=(np.arange(W)+.5)/W*2*np.pi-np.pi;el=np.radians(HIGH-(np.arange(H)+.5)/H*(HIGH-LOW))
AZ,EL=np.meshgrid(az,el);deg=np.degrees(EL)
dx,dy,dz=np.sin(AZ)*np.cos(EL),np.sin(EL),-np.cos(AZ)*np.cos(EL)
sun=A(-.62,.27,.74);sun/=np.linalg.norm(sun)
# Open sky: cream at the horizon, a breath of blue, then deeper.
sky=mix(np.broadcast_to(A(.93,.86,.80),(H,W,3)),A(.80,.86,.93),step(1,11,deg));sky=mix(sky,A(.635,.765,.915),step(8,27,deg));sky=mix(sky,A(.50,.655,.86),step(24,52,deg))
glow=np.clip(dx*sun[0]+dy*sun[1]+dz*sun[2],0,1);sky=sky+A(.16,.055,-.07)*(glow**5)[...,None]*step(32,0,deg)[...,None]
# Clouds lie on flat sheets, so they shrink and close up toward the horizon.
h=.13+np.maximum(dy,0);px,pz=dx/h,dz/h
wisp=noise(px*1.1+pz*.35+40,pz*3.1-px*.5+60,6,.60,3);veil=noise(px*.55+8,pz*.8+3,4)
sky=mix(sky,A(.955,.945,.945),.62*step(.47,.70,wisp)*step(.36,.60,veil)*step(1,9,deg))
def cloud(ox,oy,scale,lo,hi):
    warp=noise(px*scale*1.3+90,pz*scale*1.3+33,3)-.5
    x=px*scale+ox+warp*.9;y=pz*scale*1.25+oy+warp*.6
    d=noise(x,y,7,.56);toward=noise(x+sun[0]*.17,y+sun[2]*.21,7,.56)
    return step(lo,hi,d),d-toward
for ox,oy,scale,lo,hi,k in ((21,54,1.15,.555,.665,.93),(67,12,2.1,.590,.690,.80)):
    a,lit=cloud(ox,oy,scale,lo,hi)
    body=mix(np.broadcast_to(A(.665,.655,.715),(H,W,3)),A(.985,.805,.755),step(-.045,.075,lit+.05*(1-a)))
    body=mix(body,A(.99,.90,.86),.55*step(.03,.12,lit))
    body=mix(body,A(.90,.82,.82),.45*step(14,1,deg))
    sky=mix(sky,body,a*k*step(-.5,3.5,deg))
img=np.clip(sky,0,1)
# Land. x wraps; y in pixels from an angle above the horizon.
pxd=W/360.;Y=lambda e:(HIGH-e)/(HIGH-LOW)*H
xs=np.arange(W);a=np.degrees(az)
ring=lambda f,o:noise(20+f*np.cos(az),o+f*np.sin(az),4)
def land(top,colour):
    global img
    t=Y(top)[None];m=np.clip(np.arange(H)[:,None]+.5-t+.5,0,1);img=mix(img,colour,m)
haze=A(.74,.70,.74)
bump=lambda c,w,p=2:np.exp(-np.abs((((a-c)+180)%360-180)/w)**p)
far=1.0+.55*(ring(2.2,5)-.5)*2+.7*bump(35,26)+.8*bump(150,40)+.7*bump(-140,38)
land(far,np.broadcast_to(mix(np.broadcast_to(A(.60,.585,.665),(W,3)),haze,.35*ring(9,50))[None],(H,W,3)))
# The long wooded scarp to the north west: level crest, then a slow fall.
crest=3.7*step(-104,-62,a)*step(13,-34,a)+.16*(ring(26,71)-.5)*2+.05*(ring(120,9)-.5)*2-.35
yy=(HIGH-(np.arange(H)+.5)/H*(HIGH-LOW))[:,None];tex=noise(np.broadcast_to(xs*.21,(H,W)),np.broadcast_to(np.arange(H)[:,None]*.42,(H,W)),4,.62)
scarp=mix(np.broadcast_to(A(.375,.310,.325),(H,W,3)),A(.520,.395,.365),step(.40,.66,tex));scarp=mix(scarp,A(.545,.475,.520),np.broadcast_to(step(2.6,.1,yy)*.55,(H,W)))
land(crest,scarp)
# Lit fields at its foot.
foot=.42+.30*(ring(6,20)-.5)*2;field=mix(np.broadcast_to(A(.50,.52,.33),(H,W,3)),A(.62,.47,.36),np.broadcast_to(step(.45,.58,noise(xs*.02,xs*0+4.,2))[None],(H,W)));land(foot,field)
# Bare woods as brush marks, back to front, caught by the last sun.
S=4;canvas=cv2.resize((np.clip(img,0,1)*255).astype('u1')[430:620],(W*S//2,190*S//2),interpolation=cv2.INTER_CUBIC);K=S/2
rust=A([.62,.40,.24],[.74,.46,.21],[.52,.35,.27],[.47,.33,.31],[.66,.50,.33],[.40,.36,.24])
wood=noise(12+14*np.cos(az),40+14*np.sin(az),3)
def dab(x,y,rx,ry,c,ang=0):
    for wrap in (0,-W,W):
        if -60<x+wrap<W+60:cv2.ellipse(canvas,(int((x+wrap)*K*16),int((y-430)*K*16)),(max(1,int(rx*K*16)),max(1,int(ry*K*16))),ang,0,360,tuple(int(v*255) for v in np.clip(c,0,1)),-1,cv2.LINE_AA,4)
for row,(base,tall,dark) in enumerate(((.42,1.05,.80),(.12,1.25,.92),(-.22,1.0,1.04))):
    x=0.
    while x<W:
        i=int(x)%W;w=wood[i];keep=w>(.30,.42,.50)[row]
        if keep:
            t=tall*(.55+.9*rng.random())*(.7+w*.6);c=rust[rng.choice(6,p=[.26,.13,.22,.17,.13,.09])]*dark*(.86+.26*rng.random());c=c*.80+haze*(.22-.06*row)
            y0=Y(base);r=t*pxd*.5
            cv2.line(canvas,(int(x*K),int((y0-430)*K)),(int(x*K),int((y0-r*1.1-430)*K)),tuple(int(v*200) for v in c*.7),1,cv2.LINE_AA)
            # Twigs: a haze of fine flicks fanning out of the crown.
            for k in range(46):
                v=rng.random()**.8;u=rng.normal(0,.40)*(1.15-.75*abs(v-.42));lean=np.degrees(np.arctan2(u,.75+v))
                side=1.16 if u<.02 else .80
                dab(x+u*r,y0-r*(.30+1.55*v),r*(.055+.05*rng.random()),r*(.17+.13*rng.random()),c*side*(.72+.42*v+.16*rng.random()),lean)
        x+=rng.uniform(3,9)*(1 if keep else 2.2)
land_=cv2.resize(canvas,(W,190),interpolation=cv2.INTER_AREA).astype('f8')/255;img[430:620]=land_
# Below the horizon the real field covers this. Leave soft plough colours.
under=Y(-.55);m=np.clip((np.arange(H)[:,None]-under)/5,0,1);img=mix(img,mix(np.broadcast_to(A(.53,.47,.38),(H,W,3)),A(.45,.50,.31),step(.45,.6,noise(np.broadcast_to(xs*.004,(H,W)),np.broadcast_to(np.arange(H)[:,None]*.11,(H,W)),2))),np.broadcast_to(m,(H,W)))
out=(np.clip(img,0,1)*255).astype('u1')
# A little brush softness, matching the other paintings.
wide=np.concatenate([out[:,-32:],out,out[:,:32]],1);wide=cv2.bilateralFilter(wide,5,16,3)[:,32:-32];wide[430:620]=(.45*wide[430:620]+.55*out[430:620]).astype('u1')
cv2.imwrite(sys.argv[1],wide[:,:,::-1],[cv2.IMWRITE_WEBP_QUALITY,88])
