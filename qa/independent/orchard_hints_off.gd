extends "res://game/platform/orchard_test.gd"
func test_routes()->Dictionary:
	game.profile.patch({"hints":false})
	return super.test_routes()
