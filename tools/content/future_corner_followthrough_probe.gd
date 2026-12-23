extends SceneTree
# QA ONLY: follow-through companion to future_corner_pressure_probe.gd.
# Baseline input: 12000 identical sweep ticks, then 1200 retreat/release ticks.
# No writes to animal state; no campaign or victory claims from this probe.
# Run: godot --headless --path . --script tools/content/future_corner_followthrough_probe.gd -- <fixture-id>
const Flock = preload("res://game/sim/flock.gd")
const PRESSURE_TICKS := 12000
const RELEASE_TICKS := 1200
const REQUIRED_CLEAR := 180
const REQUIRED_CONTACT := 60

func _initialize():
	run.call_deferred()

func run():
	var args = OS.get_cmdline_user_args()
	if args.size() != 1:
		push_error("Expected one isolated corner fixture ID")
		quit(2)
		return
	var path := "res://tools/content/fixtures/alternatives/" + str(args[0]) + ".json"
	var cfg = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not cfg is Dictionary or cfg.get("sheep", []).size() != 1:
		push_error("Expected a one-sheep fixture")
		quit(2)
		return
	var sim = Flock.new()
	if not sim.setup(cfg):
		quit(2)
		return
	var bounds = cfg.bounds
	var corner := Vector2(bounds[0], bounds[3])
	var sweep := [Vector2(3.0,-3.0), Vector2(.8,-3.2), Vector2(3.2,-.8), Vector2(1.7,-1.7), Vector2(5,-.8), Vector2(.8,-5)]
	var first_pin := -1
	var last_pin := -1
	var contact_ticks := 0
	var clear_streak := 0
	var max_clear := 0
	var min_r := INF
	var r := 0.0
	for i in range(PRESSURE_TICKS + RELEASE_TICKS):
		var under_pressure := i < PRESSURE_TICKS
		var target := corner + Vector2(12,-12)
		if under_pressure:
			target = corner + sweep[0 if i < 600 else 1 + (int((i-600)/600)%5)]
		var d: Vector2 = target - sim.dog.p
		var axis := d.normalized() * clampf(d.length()*.7,0,1.0)
		var sheep_p: Vector2 = sim.sheep[0].p
		if under_pressure and sheep_p.distance_to(sim.dog.p) < 6.0 and sim.unobstructed(sheep_p, sim.dog.p):
			contact_ticks += 1
		sim.step(axis,false,false,under_pressure and i%180==0)
		r = sim.sheep[0].p.distance_to(corner)
		min_r = minf(min_r,r)
		if r < .62:
			if first_pin < 0:
				first_pin = i
			last_pin = i
			max_clear = 0
		if r > 2.5:
			clear_streak += 1
			max_clear = maxi(max_clear,clear_streak)
		else:
			clear_streak = 0
		if (i+1)%600 == 0:
			print("CORNER_TRACE ",args[0]," tick=",i+1," r=",r," dog=",sim.dog.p," contact_ticks=",contact_ticks," last_pin=",last_pin," clear_streak=",clear_streak)
	var verdict := "UNEXERCISED"
	if contact_ticks >= REQUIRED_CONTACT:
		if max_clear < REQUIRED_CLEAR or clear_streak < REQUIRED_CLEAR:
			verdict = "FAIL_NOT_SUSTAINED"
		elif first_pin >= 0:
			verdict = "RECOVERED"
		else:
			verdict = "PREVENTED"
	print("CORNER_FOLLOWTHROUGH ",args[0]," verdict=",verdict," first_pin=",first_pin," last_pin=",last_pin," contact_ticks=",contact_ticks," min_r=",min_r," final_r=",r," max_clear=",max_clear," final_clear=",clear_streak)
	quit(0 if verdict in ["RECOVERED","PREVENTED"] else 1)
