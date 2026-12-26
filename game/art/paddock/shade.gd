extends RefCounted
## One static ground wash, in the second UV channel. All three graphics
## tiers keep this layer, including Low where sun shadows are switched off.
const SIZE:=512
const SCALE:=5.0
const LIGHT:=Vector2(.848,.53)
var wash:=Image.create(SIZE,SIZE,false,Image.FORMAT_RGB8)

# Stamp a soft-edged ellipse in metres. Take the deepest tone rather
# than multiplying overlaps, especially where post, rail and hedge meet.
func dab(p:Vector2,radii:Vector2,amount:float):
    var c:=p*SCALE+Vector2.ONE*(SIZE*.5-.5)
    var r:=radii*SCALE
    for y in range(maxi(1,floori(c.y-r.y)),mini(SIZE-1,ceili(c.y+r.y))):
        var dy:=(y-c.y)/r.y
        for x in range(maxi(1,floori(c.x-r.x)),mini(SIZE-1,ceili(c.x+r.x))):
            var dx:=(x-c.x)/r.x
            var density:=amount*(1.-smoothstep(.02,1.,dx*dx+dy*dy))
            if density>1.-wash.get_pixel(x,y).r:
                wash.set_pixel(x,y,Color(1.-density,1.-density*.86,1.-density*.61))

func plant(world,border):
    wash.fill(Color.WHITE)
    for key in ["post","hedge","bale"]:
        for piece in world.batches.get(key,[]):
            var o:Vector3=piece[0].origin
            var p:=Vector2(o.x,o.z)
            if key=="post":
                dab(p,Vector2(.51,.49),.49)
                dab(p+LIGHT*.62,Vector2(.84,.68),.19)
            elif key=="hedge":
                dab(p,Vector2(1.55,1.48),.36)
                dab(p+LIGHT*1.54,Vector2(2.52,1.71),.19)
            elif o.y<1.: dab(p,Vector2(1.25,1.43),.47)
    for rail in world.batches.get("rail",[]):
        var beam:Transform3D=rail[0]
        if beam.origin.y>.4: continue
        var d:=Vector2(beam.basis.z.x,beam.basis.z.z).abs()
        dab(Vector2(beam.origin.x,beam.origin.z),d*.61+Vector2(.37,.37),.19)
    for t in border.trees:
        var p:=Vector2(t.x,t.z)
        dab(p,Vector2(1.7,1.55)*t.w,.46)
        dab(p+LIGHT*10.*t.w,Vector2(7.,5.6)*t.w,.19)
    dab(Vector2(border.apple_site.x,border.apple_site.z),Vector2(2.,2.),.46)
    # Barn, cottage and tower footprints, then the east flower bank.
    for p:Vector2 in [Vector2(-12.1,-31.8),Vector2(3,-37.5),Vector2(23,-34.5),Vector2(13,-50.5)]:
        dab(p,Vector2(8.,6.9),.5)
        dab(p+LIGHT*6.,Vector2(8.6,7.4),.24)
    for i in 17: dab(Vector2(24.81,-21+i),Vector2(1.25,1.46),.43)
    wash.generate_mipmaps()
    var turf:StandardMaterial3D=world.get_node("Pasture").material_override
    turf.detail_enabled=true
    turf.detail_uv_layer=BaseMaterial3D.DETAIL_UV_2
    turf.detail_blend_mode=BaseMaterial3D.BLEND_MODE_MUL
    turf.detail_albedo=ImageTexture.create_from_image(wash)
