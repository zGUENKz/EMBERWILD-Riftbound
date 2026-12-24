extends "res://scripts/visual_slice_3d.gd"
## Standalone mobile HUD / UX / character-scale visual test.
## Inherits only the walking/camera/world presentation foundation. No enemies or combat systems are started.

const INK := Color("#081820")
const PANEL := Color("#102b33")
const HUD_BRASS := Color("#c6a16a")
const IVORY := Color("#f0e4c8")
const MUTED := Color("#9bafa8")
const HUD_RIFT := Color("#a47bd0")

var hp_value: Label
var shield_value: Label
var weapon_value: Label
var vigor_value: Label
var status_value: Label
var menu_panel: PanelContainer
var model_title: Label
var vigor_cooldown := 0.0
var demo_salts := 100
var selected_weapon := 0
var selected_vigor := 0
var weapon_names := ["SKY-HOOK", "BROADSIDE", "LONG-RANGE"]
var vigor_names := ["DEVIL'S KISS", "POSSESSION", "SHOCK JOCKEY"]

func _ready() -> void:
	super._ready()
	_build_model_gallery()
	_update_test_hud()

func _build_enemies() -> void:
	# Intentionally empty: this is a movement and presentation test, not combat.
	pass

func _build_mobile_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HUDTestLayer"
	layer.layer = 20
	add_child(layer)

	# Landscape-first touch layout: left thumb moves, right thumb acts.
	# Keep the central playfield clear and all touch targets comfortably sized.
	var vitals := _panel()
	vitals.anchor_left = 0.018
	vitals.anchor_right = 0.335
	vitals.anchor_top = 0.035
	vitals.anchor_bottom = 0.225
	vitals.add_theme_stylebox_override("panel", _frame_style(Color("#081521", 0.94), HUD_BRASS, 1, 3))
	layer.add_child(vitals)
	var vitals_row := HBoxContainer.new()
	vitals_row.add_theme_constant_override("separation", 5)
	vitals.add_child(vitals_row)
	var portrait := _panel()
	portrait.custom_minimum_size = Vector2(43, 43)
	portrait.add_theme_stylebox_override("panel", _frame_style(Color("#182630"), HUD_BRASS, 2, 22))
	vitals_row.add_child(portrait)
	var portrait_mark := _make_label("✦", 21, Color("#d99a9b"))
	portrait_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	portrait_mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	portrait.add_child(portrait_mark)
	var vitals_stack := VBoxContainer.new()
	vitals_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vitals_stack.add_theme_constant_override("separation", 2)
	vitals_row.add_child(vitals_stack)
	var name_row := HBoxContainer.new()
	name_row.add_child(_make_label("PATHFINDER", 8, IVORY))
	var name_spacer := Control.new()
	name_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(name_spacer)
	name_row.add_child(_make_label("12", 8, HUD_BRASS))
	vitals_stack.add_child(name_row)
	hp_value = _make_label("HP  %03d / 100" % player_health, 8, IVORY)
	vitals_stack.add_child(hp_value)
	var hp_bar := _meter(Color("#b94f55"))
	hp_bar.name = "HealthMeter"
	hp_bar.custom_minimum_size.y = 6
	vitals_stack.add_child(hp_bar)
	shield_value = _make_label("MP  120 / 150", 8, Color("#b9d7ed"))
	vitals_stack.add_child(shield_value)
	var mp_bar := _meter(Color("#477fba"))
	mp_bar.name = "ManaMeter"
	mp_bar.custom_minimum_size.y = 6
	vitals_stack.add_child(mp_bar)

	# Compact map and quest card occupy the upper-right information rail.
	var map_panel := _panel()
	map_panel.anchor_left = 0.865
	map_panel.anchor_right = 0.982
	map_panel.anchor_top = 0.035
	map_panel.anchor_bottom = 0.265
	map_panel.add_theme_stylebox_override("panel", _frame_style(Color("#081a27", 0.92), HUD_BRASS, 1, 3))
	layer.add_child(map_panel)
	var map_stack := VBoxContainer.new()
	map_stack.add_theme_constant_override("separation", 0)
	map_panel.add_child(map_stack)
	var compass := _make_label("N  ✧", 7, HUD_BRASS)
	compass.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	map_stack.add_child(compass)
	var map_art := _make_label("╱──╲\n◆ ─┤\n├─ ◆\n╰──╯", 8, Color("#8cc8d7"))
	map_art.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	map_art.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	map_art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_stack.add_child(map_art)

	var quest_panel := _panel()
	quest_panel.anchor_left = 0.755
	quest_panel.anchor_right = 0.982
	quest_panel.anchor_top = 0.285
	quest_panel.anchor_bottom = 0.535
	quest_panel.add_theme_stylebox_override("panel", _frame_style(Color("#081521", 0.92), Color("#806846"), 1, 2))
	layer.add_child(quest_panel)
	var quest_stack := VBoxContainer.new()
	quest_stack.add_theme_constant_override("separation", 2)
	quest_panel.add_child(quest_stack)
	quest_stack.add_child(_make_label("◇ MAIN QUEST", 7, HUD_BRASS))
	quest_stack.add_child(_make_label("Investigate Grand Spire", 7, IVORY))
	quest_stack.add_child(_make_label("◇ SIDE  /  Lost Archive", 6, MUTED))

	# Left thumb zone: joystick is isolated from the Vigor tray.
	joystick = Control.new()
	joystick.name = "HUDTestJoystick"
	joystick.set_script(load("res://scripts/analog_joystick.gd"))
	joystick.move_changed.connect(_on_joystick_changed)
	joystick.anchor_left = 0.018
	joystick.anchor_right = 0.018
	joystick.anchor_top = 1.0
	joystick.anchor_bottom = 1.0
	joystick.offset_left = 0
	joystick.offset_right = 96
	joystick.offset_top = -106
	joystick.offset_bottom = -10
	layer.add_child(joystick)

	# Vigor slots sit to the right of the movement pad, with 44px touch targets.
	var vigor_panel := _panel()
	vigor_panel.anchor_left = 0.245
	vigor_panel.anchor_right = 0.685
	vigor_panel.anchor_top = 0.785
	vigor_panel.anchor_bottom = 0.982
	vigor_panel.add_theme_stylebox_override("panel", _frame_style(Color("#081521", 0.94), HUD_BRASS, 1, 3))
	layer.add_child(vigor_panel)
	var vigor_stack := VBoxContainer.new()
	vigor_stack.add_theme_constant_override("separation", 2)
	vigor_panel.add_child(vigor_stack)
	var vigor_heading := HBoxContainer.new()
	vigor_heading.add_child(_make_label("VIGOR", 7, HUD_BRASS))
	var vigor_spacer := Control.new()
	vigor_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vigor_heading.add_child(vigor_spacer)
	vigor_heading.add_child(_make_label("SALTS  %d" % demo_salts, 6, IVORY))
	vigor_stack.add_child(vigor_heading)
	var vigor_slots := HBoxContainer.new()
	vigor_slots.add_theme_constant_override("separation", 4)
	vigor_stack.add_child(vigor_slots)
	for slot in ["✧\nQ", "✦\nW", "✧\nE", "✥\nR"]:
		var gem := _make_button(slot, Vector2(42, 40), HUD_RIFT)
		gem.add_theme_font_size_override("font_size", 10)
		gem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gem.size_flags_vertical = Control.SIZE_EXPAND_FILL
		gem.pressed.connect(_demo_vigor)
		vigor_slots.add_child(gem)

	# Right thumb zone: large primary attack, with two secondary actions.
	var action_panel := _panel()
	action_panel.anchor_left = 0.705
	action_panel.anchor_right = 0.982
	action_panel.anchor_top = 0.765
	action_panel.anchor_bottom = 0.982
	action_panel.add_theme_stylebox_override("panel", _frame_style(Color("#081521", 0.92), HUD_BRASS, 1, 3))
	layer.add_child(action_panel)
	var action_row := HBoxContainer.new()
	action_row.alignment = BoxContainer.ALIGNMENT_CENTER
	action_row.add_theme_constant_override("separation", 5)
	action_panel.add_child(action_row)
	var fire := _make_button("✦\nFIRE", Vector2(56, 52), Color("#bd705e"))
	fire.add_theme_font_size_override("font_size", 10)
	fire.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fire.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fire.pressed.connect(func() -> void: _show_status("ATTACK  /  PREVIEW"))
	action_row.add_child(fire)
	var interact := _make_button("E\nUSE", Vector2(43, 46), Color("#6faaa7"))
	interact.add_theme_font_size_override("font_size", 9)
	interact.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	interact.size_flags_vertical = Control.SIZE_EXPAND_FILL
	interact.pressed.connect(func() -> void: _show_status("INTERACT  /  PREVIEW"))
	action_row.add_child(interact)
	var weapon_button := _make_button("⚔\nSWAP", Vector2(43, 46), HUD_BRASS)
	weapon_button.add_theme_font_size_override("font_size", 9)
	weapon_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	weapon_button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	weapon_button.pressed.connect(_cycle_weapon)
	action_row.add_child(weapon_button)

	# Pause stays reachable at top-center; no overlap with the player or movement.
	var menu_button := _make_button("Ⅱ", Vector2(34, 34), HUD_BRASS)
	menu_button.anchor_left = 0.5
	menu_button.anchor_right = 0.5
	menu_button.anchor_top = 0.025
	menu_button.anchor_bottom = 0.025
	menu_button.position = Vector2(-17, 0)
	menu_button.add_theme_font_size_override("font_size", 12)
	menu_button.pressed.connect(_toggle_menu)
	layer.add_child(menu_button)

	status_value = _make_label("CLOUDREACH  •  EXPLORATION", 7, IVORY)
	status_value.anchor_left = 0.38
	status_value.anchor_right = 0.66
	status_value.anchor_top = 0.955
	status_value.anchor_bottom = 0.995
	status_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_value.add_theme_color_override("font_shadow_color", Color.BLACK)
	status_value.add_theme_constant_override("shadow_offset_x", 1)
	status_value.add_theme_constant_override("shadow_offset_y", 1)
	layer.add_child(status_value)

	# Pause overlay is centered and scales with the usable landscape area.
	var shade := ColorRect.new()
	shade.color = Color(0.008, 0.018, 0.03, 0.88)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.visible = false
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.name = "MenuShade"
	layer.add_child(shade)
	menu_panel = _panel()
	menu_panel.anchor_left = 0.34
	menu_panel.anchor_right = 0.66
	menu_panel.anchor_top = 0.13
	menu_panel.anchor_bottom = 0.88
	menu_panel.visible = false
	menu_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	menu_panel.add_theme_stylebox_override("panel", _frame_style(Color("#081521", 0.98), HUD_BRASS, 2, 3))
	layer.add_child(menu_panel)
	var menu_content := VBoxContainer.new()
	menu_content.add_theme_constant_override("separation", 4)
	menu_panel.add_child(menu_content)
	var menu_title := _make_label("EMBERWILD", 14, IVORY)
	menu_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_content.add_child(menu_title)
	var menu_subtitle := _make_label("RIFTBOUND", 8, HUD_BRASS)
	menu_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_content.add_child(menu_subtitle)
	for item in ["RESUME", "INVENTORY", "MAP / QUEST", "SETTINGS", "SAVE GAME", "EXIT TO MAIN MENU"]:
		var entry := _make_button(item, Vector2(0, 27), HUD_BRASS)
		entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		entry.pressed.connect(_menu_item.bind(item))
		menu_content.add_child(entry)
	menu_panel.set_meta("shade", shade)

