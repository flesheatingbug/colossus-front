extends Node
## Checks the campaign rules without graphics: whole campaigns, the map generator, and damaged saves.
## Run: godot --headless --path . res://tests/campaign.tscn -- 6

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAILED: ", what)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var count := int(args[0]) if args.size() else 6
	_test_rules()
	_test_saves()
	for n in count:
		_test_map(n + 1, [24, 42, 72][n % 3])
		_play(n + 1, [24, 42, 72][n % 3], n % 3)
	print("%d failures" % failures)
	get_tree().quit(1 if failures else 0)


func _test_map(map_seed: int, size: int) -> void:
	var began := Time.get_ticks_msec()
	var m := WorldMap.generate(map_seed, size)
	var took := Time.get_ticks_msec() - began
	check(m.countries.size() == size, "map %d has %d of %d countries" % [map_seed, m.countries.size(), size])
	check(m.reachable(0).size() == m.countries.size(), "map %d is not all connected" % map_seed)
	var names := {}
	for c in m.countries:
		names[c.name] = true
		check(m.country_at(c.pos) == c.index, "%s has its marker outside its land" % c.name)
		for k in c.borders:
			check(m.countries[k].borders.has(c.index) and k != c.index, "one-way border at %s" % c.name)
	check(names.size() == m.countries.size(), "repeated names")
	check(WorldMap.generate(map_seed, size).cells == m.cells, "the same seed gave a different map")
	print("map %d: %d countries, %d bridges, %d ms" % [map_seed, m.countries.size(), m.bridges.size(), took])


func _test_rules() -> void:
	var c := Campaign.start({"seed": 3, "size": 24})
	var home: int = c.owned(0)[0]
	check(not c.build(home, 0), "built a machine without a factory")
	check(c.buy(home, "factory") and c.credits[0] == 710, "factory price")
	check(not c.buy(home, "factory"), "bought a second factory in one country")
	check(c.build(home, 0) and not c.build(home, 0), "one bay should take one machine")
	check(not c.buy(home, "capitol"), "bought a second capitol in one country")
	check(not c.build(home, 8), "spent money that isn't there")
	c.begin_round()
	while true:
		var b := c.next_battle()
		if b.is_empty():
			break
		c.resolve(b, c.work_out(b))
	c.finish_round()
	check(c.lands[home].units.size() == 1, "the Gnat should be ready after one round")
	var to: int = c.map.countries[home].borders[0]
	c.lands[to].units = []
	c.lands[to].owner = -1
	check(c.send(home, to, [c.lands[home].units[0].id]) == 1, "could not order an attack")
	check(c.idle(home).is_empty(), "an ordered machine is still idle")
	# fort left standing, factory and capitol lost
	c.lands[to] = {"owner": 1, "units": [c.new_unit(0)], "capitol": true, "fort": 2, "bays": [{}, {}], "speed": 2}
	var b := {"attacker": 0, "defender": 1, "place": to, "name": "x", "attackers": [c.new_unit(8)], "defenders": c.lands[to].units}
	c.lands[to].units[0].hp = 0.0
	c.resolve(b, {"attacker_won": true, "fort": 1, "capitol_lost": true, "factory_lost": true})
	check(c.lands[to].owner == 0 and c.lands[to].fort == 0 and not c.lands[to].capitol and c.lands[to].bays.is_empty(), "battle damage was not applied")
	check(GameData.credits(1210) == "1,210,000" and GameData.credits(90) == "90,000" and GameData.credits(0) == "0", "credits text")


func _test_saves() -> void:
	var c := Campaign.start({"seed": 5, "size": 24, "empire": 2})
	c.credits[2] = 777
	check(c.save(), "could not save")
	var d := Campaign.load_saved()
	check(d != null and d.credits[2] == 777 and d.me == 2 and d.lands == c.lands and d.map.cells == c.map.cells, "save did not come back the same")
	var f := FileAccess.open(Campaign.PATH, FileAccess.READ)
	var good: Dictionary = f.get_var()
	f.close()
	var spoil := {
		"no lands": func(x: Dictionary) -> void: x.erase("lands"),
		"missing country": func(x: Dictionary) -> void: x.lands.pop_back(),
		"unknown machine": func(x: Dictionary) -> void: x.lands[0].units = [{"id": 1, "kind": 40, "hp": 1.0, "kills": 0, "order": -1, "moved": false, "home": -1}],
		"unknown empire": func(x: Dictionary) -> void: x.lands[0].owner = 9,
		"text for credits": func(x: Dictionary) -> void: x.credits = ["a", 1, 1, 1, 1],
		"other version": func(x: Dictionary) -> void: x.version = 99,
		"bad bay": func(x: Dictionary) -> void: x.lands[0].bays = [{"kind": 3}],
		"broken unit": func(x: Dictionary) -> void: x.lands[0].units = [5],
	}
	for what: String in spoil:
		var x := good.duplicate(true)
		spoil[what].call(x)
		check(Campaign.from_data(x) == null, "accepted a save with: " + what)
	var odd := good.duplicate(true)
	odd.lands[0].units = [{"id": 1, "kind": 4, "hp": 1.0, "kills": 0, "order": 999, "moved": false, "home": -1}]
	var fixed := Campaign.from_data(odd)
	check(fixed != null and fixed.lands[0].units[0].order == -1, "an order to nowhere should be dropped")
	for junk: PackedByteArray in [PackedByteArray(), PackedByteArray([1, 2, 3]), "not a save at all".to_utf8_buffer()]:
		var w := FileAccess.open(Campaign.PATH, FileAccess.WRITE)
		w.store_buffer(junk)
		w.close()
		check(Campaign.load_saved() == null, "accepted a file of junk")
	Campaign.erase()
	check(not Campaign.exists() and Campaign.load_saved() == null, "save not erased")


func _play(play_seed: int, size: int, difficulty: int) -> void:
	var c := Campaign.start({"seed": play_seed, "size": size, "difficulty": difficulty})
	var end := ""
	var battles := 0
	while end == "" and c.turn < 150:
		c._plan(c.me) # the player's side is played by the same rules
		c.begin_round()
		while true:
			var b := c.next_battle()
			if b.is_empty():
				break
			battles += 1
			check(b.attackers.size() <= 10 and not b.attackers.is_empty() and not b.defenders.is_empty(), "odd battle sizes")
			c.resolve(b, c.work_out(b))
		end = c.finish_round()
		var ids := {}
		for l: Dictionary in c.lands:
			check(l.units.size() <= 10, "more than ten machines in a country")
			for u: Dictionary in l.units:
				check(not ids.has(u.id), "one machine in two places")
				check(u.hp > 0.0 and u.order == -1 and not u.moved, "machine left in an odd state")
				ids[u.id] = true
		for k: int in c.credits:
			check(k >= 0, "an empire is in debt")
	check(Campaign._sound({"version": 1, "seed": c.map_seed, "size": c.size, "me": 0, "difficulty": 1, "fog": true, "hands_on": true, "turn": c.turn, "credits": c.credits, "dead": c.dead, "lands": c.lands, "next_id": c.next_id, "rng": 1}), "a real campaign fails the save check")
	print("campaign %d (%d countries, %s): %s after %d rounds, %d battles for you, lands %s" % [play_seed, size, GameData.DIFFICULTIES[difficulty], end if end else "still going", c.turn - 1, battles, range(5).map(func(e: int) -> int: return c.owned(e).size())])
