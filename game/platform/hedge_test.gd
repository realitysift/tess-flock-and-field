extends "res://game/core/campaign_test.gd"
## Run the same physical campaign with tutorial text disabled. Neither
## hints nor optional actions may be prerequisites for progression.
func test_routes()->Dictionary:
	game.profile.patch({"hints":false})
	return ROUTES
