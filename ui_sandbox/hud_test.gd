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
var weapon_collection: Array[String] = ["SKY-HOOK", "BROADSIDE"]
var vigor_collection: Array[String] = ["DEVIL'S KISS", "POSSESSION"]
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
var weapon_collection_label: Label
var vigor_collection_label: Label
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
	background.color = Color("#07141b")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	# Restrained architectural guides: keep the centre visually quiet.
	var upper_wash := ColorRect.new()
	upper_wash.color = Color("#10262d")
	upper_wash.anchor_right = 1.0
	upper_wash.anchor_bottom = 0.31
	upper_wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(upper_wash)
	var lower_wash := ColorRect.new()
	lower_wash.color = Color("#0b1c23")
	lower_wash.anchor_top = 0.72
	lower_wash.anchor_right = 1.0
	lower_wash.anchor_bottom = 1.0
	lower_wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lower_wash)
	var horizon := ColorRect.new()
	horizon.color = Color("#98784d")
	horizon.anchor_left = 0.025
	horizon.anchor_right = 0.975
	horizon.anchor_top = 0.72
	horizon.anchor_bottom = 0.72
	horizon.offset_bottom = 1
	horizon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(horizon)

func _build_hud() -> void:
	# TOP-LEFT: compact player vitals, like a MOBA status plate.
	var vitals := _panel("VitalsPanel", Rect2(0.018, 0.035, 0.285, 0.205))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	_content(vitals).add_child(row)
	var portrait := _panel("PortraitFrame", Rect2(), row)
	portrait.custom_minimum_size = Vector2(31, 38)
	var portrait_mark := _label("✦", 16, RED)
	portrait_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	portrait_mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_content(portrait).add_child(portrait_mark)
	var stats := VBoxContainer.new()
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.add_theme_constant_override("separation", 1)
	row.add_child(stats)
	var name_row := HBoxContainer.new()
	name_row.add_child(_label("PATHFINDER", 8, IVORY))
	var name_spacer := Control.new()
	name_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(name_spacer)
	name_row.add_child(_label("LV 12", 7, BRASS))
	stats.add_child(name_row)
	health_label = _label("", 7, IVORY)
	stats.add_child(health_label)
	health_bar = _meter(RED, 5)
	stats.add_child(health_bar)
	shield_label = _label("", 6, BLUE)
	stats.add_child(shield_label)
	shield_bar = _meter(BLUE, 3)
	stats.add_child(shield_bar)

	# TOP-CENTRE: location and objective; never cover the aiming space.
	var zone := _label("CLOUDREACH  /  THE GRAND SPIRE", 8, IVORY)
	zone.anchor_left = 0.32
	zone.anchor_right = 0.70
	zone.anchor_top = 0.035
	zone.anchor_bottom = 0.105
	zone.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zone.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(zone)
	var objective := _label("◇  REACH THE GRAND SPIRE   ·   FIND THE LOST SIGNAL", 6, MUTED)
	objective.anchor_left = 0.31
	objective.anchor_right = 0.72
	objective.anchor_top = 0.12
	objective.anchor_bottom = 0.18
	objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	objective.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(objective)

	# TOP-RIGHT: ammunition and a small minimap tile.
	var ammo_panel := _panel("AmmoPanel", Rect2(0.735, 0.035, 0.135, 0.205))
	_content(ammo_panel).add_child(_label("CURRENT FIREARM", 5, BRASS))
	ammo_label = _label("", 10, IVORY)
	ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content(ammo_panel).add_child(ammo_label)
	reload_button = _button("RELOAD", Vector2(0, 15), BRASS)
	reload_button.add_theme_font_size_override("font_size", 6)
	reload_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reload_button.pressed.connect(_reload_preview)
	_content(ammo_panel).add_child(reload_button)

	var map := _panel("MinimapPanel", Rect2(0.885, 0.035, 0.095, 0.225))
	var compass := _label("N", 6, BRASS)
	compass.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content(map).add_child(compass)
	var map_art := _label("╱─╲\n◆ │\n├─◆\n╰─╯", 7, TEAL)
	map_art.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	map_art.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	map_art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content(map).add_child(map_art)

	var pause := _button("Ⅱ", Vector2(24, 22), BRASS)
	pause.name = "PauseButton"
	pause.anchor_left = 0.71
	pause.anchor_right = 0.71
	pause.anchor_top = 0.035
	pause.anchor_bottom = 0.035
	pause.offset_left = -12
	pause.offset_right = 12
	pause.offset_bottom = 22
	pause.pressed.connect(_toggle_pause_panel)
	add_child(pause)

	# BOTTOM-LEFT: actual touch joystick widget, isolated from loadout controls.
	var joystick := Control.new()
	joystick.name = "ThumbstickPreview"
	joystick.set_script(load("res://ui_sandbox/hud_test_joystick.gd"))
	joystick.anchor_left = 0.025
	joystick.anchor_right = 0.025
	joystick.anchor_top = 0.665
	joystick.anchor_bottom = 0.665
	joystick.offset_right = 88
	joystick.offset_bottom = 88
	add_child(joystick)

	# BOTTOM-CENTRE: equipment quick slots. Slots select; hold controls cycle/swap.
	var weapon_panel := _panel("WeaponLoadout", Rect2(0.225, 0.77, 0.235, 0.22))
	weapon_collection_label = _label("", 6, BRASS)
	_content(weapon_panel).add_child(weapon_collection_label)
	var weapon_row := HBoxContainer.new()
	weapon_row.add_theme_constant_override("separation", 3)
	_content(weapon_panel).add_child(weapon_row)
	for i in range(2):
		var slot := _button("", Vector2(0, 23), BRASS)
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.pressed.connect(_select_weapon.bind(i))
		weapon_row.add_child(slot)
		weapon_slot_buttons.append(slot)
	var weapon_action := _button("GUN  ·  TAP CYCLE / HOLD SWAP", Vector2(0, 14), BRASS)
	weapon_action.add_theme_font_size_override("font_size", 5)
	weapon_action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content(weapon_panel).add_child(weapon_action)
	weapon_hold_timer = _timer(0.48)
	weapon_hold_timer.timeout.connect(_on_weapon_hold_timeout)
	weapon_action.button_down.connect(_on_weapon_button_down)
	weapon_action.button_up.connect(_on_weapon_button_up)

	var vigor_panel := _panel("VigorLoadout", Rect2(0.475, 0.77, 0.235, 0.22))
	vigor_collection_label = _label("", 6, RIFT)
	_content(vigor_panel).add_child(vigor_collection_label)
	var vigor_row := HBoxContainer.new()
	vigor_row.add_theme_constant_override("separation", 3)
	_content(vigor_panel).add_child(vigor_row)
	for i in range(2):
		var slot := _button("", Vector2(0, 23), RIFT)
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.pressed.connect(_select_vigor.bind(i))
		vigor_row.add_child(slot)
		vigor_slot_buttons.append(slot)
	var vigor_cycle := _button("VIGOR  ·  TAP CYCLE / HOLD SWAP", Vector2(0, 14), RIFT)
	vigor_cycle.add_theme_font_size_override("font_size", 5)
	vigor_cycle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content(vigor_panel).add_child(vigor_cycle)
	vigor_cycle.button_down.connect(_on_vigor_button_down)
	vigor_cycle.button_up.connect(_on_vigor_button_up)
	vigor_hold_timer = _timer(0.48)
	vigor_state_label = _label("", 5, MUTED)
	_content(vigor_panel).add_child(vigor_state_label)

	# BOTTOM-RIGHT: thumb-reach action cluster; primary actions have clear hierarchy.
	var fire := _action_button("FIRE", Vector2(54, 54), RED, Vector2(0.86, 0.74))
	fire.pressed.connect(_fire_weapon)
	var cast := _action_button("CAST", Vector2(43, 43), RIFT, Vector2(0.755, 0.69))
	cast.pressed.connect(_cast_vigor)
	var dodge := _action_button("DODGE", Vector2(41, 41), TEAL, Vector2(0.755, 0.865))
	dodge.pressed.connect(func() -> void: _show_toast("DODGE  ·  INPUT PREVIEW"))
	var melee := _action_button("MELEE", Vector2(39, 39), BRASS, Vector2(0.92, 0.90))
	melee.pressed.connect(func() -> void: _show_toast("MELEE  ·  INPUT PREVIEW"))

	interact_button = _button("INTERACT", Vector2(76, 22), TEAL)
	interact_button.name = "InteractButton"
	interact_button.anchor_left = 0.55
	interact_button.anchor_right = 0.55
	interact_button.anchor_top = 0.57
	interact_button.anchor_bottom = 0.57
	interact_button.offset_left = -38
	interact_button.offset_right = 38
	interact_button.offset_bottom = 22
	interact_button.visible = false
	interact_button.pressed.connect(func() -> void: _show_toast("INTERACT  ·  CONTEXT ACTION PREVIEW"))
	add_child(interact_button)

	pickup_hint = _label("", 6, BRASS)
	pickup_hint.anchor_left = 0.24
	pickup_hint.anchor_right = 0.72
	pickup_hint.anchor_top = 0.68
	pickup_hint.anchor_bottom = 0.75
	pickup_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pickup_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pickup_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(pickup_hint)

	status_label = _label("", 7, IVORY)
	status_label.anchor_left = 0.28
	status_label.anchor_right = 0.68
	status_label.anchor_top = 0.47
	status_label.anchor_bottom = 0.54
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(status_label)
	toast_timer = _timer(2.2)
	toast_timer.timeout.connect(func() -> void: status_label.text = "")

