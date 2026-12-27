class_name CampaignScreen
extends Control
## The map with its panels: giving orders, ending the round, and asking what to do about each battle.

signal quit_to_title

var campaign: Campaign
var fight: Callable ## Plays a battle and returns its outcome. Set by whoever makes this.
var view := MapView.new()
var selected := -1
var chosen := {} ## Ids of the machines ticked in the panel.
var sending := false
var busy := false

var _title := Label.new()
var _money := Label.new()
var _held := Label.new()
var _end: Button
var _side := PanelContainer.new()
var _scroll := ScrollContainer.new()
var _panel := VBoxContainer.new()
var _hint := Label.new()
var _dialog: VBoxContainer


func _ready() -> void:
	theme = Kit.theme()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	view.campaign = campaign
	add_child(view)
	view.picked.connect(_on_picked)
	view.cancelled.connect(_stop_sending)
	_make_bar()
	_side.add_theme_stylebox_override("panel", Kit.flat(Color(0.035, 0.041, 0.053, 0.96), Color(0.30, 0.33, 0.38), 16, 14))
	add_child(_side)
	_side.anchor_left = 1.0
	_side.anchor_right = 1.0
	_side.anchor_bottom = 1.0
	_side.offset_left = -372
	_side.offset_top = 72
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_side.add_child(_scroll)
	_panel.size_flags_horizontal = SIZE_EXPAND_FILL
	_panel.add_theme_constant_override("separation", 9)
	_scroll.add_child(_panel)
	_hint.add_theme_stylebox_override("normal", Kit.flat(Color(0.03, 0.035, 0.045, 0.88), Color(0.3, 0.33, 0.38), 14, 7))
	_hint.add_theme_font_size_override("font_size", 18)
	_hint.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_hint)
	_hint.set_anchors_preset(PRESET_BOTTOM_LEFT)
	_hint.offset_left = 18
	_hint.offset_top = -58
	_hint.offset_bottom = -18
	var homes := campaign.owned(campaign.me).filter(func(i: int) -> bool: return campaign.lands[i].capitol)
	_select(homes[0] if homes.size() else -1)


func _make_bar() -> void:
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", Kit.flat(Color(0.035, 0.041, 0.053, 0.98), Color(0.30, 0.33, 0.38), 18, 10))
	add_child(bar)
	bar.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	bar.custom_minimum_size.y = 72
	var r := Kit.row(bar, 34)
	for l: Label in [_title, _money, _held]:
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.size_flags_vertical = SIZE_EXPAND_FILL
		r.add_child(l)
	_title.add_theme_font_override("font", Kit.bold())
	_title.add_theme_font_size_override("font_size", 25)
	_title.add_theme_color_override("font_color", GameData.empire(campaign.me).color)
	_money.add_theme_color_override("font_color", Kit.AMBER)
	var gap := Control.new()
	gap.size_flags_horizontal = SIZE_EXPAND_FILL
	r.add_child(gap)
	for b: Button in [Kit.button(r, "Menu", _menu), Kit.button(r, "End round", end_round, true)]:
		b.focus_mode = FOCUS_NONE
		b.size_flags_horizontal = SIZE_FILL
		b.custom_minimum_size.x = 150
		_end = b


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_action_pressed("pause") or busy:
		return
	get_viewport().set_input_as_handled()
	if _dialog:
		_close()
	elif sending:
		_stop_sending()
	else:
		_menu()


func _save() -> void:
	if not campaign.save():
		_hint.text = "The campaign could not be saved. Check that your disk has space."


# ----- choosing -----

func _select(i: int) -> void:
	selected = i
	sending = false
	chosen.clear()
	if i >= 0 and campaign.lands[i].owner == campaign.me:
		for u: Dictionary in campaign.idle(i):
			chosen[u.id] = true
	_scroll.scroll_vertical = 0
	refresh()


func _on_picked(i: int) -> void:
	if busy or _dialog:
		return
	if sending and i >= 0 and campaign.targets(selected).has(i):
		if campaign.send(selected, i, chosen.keys()) > 0:
			Sfx.play("order")
			_save()
		else:
			Sfx.play("hot", 0.5)
		_select(selected)
		return
	Sfx.play("ui")
	_select(i)


