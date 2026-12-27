extends RefCounted
## Nature's own layouts, for anything placed by hand or by a loop. The recipes
## and where to use them are in ART.md, "Nature's geometry". All are exact and
## repeatable: the same number always gives the same place.
const PHI:=1.61803398875
const GOLDEN_ANGLE:=2.39996322973

# Sunflower seeds. Even spacing that never lines up: flowers, trees, humps.
static func sunflower(k:int,spacing:float,turn:=0.0)->Vector2:
	return Vector2.RIGHT.rotated(turn+k*GOLDEN_ANGLE)*spacing*sqrt(k+.5)

# An even spread of numbers from 0 to 1. Use in place of random sizes, turns
# and tints: neighbours always differ, and there are no unlucky clumps.
static func spread(k:int,offset:=0.0)->float:
	return fposmod(offset+k*(PHI-1.0),1.0)

# Snail shell. Paths that curl round a hill.
static func spiral(turns:float,start:float,growth:=PHI)->Vector2:
	return Vector2.RIGHT.rotated(turns*TAU)*start*pow(growth,turns*4.0)

# Flower of Life centres: every circle passes through its neighbours'. Ring 0
# is the middle, ring n holds 6n points. Greens, orchards, barrel stacks.
static func flower_of_life(rings:int,radius:float)->PackedVector2Array:
	var out:=PackedVector2Array([Vector2.ZERO])
	for ring in range(1,rings+1):
		for side in 6:
			var from:=Vector2.RIGHT.rotated(side*TAU/6)*radius*ring
			var to:=Vector2.RIGHT.rotated((side+1)*TAU/6)*radius*ring
			for k in ring: out.append(from.lerp(to,float(k)/ring))
	return out

# Where two circles of the given width cross: a pointed church window.
# x runs from 0 at the foot of the arch to 1 at its point. Half the width.
static func arch(x:float,width:float)->float:
	var h:=x*sqrt(3.0)*.5
	return width*(sqrt(maxf(0.0,1.0-h*h))-.5)

# The way water bends. Turn left and right along a line, in radians.
static func meander(along:float,wavelength:float,sharpness:=1.0)->float:
	return sharpness*sin(along/wavelength*TAU)

# The two places along a length where a landmark sits best.
static func golden(length:float,near:=true)->float:
	return length*(2.0-PHI if near else PHI-1.0)