func _action_button(value: String, minimum: Vector2, edge: Color, anchor: Vector2) -> Button:
	var b := _button(value, minimum, edge)
	b.name = value.to_lower().capitalize() + "Button"
	b.anchor_left = anchor.x
	b.anchor_right = anchor.x
	b.anchor_top = anchor.y
	b.anchor_bottom = anchor.y
	b.offset_left = -minimum.x * 0.5
	b.offset_right = minimum.x * 0.5
	b.offset_top = -minimum.y * 0.5
	b.offset_bottom = minimum.y * 0.5
	var normal := StyleBoxFlat.new()
	normal.bg_color = PANEL_HI
	normal.border_color = edge
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(24)
	normal.content_margin_left = 2
	normal.content_margin_right = 2
	normal.content_margin_top = 2
	normal.content_margin_bottom = 2
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("#3a4140")
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", normal)
	add_child(b)
	return b

func _build_scenario_tools() -> void:
	pause_panel = _panel("PausePreview", Rect2(0.34, 0.16, 0.32, 0.58))
	pause_panel.visible = false
	_build_pause_page("MENU")

	var test_button := _button("TEST", Vector2(35, 20), BRASS)
	test_button.anchor_left = 0.5
	test_button.anchor_right = 0.5
	test_button.name = "TestButton"
	test_button.anchor_top = 0.205
	test_button.anchor_bottom = 0.205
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
	l.add_theme_color_override("font_outline_color", Color("#07151d"))
	l.add_theme_constant_override("outline_size", 1)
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
	b.add_theme_color_override("font_outline_color", Color("#07151d"))
	b.add_theme_constant_override("outline_size", 1)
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
	_refresh_collection_labels()
	reload_button.visible = ammo < 12 and reserve_ammo > 0
	for i in range(2):
		var weapon_name := weapons[i] if i < weapons.size() else "EMPTY"
		var vigor_name := vigors[i] if i < vigors.size() else "EMPTY"
		weapon_slot_buttons[i].text = ("▶ " if i == selected_weapon else "") + str(i + 1) + "\n" + weapon_name
		vigor_slot_buttons[i].text = ("◆ " if i == selected_vigor else "") + str(i + 1) + "\n" + vigor_name
	_refresh_vigor_status()
	_refresh_pickup_hint()

