extends "res://game/core/campaign_test.gd"
## Exercise the full installed campaign with a different accessibility preset.
func test_routes()->Dictionary:
	game.profile.patch({"timer":true,"quality":"high"})
	game.quality()
	return ROUTES