func _stop_sending() -> void:
	if sending:
		sending = false
		refresh()


func refresh() -> void:
	var c := campaign
	_title.text = "%s, round %d" % [GameData.empire(c.me).name, c.turn]
	_money.text = "%s credits, %s a round" % [GameData.credits(c.credits[c.me]), "+" + GameData.credits(c.income(c.me))]
	_held.text = "%d of %d countries needed" % [c.owned(c.me).size(), c.goal()]
	view.selected = selected
	view.aims = c.targets(selected) if sending else {}
	view.refresh()
	_fill_panel()
	_hint.text = _advice()


func _advice() -> String:
	var c := campaign
	if sending:
		return "Click a gold country to attack it, or a green one to move there. Right-click to cancel."
	if not c.owned(c.me).any(func(i: int) -> bool: return not c.lands[i].bays.is_empty()):
		return "Start with a factory in your capitol, then build a machine."
	if selected >= 0 and c.lands[selected].owner == c.me and not c.idle(selected).is_empty():
		return "Tick the machines to send, press Send, then click where they should go."
	return "End the round when your orders are set. Battles happen then."


# ----- the side panel -----

func _part(text: String) -> void:
	var line := HSeparator.new()
	_panel.add_child(line)
	Kit.heading(_panel, text, 21)


func _action(col: Node, text: String, action: Callable, usable := true, main := false) -> Button:
	var b := Kit.button(col, text, action, main)
	b.focus_mode = FOCUS_NONE
	b.disabled = not usable
	b.add_theme_font_size_override("font_size", 17)
	b.custom_minimum_size.y = 40
	return b


func _buy(col: Node, text: String, what: String) -> void:
	var cost := campaign.price(selected, what)
	if cost < 0:
		return
	var usable: bool = campaign.credits[campaign.me] >= cost and (what != "factory" or campaign.supplied(campaign.me).has(selected))
	_action(col, "%s (%s)" % [text, GameData.credits(cost)], func() -> void:
		if campaign.buy(selected, what):
			Sfx.play("order")
			_save()
		refresh(), usable)


func _fill_panel() -> void:
	for n in _panel.get_children():
		_panel.remove_child(n)
		n.queue_free()
	if selected < 0:
		_overview()
		return
	var c := campaign
	var l: Dictionary = c.lands[selected]
	var place := c.map.countries[selected]
	var mine: bool = l.owner == c.me
	Kit.heading(_panel, place.name, 32)
	Kit.label(_panel, ("Unclaimed" if l.owner < 0 else String(GameData.empire(l.owner).name)) + (", capitol" if l.capitol else ""), 18, GameData.empire(l.owner).color)
	Kit.label(_panel, "%s. Earns %s a round." % [GameData.TERRAINS[place.terrain].name, GameData.credits(c.worth(selected))], 17, Kit.PALE)
	if mine and not c.supplied(c.me).has(selected):
		Kit.label(_panel, "Cut off from your capitols: half income, and no repairs or building.", 17, Color("#ff8a5c"))
	if not c.sees(selected):
		Kit.label(_panel, "Hidden by fog of war. Take a neighbouring country to see what is here.", 17, Kit.PALE)
		return
	_machines(l, mine)
	if mine:
		_factory(l)
		_part("Fort: %s" % String(GameData.FORTS[l.fort]).to_lower())
		Kit.label(_panel, "Its turrets fire only while a machine is stationed here.", 16, Kit.PALE)
		_buy(_panel, "%s fort" % GameData.FORTS[mini(l.fort + 1, 3)], "fort")
		_buy(_panel, "Capitol", "capitol")
	elif l.fort > 0:
		Kit.label(_panel, "%s fort." % GameData.FORTS[l.fort], 17, Kit.PALE)


func _overview() -> void:
	Kit.heading(_panel, "The continent", 30)
	Kit.label(_panel, "Hold %d of the %d countries, or wipe out every rival, to win." % [campaign.goal(), campaign.size], 17, Kit.PALE)
	for e in 5:
		var n := campaign.owned(e).size()
		Kit.label(_panel, "%s%s: %s" % [GameData.empire(e).name, " (you)" if e == campaign.me else "", "wiped out" if n == 0 else "%d %s" % [n, "country" if n == 1 else "countries"]], 18, GameData.empire(e).color)