func _refresh_collection_labels() -> void:
	if is_instance_valid(weapon_collection_label):
		weapon_collection_label.text = "FIREARMS  ·  COLLECTION %02d" % weapon_collection.size()
	if is_instance_valid(vigor_collection_label):
		vigor_collection_label.text = "VIGORS  ·  COLLECTION %02d" % vigor_collection.size()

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
			selected_weapon = (selected_weapon + 1) % maxi(1, weapons.size())
			_refresh_all()
			var selected_name := weapons[selected_weapon] if selected_weapon < weapons.size() else "EMPTY SLOT"
			_show_toast("FIREARM SLOT  %d  ·  %s" % [selected_weapon + 1, selected_name])

func _on_weapon_hold_timeout() -> void:
	weapon_hold_fired = true
	if pending_weapon.is_empty():
		_show_toast("NO FIREARM DROP IN RANGE")
		return
	var incoming := pending_weapon
	if selected_weapon < weapons.size():
		var previous := weapons[selected_weapon]
		if not weapon_collection.has(previous):
			weapon_collection.append(previous)
		weapons[selected_weapon] = incoming
	else:
		weapons.append(incoming)
	if not weapon_collection.has(incoming):
		weapon_collection.append(incoming)
	pending_weapon = ""
	_refresh_all()
	_show_toast("FIREARM EQUIPPED  ·  PREVIOUS ITEM RETAINED IN COLLECTION")

func _on_vigor_button_down() -> void:
	vigor_hold_fired = false
	vigor_hold_timer.start()

