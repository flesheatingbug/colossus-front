extends Node
## Plays battles with no player, as fast as possible, and reports how they went.
## Run: godot --headless --path . res://tests/simulate.tscn -- 5

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var rounds := int(args[0]) if args.size() else 4
	var failed := false
	for n in rounds:
		seed(n + 1)
		var b := Battle.new()
		add_child(b)
		b.setup({"mine": [3, 4, 8, 2, 7], "foes": [5, 6, 1, 0, 3], "seed": n + 1})
		b.set_physics_process(false)
		b.set_process(false)
		b.autopilot = true
		var result := []
		b.finished.connect(func(w: bool, a: int, f: int) -> void: result.assign([w, a, f]))
		var began := Time.get_ticks_msec()
		var steps := 0
		while result.is_empty() and steps < 26000:
			b.step(1.0 / 60.0)
			steps += 1
		var fallen := b.city.obstacles.filter(func(o: Obstacle) -> bool: return o.dead and o.is_building()).size()
		print("battle %d: %ds, result %s, buildings down %d of %d, %.2f ms a step" % [n + 1, steps / 60, result, fallen, b.city.obstacles.filter(func(o: Obstacle) -> bool: return o.is_building()).size(), float(Time.get_ticks_msec() - began) / steps])
		failed = failed or result.is_empty()
		b.queue_free()
		await get_tree().process_frame
	get_tree().quit(1 if failed else 0)