func _machines(l: Dictionary, mine: bool) -> void:
	if l.units.is_empty():
		if mine:
			Kit.label(_panel, "No machines here. Anyone can walk in.", 17, Color("#ff8a5c"))
		return
	_part("Machines: %d of %d" % [l.units.size(), Campaign.ARMY])
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 7)
	_panel.add_child(grid)
	for u: Dictionary in l.units:
		var free: bool = mine and u.order < 0 and not u.moved
		var b := Button.new()
		b.custom_minimum_size = Vector2(106, 104)
		b.focus_mode = FOCUS_NONE
		b.toggle_mode = true
		b.disabled = not free
		b.button_pressed = free and chosen.has(u.id)
		b.tooltip_text = _facts(u.kind) + ("\n%d kills" % u.kills if u.kills else "")
		var col := VBoxContainer.new()
		col.mouse_filter = MOUSE_FILTER_IGNORE
		col.add_theme_constant_override("separation", 0)
		b.add_child(col)
		col.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 5)
		var face := Kit.picture(col, Portraits.of(u.kind, l.owner), 62)
		face.modulate.a = 1.0 if free or not mine else 0.5
		var state := " (sent)" if u.order >= 0 else (" (moved)" if u.moved else "")
		var name_tag := Kit.label(col, GameData.MACHINES[u.kind].name + state, 13, Color.WHITE)
		name_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_tag.autowrap_mode = TextServer.AUTOWRAP_OFF
		name_tag.clip_text = true
		name_tag.mouse_filter = MOUSE_FILTER_IGNORE
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size.y = 9
		bar.value = float(u.hp) * 100.0
		bar.mouse_filter = MOUSE_FILTER_IGNORE
		if u.hp < 0.35:
			bar.add_theme_stylebox_override("fill", Kit.flat(Color("#ff4a2e"), Color.BLACK, 0, 0))
		col.add_child(bar)
		var id: int = u.id
		b.toggled.connect(func(on: bool) -> void:
			Sfx.play("ui")
			if on:
				chosen[id] = true
			else:
				chosen.erase(id)
			if chosen.is_empty():
				sending = false
			refresh())
		grid.add_child(b)
	if not mine:
		return
	var r := Kit.row(_panel)
	if not campaign.idle(selected).is_empty():
		_action(r, "Choose where" if sending else "Send %d" % chosen.size(), func() -> void:
			sending = not sending
			refresh(), not chosen.is_empty(), true)
	if l.units.any(func(u: Dictionary) -> bool: return u.order >= 0):
		_action(r, "Cancel orders", func() -> void:
			campaign.recall(selected)
			_save()
			_select(selected))


func _factory(l: Dictionary) -> void:
	_part("Factory" if l.bays.is_empty() else "Factory: speed %d" % l.speed)
	if l.bays.is_empty():
		_buy(_panel, "Build factory", "factory")
		return
	var joined := campaign.supplied(campaign.me).has(selected)
	for bay: Dictionary in l.bays:
		if bay.is_empty():
			_action(_panel, "Build a machine", _choose_machine, joined)
			continue
		var r := Kit.row(_panel)
		Kit.picture(r, Portraits.of(bay.kind, campaign.me), 46)
		var n := campaign.rounds_left(bay.left, l.speed)
		var t := Kit.label(r, "%s, %s" % [GameData.MACHINES[bay.kind].name, "waiting for space" if bay.left == 0 else ("ready next round" if n == 1 else "%d rounds" % n)], 17)
		t.size_flags_horizontal = SIZE_EXPAND_FILL
		t.size_flags_vertical = SIZE_EXPAND_FILL
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_buy(_panel, "Expand to %d bays" % (l.bays.size() * 2), "bays")
	_buy(_panel, "Raise speed to %d" % (l.speed + 1), "speed")


