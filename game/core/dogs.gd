extends RefCounted
## The working dogs. Tess is the reference: her numbers are the exact values
## the 21 jobs are tested with. Everyone else gives something up to her.
const ALL=[
	{"id":"tess","name":"Tess","title":"Top dog","line":"Fast, steady and brave. The best on the farm.","pips":{"Speed":5,"Turning":5,"Bark":5,"Calm":5},"traits":{"speed":1.0,"turn":1.0,"bark":1.0,"gentle":1.0},"scale":1.0},
	{"id":"moss","name":"Moss","title":"The gentle one","line":"Sheep trust him. Slow, but he never spooks them.","pips":{"Speed":3,"Turning":4,"Bark":3,"Calm":5},"traits":{"speed":.88,"turn":.95,"bark":.80,"gentle":.94},"scale":1.05},
	{"id":"bracken","name":"Bracken","title":"The quick one","line":"Nearly as fast as Tess, with wider turns.","pips":{"Speed":5,"Turning":3,"Bark":3,"Calm":3},"traits":{"speed":.98,"turn":.80,"bark":.85,"gentle":1.08},"scale":.97},
	{"id":"fern","name":"Fern","title":"The loud one","line":"Small dog, huge bark. Quick on her paws.","pips":{"Speed":3,"Turning":5,"Bark":5,"Calm":3},"traits":{"speed":.90,"turn":1.0,"bark":.98,"gentle":1.05},"scale":.92}
]
static func find(id:String)->Dictionary:
	for dog in ALL:
		if dog.id==id: return dog
	return ALL[0]
