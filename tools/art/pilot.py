"""AJ Labs original sheep. Run from repository root in Blender 4.3."""
import bpy as b, os, math, random
from mathutils import Vector
from math import sin,cos,pi
b.ops.wm.read_factory_settings(use_empty=True)
sc=b.context.scene
sc.render.fps=30
sc.frame_start=0
sc.frame_end=60
def rig_start():
    b.ops.object.armature_add(enter_editmode=True)
    global rig, bones
    rig=b.context.object
    rig.name='FlockRig'
    bones=rig.data.edit_bones
    bones.remove(bones[0])
def bone(n,a,z,parent=None):
    t=bones.new(n)
    t.head=a
    t.tail=z
    if parent: t.parent=bones[parent]
def finish():
    b.ops.object.mode_set(mode='OBJECT')
    rig.animation_data_create()
def material(n,c):
    m=b.data.materials.new(n)
    m.use_nodes=True
    p=m.node_tree.nodes['Principled BSDF']
    p.inputs['Base Color'].default_value=(*c,1)
    p.inputs['Roughness'].default_value=.83
    return m
parts=[]
def bind(o,n,m):
    o.data.materials.append(m)
    g=o.vertex_groups.new(name=n)
    g.add(range(len(o.data.vertices)),1,'REPLACE')
    for p in o.data.polygons:p.use_smooth=True
    parts.append(o)
def oval(n,m,p,r,k=2,rot=(0,0,0)):
    b.ops.mesh.primitive_ico_sphere_add(subdivisions=k,location=p)
    o=b.context.object
    o.scale=r
    o.rotation_euler=rot
    bind(o,n,m)
    return o
def join(name):
    b.ops.object.select_all(action='DESELECT')
    for o in parts:o.select_set(True)
    b.context.view_layer.objects.active=parts[0]
    b.ops.object.join()
    b.ops.object.transform_apply()
    o=b.context.object
    o.name=name
    o.parent=rig
    o.modifiers.new('Skin','ARMATURE').object=rig
def clip(name,frames,fn,step=3):
    a=b.data.actions.new(name)
    a.use_fake_user=True
    rig.animation_data.action=a
    for f in sorted(set(range(0,frames,step))|{frames}):
        for p in rig.pose.bones:
            p.rotation_mode='XYZ'
            p.rotation_euler=(0,0,0)
            p.location=(0,0,0)
        fn(rig.pose.bones,2*pi*f/frames)
        for p in rig.pose.bones:
            p.keyframe_insert('rotation_euler',frame=f)
            if p.name=='spine' or (p.name=='head' and name=='graze'):p.keyframe_insert('location',frame=f)
    rig.animation_data.action=None
def export(name):
    sc.frame_set(0)
    for p in rig.pose.bones:
        p.rotation_euler=(0,0,0)
        p.location=(0,0,0)
    b.context.preferences.filepaths.save_version=0
    b.ops.wm.save_as_mainfile(filepath=os.path.abspath('tools/art/source/'+name+'.blend'),compress=True)
    b.ops.export_scene.gltf(filepath=os.path.abspath('assets/'+name+'.glb'),export_format='GLB',export_animation_mode='ACTIONS',export_frame_range=False,export_force_sampling=False,export_yup=True)
if __name__=='__main__':
    rig_start()
    bone('root',(0,0,0),(0,0,.1))
    bone('spine',(0,-.25,.49),(0,.24,.49),'root')
    bone('head',(0,.255,.54),(0,.49,.71),'spine')
    legs=[]
    for i in [-1,1]:
        for j in [-1,1]:
            n=('f' if j==1 else 'b')+('r' if i==1 else 'l')
            legs.append((n,i,j))
            bone(n,(i*.126,j*.245,.48),(i*.126,j*.245,.21),'spine')
            bone(n+'_shin',(i*.126,j*.245,.21),(i*.126,j*.245,.04),n)
    finish()
    wool=material('Oat',(.83,.746,.59))
    face=material('Moor',(.069,.052,.045))
    ink=material('Hoof',(.009,.008,.007))
    oval('spine',wool,(0,0,.48),(.23,.421,.263),3)
    rng=random.Random(7)
    for row in range(5):
        for col in range(10):
            a=(col+row*.5)*pi/5
            d=(row-2)*.39
            q=rng.uniform(.097,.128)
            oval('spine',wool,(.145*sin(a)*cos(d),.412*sin(d),.49+.17*cos(a)*cos(d)),(q,q*1.22,q),1)
    oval('spine',wool,(0,-.392,.44),(.06,.074,.132))
    oval('head',face,(0,.38,.61),(.116,.219,.116),2,(.66,0,0))
    oval('head',face,(0,.523,.674),(.112,.17,.125),2,(-.6,0,0))
    oval('head',ink,(0,.639,.605),(.074,.054,.049))
    oval('head',wool,(0,.465,.777),(.137,.135,.085))
    for s in [-1,1]:
        oval('head',face,(s*.15,.451,.733),(.117,.043,.047),2,(0,s*.26,0))
        oval('head',ink,(s*.092,.575,.722),(.026,.026,.029))
        oval('head',wool,(s*.107,.59,.735),(.007,.007,.007),1)
    for n,i,j in legs:
        x,y=i*.126,j*.245
        oval(n,wool,(x,y,.335),(.079,.093,.171))
        oval(n+'_shin',face,(x,y,.148),(.036,.04,.137))
        oval(n+'_shin',ink,(x,y+.01,.045),(.043,.061,.045))
    def graze(p,t):
        p['head'].rotation_euler.x=-1.26+.09*sin(t)+.025*sin(4*t)
        p['head'].location=p['head'].bone.matrix_local.to_3x3().inverted() @ Vector((0,.088,-.124))
        p['head'].rotation_euler.z=.11*cos(t)
    join('KentEwe')
    clip('graze',60,graze)
    def flock(p,t):
        moving=speed>0
        p['head'].rotation_euler.x={'walk':-.31,'run':-.23,'alert':.065,'settle':-.69}[name]+.05*sin(t)
        p['head'].rotation_euler.z=.075*sin(t)
        if not moving:return
        bob=-.034+.013*sin(2*t)
        p['spine'].location.z=bob
        for n,i,j in legs:
            phase=(t/(2*pi)+([0,.5,.25,.75] if name=='walk' else [0,.5,.5,0])[['fl','fr','bl','br'].index(n)])%1
            stance=.28/(speed*frames/30)
            u=max(0,(phase-stance)/(1-stance))
            dy=.28*(.5-phase/stance) if phase<stance else -.14*cos(pi*u)
            dz=.44+bob-.065*sin(pi*u)**1.4
            dist=math.hypot(dy,dz)
            def angle(x,y):return math.acos(min(1,(dist*dist+x*x-y*y)/(2*x*dist)))
            p[n].rotation_euler.x=math.atan2(dy,dz)-j*angle(.27,.17)
            p[n+'_shin'].rotation_euler.x=j*(angle(.27,.17)+angle(.17,.27))
    for name,frames,speed in [('alert',36,0),('settle',54,0),('walk',24,1.25),('run',15,3.2)]:
        clip(name,frames,flock,1)
    export('sheep')
