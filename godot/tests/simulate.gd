extends Node
## Plays battles with no player, as fast as possible, and reports how they went.
## Later rounds add forts, and the player's side defends every other battle.
## Run: godot --headless --path . res://tests/simulate.tscn -- 5
## A second number skips that many rounds, and a third word gives the attackers the stronger side.

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var rounds := int(args[0]) if args.size() else 4
	var siege := args.size() > 2 ## Strong attackers against few defenders.
	var strong := [8, 7, 6, 5, 4, 3, 3]
	var failed := false
	var first := int(args[1]) * 5 if args.size() > 1 else 0
	for n in range(first, first + rounds * 5):
		seed(n + 1)
		var b := Battle.new()
		add_child(b)
		b.setup({"mine": strong if siege and n % 2 == 0 else [3, 4, 8, 2, 7], "foes": strong if siege and n % 2 == 1 else ([3, 1, 0] if siege else [5, 6, 1, 0, 3]), "seed": n + 1, "terrain": n % 5, "defending": n % 2 == 1, "base": {"fort": (n / 5) % 4, "capitol": n % 3 == 0, "factory": n % 4 == 0}})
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
		var fallen := b.field.obstacles.filter(func(o: Obstacle) -> bool: return o.dead).size()
		print("%-8s %3ds, result %s, obstacles down %d of %d, %.2f ms a step" % [GameData.TERRAINS[n % 5].name, steps / 60, result, fallen, b.field.obstacles.size(), float(Time.get_ticks_msec() - began) / steps])
		failed = failed or result.is_empty()
		var o := b.outcome()
		print("         %s, fort %d of %d, attackers won: %s%s" % ["defending" if b.defending else "attacking", o.fort, (n / 5) % 4, o.attacker_won, ", capitol lost" if o.capitol_lost else ""])
		b.queue_free()
		await get_tree().process_frame
	get_tree().quit(1 if failed else 0)
