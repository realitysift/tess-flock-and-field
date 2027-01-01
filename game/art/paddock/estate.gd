extends "res://game/art/paddock/orchard.gd"
## Soft late-summer oak and hawthorn, a warm brick facade, and mown parkland.
## The existing internal obstacles, their roots and the field relief stay put.

func dress_park(world)->ShaderMaterial:
    rng.seed=210601
    sprays.begin(Mesh.PRIMITIVE_TRIANGLES)
    for kind in ["crown","hedge"]:
        for clump in world.batches.get(kind,[]):
            var t:Transform3D=clump[0]
            var size:=t.basis.get_scale()
            var inside:bool=world.bounds.has_point(Vector2(t.origin.x,t.origin.z))
            var exterior:=not inside
            var site:Vector3=world.estate_site()
            if kind=="hedge" and t.origin.z<world.bounds.position.y and absf(t.origin.x-site.x)<16. and t.origin.y<2.:
                # Lower the visual hedge to reveal the facade; rails stay put.
                t.origin.y*=.54
                t=t.scaled_local(Vector3(1.,.56,1.))
                size=t.basis.get_scale()
            clump[0]=t.scaled_local(Vector3(.91,.93,.91))
            clump[1]=Color("355531").lerp(Color("7b853e"),rng.randf()*.71)
            for i in (7 if kind=="crown" and exterior else 4):
                var axis:=Vector3.RIGHT.rotated(Vector3.UP,i*N.GOLDEN_ANGLE+t.origin.x)
                var radial:=.33 if exterior else .23
                var root:=t.origin+Vector3(axis.x*size.x*radial,-size.y*.19+(i%3)*size.y*.11,axis.z*size.z*radial)
                var rise:=Vector3.UP*size.y*.38+axis*size.x*(.11 if exterior else .035)
                var tint:=Color(.40,.60,.29).lerp(Color(.78,.77,.37),rng.randf()*.68)
                card(root,axis.cross(Vector3.UP)*size.x*(.58 if exterior else .36),rise,LEAF,tint,t.origin)
    var material:=finish_cards(world,"EstateOak",false)
    material.set_shader_parameter("spring",false)
    return material

static func estate_mask(world,level:Dictionary,area:Rect2)->Image:
    var image:=grass_mask(world,level,area)
    var cell:=area.size/Vector2(image.get_size())
    for y in image.get_height():
        for x in image.get_width():
            var p:=area.position+(Vector2(x,y)+Vector2(.5,.5))*cell
            var c:=image.get_pixel(x,y)
            var folds:=sin(p.x*.23+sin(p.y*.16)*1.3)+.52*cos(p.y*.33+p.x*.10)
            c.r=clampf(.36*c.r+.61*smoothstep(-.68,.81,folds)+.025,0.,1.)
            image.set_pixel(x,y,c)
    return image

static func dress_manor(world,site:Vector3,start:Dictionary):
    var brick:=Color("aa6144")
    var stone:=Color("e2c9a6")
    for key in ["walls","roof","timber"]:
        var pieces:Array=world.batches.get(key,[])
        for i in range(start[key],pieces.size()):
            var tint:Color=pieces[i][1]
            if key=="walls":
                if tint.r>tint.g*1.23 and tint.r>tint.b*1.35:
                    pieces[i][1]=brick.lerp(tint,.29)
                else: pieces[i][1]=stone.lerp(tint,.36)
            elif key=="roof":
                pieces[i][1]=Color("595e66").lerp(tint,.26)
            elif tint.b>tint.r and tint.g>tint.r:
                pieces[i][1]=Color("6c8490").lerp(Color("c6a378"),.46 if i%4==1 else .0)
    for j in [-1,1]:
        for y in [1.9,5.0]:
            for x in [-.58,.58]:
                world._put("walls",site+Vector3(j*12.2+x,y,4.56),Vector3(.06,1.65,.05),stone)
                world._put("walls",site+Vector3(j*12.2+x,y+.14,4.56),Vector3(.94,.06,.05),stone)
            world._put("walls",site+Vector3(j*12.2,y-1.03,4.6),Vector3(2.7,.16,.24),stone)
        for y in [1.15,2.1,3.06,4.03,5.0,5.97]:
            world._put("walls",site+Vector3(j*10.38,y,3.12),Vector3(.46,.27,.22),stone)
        for x in [-.31,.31]:
            world._put("walls",site+Vector3(j*6.4+x,11.62,-.50),Vector3(.39,.55,.38),brick.darkened(.13))
    for i in 7:
        var x:float=(i-3)*2.55
        for y in [1.9,5.15]:
            if i==3 and y<2.: continue
            world._put("walls",site+Vector3(x,y-1.13,3.15),Vector3(1.63,.15,.24),stone)
            world._put("walls",site+Vector3(x,y+1.15,3.12),Vector3(1.62,.15,.20),stone)
