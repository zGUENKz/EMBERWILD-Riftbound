extends Control
## Isolated HUD / UX preview. No production gameplay dependencies.

const PANEL := Color("#10262d")
const PANEL_HI := Color("#18343b")
const BRASS := Color("#c6a16a")
const IVORY := Color("#f0e5ce")
const MUTED := Color("#91a59f")
const TEAL := Color("#6fa9a5")
const RIFT := Color("#a47bd0")
const RED := Color("#bd6564")
const BLUE := Color("#6d9fc2")

var health := 82
var max_health := 100
var shield := 46
var max_shield := 75
var salts := 68
var ammo := 7
var reserve_ammo := 42
var vigor_cooldown := 0.0
var vigor_cooldown_max := 3.0
var selected_weapon := 0
var selected_vigor := 0
var weapons: Array[String] = ["SKY-HOOK", "BROADSIDE"]
var vigors: Array[String] = ["DEVIL'S KISS", "POSSESSION"]
var pending_weapon := ""
var pending_vigor := ""
var interact_available := false
var weapon_hold_fired := false
var vigor_hold_fired := false
var weapon_hold_timer: Timer
var vigor_hold_timer: Timer
var toast_timer: Timer
var health_label: Label
var shield_label: Label
var ammo_label: Label
var vigor_state_label: Label
var weapon_slot_buttons: Array[Button] = []
var vigor_slot_buttons: Array[Button] = []
var reload_button: Button
var interact_button: Button
var pickup_hint: Label
var status_label: Label
var scenario_panel: PanelContainer
var pause_panel: PanelContainer
var health_bar: ProgressBar
var shield_bar: ProgressBar

func _ready() -> void:
	_build_canvas()
	_build_hud()
	_build_scenario_tools()
	_refresh_all()
	_show_toast("HUD DESIGN PREVIEW  ·  MOCK DATA ONLY")

func _process(delta: float) -> void:
	if vigor_cooldown > 0.0:
		vigor_cooldown = maxf(0.0, vigor_cooldown - delta)
		_refresh_vigor_status()

func _build_canvas() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.name = "PreviewBackdrop"
	background.color = Color("#09171e")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	for i in range(1, 9):
		var line := ColorRect.new()
		line.color = Color(0.36, 0.52, 0.49, 0.10)
		line.position = Vector2(float(i) * 60.0, 0)
		line.size = Vector2(1, 270)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(line)
	var floor_band := ColorRect.new()
	floor_band.color = Color("#0d2027")
	floor_band.anchor_top = 0.60
	floor_band.anchor_bottom = 1.0
	floor_band.anchor_right = 1.0
	floor_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(floor_band)
	var rule := ColorRect.new()
	rule.color = Color(0.78, 0.63, 0.40, 0.42)
	rule.anchor_left = 0.02
	rule.anchor_right = 0.98
	rule.anchor_top = 0.60
	rule.anchor_bottom = 0.60
	rule.offset_bottom = 1
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rule)

