extends "res://game/core/campaign_test.gd"
## Test-only campaign extension. Never expose a fixture in an exported build.
const PATH:="res://tools/content/fixtures/candidates/hedge_bend.json"
const CAST:=[
	[-25,21,1],[-25,10],[-26,-1],[-25,-8],
	[-38,-5,1],[-39,-20,1],[-35,-19],[-32,-15],[-25,-14],
	[-22,-11],[-19,-6],[-15,-8],[-14,-14],[-9,-15],[-5,-13],[-1,-14],
	[-9,-12,1],[-18,-18,1],[-16,-26,1],[-12,-25],[-11,-20],
	[-8,-17],[-5,-15],[-1,-14],[3,-14],
	[1,-22,.85],[8,-24,.8],[9,-18],[9,-13],[9,-7],[10,-3],[13,0],[17,2],[20,3],
	[14,-5,1],[4,-2,1],[4,8,.8],[9,9],[12,8],[14,6],[18,4],[20,3]
]

func test_routes()->Dictionary:
	if not FileAccess.file_exists("res://content/levels/hedge_bend.json"):
		var candidate=JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if not candidate is Dictionary or candidate.get("order")!=4 or game.levels.size()!=3:
			push_error("Missing or out of order Hedge Bend candidate")
			return {}
		game.levels.append(candidate)
		game.refresh_jobs()
	var routes:=ROUTES.duplicate(true)
	routes.hedge_bend=[]
	for pt in CAST:
		routes.hedge_bend.append([pt[0],pt[1],pt[2] if pt.size()>2 else .45])
	return routes