func _meter(fill_color: Color) -> ProgressBar:
	var meter := ProgressBar.new()
	meter.custom_minimum_size = Vector2(0, 5)
	meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meter.min_value = 0
	meter.max_value = 100
	meter.value = 100
	meter.show_percentage = false
	var background := StyleBoxFlat.new()
	background.bg_color = Color("#26383b")
	background.set_corner_radius_all(1)
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(1)
	meter.add_theme_stylebox_override("background", background)
	meter.add_theme_stylebox_override("fill", fill)
	return meter

func _frame_style(fill: Color, edge: Color, width: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	style.shadow_color = Color(0, 0, 0, 0.42)
	style.shadow_size = 5
	style.content_margin_left = 7
	style.content_margin_right = 7
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	return style

func _build_model_gallery() -> void:
	# Three neutral display plinths let us review scale, silhouette and material response.
	var gallery := Node3D.new()
	gallery.name = "HUDTestModelGallery"
	add_child(gallery)
	_add_plinth(gallery, Vector3(-5.0, 0.0, -1.0), "CHARACTER SCALE")
	_add_plinth(gallery, Vector3(0.0, 0.0, -5.0), "PROP / WEAPON")
	_add_plinth(gallery, Vector3(5.0, 0.0, -1.0), "ENVIRONMENT")
	_add_model_dummy(gallery, Vector3(-5.0, 0.12, -1.0))
	_add_weapon_dummy(gallery, Vector3(0.0, 1.05, -5.0))
	_add_arch_dummy(gallery, Vector3(5.0, 0.12, -1.0))

func _add_plinth(parent: Node3D, at: Vector3, caption: String) -> void:
	var plinth := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 1.05
	mesh.bottom_radius = 1.2
	mesh.height = 0.24
	plinth.mesh = mesh
	plinth.position = at + Vector3(0, 0.12, 0)
	plinth.material_override = _material(BRASS, 0.42)
	parent.add_child(plinth)
	var label := Label3D.new()
	label.text = caption
	label.font_size = 22
	label.pixel_size = 0.012
	label.modulate = IVORY
	label.position = at + Vector3(0, 2.7, 0)
	parent.add_child(label)

func _add_model_dummy(parent: Node3D, at: Vector3) -> void:
	var model := Node3D.new()
	model.name = "CharacterSilhouettePreview"
	model.position = at
	parent.add_child(model)
	_gallery_mesh(model, CapsuleMesh.new(), Vector3(0, 0.95, 0), Color("#784a49"))
	_gallery_mesh(model, SphereMesh.new(), Vector3(0, 1.85, 0), Color("#c79a79"))
	var pack := BoxMesh.new()
	pack.size = Vector3(0.55, 0.65, 0.32)
	_gallery_mesh(model, pack, Vector3(0, 1.0, 0.35), BRASS)

func _add_weapon_dummy(parent: Node3D, at: Vector3) -> void:
	var model := Node3D.new()
	model.position = at
	model.rotation_degrees.z = 24
	parent.add_child(model)
	var body := BoxMesh.new()
	body.size = Vector3(0.28, 1.35, 0.3)
	_gallery_mesh(model, body, Vector3.ZERO, Color("#293b40"))
	var grip := BoxMesh.new()
	grip.size = Vector3(0.24, 0.48, 0.25)
	_gallery_mesh(model, grip, Vector3(0.0, -0.72, 0.0), BRASS)

func _add_arch_dummy(parent: Node3D, at: Vector3) -> void:
	var model := Node3D.new()
	model.position = at
	parent.add_child(model)
	for x in [-0.7, 0.7]:
		var pier := BoxMesh.new()
		pier.size = Vector3(0.22, 2.1, 0.3)
		_gallery_mesh(model, pier, Vector3(x, 1.05, 0), Color("#8d897d"))
	var crown := BoxMesh.new()
	crown.size = Vector3(1.7, 0.25, 0.42)
	_gallery_mesh(model, crown, Vector3(0, 2.0, 0), BRASS)
	var rift := BoxMesh.new()
	rift.size = Vector3(0.95, 1.45, 0.08)
	_gallery_mesh(model, rift, Vector3(0, 0.95, -0.18), Color("#805ba7"))

func _gallery_mesh(parent: Node3D, mesh: Mesh, at: Vector3, tint: Color) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	instance.material_override = _material(tint, 0.58)
	parent.add_child(instance)

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	vigor_cooldown = maxf(0.0, vigor_cooldown - delta)
	_update_test_hud()

func _update_test_hud() -> void:
	if not is_instance_valid(hp_value):
		return
	hp_value.text = "HEALTH  %03d / 100" % player_health
	if is_instance_valid(shield_value):
		shield_value.text = "MP   120 / 150"
	if is_instance_valid(weapon_value):
		weapon_value.text = "%02d   %s" % [selected_weapon + 1, weapon_names[selected_weapon]]
	var vigor_state := "READY" if vigor_cooldown <= 0.0 else "%.1fS" % vigor_cooldown
	if is_instance_valid(vigor_value):
		vigor_value.text = "VIGOR  %s  /  %d SALTS  /  %s" % [vigor_names[selected_vigor], demo_salts, vigor_state]
	var health_meter := get_node_or_null("HUDTestLayer/HealthMeter")
	if health_meter == null:
		health_meter = find_child("HealthMeter", true, false)
	if health_meter is ProgressBar:
		health_meter.value = player_health
	var mana_meter := find_child("ManaMeter", true, false)
	if mana_meter is ProgressBar:
		mana_meter.value = 80.0

func _demo_vigor() -> void:
	if vigor_cooldown > 0.0:
		_show_status("VIGOR COOLDOWN  /  %.1fS" % vigor_cooldown)
		return
	if demo_salts < 20:
		_show_status("NOT ENOUGH SALTS")
		return
	demo_salts -= 20
	vigor_cooldown = 2.5
	_show_status("%s  /  VISUAL PREVIEW ONLY" % vigor_names[selected_vigor])

func _cycle_weapon() -> void:
	selected_weapon = (selected_weapon + 1) % weapon_names.size()
	_show_status("WEAPON SLOT  /  %s" % weapon_names[selected_weapon])

func _toggle_menu() -> void:
	menu_panel.visible = not menu_panel.visible
	var shade := menu_panel.get_meta("shade") as ColorRect
	if is_instance_valid(shade):
		shade.visible = menu_panel.visible
	get_tree().paused = menu_panel.visible

func _open_pause_menu() -> void:
	if is_instance_valid(menu_panel):
		menu_panel.visible = true
		var shade := menu_panel.get_meta("shade") as ColorRect
		if is_instance_valid(shade):
			shade.visible = true
		get_tree().paused = true

func _menu_item(item: String) -> void:
	if item == "RESUME":
		menu_panel.visible = false
		var shade := menu_panel.get_meta("shade") as ColorRect
		if is_instance_valid(shade):
			shade.visible = false
		get_tree().paused = false
	else:
		_show_status(item + "  /  UI PLACEHOLDER")
		menu_panel.visible = false
		var shade := menu_panel.get_meta("shade") as ColorRect
		if is_instance_valid(shade):
			shade.visible = false

func _show_status(message: String) -> void:
	if is_instance_valid(status_value):
		status_value.text = message

func _panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _frame_style(Color(PANEL, 0.94), HUD_BRASS, 1, 4))
	return panel

func _make_label(value: String, font_size: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	return label

func _make_button(caption: String, minimum: Vector2, accent: Color = HUD_BRASS) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = minimum
	button.add_theme_font_size_override("font_size", 7)
	button.add_theme_color_override("font_color", IVORY)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", IVORY)
	var normal := _frame_style(Color("#112b34", 0.96), accent, 1, 4)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#25434a", 0.98)
	hover.border_color = IVORY
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("#4a3c34", 0.98)
	pressed.border_color = accent.lightened(0.18)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", normal)
	return button
