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
var menu: Control
var options := {"machine": 3, "allies": 2, "foes": 3, "difficulty": 1, "terrain": 4}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bind_controls()
	add_child(ui)
	ui.add_child(Control.new())
	(ui.get_child(0) as Control).theme = _theme()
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
	if menu:
		menu.queue_free()
		menu = null


func show_title() -> void:
	_clear()
	if battle:
		battle.queue_free()
		battle = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sfx.music("title")
	if backdrop == null:
		_make_backdrop()
	menu = _box(Vector2(64, 0), 460)
	var col := menu.get_child(1) as VBoxContainer
	var title := Label.new()
	title.text = "Colossus\nFront"
	title.add_theme_font_size_override("font_size", 92)
	title.add_theme_constant_override("line_spacing", -34)
	title.add_theme_constant_override("outline_size", 14)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	col.add_child(title)
	var machines := GameData.MACHINES.map(func(m: Dictionary) -> String: return m.name)
	_choice(col, "Your machine", machines, options.machine, func(i: int) -> void:
		options.machine = i
		_show_machine())
	var note := Label.new()
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 17)
	note.add_theme_color_override("font_color", Color("#e2c98c"))
	note.text = GameData.TERRAINS[options.terrain].note
	_choice(col, "Terrain", GameData.TERRAINS.map(func(t: Dictionary) -> String: return t.name), options.terrain, func(i: int) -> void:
		options.terrain = i
		note.text = GameData.TERRAINS[i].note)
	col.add_child(note)
	_choice(col, "Allies", ["None", "1", "2", "3", "4", "5", "6", "7", "8", "9"], options.allies, func(i: int) -> void: options.allies = i)
	_choice(col, "Enemies", ["1", "2", "3", "4", "5", "6", "7", "8", "9", "10"], options.foes - 1, func(i: int) -> void: options.foes = i + 1)
	_choice(col, "Difficulty", ["Recruit", "Commander", "Warlord"], options.difficulty, func(i: int) -> void: options.difficulty = i)
	_choice(col, "Graphics", Settings.QUALITY_NAMES, Settings.quality, func(i: int) -> void:
		Settings.quality = i
		Settings.save()
		backdrop.queue_free()
		_make_backdrop())
	_button(col, "Start battle", start_battle, true)
	_sound_buttons(col)
	_button(col, "Quit", func() -> void: get_tree().quit())


func start_battle() -> void:
	_clear()
	if backdrop:
		backdrop.queue_free()
		backdrop = null
	if battle:
		battle.queue_free()
		await get_tree().process_frame
	var pick := func() -> int: return clampi(int(options.machine) + randi_range(-2, 2), 0, 8)
	var mine: Array = [options.machine]
	for i in int(options.allies):
		mine.append(pick.call())
	var foes: Array = []
	for i in int(options.foes):
		foes.append(pick.call())
	battle = Battle.new()
	battle.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(battle)
	battle.setup({"mine": mine, "foes": foes, "difficulty": options.difficulty, "terrain": options.terrain})
	var hud := Hud.new()
	hud.battle = battle
	battle.finished.connect(_on_finished)
	menu = Control.new()
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.add_child(hud)
	Input.mouse_mode = Input.MOUSE_MODE_CONFINED_HIDDEN
	Sfx.music("battle")
	Sfx.play("door")


var overlay: Control


func _pause() -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	overlay = _box(Vector2.ZERO, 620, true)
	var col := overlay.get_child(0) as VBoxContainer
	_heading(col, "Paused")
	_text(col, "Move with WASD and aim with the mouse. Left button fires the main weapon, right button the heavy one. Q switches machine, Space flushes coolant once, 1 to 3 give squad orders, T toggles autopilot, the wheel zooms and F11 changes full screen. Gamepads work too.")
	_button(col, "Resume", _resume, true)
	_sound_buttons(col)
	_button(col, "Leave battle", func() -> void:
		overlay.queue_free()
		show_title())


func _resume() -> void:
	overlay.queue_free()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CONFINED_HIDDEN
	Sfx.play("ui")


func _on_finished(won: bool, mine: int, foes: int) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	overlay = _box(Vector2.ZERO, 520, true)
	var col := overlay.get_child(0) as VBoxContainer
	_heading(col, "Battle won" if won else "Battle lost")
	_text(col, "%d of your %d machines survived. %d of %d enemies are still standing." % [mine, int(options.allies) + 1, foes, options.foes])
	_button(col, "Fight again", func() -> void:
		overlay.queue_free()
		start_battle(), true)
	_button(col, "Title screen", func() -> void:
		overlay.queue_free()
		show_title())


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
	m.setup(options.machine, 0, GameData.EMPIRES[0].color)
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


