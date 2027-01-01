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
# The low break and upper slate mass are distinct. A warm opening lies
# west-northwest (same direction as the key), with a cooler sky behind it.
ward=(np.cos(angle+.85)+1.)*.5
grain=noise(40+np.cos(angle)*5+elev*2.5,30+np.sin(angle)*5-elev*3.2,5)
detail=noise(31+np.cos(angle)*15+elev*12,40+np.sin(angle)*15-elev*15,4)
sky=mix(A(.94,.76,.46),A(.51,.65,.77),step(1,22,el)[:,None])
sky=mix(sky,A(.31,.47,.67),step(22,50,el)[:,None])
sky=np.broadcast_to(sky,(H,W,3)).copy()
# Varied scalloped shelf rather than uniform horizontal strip.
base=7.0+5.5*ring(3.2,14)+2.0*np.sin(az*3+.6)+2.0*ward[0]
edge=base[None,:]+7.5*(grain-.5)+2.5*(detail-.5)
cover=step(-2.6,3.6,el[:,None]-edge)
shade=step(.22,.78,grain+.19*(detail-.5))
cloud=mix(A(.19,.25,.37),A(.57,.60,.67),shade)
lip=(1-step(0,8,el[:,None]-edge))*ward
cloud=mix(cloud,A(.83,.70,.56),lip*.62)
sky=mix(sky,cloud,cover*.97)
# A set of broad, gently broken shafts below the brightest gap. Fade
# at cloud base and horizon; no added volumetric geometry or screen blend.
for centre,width,tilt,opacity in [(-.72,.11,.016,.30),(-.47,.065,.013,.21),(-.23,.08,.009,.24),(.03,.055,.008,.14)]:
    delta=(angle-centre+np.pi)%(2*np.pi)-np.pi
    ray=np.exp(-((delta-(elev*57.3-10)*tilt)/(width+(.04*(1-step(0,12,el[:,None])))))**2)
    ray*=step(-2,2,el[:,None])*(1-step(8,17,el[:,None]))*(1-cover*.66)
    sky=mix(sky,A(1.,.85,.51),ray*opacity)
# Low dappled clouds across the bright opening, softly feathered.
band=step(.52,.78,noise(22+np.cos(angle)*12+elev*55,34+np.sin(angle)*12-elev*13,4))
band*=step(2,4.2,el[:,None])*(1-step(5,8,el[:,None]))*(1-cover)
sky=mix(sky,A(.68,.58,.54),band*.52)
# The marsh is flat: distant willows and levee lines barely rise above it.
rows=np.arange(H,dtype=np.float32)[:,None]
for i,(h,f,tone) in enumerate([(1.4,6,A(.58,.62,.54)),(.6,13,A(.43,.53,.44)),(-.6,20,A(.30,.43,.32))]):
    crest=h+1.25*(ring(f,19+i*11)-.5)+.65*(ring(f*2.2,42+i*7)-.5)
    edge=(51.-crest)/60.*H
    sky=mix(sky,tone,np.clip(rows+1-edge[None,:],0,1)*.91)
Image.fromarray((np.clip(sky,0,1)*255).astype("uint8"),"RGB").save(sys.argv[1],format="WEBP",quality=88,method=6)
