extends Node
## Title screen, pause menu and starting battles.

const KEYS := {
	"up": [KEY_W, KEY_UP], "down": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT],
	"switch": [KEY_Q, KEY_TAB], "coolant": [KEY_SPACE], "order_charge": [KEY_1], "order_hold": [KEY_2], "order_escort": [KEY_3],
	"autopilot": [KEY_T], "pause": [KEY_P, KEY_ESCAPE], "fullscreen": [KEY_F11],
}
const PAD_BUTTONS := {"switch": JOY_BUTTON_RIGHT_SHOULDER, "coolant": JOY_BUTTON_A, "pause": JOY_BUTTON_START, "order_charge": JOY_BUTTON_DPAD_UP, "order_hold": JOY_BUTTON_DPAD_LEFT, "order_escort": JOY_BUTTON_DPAD_DOWN, "autopilot": JOY_BUTTON_BACK}
const PAD_AXES := {"left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0], "up": [JOY_AXIS_LEFT_Y, -1.0], "down": [JOY_AXIS_LEFT_Y, 1.0], "aim_left": [JOY_AXIS_RIGHT_X, -1.0], "aim_right": [JOY_AXIS_RIGHT_X, 1.0], "aim_up": [JOY_AXIS_RIGHT_Y, -1.0], "aim_down": [JOY_AXIS_RIGHT_Y, 1.0], "fire": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "heavy": [JOY_AXIS_TRIGGER_LEFT, 1.0]}
const MOUSE := {"fire": MOUSE_BUTTON_LEFT, "heavy": MOUSE_BUTTON_RIGHT, "zoom_in": MOUSE_BUTTON_WHEEL_UP, "zoom_out": MOUSE_BUTTON_WHEEL_DOWN}

var ui := CanvasLayer.new()
var battle: Battle
var backdrop: Node3D
var menu: Control ## Title menus and the battle display; one at a time.
var overlay: VBoxContainer ## A dialog over a battle or the title.
var map_screen: CampaignScreen
var options := {"machine": 3, "allies": 2, "foes": 3, "difficulty": 1, "terrain": 4, "fort": 0}
var setup := {"empire": 0, "size": 1, "difficulty": 1, "fog": 0, "battles": 0}
const SIZES := [24, 42, 72]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bind_controls()
	add_child(ui)
	if "--battle" in OS.get_cmdline_user_args():
		start_battle()
	else:
		show_title()


func _bind_controls() -> void:
	var add := func(action: String, event: InputEvent) -> void:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.25)
		InputMap.action_add_event(action, event)
	for a: String in KEYS:
		for k: Key in KEYS[a]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			add.call(a, e)
	for a: String in MOUSE:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE[a]
		add.call(a, e)
	for a: String in PAD_BUTTONS:
		var e := InputEventJoypadButton.new()
		e.button_index = PAD_BUTTONS[a]
		add.call(a, e)
	for a: String in PAD_AXES:
		var e := InputEventJoypadMotion.new()
		e.axis = PAD_AXES[a][0]
		e.axis_value = PAD_AXES[a][1]
		add.call(a, e)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("fullscreen"):
		var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif event.is_action_pressed("pause") and battle and battle.over <= 0.0:
		get_viewport().set_input_as_handled()
		if get_tree().paused:
			_resume()
		else:
			_pause()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and battle and battle.over <= 0.0 and not get_tree().paused:
		_pause()


# ----- screens -----

func _clear() -> void:
	get_tree().paused = false
	for n: Node in [menu, battle, map_screen]:
		if n:
			n.queue_free()
	menu = null
	battle = null
	map_screen = null
	if overlay:
		Kit.close(overlay)
		overlay = null


func show_title() -> void:
	_clear()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sfx.music("title")
	if backdrop == null:
		_make_backdrop()
	_title_menu()


func _side_menu() -> VBoxContainer:
	if menu:
		menu.queue_free()
	var col := Kit.side(ui, 64, 460)
	menu = col.get_meta("root")
	return col


