"""Original seamless wooded Weald morning, south at both ends, north middle.
Run from repo root: python tools/art/weald_sky.py game/art/paddock/weald.webp
Uses the same cylindrical sky mapping as dawn and winter, with original pigment.
"""
import sys
import numpy as np
from PIL import Image, ImageDraw

W, H = 4096, 682
rng = np.random.default_rng(731044)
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
sky=mix(A(.98,.74,.49),A(1.,.90,.72),step(-2,14,el)[:,None])
sky=mix(sky,A(.39,.65,.86),step(14,42,el)[:,None])
sky=np.broadcast_to(sky,(H,W,3)).copy()
sun=A(.76,.423,-.49)
glow=np.clip(dx*sun[0]+dy*sun[1]+dz*sun[2],0,1)
sky+=A(.24,.10,.035)*glow[...,None]**6
# Two widely spaced cloud layers with softly shadowed painted edges.
h=.22+np.maximum(0,dy)
x=dx/h;y=dz/h
for scale,ox,oy,lo,hi,opacity in [(1.2,4,19,.47,.70,.80),(2.7,39,14,.54,.74,.61)]:
    grain=noise(x*scale+ox,y*scale+oy,5)
    shade=noise(x*scale+ox-.16,y*scale+oy+.09,5)
    edge=step(lo,hi,grain)*step(.5,8,el)[:,None]
    cloud=mix(A(.72,.80,.88),A(1.,.92,.75),step(-.075,.10,grain-shade+.035))
    sky=mix(sky,cloud,edge*opacity)
# Three deep, overlapping wooded ridges. A golden mist settles at their
# feet. Continuous angular noise wraps around the sky's join.
rows=np.arange(H,dtype=np.float32)[:,None]; cols=np.arange(W,dtype=np.float32)[None,:]
Y=lambda deg:(51.-deg)/60.*H
img=sky
haze=A(.78,.87,.81)
levels=[(10.,2.1,2.8,.60,A(.43,.59,.64)),(7.5,2.1,4.3,.42,A(.31,.50,.47)),
        (4.8,1.6,6.4,.26,A(.23,.42,.34)),(2.1,1.1,9.4,.15,A(.19,.38,.27))]
for i,(height,wave,freq,dist,tone) in enumerate(levels):
    top=height+wave*(ring(freq,14+17*i)-.5)*3.
    # Small irregular scallops on the wooded crest, not separate trees.
    top+=.30*(ring(64+13*i,7+i,3)-.5)
    under=(rows-Y(top)[None,:])/(W/360.)
    # Dense canopies with warm higher faces and broad shadowed folds.
    # Use direction, not flat image x, so the view wraps seamlessly.
    broad=noise(28+np.cos(angle)*3.5+elev*2.,18+np.sin(angle)*3.5-elev*6.,4)
    leaves=noise(43+np.cos(angle)*31+elev*39,29+np.sin(angle)*31-elev*58,3)
    paint=mix(tone*A(.66,.82,.78),tone*A(1.18,1.21,.91),step(.23,.75,broad))
    paint=mix(paint,paint*A(1.23,1.16,.92),step(.46,.77,leaves)*.72)
    veil=np.clip(dist+.47*step(.8,8.0,under),0,.94)
    rim=1.-step(.0,1.6,under)
    paint=mix(paint,A(.90,.74,.44),rim*.15)
    img=mix(img,mix(paint,haze,veil),np.clip(rows+1-Y(top)[None,:],0,1))
surface=Image.fromarray((np.clip(img,0,1)*255).astype("uint8"),"RGB")
surface.save(sys.argv[1],format="WEBP",quality=88,method=6)