func _build_hud() -> void:
	var vitals := _panel("VitalsPanel", Rect2(0.018, 0.035, 0.285, 0.205))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	_content(vitals).add_child(row)
	var portrait := _panel("PortraitFrame", Rect2(), row)
	portrait.custom_minimum_size = Vector2(38, 38)
	var portrait_mark := _label("✦", 18, RED)
	portrait_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	portrait_mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_content(portrait).add_child(portrait_mark)
	var stats := VBoxContainer.new()
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.add_theme_constant_override("separation", 1)
	row.add_child(stats)
	var name_row := HBoxContainer.new()
	name_row.add_child(_label("PATHFINDER", 8, IVORY))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(spacer)
	name_row.add_child(_label("LV 12", 7, BRASS))
	stats.add_child(name_row)
	health_label = _label("", 7, IVORY)
	stats.add_child(health_label)
	health_bar = _meter(RED, 4)
	stats.add_child(health_bar)
	shield_label = _label("", 7, BLUE)
	stats.add_child(shield_label)
	shield_bar = _meter(BLUE, 3)
	stats.add_child(shield_bar)

	var zone := _label("CLOUDREACH  /  THE GRAND SPIRE", 8, IVORY)
	zone.anchor_left = 0.32
	zone.anchor_right = 0.70
	zone.anchor_top = 0.045
	zone.anchor_bottom = 0.105
	zone.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zone.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(zone)
	var objective := _panel("ObjectivePanel", Rect2(0.745, 0.245, 0.237, 0.155))
	_content(objective).add_child(_label("◇  MAIN OBJECTIVE", 7, BRASS))
	_content(objective).add_child(_label("Reach the Grand Spire", 7, IVORY))
	_content(objective).add_child(_label("◦  Find the lost signal", 6, MUTED))

	var map := _panel("MinimapPanel", Rect2(0.895, 0.035, 0.087, 0.185))
	var compass := _label("N", 7, BRASS)
	compass.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content(map).add_child(compass)
	var map_art := _label("╱─╲\n◆  │\n├─◆\n╰─╯", 8, TEAL)
	map_art.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	map_art.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	map_art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content(map).add_child(map_art)

	var pause := _button("Ⅱ", Vector2(28, 25), BRASS)
	pause.anchor_left = 0.5
	pause.anchor_right = 0.5
	pause.anchor_top = 0.025
	pause.anchor_bottom = 0.025
	pause.offset_left = -14
	pause.offset_right = 14
	pause.offset_bottom = 25
	pause.pressed.connect(_toggle_pause_panel)
	add_child(pause)

	var weapon_panel := _panel("WeaponLoadout", Rect2(0.205, 0.785, 0.285, 0.195))
	_content(weapon_panel).add_child(_label("FIREARMS  ·  2 SLOTS", 6, BRASS))
	var weapon_row := HBoxContainer.new()
	weapon_row.add_theme_constant_override("separation", 3)
	_content(weapon_panel).add_child(weapon_row)
	for i in range(2):
		var slot := _button("", Vector2(42, 32), BRASS)
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.pressed.connect(_select_weapon.bind(i))
		weapon_row.add_child(slot)
		weapon_slot_buttons.append(slot)
	var weapon_action := _button("GUN  /  HOLD TO SWAP", Vector2(0, 23), BRASS)
	weapon_action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content(weapon_panel).add_child(weapon_action)
	weapon_hold_timer = _timer(0.48)
	weapon_hold_timer.timeout.connect(_on_weapon_hold_timeout)
	weapon_action.button_down.connect(_on_weapon_button_down)
	weapon_action.button_up.connect(_on_weapon_button_up)

	var vigor_panel := _panel("VigorLoadout", Rect2(0.505, 0.785, 0.235, 0.195))
	_content(vigor_panel).add_child(_label("VIGORS  ·  2 SLOTS", 6, RIFT))
	var vigor_row := HBoxContainer.new()
	vigor_row.add_theme_constant_override("separation", 3)
	_content(vigor_panel).add_child(vigor_row)
	for i in range(2):
		var slot := _button("", Vector2(34, 32), RIFT)
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.pressed.connect(_select_vigor.bind(i))
		vigor_row.add_child(slot)
		vigor_slot_buttons.append(slot)
	var vigor_bottom := HBoxContainer.new()
	vigor_bottom.add_theme_constant_override("separation", 3)
	_content(vigor_panel).add_child(vigor_bottom)
	var vigor_cycle := _button("CYCLE / HOLD SWAP", Vector2(0, 23), RIFT)
	vigor_cycle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vigor_bottom.add_child(vigor_cycle)
	vigor_cycle.button_down.connect(_on_vigor_button_down)
	vigor_cycle.button_up.connect(_on_vigor_button_up)
	vigor_hold_timer = _timer(0.48)
	vigor_hold_timer.timeout.connect(_on_vigor_hold_timeout)
	var vigor_cast := _button("CAST", Vector2(39, 23), RIFT)
	vigor_cast.pressed.connect(_cast_vigor)
	vigor_bottom.add_child(vigor_cast)
	vigor_state_label = _label("", 6, MUTED)
	_content(vigor_panel).add_child(vigor_state_label)

	var action_panel := _panel("ActionPanel", Rect2(0.755, 0.785, 0.227, 0.195))
	var ammo_row := HBoxContainer.new()
	ammo_row.add_child(_label("AMMO", 6, BRASS))
	var ammo_spacer := Control.new()
	ammo_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ammo_row.add_child(ammo_spacer)
	ammo_label = _label("", 7, IVORY)
	ammo_row.add_child(ammo_label)
	reload_button = _button("RELOAD", Vector2(39, 17), BRASS)
	reload_button.add_theme_font_size_override("font_size", 6)
	reload_button.pressed.connect(_reload_preview)
	ammo_row.add_child(reload_button)
	_content(action_panel).add_child(ammo_row)
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 3)
	_content(action_panel).add_child(action_row)
	var fire := _button("FIRE", Vector2(0, 34), RED)
	fire.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fire.pressed.connect(_fire_weapon)
	action_row.add_child(fire)
	var melee := _button("MELEE", Vector2(0, 29), BRASS)
	melee.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	melee.pressed.connect(func() -> void: _show_toast("MELEE  ·  INPUT PREVIEW"))
	action_row.add_child(melee)
	var dodge := _button("DODGE", Vector2(0, 29), TEAL)
	dodge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dodge.pressed.connect(func() -> void: _show_toast("DODGE  ·  INPUT PREVIEW"))
	action_row.add_child(dodge)
	interact_button = _button("E  INTERACT", Vector2(0, 23), TEAL)
	interact_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	interact_button.visible = false
	interact_button.pressed.connect(func() -> void: _show_toast("INTERACT  ·  CONTEXT ACTION PREVIEW"))
	_content(action_panel).add_child(interact_button)

	var stick := _panel("ThumbstickPreview", Rect2(0.018, 0.775, 0.17, 0.205))
	var stick_center := CenterContainer.new()
	stick_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content(stick).add_child(stick_center)
	var stick_disc := _panel("StickDisc", Rect2(), stick_center)
	stick_disc.custom_minimum_size = Vector2(54, 54)
	var stick_mark := _label("✥", 17, BRASS)
	stick_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stick_mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_content(stick_disc).add_child(stick_mark)

	pickup_hint = _label("", 7, BRASS)
	pickup_hint.anchor_left = 0.20
	pickup_hint.anchor_right = 0.74
	pickup_hint.anchor_top = 0.665
	pickup_hint.anchor_bottom = 0.745
	pickup_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pickup_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pickup_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(pickup_hint)

	status_label = _label("", 7, IVORY)
	status_label.anchor_left = 0.30
	status_label.anchor_right = 0.70
	status_label.anchor_top = 0.535
	status_label.anchor_bottom = 0.59
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(status_label)
	toast_timer = _timer(2.2)
	toast_timer.timeout.connect(func() -> void: status_label.text = "")