func _title_menu() -> void:
	var col := _side_menu()
	var title := Kit.heading(col, "Colossus\nFront", 92)
	title.add_theme_font_override("font", Kit.medium())
	title.add_theme_constant_override("line_spacing", -34)
	title.add_theme_constant_override("outline_size", 14)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	var saved := Campaign.exists()
	var first: Button
	if saved:
		first = Kit.button(col, "Continue campaign", _continue, true)
	var fresh := Kit.button(col, "New campaign", _campaign_menu, not saved)
	Kit.button(col, "Single battle", _battle_menu)
	Kit.choice(col, "Graphics", Settings.QUALITY_NAMES, Settings.quality, func(i: int) -> void:
		Settings.quality = i
		Settings.save()
		backdrop.queue_free()
		_make_backdrop())
	Kit.sound_buttons(col)
	Kit.button(col, "Quit", func() -> void: get_tree().quit())
	(first if first else fresh).grab_focus.call_deferred()


func _campaign_menu() -> void:
	var col := _side_menu()
	Kit.heading(col, "New campaign", 46)
	Kit.label(col, "Conquer seven tenths of the continent, or wipe out all four rival empires.", 18, Kit.PALE)
	Kit.choice(col, "Your empire", GameData.EMPIRES.map(func(e: Dictionary) -> String: return e.name), setup.empire, func(i: int) -> void:
		setup.empire = i
		_show_machine())
	Kit.choice(col, "Continent", ["Small, 24 countries", "Medium, 42 countries", "Classic, 72 countries"], setup.size, func(i: int) -> void: setup.size = i)
	Kit.choice(col, "Difficulty", GameData.DIFFICULTIES, setup.difficulty, func(i: int) -> void: setup.difficulty = i)
	Kit.choice(col, "Fog of war", ["On", "Off"], setup.fog, func(i: int) -> void: setup.fog = i)
	Kit.choice(col, "Battles", ["Ask me each time", "Always worked out"], setup.battles, func(i: int) -> void: setup.battles = i)
	if Campaign.exists():
		Kit.label(col, "Starting a new campaign replaces your saved one.", 17, Color("#ff8a5c"))
	Kit.button(col, "Start campaign", _new_campaign, true).grab_focus.call_deferred()
	Kit.button(col, "Back", _title_menu)
	_show_machine()


func _battle_menu() -> void:
	var col := _side_menu()
	Kit.heading(col, "Single battle", 46)
	Kit.choice(col, "Your machine", GameData.MACHINES.map(func(m: Dictionary) -> String: return m.name), options.machine, func(i: int) -> void:
		options.machine = i
		_show_machine())
	var note := Label.new()
	Kit.choice(col, "Terrain", GameData.TERRAINS.map(func(t: Dictionary) -> String: return t.name), options.terrain, func(i: int) -> void:
		options.terrain = i
		note.text = GameData.TERRAINS[i].note)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 17)
	note.add_theme_color_override("font_color", Color("#e2c98c"))
	note.text = GameData.TERRAINS[options.terrain].note
	col.add_child(note)
	Kit.choice(col, "Allies", ["None", "1", "2", "3", "4", "5", "6", "7", "8", "9"], options.allies, func(i: int) -> void: options.allies = i)
	Kit.choice(col, "Enemies", ["1", "2", "3", "4", "5", "6", "7", "8", "9", "10"], options.foes - 1, func(i: int) -> void: options.foes = i + 1)
	Kit.choice(col, "Enemy fort", GameData.FORTS, options.fort, func(i: int) -> void: options.fort = i)
	Kit.choice(col, "Difficulty", GameData.DIFFICULTIES, options.difficulty, func(i: int) -> void: options.difficulty = i)
	Kit.button(col, "Start battle", start_battle, true).grab_focus.call_deferred()
	Kit.button(col, "Back", _title_menu)
	_show_machine()