func _facts(kind: int) -> String:
	var m: Dictionary = GameData.MACHINES[kind]
	return "%s, %s\nArmour %d, speed %d. Best on %s ground." % [GameData.WEAPONS[m.weapons[0]].name, String(GameData.WEAPONS[m.weapons[1]].name).to_lower(), m.armour, roundi(m.speed), String(GameData.TERRAINS[m.home].name).to_lower()]


# ----- dialogs -----

func _open(width: float) -> VBoxContainer:
	_close()
	_dialog = Kit.dialog(self, width)
	return _dialog


func _close() -> void:
	if _dialog:
		Kit.close(_dialog)
		_dialog = null


func _choose_machine() -> void:
	var col := _open(932)
	Kit.heading(col, "Build a machine", 34)
	Kit.label(col, "You have %s credits." % GameData.credits(campaign.credits[campaign.me]), 18, Kit.AMBER)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	col.add_child(grid)
	var speed: int = campaign.lands[selected].speed
	for kind in 9:
		var m: Dictionary = GameData.MACHINES[kind]
		var usable: bool = campaign.credits[campaign.me] >= m.cost
		var b := Button.new()
		b.custom_minimum_size = Vector2(304, 176)
		b.disabled = not usable
		grid.add_child(b)
		var r := Kit.row(b, 8)
		r.mouse_filter = MOUSE_FILTER_IGNORE
		r.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 10)
		Kit.picture(r, Portraits.of(kind, campaign.me), 92).modulate.a = 1.0 if usable else 0.4
		var words := VBoxContainer.new()
		words.mouse_filter = MOUSE_FILTER_IGNORE
		words.size_flags_horizontal = SIZE_EXPAND_FILL
		words.add_theme_constant_override("separation", 1)
		r.add_child(words)
		var n := campaign.rounds_left(m.work, speed)
		Kit.heading(words, m.name, 21)
		Kit.label(words, "%s, %d %s" % [GameData.credits(m.cost), n, "round" if n == 1 else "rounds"], 16, Kit.AMBER if usable else Color("#ff6a50"))
		Kit.label(words, _facts(kind), 14, Kit.PALE)
		for w: Control in words.get_children():
			w.mouse_filter = MOUSE_FILTER_IGNORE
		b.pressed.connect(func() -> void:
			if campaign.build(selected, kind):
				Sfx.play("order")
				_save()
			_close()
			refresh())
	Kit.button(col, "Cancel", _close)


func _menu() -> void:
	if busy:
		return
	var col := _open(620)
	Kit.heading(col, "Campaign menu", 34)
	Kit.label(col, "Your campaign saves itself after every order.", 18, Kit.PALE)
	Kit.label(col, "Countries earn credits each round, in full only while your land joins them to a capitol. Factories build machines. Send machines to attack, then end the round: when armies meet you can take command or let the battle be worked out. An empty country falls without a fight, even with a fort.", 18)
	Kit.label(col, "Drag the map to move it and use the wheel to zoom.", 18)
	Kit.button(col, "Back to the map", _close, true).grab_focus.call_deferred()
	Kit.sound_buttons(col)
	Kit.button(col, "Quit to title", func() -> void: quit_to_title.emit())


## Shows a line for each thing that happened. Long lists scroll.
func _report() -> void:
	if campaign.news.is_empty():
		return
	var col := _open(680)
	Kit.heading(col, "Round %d report" % (campaign.turn - 1), 34)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = minf(460, campaign.news.size() * 34 + 10)
	col.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(list)
	# what concerns the player comes first
	var lines := campaign.news.duplicate()
	var mine := func(n: Array) -> bool: return n[0] == campaign.me or String(n[1]).contains("you")
	for n: Array in lines.filter(mine) + lines.filter(func(n: Array) -> bool: return not mine.call(n)):
		var r := Kit.row(list, 10)
		var chip := ColorRect.new()
		chip.color = GameData.empire(n[0]).color
		chip.custom_minimum_size = Vector2(6, 0)
		r.add_child(chip)
		Kit.label(r, n[1], 18, Color.WHITE if mine.call(n) else Kit.PALE).size_flags_horizontal = SIZE_EXPAND_FILL
	Kit.button(col, "Plan round %d" % campaign.turn, _close, true).grab_focus.call_deferred()