func _build_scenario_tools() -> void:
	pause_panel = _panel("PausePreview", Rect2(0.34, 0.16, 0.32, 0.58))
	pause_panel.visible = false
	_content(pause_panel).add_child(_label("EMBERWILD  /  RIFTBOUND", 8, BRASS))
	for item in ["RESUME", "INVENTORY", "MAP / QUEST", "SETTINGS"]:
		var entry := _button(item, Vector2(0, 24), BRASS)
		entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		entry.pressed.connect(_pause_preview_action.bind(item))
		_content(pause_panel).add_child(entry)

	var test_button := _button("TEST", Vector2(35, 20), BRASS)
	test_button.anchor_left = 0.5
	test_button.anchor_right = 0.5
	test_button.anchor_top = 0.12
	test_button.anchor_bottom = 0.12
	test_button.offset_left = -17
	test_button.offset_right = 18
	test_button.offset_bottom = 20
	test_button.add_theme_font_size_override("font_size", 6)
	test_button.pressed.connect(_toggle_scenario_panel)
	add_child(test_button)
	scenario_panel = _panel("ScenarioTools", Rect2(0.32, 0.15, 0.36, 0.55))
	scenario_panel.visible = false
	_content(scenario_panel).add_child(_label("HUD SCENARIOS  /  MOCK ONLY", 7, BRASS))
	var items: Array = [
		["WEAPON DROP", Callable(self, "_scenario_weapon_drop")],
		["VIGOR DROP", Callable(self, "_scenario_vigor_drop")],
		["INTERACT TARGET", Callable(self, "_scenario_interact")],
		["ONE EMPTY SLOT", Callable(self, "_scenario_empty_slot")],
		["RESET PREVIEW", Callable(self, "_scenario_reset")]
	]
	for item in items:
		var b := _button(item[0], Vector2(0, 22), BRASS)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(item[1])
		_content(scenario_panel).add_child(b)