# ----- battles -----

func _open_battle(plan: Dictionary) -> void:
	if backdrop:
		backdrop.queue_free()
		backdrop = null
	battle = Battle.new()
	battle.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(battle)
	battle.setup(plan)
	var hud := Hud.new()
	hud.battle = battle
	hud.text = battle.title
	hud.text_time = 2.8
	menu = Control.new()
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.add_child(hud)
	Input.mouse_mode = Input.MOUSE_MODE_CONFINED_HIDDEN
	Sfx.music("battle")
	Sfx.play("door")


func start_battle() -> void:
	_clear()
	await get_tree().process_frame
	var pick := func() -> int: return clampi(int(options.machine) + randi_range(-2, 2), 0, 8)
	var mine: Array = [options.machine]
	for i in int(options.allies):
		mine.append(pick.call())
	var foes: Array = []
	for i in int(options.foes):
		foes.append(pick.call())
	_open_battle({"mine": mine, "foes": foes, "difficulty": options.difficulty, "terrain": options.terrain, "base": {"fort": options.fort, "capitol": options.fort > 0}})
	battle.finished.connect(_on_finished)


## Plays one of the campaign's battles. Returns {} if the player leaves it to be worked out.
func _fight(b: Dictionary) -> Dictionary:
	var attacking: bool = b.attacker == map_screen.campaign.me
	var strongest_first := func(x: Dictionary, y: Dictionary) -> bool: return x.kind > y.kind
	var mine: Array = (b.attackers if attacking else b.defenders).duplicate()
	var foes: Array = (b.defenders if attacking else b.attackers).duplicate()
	mine.sort_custom(strongest_first)
	map_screen.hide()
	_open_battle({
		"mine": mine, "foes": foes,
		"mine_empire": b.attacker if attacking else b.defender, "foes_empire": b.defender if attacking else b.attacker,
		"difficulty": map_screen.campaign.difficulty, "terrain": b.terrain, "defending": not attacking,
		"base": {"fort": b.fort, "capitol": b.capitol, "factory": b.factory},
		"title": ("Take %s" if attacking else "Defend %s") % b.name,
	})
	await battle.finished
	var result := battle.outcome()
	if battle.unfinished:
		b.fort = mini(b.fort, result.fort)
		var hurt := result
		result = map_screen.campaign.work_out(b)
		result.fort = mini(b.fort, result.fort)
		result.capitol_lost = hurt.capitol_lost
		result.factory_lost = hurt.factory_lost
	battle.queue_free()
	battle = null
	menu.queue_free()
	menu = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sfx.music("map")
	map_screen.show()
	return result


func _pause() -> void:
	if overlay:
		return
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	overlay = Kit.dialog(ui, 640)
	Kit.heading(overlay, "Paused")
	Kit.label(overlay, "Move with WASD and aim with the mouse. Left button fires the main weapon, right button the heavy one. Q switches machine, Space flushes coolant once, 1 to 3 give squad orders, T toggles autopilot, the wheel zooms and F11 changes full screen. Gamepads work too.", 18)
	Kit.button(overlay, "Resume", _resume, true).grab_focus.call_deferred()
	if map_screen:
		Kit.button(overlay, "Work out the rest for me", func() -> void: _stop_battle(true))
		Kit.button(overlay, "Retreat and lose the battle", func() -> void: _stop_battle(false))
	Kit.sound_buttons(overlay)
	Kit.button(overlay, "Quit to title, and replay this round later" if map_screen else "Leave battle", show_title)


func _resume() -> void:
	Kit.close(overlay)
	overlay = null
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CONFINED_HIDDEN


func _stop_battle(work_out: bool) -> void:
	_resume()
	battle.stop(work_out)


