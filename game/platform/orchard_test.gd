extends "res://game/core/campaign_test.gd"
## Test-only preview. Keep the Orchard Rows fixture out of Android resources
## until its author has reviewed both the route and the mission difficulty.
const PATH:="res://tools/content/fixtures/candidates/orchard_rows.json"
const CAST:=[
	[-32,24,1],[-32,8],[-32,1],[-32,-7],[-41,0,1],[-44,-12,1],
	[-43,-19],[-38,-17],[-32,-16],[-27,-15],[-22,-16],[-16,-17],
	[-10,-3,1],[-18,6,1],[-35,4,1],[-35,-4],[-30,-5],[-25,-5],
	[-19,-6],[-13,-6],[-7,-7],[-11,1,1],[-20,-4,1],[-32,-7,1],
	[-31,-15,0.8],[-26,-13],[-21,-14],[-16,-16],[-11,-17],[-6,-17],
	[2,-17],[7,-6,1],[7,6,1],[-6,4,1],[-7,-4],[-6,-10],
	[-6,-15],[-6,-19],[-13,-26,1],[-24,-21,1],[-23,-11,0.8],[-19,-8],
	[-15,-7],[-14,-10,0.31],[-14,-15,0.32],[-13,-19,0.32],[-12,-20,0.33],[-9,-20,0.35],
	[-5,-19,0.35],[0,-18,0.35],[7,-18,0.35],[13,-19,0.35],[19,-20,0.35],[24,-21,0.35],
	[16,-17,0.8],[12,-32,1],[-10,-35,1],[-10,-26,0.7],[-5,-25],[-1,-27],
	[4,-26],[9,-26],[14,-26],[18,-26],[22,-25],[24,-22],
	[23,-8,0.9],[9,-6,1],[6,-17,1],[11,-17],[14,-17],[18,-19],
	[22,-21],[25,-22],[22,-6,1],[10,6,1],[7,19,1],[-6,23,1],
	[-8,19],[-8,12],[-8,5],[-8,-3],[-8,-9],[-8,-15],
	[-12,-22,1],[-24,-18,1],[-25,-6,1],[-17,-3,0.75],[-14,-4],[-13,-8],
	[-11,-12],[-11,-16],[-11,-19],[-22,-16,1],[-25,-29,0.9],[-18,-29],
	[-15,-26],[-11,-24],[-8,-21],[-3,-19],[2,-18],[9,-18],
	[14,-19],[19,-20],[24,-22],[16,-16,1],[6,-16,1],[-2,-25,1],
	[-11,-28,1],[-21,-25,1],[-21,-16,1],[-16,-15],[-11,-14],[-7,-15],
	[-1,-17],[6,-17],[12,-18],[18,-19],[24,-22],
]

func test_routes()->Dictionary:
	var routes:=ROUTES.duplicate(true)
	if not FileAccess.file_exists("res://content/levels/orchard_rows.json"):
		var candidate=JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if not candidate is Dictionary or candidate.id!="orchard_rows" or candidate.order!=game.levels.size()+1:
			push_error("Missing or out-of-order Orchard Rows candidate")
			return {}
		game.levels.append(candidate)
		game.refresh_jobs()
	routes.orchard_rows=CAST
	return routes