func _panel(node_name: String, rect: Rect2, parent: Node = null) -> PanelContainer:
	var p := PanelContainer.new()
	p.name = node_name
	p.anchor_left = rect.position.x
	p.anchor_top = rect.position.y
	p.anchor_right = rect.position.x + rect.size.x
	p.anchor_bottom = rect.position.y + rect.size.y
	p.add_theme_stylebox_override("panel", _frame(PANEL, BRASS))
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 2)
	p.add_child(content)
	var target_parent: Node = self if parent == null else parent
	target_parent.add_child(p)
	return p

func _content(panel: PanelContainer) -> VBoxContainer:
	return panel.get_child(0) as VBoxContainer

func _label(value: String, size: int, tint: Color) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", tint)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l

func _button(value: String, minimum: Vector2, edge: Color) -> Button:
	var b := Button.new()
	b.text = value
	b.custom_minimum_size = minimum
	b.add_theme_font_size_override("font_size", 7)
	b.add_theme_color_override("font_color", IVORY)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", IVORY)
	b.add_theme_stylebox_override("normal", _frame(PANEL_HI, edge))
	b.add_theme_stylebox_override("hover", _frame(Color("#29434a"), IVORY))
	b.add_theme_stylebox_override("pressed", _frame(Color("#3b3430"), edge.lightened(0.15)))
	b.add_theme_stylebox_override("focus", _frame(PANEL_HI, edge))
	return b

func _frame(fill: Color, edge: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(1)
	s.set_corner_radius_all(3)
	s.content_margin_left = 4
	s.content_margin_right = 4
	s.content_margin_top = 2
	s.content_margin_bottom = 2
	s.shadow_color = Color(0, 0, 0, 0.28)
	s.shadow_size = 2
	return s

func _meter(fill: Color, height: int) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, height)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.min_value = 0
	bar.max_value = 100
	bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#26383b")
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
	return bar

func _timer(wait: float) -> Timer:
	var t := Timer.new()
	t.one_shot = true
	t.wait_time = wait
	add_child(t)
	return t

func _refresh_all() -> void:
	health_label.text = "HP  %03d / %03d" % [health, max_health]
	shield_label.text = "SHIELD  %03d / %03d" % [shield, max_shield]
	health_bar.value = float(health) / float(max_health) * 100.0
	shield_bar.value = float(shield) / float(max_shield) * 100.0
	ammo_label.text = "%02d  /  %02d" % [ammo, reserve_ammo]
	reload_button.visible = ammo < 12 and reserve_ammo > 0
	for i in range(2):
		var weapon_name := weapons[i] if i < weapons.size() else "EMPTY"
		var vigor_name := vigors[i] if i < vigors.size() else "EMPTY"
		weapon_slot_buttons[i].text = ("▶ " if i == selected_weapon else "") + str(i + 1) + "\n" + weapon_name
		vigor_slot_buttons[i].text = ("◆ " if i == selected_vigor else "") + str(i + 1) + "\n" + vigor_name
	_refresh_vigor_status()
	_refresh_pickup_hint()