func _on_finished(won: bool, mine: int, foes: int) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	overlay = Kit.dialog(ui, 520)
	Kit.heading(overlay, "Battle won" if won else "Battle lost")
	Kit.label(overlay, "%d of your %d machines survived. %d of %d enemies are still standing." % [mine, int(options.allies) + 1, foes, options.foes])
	Kit.button(overlay, "Fight again", start_battle, true).grab_focus.call_deferred()
	Kit.button(overlay, "Title screen", show_title)


# ----- the campaign -----

func _loading(text: String) -> void:
	var col := Kit.dialog(ui, 460)
	Kit.heading(col, text, 30).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay = col
	Sfx.play("door")
	for n in 2:
		await get_tree().process_frame


func _new_campaign() -> void:
	await _loading("Surveying the continent")
	var c := Campaign.start({"empire": setup.empire, "size": SIZES[setup.size], "difficulty": setup.difficulty, "fog": setup.fog == 0, "hands_on": setup.battles == 0})
	c.save()
	await _show_map(c)


func _continue() -> void:
	await _loading("Loading your campaign")
	var c := Campaign.load_saved()
	if c:
		await _show_map(c)
		return
	Kit.close(overlay)
	overlay = Kit.dialog(ui, 560)
	Kit.heading(overlay, "That save can't be opened", 32)
	Kit.label(overlay, "The saved campaign is damaged or from another version of the game. It stays where it is until you start a new campaign.")
	Kit.button(overlay, "Close", func() -> void:
		Kit.close(overlay)
		overlay = null, true).grab_focus.call_deferred()


func _show_map(c: Campaign) -> void:
	for e in range(-1, 5):
		await Portraits.take(self, e)
	_clear()
	if backdrop:
		backdrop.queue_free()
		backdrop = null
	map_screen = CampaignScreen.new()
	map_screen.campaign = c
	map_screen.fight = _fight
	map_screen.quit_to_title.connect(show_title)
	ui.add_child(map_screen)
	Sfx.music("map")


# ----- title scene -----

func _make_backdrop() -> void:
	backdrop = Node3D.new()
	add_child(backdrop)
	var city := City.new()
	backdrop.add_child(city)
	city.generate(20)
	var env := WorldEnvironment.new()
	env.environment = Settings.make_environment()
	backdrop.add_child(env)
	backdrop.add_child(Settings.make_moon())
	var cam := Camera3D.new()
	cam.position = Vector3(10.2, 2.3, 27.5)
	cam.fov = 46
	backdrop.add_child(cam)
	cam.look_at(Vector3(9.4, 4.6, 0))
	cam.make_current()
	var rim := SpotLight3D.new()
	rim.position = Vector3(21, 11, 4)
	backdrop.add_child(rim)
	rim.look_at(Vector3(13, 3, 14))
	rim.light_color = Color(1.0, 0.42, 0.2)
	rim.light_energy = 22.0
	rim.spot_range = 34.0
	rim.spot_angle = 40.0
	var key := SpotLight3D.new()
	key.position = Vector3(4, 9, 30)
	backdrop.add_child(key)
	key.look_at(Vector3(13, 3, 13))
	key.light_color = Color(0.7, 0.82, 1.0)
	key.light_energy = 9.0
	key.spot_range = 40.0
	key.spot_angle = 32.0
	key.shadow_enabled = true
	_show_machine()


func _show_machine() -> void:
	var old := backdrop.get_node_or_null("Star")
	if old:
		old.name = "Old"
		old.queue_free()
	var m := Mech.new()
	m.setup(options.machine, 0, GameData.EMPIRES[setup.empire].color)
	m.name = "Star"
	backdrop.add_child(m)
	m.pos = Vector2(13.4, 13.5)
	m.facing = -0.28
	m.aim = -0.42
	m.animate(0.0)


func _process(_delta: float) -> void:
	if backdrop:
		var m := backdrop.get_node_or_null("Star") as Mech
		if m:
			m.aim = -0.42 + sin(Time.get_ticks_msec() * 0.0005) * 0.2
			m.animate(0.0)
