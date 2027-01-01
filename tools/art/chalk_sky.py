"""Original seamless North Downs cumulus sky, south at both ends, north middle.
Run from repo root: python tools/art/chalk_sky.py game/art/paddock/chalk.webp
Uses the same cylindrical sky mapping as dawn and winter, with original pigment.
"""
import sys
import numpy as np
from PIL import Image, ImageDraw

W, H = 4096, 682
rng = np.random.default_rng(731505)
A = lambda *v: np.array(v, dtype=np.float32)
def step(a, b, v):
    t = np.clip((v-a)/(b-a), 0, 1)
    return t*t*(3-2*t)
def mix(a, b, t):
    return a+(b-a)*np.asarray(t)[..., None]
grids = [rng.random((128,128),dtype=np.float32) for _ in range(6)]
def noise(x,y,n=4):
    x,y=np.broadcast_arrays(x,y)
    out=np.zeros(x.shape,dtype=np.float32); total=0.; amp=1.
    for k in range(n):
        u=(x*2**k+13.7*k)%128;v=(y*2**k+6.9*k)%128
        i=u.astype(int);j=v.astype(int);f=u-i;g=v-j
        f=f*f*(3-2*f);g=g*g*(3-2*g);grid=grids[k]
        out+=amp*((grid[j,i]*(1-f)+grid[j,(i+1)%128]*f)*(1-g)+(grid[(j+1)%128,i]*(1-f)+grid[(j+1)%128,(i+1)%128]*f)*g)
        total+=amp;amp*=.52
    return out/total

az=(np.arange(W,dtype=np.float32)+.5)/W*2*np.pi-np.pi
el=51.-(np.arange(H,dtype=np.float32)+.5)/H*60.
angle, elev=np.meshgrid(az,np.radians(el))
dx=np.sin(angle)*np.cos(elev);dy=np.sin(elev);dz=-np.cos(angle)*np.cos(elev)
ring=lambda f, o, n=4: noise(40+f*np.cos(az),o+f*np.sin(az),n)
# Bright English spring sky: long white cumulus banks with sculpted
# lit tops, cool bases and ample blue between. Directional noise wraps.
sky=mix(A(.82,.91,.94),A(.37,.65,.86),step(-2,20,el)[:,None])
sky=mix(sky,A(.21,.48,.77),step(19,49,el)[:,None])
sky=np.broadcast_to(sky,(H,W,3)).copy()
# Each cloud is a grouping of round, unequal lobes. Their aspect is
# angular (the elevation and azimuth mapping share degrees), so they
# read as cumulus rather than vertically smeared billows.
xx=40+5.1*np.cos(angle); yy=30+5.1*np.sin(angle)
rag=noise(38+np.cos(angle)*22+elev*20,29+np.sin(angle)*22-elev*31,4)
deg=np.degrees(angle)
for k in range(17):
    center=-180+k*360/17+rng.uniform(-7,7)
    extent=rng.uniform(10,16)
    base=rng.uniform(2.2,6.1)
    top=rng.uniform(13,27)
    signed=(deg-center+180)%360-180
    shape=np.zeros_like(angle); height=np.zeros_like(angle)
    for b in range(10):
        shift=rng.uniform(-.7,.7)*extent
        rx=rng.uniform(3.0,6.8)
        ry=rng.uniform(3.6,7.4)
        peak=base+ry*.9 if b<6 else base+(top-base)*rng.uniform(.49,.89)
        rad=np.sqrt(((signed-shift)/rx)**2+((el[:,None]-peak)/ry)**2)
        lobe=1.-rad+.14*(rag-.5)
        shape=np.maximum(shape,step(-.05,.12,lobe))
        height=np.maximum(height,step(.0,.65,lobe)*step(base,top,el[:,None]))
    bottom=step(base-1.8,base+1.5,el[:,None])
    # Fine irregular edges, larger soft highlights and cool flat bases.
    glow=step(.15,.79,height+.16*(rag-.5)+.30*step(base+2.,top,el[:,None]))
    cloud=mix(A(.69,.78,.87),A(1.,.995,.96),glow)
    sky=mix(sky,cloud,shape*bottom*.96)
# Thin far stratus lifts the chalk horizon without a solid line.
haze=step(.43,.69,noise(xx*2.3,yy*2.3,4))*np.exp(-((el[:,None]-4.)/3.)**2)
sky=mix(sky,A(.94,.95,.91),haze*.63)
rows=np.arange(H,dtype=np.float32)[:,None]
for i,(h,f,tone) in enumerate([(3.1,3.2,A(.64,.77,.77)),(1.05,6.1,A(.47,.65,.57))]):
    crest=h+1.45*(ring(f,15+i*13)-.5)
    edge=(51.-crest)/60.*H
    sky=mix(sky,tone,np.clip(rows+1-edge[None,:],0,1)*.80)
surface=Image.fromarray((np.clip(sky,0,1)*255).astype("uint8"),"RGB")
surface.save(sys.argv[1],format="WEBP",quality=88,method=6)
