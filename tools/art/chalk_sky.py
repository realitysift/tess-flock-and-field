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
# Towers grow over the darker horizontal base. Use angular coordinates,
# not the image seam; the high cloud tops remain broad at phone width.
xx=40+5.1*np.cos(angle); yy=30+5.1*np.sin(angle)
bank=noise(xx+elev*1.2,yy-elev*2.2,5)
tower=noise(xx*1.7+elev*5.1,yy*1.7+elev*4.3,5)
height=7.+31.*step(.25,.76,bank)
base=1.1+6.*step(.25,.71,bank)
layer=step(base-2.,base+2.,el[:,None])*(1.-step(height-2.5,height+1.6,el[:,None]))
shape=step(.39,.57,bank+.24*(tower-.5))*layer
light=step(.32,.68,tower+.24*step(base,height,el[:,None]))
cloud=mix(A(.65,.75,.84),A(1.,.99,.95),light)
sky=mix(sky,cloud,shape*.99)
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
