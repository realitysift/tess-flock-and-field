extends "res://game/art/paddock/village.gd"
## The roundels and timber drying house share the village surfaces.
const CLAY:=Color("d4784e")
const CREAM:=Color("fff4d8")

func ring(y:float,h:float,lower:float,upper:float,kind:int,tint:Color):
    for i in 20:
        var a:=Vector3.BACK.rotated(Vector3.UP,i*TAU/20.)
        var b:=Vector3.BACK.rotated(Vector3.UP,(i+1)*TAU/20.)
        var base:=Vector3.UP*y
        var top:=base+Vector3.UP*h
        panel(base+a*lower,base+b*lower,top+b*upper,top+a*upper,kind,tint.darkened(.054*N.spread(i)))

func roundel(p:Vector3,i:int):
    var seat:=Transform3D(Basis.IDENTITY,p)
    site=seat
    var eaves:=7.26-.88*i
    ring(0.,.86,2.77,2.72,STONE,MORTAR)
    ring(.86,eaves-.86,2.72,2.62,STONE,CLAY if i==0 else Color("c06546"))
    ring(eaves-.21,.22,2.67,2.88,BOARD,Color("524137"))
    ring(eaves,1.3,2.9,2.18,TILE,Color("8b7b76"))
    ring(eaves+1.3,3.54,2.18,.59,TILE,Color("777585"))
    ring(eaves+4.84,1.13,.79,.91,LIME,CREAM)
    # White tail board, broad at the trailing edge.
    var wing:=Vector3(1.05,eaves+6.32,-.18)
    var end:=wing+Vector3(1.17,.54,-.22)
    panel(wing-Vector3.UP*.13,end-Vector3.UP*.36,end+Vector3.UP*.36,wing+Vector3.UP*.13,LIME,CREAM)
    # Dark vent inside the cowl, with the tail facing away from it.
    site=seat*Transform3D(Basis(Vector3.UP,-.67),Vector3.ZERO)
    face(-.35,eaves+5.0,.7,.76,.91,GLASS,Color("49443b"))
    for j in 5:
        site=seat*Transform3D(Basis(Vector3.UP,j*TAU/5.),Vector3.ZERO)
        for y in [1.73,eaves-2.31]:
            face(-.42,y,.84,1.34,2.71,GLASS,Color("344041"))
            trim(Vector3(0,y+.61,2.73),Vector3(.88,.08,.08),CREAM)
            trim(Vector3(0,y+.66,2.74),Vector3(.08,1.34,.08),CREAM)
            trim(Vector3(0,y-.06,2.7),Vector3(1.02,.16,.28),MORTAR)
        if j==1 or j==4: ivy(.21,3.15,2.82,1.71,2.97)

func skyline(plan):
    var base:Vector3=plan.landmark
    roundel(base,0)
    roundel(base+Vector3(5.7,0,-1.6),1)
    var p:Vector3=plan.cottages[1]
    var house:=Transform3D(Basis(Vector3.UP,-.08),p)
    site=house
    stone_shell(6.,3.2,4.76)
    roof(6.,3.2,4.76,2.36,Color("dd8960"))
    for i in 4:
        site=house*Transform3D(Basis(Vector3.UP,i*PI*.5),Vector3.ZERO)
        var w:=6. if i%2==0 else 3.2
        var d:=3.24 if i%2==0 else 6.04
        face(-w,.62,2*w,2.4,d,BOARD,Color("9e6449"))
        face(-w,3.02,2*w,1.74,d,LIME,CREAM)
        for j in (7 if i%2==0 else 3):
            var x:=(j-(3 if i%2==0 else 1))*1.56
            face(x-.46,3.25,.92,1.08,d+.05,GLASS,Color("314354"))
            trim(Vector3(x,3.79,d+.08),Vector3(.066,1.1,.08),CREAM)
        ivy(-w+.4,3.25,d+.11,2.24,2.73)
    site=house
    face(-1.51,0,3.02,2.86,3.31,BOARD,Color("43352f"))
    for x in [-1.57,0.,1.57]: trim(Vector3(x,1.42,3.4),Vector3(.12,2.84,.12),CREAM)
    lane(p,-.08,3.4,11.86)
