"""Original seamless Estate late-summer sky, south at both ends, north middle.
Run from repo root: python tools/art/estate_sky.py game/art/paddock/estate.webp
Uses the same cylindrical sky mapping as dawn and winter, with original pigment.
"""
import sys
import numpy as np
from PIL import Image, ImageDraw

W, H = 4096, 682
rng = np.random.default_rng(731601)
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
sky=mix(A(.96,.86,.68),A(.40,.65,.83),step(-2,20,el)[:,None])
sky=mix(sky,A(.24,.47,.72),step(19,49,el)[:,None])
sky=np.broadcast_to(sky,(H,W,3)).copy()
# Each cloud is a grouping of round, unequal lobes. Their aspect is
# angular (the elevation and azimuth mapping share degrees), so they
# read as cumulus rather than vertically smeared billows.
rag=noise(38+np.cos(angle)*22+elev*20,29+np.sin(angle)*22-elev*31,4)
deg=np.degrees(angle)
# Low small distant cumulus, middle banks and separated larger puffs.
# No vertical (azimuth-only) haze: each bank has an actual softly flat base.
for count,base_range,width_range,height_range in [
    (24,(4.5,7),(3.1,6.5),(1.4,2.6)),
    (12,(8,12),(7.8,14),(3.0,5.8)),
    (8,(16,23),(11,18),(4,8)),
]:
    for k in range(count):
        center=-180+(k+.37)*360/count+rng.uniform(-.22,.22)*360/count
        width=rng.uniform(*width_range)
        base=rng.uniform(*base_range)
        tall=rng.uniform(*height_range)
        signed=(deg-center+180)%360-180
        # Only shade the active patch; retain the cylindrical wrap at ±180.
        cols=np.where(np.abs(signed[0])<width*1.8)[0]
        rows=np.where((el>base-1.0)&(el<base+tall*1.45))[0]
        if not len(rows) or not len(cols): continue
        x=signed[np.ix_(rows,cols)]
        y=el[rows,None]
        rough=rag[np.ix_(rows,cols)]
        shape=np.zeros_like(x); shade=np.zeros_like(x)
        for b in range(8):
            shift=width*rng.uniform(-.80,.80)
            rx=width*rng.uniform(.25,.53)
            ry=tall*rng.uniform(.24,.48)
            peak=base+ry*.66 if b<5 else base+tall*rng.uniform(.43,.72)
            rad=np.sqrt(((x-shift)/rx)**2+((y-peak)/ry)**2)
            lobe=1.-rad+.15*(rough-.5)
            shape=np.maximum(shape,step(-.075,.09,lobe))
            shade=np.maximum(shade,step(-.03,.65,lobe)*step(base,base+tall*.78,y))
        flat=step(base-.46,base+.55,y)
        glow=step(.06,.66,shade+.18*(rough-.5)+.52*step(base+.6,base+tall*.68,y))
        cloud=mix(A(.72,.69,.72),A(1.,.95,.83),glow)
        sky[np.ix_(rows,cols)]=mix(sky[np.ix_(rows,cols)],cloud,shape*flat*.98)
# Two subdued ridges, with small wooded notches along the nearer silhouette.
rows=np.arange(H,dtype=np.float32)[:,None]
for i,(h,f,tone) in enumerate([(4.6,3.2,A(.64,.67,.64)),(3.4,6.1,A(.53,.62,.45)),(2.0,9.1,A(.39,.49,.29))]):
    crest=h+2.6*(ring(f,15+i*13)-.5)+.65*(ring(f*2.6,36+i*7)-.5)
    edge=(51.-crest)/60.*H
    sky=mix(sky,tone,np.clip(rows+1-edge[None,:],0,1)*.92)
surface=Image.fromarray((np.clip(sky,0,1)*255).astype("uint8"),"RGB")
surface.save(sys.argv[1],format="WEBP",quality=88,method=6)