func _on_vigor_button_up() -> void:
	if vigor_hold_timer.time_left > 0.0:
		vigor_hold_timer.stop()
		if not vigor_hold_fired:
			selected_vigor = (selected_vigor + 1) % maxi(1, vigors.size())
			_refresh_all()
			var selected_name := vigors[selected_vigor] if selected_vigor < vigors.size() else "EMPTY SLOT"
			_show_toast("VIGOR SLOT  %d  ·  %s" % [selected_vigor + 1, selected_name])

func _on_vigor_hold_timeout() -> void:
	vigor_hold_fired = true
	if pending_vigor.is_empty():
		_show_toast("NO VIGOR DROP IN RANGE")
		return
	var incoming := pending_vigor
	if selected_vigor < vigors.size():
		var previous := vigors[selected_vigor]
		if not vigor_collection.has(previous):
			vigor_collection.append(previous)
		vigors[selected_vigor] = incoming
	else:
		vigors.append(incoming)
	if not vigor_collection.has(incoming):
		vigor_collection.append(incoming)
	pending_vigor = ""
	_refresh_all()
	_show_toast("VIGOR EQUIPPED  ·  PREVIOUS ITEM RETAINED IN COLLECTION")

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

func _build_pause_page(page: String) -> void:
	var content := _content(pause_panel)
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	content.add_child(_label("EMBERWILD  /  " + page, 8, BRASS))
	if page == "MENU":
		for item in ["RESUME", "INVENTORY", "MAP / QUEST", "SETTINGS"]:
			var entry := _button(item, Vector2(0, 24), BRASS)
			entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			entry.pressed.connect(_pause_preview_action.bind(item))
			content.add_child(entry)
		return
	var rows: Array[String] = []
	match page:
		"INVENTORY":
			rows = [
				"EQUIPPED FIREARMS  ·  " + _format_items(weapons),
				"FIREARM COLLECTION  ·  " + _format_items(weapon_collection),
				"EQUIPPED VIGORS  ·  " + _format_items(vigors),
				"VIGOR COLLECTION  ·  " + _format_items(vigor_collection),
				"SALTS  ·  %d" % salts
			]
		"MAP / QUEST":
			rows = ["CLOUDREACH  /  GRAND SPIRE", "OBJECTIVE  ·  FIND THE LOST SIGNAL", "ROUTE  ·  SANCTUM GATE TO THE NORTH"]
		"SETTINGS":
			rows = ["HUD SCALE  ·  100%", "SAFE MARGINS  ·  ENABLED", "TOUCH FEEDBACK  ·  ENABLED"]
		_:
			rows = ["PREVIEW PAGE"]
	for row_text in rows:
		var row_label := _label(row_text, 6, IVORY)
		row_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		content.add_child(row_label)
	var back := _button("BACK", Vector2(0, 22), BRASS)
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.pressed.connect(_pause_preview_action.bind("BACK"))
	content.add_child(back)

func _format_items(items: Array[String]) -> String:
	return " / ".join(PackedStringArray(items))

func _pause_preview_action(action: String) -> void:
	if action == "RESUME":
		pause_panel.visible = false
		_show_toast("RESUME  ·  HUD PREVIEW")
	elif action == "BACK":
		_build_pause_page("MENU")
	else:
		_build_pause_page(action)
		_show_toast(action + "  ·  MOCK UI PREVIEW")

func _scenario_weapon_drop() -> void:
	pending_weapon = "RIFT-CARBINE"
	if weapons.size() < 2:
		weapons.append(pending_weapon)
		if not weapon_collection.has(pending_weapon):
			weapon_collection.append(pending_weapon)
		pending_weapon = ""
		_show_toast("FIREARM AUTO-COLLECTED  ·  EMPTY SLOT")
	else:
		_show_toast("FIREARM NEARBY  ·  HOLD GUN TO REPLACE")
	_refresh_all()

func _scenario_vigor_drop() -> void:
	pending_vigor = "SHOCK JOCKEY"
	if vigors.size() < 2:
		vigors.append(pending_vigor)
		if not vigor_collection.has(pending_vigor):
			vigor_collection.append(pending_vigor)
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
	weapon_collection = ["SKY-HOOK", "BROADSIDE"]
	vigor_collection = ["DEVIL'S KISS", "POSSESSION"]
	selected_weapon = 0
	selected_vigor = 0
	pending_weapon = ""
	pending_vigor = ""
	interact_available = false
	interact_button.visible = false
	scenario_panel.visible = false
	_refresh_all()
	_show_toast("PREVIEW STATE RESET")