# ----- widgets -----

func _theme() -> Theme:
	var t := Theme.new()
	t.default_font = load("res://assets/fonts/ChakraPetch-Medium.ttf")
	t.default_font_size = 20
	var style := func(bg: Color, edge: Color) -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = bg
		s.border_color = edge
		s.set_border_width_all(2)
		s.set_corner_radius_all(3)
		s.content_margin_left = 16
		s.content_margin_right = 16
		s.content_margin_top = 8
		s.content_margin_bottom = 8
		return s
	for type in ["Button", "OptionButton"]:
		t.set_stylebox("normal", type, style.call(Color(0.07, 0.08, 0.1, 0.92), Color(0.36, 0.39, 0.44)))
		t.set_stylebox("hover", type, style.call(Color(0.14, 0.16, 0.19, 0.95), Color("#ffc22e")))
		t.set_stylebox("pressed", type, style.call(Color(0.2, 0.22, 0.26, 0.95), Color("#ffc22e")))
		t.set_stylebox("focus", type, style.call(Color(0, 0, 0, 0), Color("#ffc22e")))
	t.set_stylebox("panel", "PopupMenu", style.call(Color(0.06, 0.07, 0.09), Color(0.36, 0.39, 0.44)))
	return t


func _box(at: Vector2, width: float, centred := false) -> Control:
	var holder := Control.new() if not centred else ColorRect.new()
	holder.theme = (ui.get_child(0) as Control).theme
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	if centred:
		(holder as ColorRect).color = Color(0, 0, 0, 0.62)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.custom_minimum_size.x = width
	col.set_anchors_preset(Control.PRESET_CENTER if centred else Control.PRESET_CENTER_LEFT)
	col.grow_horizontal = Control.GROW_DIRECTION_BOTH if centred else Control.GROW_DIRECTION_END
	col.grow_vertical = Control.GROW_DIRECTION_BOTH
	if not centred:
		col.offset_left = at.x
		var fade := Gradient.new()
		fade.set_color(0, Color(0.01, 0.012, 0.02, 0.94))
		fade.set_color(1, Color(0.01, 0.012, 0.02, 0.0))
		fade.set_offset(0, 0.45)
		var shade := TextureRect.new()
		shade.texture = GradientTexture2D.new()
		(shade.texture as GradientTexture2D).gradient = fade
		shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shade.set_anchors_preset(Control.PRESET_LEFT_WIDE)
		shade.offset_right = width * 1.75
		holder.add_child(shade)
	holder.add_child(col)
	ui.add_child(holder)
	return holder


func _heading(col: Control, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", load("res://assets/fonts/ChakraPetch-Bold.ttf"))
	l.add_theme_font_size_override("font_size", 46)
	col.add_child(l)


func _text(col: Control, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", Color("#d5d9df"))
	col.add_child(l)


func _button(col: Control, text: String, action: Callable, main := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 46
	b.pressed.connect(func() -> void:
		Sfx.play("ui")
		action.call())
	if main:
		var s := (ui.get_child(0) as Control).theme.get_stylebox("normal", "Button").duplicate() as StyleBoxFlat
		s.bg_color = Color("#f2b01e")
		s.border_color = Color("#ffdc7c")
		var h := s.duplicate() as StyleBoxFlat
		h.bg_color = Color("#ffc64a")
		b.add_theme_stylebox_override("normal", s)
		b.add_theme_stylebox_override("hover", h)
		b.add_theme_stylebox_override("pressed", h)
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(c, Color("#1a1300"))
		b.grab_focus.call_deferred()
	col.add_child(b)
	return b


func _choice(col: Control, label: String, items: Array, now: int, changed: Callable) -> void:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = label
	l.custom_minimum_size.x = 160
	row.add_child(l)
	var o := OptionButton.new()
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i: String in items:
		o.add_item(i)
	o.select(now)
	o.item_selected.connect(func(i: int) -> void:
		Sfx.play("ui")
		changed.call(i))
	row.add_child(o)
	col.add_child(row)


func _sound_buttons(col: Control) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)
	for id: String in ["music", "sound"]:
		var b: Button = _button(row, "", func() -> void: pass)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var show := func() -> void: b.text = "%s: %s" % [id.capitalize(), "on" if Settings.get(id) else "off"]
		show.call()
		b.pressed.connect(func() -> void:
			Settings.set(id, not Settings.get(id))
			Settings.save()
			show.call())
