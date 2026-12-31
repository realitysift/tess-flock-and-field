extends RefCounted
## Clip each stone against perpendicular bisectors in its local neighbourhood.
## One set of polygon fans for the whole wall or path, no per-stone nodes.
const N=preload("res://game/art/nature.gd")

static func seed_at(x:int,y:int)->Vector2:
    var k:=x+19*y
    return Vector2(x+.21+.58*N.spread(k),y+.21+.58*N.spread(7*x+y,.38))

static func stone(x:int,y:int,columns:int,rows:int)->PackedVector2Array:
    var centre:=seed_at(x,y)
    var poly:=PackedVector2Array([Vector2.ZERO,Vector2(columns,0),Vector2(columns,rows),Vector2(0,rows)])
    for i in range(maxi(0,x-1),mini(columns,x+2)):
        for j in range(maxi(0,y-1),mini(rows,y+2)):
            if i==x and j==y: continue
            var delta:=seed_at(i,j)-centre
            var mid:=centre+delta*.5
            var clipped:=PackedVector2Array()
            var a:=poly[-1]
            var d:=(a-mid).dot(delta)
            for b in poly:
                var e:=(b-mid).dot(delta)
                if (d>0.)!=(e>0.): clipped.append(a.lerp(b,d/(d-e)))
                if e<=0.: clipped.append(b)
                a=b
                d=e
            poly=clipped
    for i in poly.size(): poly[i]=centre.lerp(poly[i],.93)
    return poly
