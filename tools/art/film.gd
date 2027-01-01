extends SceneTree
## Drive the real game with chase.gd's stick path. Use film.sh for video and sound.
const Chase = preload("res://game/sim/chase.gd")
var game
var path: Array
var point := 0
var ticks := 0
var finish_frames := 0
# Optional opening-only art reel. Default still demands a complete three-star win.
var clip_ticks:=0
const PAD := Vector2(170, 530)

func _initialize():
	start.call_deferred()

func start():
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] != "--test-profile" or not Chase.ROUTES.has(args[1]):
		quit(2)
		return
	var seconds:=int(OS.get_environment("FIELDS_CLIP_SECONDS"))
	if seconds!=0 and (seconds<5 or seconds>10):
		quit(2)
		return
	clip_ticks=seconds*60
	var id := args[1]
	path = Chase.ROUTES[id]
	game = preload("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	# Unlock prior jobs only in the throwaway profile. No changes to the drive.
	var index: int = game.levels.find_custom(func(level): return level.id == id)
	if index < 0:
		quit(2)
		return
	for job in game.jobs.slice(0, index):
		game.profile.best[job.id] = 1
	if id == "the_humps": game.profile.best["orchard_rows"] = 3
	game.refresh_jobs()
	game.begin(index)
	if game.screen != "active" or game.sim.level.id != id:
		quit(2)
		return
	physics_frame.connect(drive)

func drive():
	if clip_ticks>0 and game.sim.ticks>=clip_ticks:
		print("CLIPPED ", game.sim.level.id, " ticks ", game.sim.ticks, " way ", point, " dog ", game.sim.dog.p)
		quit(0)
		return
	if game.sim.won:
		finish_frames += 1
		if finish_frames == 120:
			print("FILMED ", game.sim.level.id, " ticks ", game.sim.ticks, " stars ", game.stars)
			quit(0 if game.stars == 3 else 1)
		return
	var stick = game.stick
	if stick.touch == -1:
		stick.down(1, PAD)
	while point < path.size():
		var delta: Vector2 = Vector2(path[point], path[point+1]) - game.sim.dog.p
		if delta.length() < .23 or ticks == 1300:
			point += 3
			ticks = 0
			continue
		var amount: float = path[point+2]
		var direction := delta.normalized().rotated(game.yaw)
		stick.drag(1, PAD + direction * 84 * (.085 + .915 * minf(amount, 1)), Vector2.ZERO)
		game.sprint = amount > 1.5
		game.bark = amount > 2.5
		ticks += 1
		return
	push_error("Recorded path ended before victory")
	quit(1)
