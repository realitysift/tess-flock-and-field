"""Original Romney Marsh panorama: broad storm bank, gold horizon and distant light.
Run: python tools/art/marsh_sky.py game/art/paddock/marsh.webp
All noise sampled on a cylindrical wrap; no external imagery.
"""
import sys
import numpy as np
from PIL import Image, ImageDraw

W, H = 4096, 682
rng = np.random.default_rng(731701)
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
# Wide gold below a low rolling slate front. Use angular lobes (not
# vertically stretched noise); cloud edges and lighting remain painterly.
ward=(np.cos(angle+.85)+1.)*.5
grain=noise(38+np.cos(angle)*11+elev*14,30+np.sin(angle)*11-elev*13,4)
detail=noise(31+np.cos(angle)*28+elev*30,40+np.sin(angle)*28-elev*32,3)
sky=mix(A(.99,.77,.44),A(.79,.64,.53),step(1,12,el)[:,None])
sky=mix(sky,A(.40,.53,.69),step(8,40,el)[:,None])
sky=np.broadcast_to(sky,(H,W,3)).copy()
sky=mix(sky,A(1.,.84,.50),ward*(1-step(0,8,el[:,None]))*.48)
# A long, scalloped low shelf overhead, almost touching the silhouette.
base=4.0+2.1*ring(3.2,14)+1.35*np.sin(az*4+.7)+.85*ward[0]
edge=base[None,:]+1.2*(grain-.5)+.42*(detail-.5)
height=el[:,None]-edge
cover=step(-.45,.78,height)
light=step(.22,.78,grain+.07*(detail-.5))
cloud=mix(A(.22,.275,.37),A(.38,.43,.52),light)
lip=(1-step(.0,2.7,height))*(.42+.58*ward)
cloud=mix(cloud,A(.78,.65,.53),lip*.55)
sky=mix(sky,cloud,cover*.98)
# Sculpt overlapping dark thunderhead lobes from broad radii down to
# smaller wisps. The bases are soft but their rounded edges are visible.
deg=np.degrees(angle)
for count,br,wr,hr in [(11,(4.7,7.6),(16,26),(6,12)),(8,(11,19),(21,35),(13,23)),(5,(26,36),(28,41),(16,26))]:
    for k in range(count):
        centre=-180+(k+.44)*360/count+rng.uniform(-.32,.32)*360/count
        wide=rng.uniform(*wr); bottom=rng.uniform(*br); tall=rng.uniform(*hr)
        signed=(deg-centre+180)%360-180
        cols=np.where(np.abs(signed[0])<wide*1.65)[0]
        rows=np.where((el>bottom-2.5)&(el<bottom+tall*1.48))[0]
        if not len(rows) or not len(cols): continue
        x=signed[np.ix_(rows,cols)]; y=el[rows,None]
        rough=detail[np.ix_(rows,cols)]
        alpha=np.zeros_like(x); relief=np.zeros_like(x); edgeglow=np.zeros_like(x)
        for n in range(10):
            shift=wide*rng.uniform(-.84,.84)
            rx=wide*rng.uniform(.26,.70); ry=tall*rng.uniform(.25,.57)
            cy=bottom+ry*.55 if n<6 else bottom+tall*rng.uniform(.43,.75)
            # Rounded lower edges as well as the tall billows above.
            qx=(x-shift)/rx; qy=(y-cy)/ry
            rad=np.sqrt(qx*qx+qy*qy)
            lobe=1-rad+.09*(rough-.5)
            mask=step(-.13,.17,lobe)*step(bottom-1.4,bottom+.12,y)
            alpha=np.maximum(alpha,mask)
            relief=np.maximum(relief,step(-.27,.60,lobe)*(.26+.55*step(cy-ry*.55,cy+ry*.83,y)))
            edgeglow=np.maximum(edgeglow,mask*(1-step(.08,.46,lobe))*(1-step(cy-ry*.18,cy+ry*.34,y)))
        shade=step(.08,.78,relief+.11*(rough-.5)+.15)
        pigment=mix(A(.235,.285,.39),A(.45,.49,.57),shade)
        pigment=mix(pigment,A(.73,.62,.54),edgeglow*(.10+.11*ward[np.ix_(rows,cols)]))
        sky[np.ix_(rows,cols)]=mix(sky[np.ix_(rows,cols)],pigment,alpha*.83)
# A few wide shafts from the breaks, fading at the gold horizon. They're
# pigment in one static dome, not translucent full-screen passes.
for centre,width,tilt,opacity in [(-.43,.095,.023,.53),(-.10,.07,.018,.42),(.27,.11,.012,.47),(-2.74,.09,-.016,.34),(2.70,.085,.011,.34)]:
    delta=(angle-centre+np.pi)%(2*np.pi)-np.pi
    ht=el[:,None]
    ray=np.exp(-((delta-(ht-6)*tilt)/(width+.055*(1-step(0,6,ht))))**2)
    ray*=step(-1.5,.7,ht)*(1-step(4.0,10.0,ht))*(1-cover*.76)
    sky=mix(sky,A(1.,.91,.58),ray*opacity)
# The marsh is flat: distant willows and levee lines barely rise above it.
rows=np.arange(H,dtype=np.float32)[:,None]
for i,(h,f,tone) in enumerate([(1.4,6,A(.58,.62,.54)),(.6,13,A(.43,.53,.44)),(-.6,20,A(.30,.43,.32))]):
    crest=h+1.25*(ring(f,19+i*11)-.5)+.65*(ring(f*2.2,42+i*7)-.5)
    edge=(51.-crest)/60.*H
    sky=mix(sky,tone,np.clip(rows+1-edge[None,:],0,1)*.91)
Image.fromarray((np.clip(sky,0,1)*255).astype("uint8"),"RGB").save(sys.argv[1],format="WEBP",quality=88,method=6)