# ----- ending the round -----

signal _answered(choice: String)


func _ask(b: Dictionary) -> String:
	var col := _open(860)
	Kit.heading(col, "Battle for %s" % b.name, 38)
	Kit.label(col, "%s. %s" % [GameData.TERRAINS[b.terrain].name, GameData.TERRAINS[b.terrain].note], 18, Kit.PALE)
	var sides := Kit.row(col, 24)
	for s: Array in [[b.attacker, b.attackers, "Attacking"], [b.defender, b.defenders, "Defending"]]:
		var half := VBoxContainer.new()
		half.size_flags_horizontal = SIZE_EXPAND_FILL
		sides.add_child(half)
		Kit.heading(half, GameData.empire(s[0]).name, 23).add_theme_color_override("font_color", GameData.empire(s[0]).color)
		var with: Array[String] = []
		if s[2] == "Defending":
			if b.fort > 0:
				with.append("a %s fort" % String(GameData.FORTS[b.fort]).to_lower())
			if b.capitol:
				with.append("a capitol")
		Kit.label(half, "%s with %d %s%s" % [s[2], s[1].size(), "machine" if s[1].size() == 1 else "machines", (", " + " and ".join(with)) if with.size() else ""], 17, Kit.PALE)
		var faces := GridContainer.new()
		faces.columns = 5
		half.add_child(faces)
		for u: Dictionary in s[1]:
			Kit.picture(faces, Portraits.of(u.kind, s[0]), 74)
	var a := campaign.strength(b.attackers)
	var d: float = campaign.strength(b.defenders) + Campaign.FORT_STRENGTH[b.fort]
	Kit.label(col, "Balance of strength: %d to %d" % [roundi(a / (a + d) * 100), 100 - roundi(a / (a + d) * 100)], 17)
	var bar := Kit.row(col, 0)
	for part: Array in [[a, b.attacker], [d, b.defender]]:
		var piece := ColorRect.new()
		piece.color = GameData.empire(part[1]).color
		piece.custom_minimum_size.y = 14
		piece.size_flags_horizontal = SIZE_EXPAND_FILL
		piece.size_flags_stretch_ratio = maxf(part[0] / (a + d), 0.01)
		bar.add_child(piece)
	var r := Kit.row(col)
	Kit.button(r, "Take command", func() -> void: _answered.emit("fight"), true).grab_focus.call_deferred()
	Kit.button(r, "Work it out for me", func() -> void: _answered.emit("auto"))
	var choice: String = await _answered
	_close()
	return choice


func end_round() -> void:
	if busy or _dialog:
		return
	busy = true
	_select(-1)
	_side.hide()
	_end.disabled = true
	_hint.text = "The round plays out..."
	Sfx.play("door")
	_save()
	campaign.begin_round()
	while true:
		var b := campaign.next_battle()
		if b.is_empty():
			break
		view.selected = b.place
		view.refresh()
		var outcome := {}
		if campaign.hands_on and await _ask(b) == "fight":
			outcome = await fight.call(b)
		if outcome.is_empty():
			outcome = campaign.work_out(b)
		campaign.resolve(b, outcome)
	var end := campaign.finish_round()
	busy = false
	_side.show()
	_end.disabled = false
	if end != "":
		Campaign.erase()
		_finale(end == "won")
		return
	_save()
	var homes := campaign.owned(campaign.me)
	var best := homes.filter(func(i: int) -> bool: return campaign.lands[i].capitol)
	_select(best[0] if best.size() else homes[0])
	_report()


func _finale(won: bool) -> void:
	_select(-1)
	var col := _open(620)
	Kit.heading(col, "The continent is yours" if won else "Your empire has fallen", 38)
	Kit.label(col, "You held %d of %d countries after %d rounds." % [campaign.owned(campaign.me).size(), campaign.size, campaign.turn - 1] if won else "You lasted %d rounds." % (campaign.turn - 1))
	Kit.button(col, "Back to title", func() -> void: quit_to_title.emit(), true).grab_focus.call_deferred()
