extends Node
## Plays the campaign through its real screens: commands a battle, leaves one to be worked out,
## retreats from one, quits, and continues from the save.
## Run: godot --headless res://tests/flow.tscn

var failures := 0


func check(ok: bool, what: String) -> void:
	print("%s %s" % ["ok  " if ok else "FAIL", what])
	failures += 0 if ok else 1


func _until(done: Callable, seconds := 40.0) -> bool:
	var end := Time.get_ticks_msec() + seconds * 1000
	while not done.call():
		if Time.get_ticks_msec() > end:
			return false
		await get_tree().process_frame
	return true


## Runs a battle ahead by some steps, far faster than real time.
func _play(main: Node, steps: int) -> void:
	for n in steps:
		if main.battle == null or not main.battle.is_physics_processing():
			return
		main.battle.step(1.0 / 60.0)


func _ready() -> void:
	seed(7)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.setup.size = 0
	await main._new_campaign()
	check(main.map_screen != null and Campaign.exists(), "a new campaign opens the map and is saved")
	for how: String in ["fight", "auto", "leave", "retreat", "fight", "leave"]:
		await _round(main, how)
	var turn: int = main.map_screen.campaign.turn
	main.show_title()
	await get_tree().process_frame
	await main._continue()
	check(main.map_screen != null and main.map_screen.campaign.turn == turn, "continuing returns to round %d" % turn)
	# leaving in the middle of a battle goes back to the start of the round
	await _start(main)
	main.map_screen._answered.emit("fight")
	await _until(func() -> bool: return main.battle != null)
	main._pause()
	main.show_title()
	await get_tree().process_frame
	await main._continue()
	check(main.map_screen.campaign.turn == turn, "quitting mid-battle replays round %d" % turn)
	var f := FileAccess.open(Campaign.PATH, FileAccess.WRITE)
	f.store_string("damaged")
	f.close()
	main.show_title()
	await main._continue()
	check(main.map_screen == null and main.overlay != null, "a damaged save says so")
	Campaign.erase()
	print("%d failures" % failures)
	get_tree().quit(failures)


## Puts the player's machines beside a defended enemy country, attacks it, and waits for the question.
func _start(main: Node) -> bool:
	var screen: CampaignScreen = main.map_screen
	var c := screen.campaign
	if screen._dialog:
		screen._close()
	for from: int in c.owned(c.me):
		for to: int in c.map.countries[from].borders:
			if c.lands[to].owner == c.me or c.lands[to].capitol:
				continue
			c.lands[from].units = [c.new_unit(6), c.new_unit(5), c.new_unit(4)]
			c.lands[to].owner = -1 # these never march off
			c.lands[to].units = [c.new_unit(2), c.new_unit(1)]
			c.lands[to].fort = 1
			screen._select(from)
			screen.sending = true
			screen._on_picked(to)
			check(c.lands[from].units.all(func(u: Dictionary) -> bool: return u.order == to), "clicking the map sends the machines")
			screen.end_round()
			return await _until(func() -> bool: return screen._dialog != null or not screen.busy)
	return false


func _round(main: Node, how: String) -> void:
	var screen: CampaignScreen = main.map_screen
	var before := screen.campaign.turn
	await _start(main)
	var asked := 0
	while screen.busy:
		asked += 1
		screen._answered.emit("auto" if how == "auto" else "fight")
		if how != "auto":
			await _until(func() -> bool: return main.battle != null)
			main.battle.autopilot = true
			if how != "fight":
				_play(main, 600)
				await get_tree().process_frame
				if main.battle.over <= 0.0:
					main._pause()
					main._stop_battle(how == "leave")
			if not await _until(func() -> bool:
				_play(main, 120)
				return main.battle == null):
				var b: Battle = main.battle
				check(false, "the battle ends: %.0f s left, %d against %d" % [b.time_left, b.living(0).size(), b.living(1).size()])
				print(b.mechs.map(func(m: Mech) -> String: return "%s %d %s %.0f" % [m.kind.name, m.team, m.pos.round(), m.armour]))
				return
		await _until(func() -> bool: return screen._dialog != null or not screen.busy)
	check(asked > 0 and screen.campaign.turn == before + 1 and screen.is_visible_in_tree(), "round %d, %s: asked %d times, back on the map" % [before, how, asked])