func _refresh_vigor_status() -> void:
	if is_instance_valid(vigor_state_label):
		var state := "READY" if vigor_cooldown <= 0.0 else "COOLDOWN %.1fs" % vigor_cooldown
		vigor_state_label.text = "%s  ·  %d SALTS" % [state, salts]

func _refresh_pickup_hint() -> void:
	var hints: Array[String] = []
	if not pending_weapon.is_empty():
		hints.append("FIREARM FOUND: %s  ·  %s" % [pending_weapon, "HOLD GUN TO REPLACE SLOT" if weapons.size() >= 2 else "AUTO-COLLECT INTO EMPTY SLOT"])
	if not pending_vigor.is_empty():
		hints.append("VIGOR FOUND: %s  ·  %s" % [pending_vigor, "HOLD CYCLE TO REPLACE SLOT" if vigors.size() >= 2 else "AUTO-COLLECT INTO EMPTY SLOT"])
	pickup_hint.text = "     ".join(hints)

func _show_toast(message: String) -> void:
	if not is_instance_valid(status_label):
		return
	status_label.text = message
	if is_instance_valid(toast_timer):
		toast_timer.start()

func _fire_weapon() -> void:
	if selected_weapon >= weapons.size():
		_show_toast("NO FIREARM EQUIPPED IN THIS SLOT")
		return
	if ammo <= 0:
		_show_toast("MAGAZINE EMPTY  ·  RELOAD PREVIEW")
		return
	ammo -= 1
	_refresh_all()
	_show_toast("FIRE  ·  MOCK SHOT REGISTERED")

func _reload_preview() -> void:
	var loaded := mini(12 - ammo, reserve_ammo)
	if loaded <= 0:
		_show_toast("RELOAD UNAVAILABLE")
		return
	ammo += loaded
	reserve_ammo -= loaded
	_refresh_all()
	_show_toast("RELOAD  ·  %d ROUNDS" % loaded)

func _select_weapon(index: int) -> void:
	if index >= weapons.size():
		_show_toast("EMPTY FIREARM SLOT")
		return
	selected_weapon = index
	_refresh_all()
	_show_toast("EQUIPPED  ·  " + weapons[index])

func _select_vigor(index: int) -> void:
	if index >= vigors.size():
		_show_toast("EMPTY VIGOR SLOT")
		return
	selected_vigor = index
	_refresh_all()
	_show_toast("SELECTED  ·  " + vigors[index])

func _on_weapon_button_down() -> void:
	weapon_hold_fired = false
	weapon_hold_timer.start()

func _on_weapon_button_up() -> void:
	if weapon_hold_timer.time_left > 0.0:
		weapon_hold_timer.stop()
		if not weapon_hold_fired:
			selected_weapon = (selected_weapon + 1) % 2
			_refresh_all()
			var selected_name := weapons[selected_weapon] if selected_weapon < weapons.size() else "EMPTY SLOT"
			_show_toast("FIREARM SLOT  %d  ·  %s" % [selected_weapon + 1, selected_name])

func _on_weapon_hold_timeout() -> void:
	weapon_hold_fired = true
	if pending_weapon.is_empty():
		_show_toast("NO FIREARM DROP IN RANGE")
		return
	weapons[selected_weapon] = pending_weapon
	pending_weapon = ""
	_refresh_all()
	_show_toast("FIREARM REPLACED  ·  SLOT %d" % [selected_weapon + 1])

func _on_vigor_button_down() -> void:
	vigor_hold_fired = false
	vigor_hold_timer.start()

