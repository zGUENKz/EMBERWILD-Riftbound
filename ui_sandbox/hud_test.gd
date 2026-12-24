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

	var top := _panel()
	top.anchor_left = 0.02
	top.anchor_right = 0.58
	top.anchor_top = 0.025
	top.anchor_bottom = 0.205
	layer.add_child(top)
	var stats := VBoxContainer.new()
	stats.add_theme_constant_override("separation", 1)
	top.add_child(stats)
	hp_value = _make_label("HEALTH  100 / 100", 9, IVORY)
	stats.add_child(hp_value)
	shield_value = _make_label("SHIELD  100 / 100", 8, Color("#8dc7ce"))
	stats.add_child(shield_value)
	weapon_value = _make_label("WEAPON  SKY-HOOK", 8, BRASS)
	stats.add_child(weapon_value)
	vigor_value = _make_label("VIGOR  DEVIL'S KISS  ·  100 SALTS", 8, RIFT)
	stats.add_child(vigor_value)

	var title := _make_label("EMBERWILD  /  HUD TEST", 8, BRASS)
	title.anchor_left = 0.59
	title.anchor_right = 0.90
	title.anchor_top = 0.035
	title.anchor_bottom = 0.10
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	layer.add_child(title)

	var menu_button := _make_button("MENU", Vector2(58, 25))
	menu_button.anchor_left = 1.0
	menu_button.anchor_right = 1.0
	menu_button.anchor_top = 0.025
	menu_button.anchor_bottom = 0.025
	menu_button.position = Vector2(-68, 0)
	menu_button.pressed.connect(_toggle_menu)
	layer.add_child(menu_button)

	joystick = Control.new()
	joystick.name = "HUDTestJoystick"
	joystick.set_script(load("res://scripts/analog_joystick.gd"))
	joystick.move_changed.connect(_on_joystick_changed)
	joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joystick.size = Vector2(126, 126)
	joystick.position = Vector2(10, -134)
	joystick.move_changed.connect(_on_joystick_changed)
	layer.add_child(joystick)
	var move_label := _make_label("MOVE", 7, MUTED)
	move_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	move_label.position = Vector2(48, -18)
	layer.add_child(move_label)

	var actions := HBoxContainer.new()
	actions.anchor_left = 1.0
	actions.anchor_right = 1.0
	actions.anchor_top = 1.0
	actions.anchor_bottom = 1.0
	actions.position = Vector2(-226, -66)
	actions.size = Vector2(218, 54)
	actions.add_theme_constant_override("separation", 5)
	layer.add_child(actions)
	var interact := _make_button("USE", Vector2(48, 48))
	interact.pressed.connect(func() -> void: _show_status("INTERACTION PROMPT  /  PREVIEW"))
	actions.add_child(interact)
	var fire := _make_button("FIRE", Vector2(48, 48))
	fire.pressed.connect(func() -> void: _show_status("WEAPON ACTION  /  UI PREVIEW"))
	actions.add_child(fire)
	var vigor := _make_button("VIGOR", Vector2(52, 48))
	vigor.pressed.connect(_demo_vigor)
	actions.add_child(vigor)
	var swap := _make_button("SWAP", Vector2(48, 48))
	swap.pressed.connect(_cycle_weapon)
	actions.add_child(swap)

	status_value = _make_label("WALK TEST  /  NO ENEMIES  /  NO SAVE DATA", 7, BRASS)
	status_value.anchor_left = 0.24
	status_value.anchor_right = 0.76
	status_value.anchor_top = 0.94
	status_value.anchor_bottom = 0.99
	status_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(status_value)

	menu_panel = _panel()
	menu_panel.anchor_left = 0.28
	menu_panel.anchor_right = 0.72
	menu_panel.anchor_top = 0.25
	menu_panel.anchor_bottom = 0.77
	menu_panel.visible = false
	menu_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.add_child(menu_panel)
	var menu_content := VBoxContainer.new()
	menu_content.add_theme_constant_override("separation", 5)
	menu_panel.add_child(menu_content)
	var menu_title := _make_label("FIELD MENU", 11, BRASS)
	menu_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_content.add_child(menu_title)
	for item in ["INVENTORY", "MAP / QUEST", "VIGOR LOADOUT", "SETTINGS", "RESUME"]:
		var entry := _make_button(item, Vector2(0, 25))
		entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		entry.pressed.connect(_menu_item.bind(item))
		menu_content.add_child(entry)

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
	shield_value.text = "SHIELD  %03d / 100" % 100
	weapon_value.text = "WEAPON  %s" % weapon_names[selected_weapon]
	var vigor_state := "READY" if vigor_cooldown <= 0.0 else "%.1fS" % vigor_cooldown
	vigor_value.text = "VIGOR  %s  /  %d SALTS  /  %s" % [vigor_names[selected_vigor], demo_salts, vigor_state]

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
	get_tree().paused = menu_panel.visible

func _open_pause_menu() -> void:
	if is_instance_valid(menu_panel):
		menu_panel.visible = true
		get_tree().paused = true

func _menu_item(item: String) -> void:
	if item == "RESUME":
		menu_panel.visible = false
		get_tree().paused = false
	else:
		_show_status(item + "  /  UI PLACEHOLDER")
		menu_panel.visible = false

func _show_status(message: String) -> void:
	if is_instance_valid(status_value):
		status_value.text = message

func _panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(PANEL, 0.94)
	style.border_color = BRASS
	style.set_border_width_all(1)
	style.set_corner_radius_all(0)
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = 5
	panel.add_theme_stylebox_override("panel", style)
	return panel

func _make_label(value: String, font_size: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	return label

func _make_button(caption: String, minimum: Vector2) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = minimum
	button.add_theme_font_size_override("font_size", 8)
	button.add_theme_color_override("font_color", IVORY)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#18343d")
	normal.border_color = BRASS
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(0)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#2a4a50")
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("#5a4937")
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	return button
