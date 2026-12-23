extends "res://game/core/campaign_test.gd"
## Orchard Rows now ships. Keep this entry point as a no-hints regression.
func test_routes()->Dictionary:
	game.profile.patch({"hints":false,"timer":true})
	return ROUTES
