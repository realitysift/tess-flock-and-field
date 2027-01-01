"""Original seamless low Kent orchard morning, south at both ends, north middle.
Run from repo root: python tools/art/orchard_sky.py game/art/paddock/orchard.webp
Uses the same cylindrical sky mapping as dawn and winter, with original pigment.
"""
import sys
import numpy as np
from PIL import Image, ImageDraw

W, H = 4096, 682
rng = np.random.default_rng(22731)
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
# Warm cream along the low eastern sun, blue above. No hard orange stripe.
sky=mix(A(.96,.90,.76),A(.64,.81,.87),step(0,23,el)[:,None])
sky=mix(sky,A(.39,.65,.80),step(18,51,el)[:,None])
sky=np.broadcast_to(sky,(H,W,3)).copy()
sun=A(-.866,.342,-.366)
glow=np.clip(dx*sun[0]+dy*sun[1]+dz*sun[2],0,1)
sky+=A(.12,.049,-.025)*glow[...,None]**6
# Two widely spaced cloud layers with softly shadowed painted edges.
h=.22+np.maximum(0,dy)
x=dx/h;y=dz/h
for scale,ox,oy,lo,hi,opacity in [(1.2,4,19,.47,.70,.80),(2.7,39,14,.54,.74,.61)]:
    grain=noise(x*scale+ox,y*scale+oy,5)
    shade=noise(x*scale+ox-.16,y*scale+oy+.09,5)
    edge=step(lo,hi,grain)*step(.5,8,el)[:,None]
    cloud=mix(A(.77,.81,.83),A(1.,.955,.855),step(-.075,.10,grain-shade+.035))
    sky=mix(sky,cloud,edge*opacity)
# Shallow, separated folds, field quilt, orchards on the closest crests.
img=sky
rows=np.arange(H,dtype=np.float32)[:,None];cols=np.arange(W,dtype=np.float32)[None,:]
Y=lambda deg:(51.-deg)/60.*H
haze=A(.84,.858,.785)
levels=[(5.9,1.1,1.4,.68,A(.50,.63,.62)),(4.3,1.0,2.9,.48,A(.44,.56,.48)),
        (2.9,.80,5.2,.30,A(.41,.52,.32)),(1.4,.65,7.8,.12,A(.38,.47,.26))]
for i,(height,wave,freq,dist,tone) in enumerate(levels):
    top=height+wave*(ring(freq,11+17*i)-.5)*3.
    under=(rows-Y(top)[None,:])/(W/360.)
    grain=noise(cols*.063+7*i,rows*.083,3)
    parcel=noise(cols*.012+11*i,rows*.042,3)
    # Tiny parcels of young leaf, older emerald trees and spring ploughed soil.
    blocks=mix(tone*.86,tone*1.22+A(.045,.034,.0),step(.34,.65,parcel))
    vegetation=step(.44,.59,parcel+.095*np.cos(cols*.028+i))
    wood=mix(tone*A(.65,.79,.68),tone*A(1.05,1.12,.81),step(.25,.77,grain))
    blocks=mix(blocks,wood,vegetation)
    # Parallel rows turn subtly with the terrain, rather than straight stripes.
    angle_=cols*.21+rows*.23+2.4*noise(cols*.018+5*i,rows*.035,2)
    orchard=step(.30,.62,parcel)*step(.25,.65,grain)
    blocks=mix(blocks,tone*A(.79,.90,.61),orchard*step(.15,.85,np.sin(angle_))*.53)
    mist=np.clip(dist+.52*step(.2,3.0,under),0,.95)
    colour=mix(blocks,haze,mist)
    img=mix(img,colour,np.clip(rows+1-Y(top)[None,:],0,1))
# A broken nearby silhouette of blossom hedgerows and tall poplars against
# the far fields. The brush marks wrap around the panorama.
surface=Image.fromarray((np.clip(img,0,1)*255).astype("uint8"),"RGB")
s=2; y0=520; y1=610
canvas=surface.crop((0,y0,W,y1)).resize((W*s,(y1-y0)*s),Image.Resampling.BICUBIC)
draw=ImageDraw.Draw(canvas)
def dab(x,y,rx,ry,c):
    c=tuple(np.clip(np.asarray(c)*255,0,255).astype(int))
    for shift in (0,-W,W):
        q=x+shift
        if -30<q<W+30:
            draw.ellipse(tuple(round(x*s) for x in (q-rx,y-y0-ry,q+rx,y-y0+ry)),fill=c)
pattern=ring(12.4,3)
for col in range(0,W,9):
    if pattern[col]<.40: continue
    base=Y(.9 + .20*np.sin(col*.021))
    h=rng.uniform(4,11)
    colour=A(.40,.49,.31)*rng.uniform(.91,1.12)
    if rng.random()<.07: h*=2.4
    for j in range(12):
        t=rng.random();xx=col+rng.uniform(-4,4)*(1-.66*t)
        dab(xx,base-h*t,1.6+2.5*(1-t),2.1+1.4*rng.random(),colour*(.90+.26*t))
    if rng.random()<.27:
        for j in range(4):
            dab(col+rng.uniform(-4,4),base-h*rng.uniform(.42,.93),1.5,1.4,A(.79,.69,.65)*rng.uniform(.9,1.))
surface.paste(canvas.resize((W,y1-y0),Image.Resampling.LANCZOS),(0,y0))
surface.save(sys.argv[1],format="WEBP",quality=89,method=6)