func _on_vigor_button_up() -> void:
	if vigor_hold_timer.time_left > 0.0:
		vigor_hold_timer.stop()
		if not vigor_hold_fired:
			selected_vigor = (selected_vigor + 1) % 2
			_refresh_all()
			var selected_name := vigors[selected_vigor] if selected_vigor < vigors.size() else "EMPTY SLOT"
			_show_toast("VIGOR SLOT  %d  ·  %s" % [selected_vigor + 1, selected_name])

func _on_vigor_hold_timeout() -> void:
	vigor_hold_fired = true
	if pending_vigor.is_empty():
		_show_toast("NO VIGOR DROP IN RANGE")
		return
	vigors[selected_vigor] = pending_vigor
	pending_vigor = ""
	_refresh_all()
	_show_toast("VIGOR REPLACED  ·  SLOT %d" % [selected_vigor + 1])

func _cast_vigor() -> void:
	if selected_vigor >= vigors.size():
		_show_toast("NO VIGOR EQUIPPED IN THIS SLOT")
		return
	if vigor_cooldown > 0.0:
		_show_toast("VIGOR COOLING  ·  %.1fs" % vigor_cooldown)
		return
	if salts < 20:
		_show_toast("NOT ENOUGH SALTS")
		return
	salts -= 20
	vigor_cooldown = vigor_cooldown_max
	_refresh_all()
	_show_toast(vigors[selected_vigor] + "  ·  CAST PREVIEW")

func _toggle_scenario_panel() -> void:
	scenario_panel.visible = not scenario_panel.visible
	if scenario_panel.visible:
		pause_panel.visible = false

func _toggle_pause_panel() -> void:
	pause_panel.visible = not pause_panel.visible
	if pause_panel.visible:
		scenario_panel.visible = false

func _pause_preview_action(action: String) -> void:
	pause_panel.visible = false
	if action == "RESUME":
		_show_toast("RESUME  ·  HUD PREVIEW")
	else:
		_show_toast(action + "  ·  UI PLACEHOLDER")

func _scenario_weapon_drop() -> void:
	pending_weapon = "RIFT-CARBINE"
	if weapons.size() < 2:
		weapons.append(pending_weapon)
		pending_weapon = ""
		_show_toast("FIREARM AUTO-COLLECTED  ·  EMPTY SLOT")
	else:
		_show_toast("FIREARM NEARBY  ·  HOLD GUN TO REPLACE")
	_refresh_all()

func _scenario_vigor_drop() -> void:
	pending_vigor = "SHOCK JOCKEY"
	if vigors.size() < 2:
		vigors.append(pending_vigor)
		pending_vigor = ""
		_show_toast("VIGOR AUTO-COLLECTED  ·  EMPTY SLOT")
	else:
		_show_toast("VIGOR NEARBY  ·  HOLD CYCLE TO REPLACE")
	_refresh_all()

func _scenario_interact() -> void:
	interact_available = not interact_available
	interact_button.visible = interact_available
	_show_toast("INTERACTION TARGET IN RANGE" if interact_available else "INTERACTION TARGET CLEARED")

func _scenario_empty_slot() -> void:
	weapons.resize(1)
	vigors.resize(1)
	pending_weapon = ""
	pending_vigor = ""
	selected_weapon = 0
	selected_vigor = 0
	_refresh_all()
	_show_toast("ONE EMPTY SLOT IN EACH LOADOUT")

func _scenario_reset() -> void:
	health = 82
	shield = 46
	salts = 68
	ammo = 7
	reserve_ammo = 42
	vigor_cooldown = 0.0
	weapons = ["SKY-HOOK", "BROADSIDE"]
	vigors = ["DEVIL'S KISS", "POSSESSION"]
	selected_weapon = 0
	selected_vigor = 0
	pending_weapon = ""
	pending_vigor = ""
	interact_available = false
	interact_button.visible = false
	scenario_panel.visible = false
	_refresh_all()
	_show_toast("PREVIEW STATE RESET")
