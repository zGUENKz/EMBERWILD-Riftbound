extends Control
## HUDTEST redesign. Fully isolated preview: mock UI, no production gameplay dependencies.

const INK := Color("#071316")
const PANEL := Color("#0b2023", 0.92)
const PANEL_SOFT := Color("#102a2d", 0.88)
const BRASS := Color("#c7964f")
const IVORY := Color("#e8dec2")
const MUTED := Color("#8a9991")
const HP_RED := Color("#b2332b")
const SHIELD_BLUE := Color("#2e9eb8")
const VIGOR_PURPLE := Color("#7a57b8")

var player: CharacterBody3D
var camera: Camera3D
var terminal: Node3D
var enemy_target: Node3D
var firearm_drop: Node3D
var vigor_drop: Node3D
var move_vector := Vector2.ZERO
var active_touch := -1
var joystick_knob := Vector2.ZERO
var interact_ready := false
var health := 240.0
var shield := 80.0
var salts := 125
var fire_button: Button
var fire_label: Label
var selected_firearm := 0
var selected_vigor := 0
var equipment_slots: Array[Button] = []
var equipment_labels: Array[Label] = []
var firearm_names := ["PISTOL", "RIFLE"]
var vigor_names := ["DEVIL'S KISS", "POSSESSION"]
var cycle_buttons: Dictionary = {}
var cycle_timers: Dictionary = {}
var cycle_progress: Dictionary = {}
var cycle_started_ms: Dictionary = {}
var cycle_hold_completed: Dictionary = {}
var pickup_prompt: Label
var nearby_drop_type := ""
var nearby_drop_name := ""
var enemy_actionable := false
var hp_fill: ColorRect
var shield_fill: ColorRect
var hp_value_label: Label
var shield_value_label: Label
var salt_value_label: Label
var status_label: Label
var status_timer: Timer
var paused_overlay: Control

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_world()
	_build_hud()
	_refresh_resources()
	_show_status("HUDTEST  /  MOCK DATA — MOVE TO THE TERMINAL")

func _process(delta: float) -> void:
	if is_instance_valid(player) and is_instance_valid(terminal):
		var in_range := player.global_position.distance_to(terminal.global_position) < 3.0
		if in_range != interact_ready:
			interact_ready = in_range
			_update_context_action()
	if is_instance_valid(player) and is_instance_valid(enemy_target):
		var enemy_in_range := player.global_position.distance_to(enemy_target.global_position) < 3.0
		if enemy_in_range != enemy_actionable:
			enemy_actionable = enemy_in_range
			_update_context_action()
	_update_nearby_pickup()
	_update_cycle_progress()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	var input := move_vector
	input.x += Input.get_axis("move_left", "move_right")
	input.y += Input.get_axis("move_down", "move_up")
	input = input.limit_length(1.0)
	var direction := Vector3(input.x, 0.0, input.y)
	player.velocity = direction * 3.2
	player.move_and_slide()
	if direction.length_squared() > 0.01:
		player.rotation.y = lerp_angle(player.rotation.y, atan2(direction.x, direction.z), clampf(delta * 10.0, 0.0, 1.0))
	if is_instance_valid(camera):
		var target := player.global_position + Vector3(0.0, 8.5, 9.0)
		camera.global_position = camera.global_position.lerp(target, clampf(delta * 4.0, 0.0, 1.0))
		camera.look_at(player.global_position + Vector3(0.0, 0.7, 0.0), Vector3.UP)

func _build_world() -> void:
	var world_layer := SubViewportContainer.new()
	world_layer.name = "WorldPreview"
	world_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	world_layer.stretch = true
	world_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(world_layer)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(480, 270)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	world_layer.add_child(viewport)
	var root := Node3D.new()
	viewport.add_child(root)
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#14272a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#b5b9a5")
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env_node.environment = env
	root.add_child(env_node)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_color = Color("#f1d8a7")
	sun.light_energy = 1.25
	root.add_child(sun)
	_add_box(root, "Courtyard", Vector3(0, -0.12, 0), Vector3(28, 0.2, 28), Color("#526b68"))
	for i in range(-12, 13, 2):
		_add_box(root, "InlayX", Vector3(i, 0.0, 0), Vector3(0.035, 0.015, 24), Color("#9b8054"))
		_add_box(root, "InlayZ", Vector3(0, 0.0, i), Vector3(24, 0.015, 0.035), Color("#9b8054"))
	_add_box(root, "RearWall", Vector3(0, 2.0, -8), Vector3(18, 4, 0.6), Color("#29454a"))
	_add_box(root, "RearBrass", Vector3(0, 3.55, -7.65), Vector3(18.3, 0.12, 0.12), BRASS)
	for x in [-7.0, -3.0, 3.0, 7.0]:
		_add_column(root, x, -7.0)
	_add_box(root, "LeftRailing", Vector3(-7, 0.7, 0), Vector3(0.22, 1.4, 9), Color("#344f50"))
	_add_box(root, "RightRailing", Vector3(7, 0.7, 0), Vector3(0.22, 1.4, 9), Color("#344f50"))
	terminal = Node3D.new()
	terminal.name = "InteractableArchiveTerminal"
	terminal.position = Vector3(0, 0, -3.5)
	root.add_child(terminal)
	_add_cylinder(terminal, "TerminalBase", Vector3(0, 0.22, 0), 0.72, 0.44, BRASS)
	_add_box(terminal, "TerminalBody", Vector3(0, 1.0, 0), Vector3(0.82, 1.25, 0.56), Color("#29464b"))
	_add_box(terminal, "TerminalScreen", Vector3(0, 1.05, 0.3), Vector3(0.5, 0.68, 0.04), Color("#78aaa2"))
	_add_box(terminal, "TerminalCap", Vector3(0, 1.68, 0), Vector3(1.08, 0.14, 0.78), BRASS)
	_add_column(root, -4.5, -3.0)
	_add_column(root, 4.5, -3.0)
	enemy_target = Node3D.new()
	enemy_target.name = "PreviewEnemyCombatPriority"
	enemy_target.position = Vector3(0, 0, -1.0)
	root.add_child(enemy_target)
	_add_box(enemy_target, "EnemyBody", Vector3(0, 0.75, 0), Vector3(0.7, 1.5, 0.55), Color("#8f3832"))
	_add_box(enemy_target, "EnemyArmor", Vector3(0, 1.15, 0.28), Vector3(0.78, 0.32, 0.12), BRASS)
	firearm_drop = Node3D.new()
	firearm_drop.name = "DroppedShotgun"
	firearm_drop.position = Vector3(2.0, 0.12, 0.8)
	root.add_child(firearm_drop)
	_add_box(firearm_drop, "ShotgunPickup", Vector3.ZERO, Vector3(0.8, 0.18, 0.25), BRASS)
	_add_box(firearm_drop, "ShotgunPickupStock", Vector3(-0.34, 0.02, 0), Vector3(0.22, 0.22, 0.22), Color("#59483a"))
	vigor_drop = Node3D.new()
	vigor_drop.name = "DroppedVigor"
	vigor_drop.position = Vector3(-2.0, 0.35, 0.8)
	root.add_child(vigor_drop)
	var vigor_orb := MeshInstance3D.new()
	var vigor_mesh := SphereMesh.new()
	vigor_mesh.radius = 0.24
	vigor_mesh.height = 0.48
	vigor_orb.mesh = vigor_mesh
	vigor_orb.material_override = _material(VIGOR_PURPLE)
	vigor_drop.add_child(vigor_orb)
	player = CharacterBody3D.new()
	player.name = "PreviewPathfinder"
	player.position = Vector3(0, 0.05, 3.5)
	player.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var body_mesh := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.34
	capsule.height = 1.45
	body_mesh.mesh = capsule
	body_mesh.position.y = 0.8
	body_mesh.material_override = _material(Color("#315c5b"))
	player.add_child(body_mesh)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.23
	head_mesh.height = 0.46
	head.mesh = head_mesh
	head.position.y = 1.62
	head.material_override = _material(Color("#d4b992"))
	player.add_child(head)
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.34
	shape.height = 1.55
	collision.shape = shape
	collision.position.y = 0.8
	player.add_child(collision)
	_add_box(player, "BrassShoulder", Vector3(0, 1.2, 0), Vector3(0.82, 0.2, 0.48), BRASS)
	root.add_child(player)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 14.0
	camera.position = player.position + Vector3(0, 8.5, 9)
	camera.current = true
	root.add_child(camera)
	camera.look_at(player.position + Vector3(0, 0.7, 0), Vector3.UP)

func _material(tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.roughness = 0.88
	return m

func _add_box(parent: Node3D, node_name: String, at: Vector3, dimensions: Vector3, tint: Color) -> void:
	var node := MeshInstance3D.new()
	node.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	node.mesh = mesh
	node.position = at
	node.material_override = _material(tint)
	parent.add_child(node)

func _add_cylinder(parent: Node3D, node_name: String, at: Vector3, radius: float, height: float, tint: Color) -> void:
	var node := MeshInstance3D.new()
	node.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.88
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	node.mesh = mesh
	node.position = at
	node.material_override = _material(tint)
	parent.add_child(node)

func _add_column(parent: Node3D, x: float, z: float) -> void:
	_add_box(parent, "ColumnFoot", Vector3(x, 0.18, z), Vector3(1.05, 0.36, 1.05), BRASS)
	_add_cylinder(parent, "ColumnShaft", Vector3(x, 1.7, z), 0.36, 2.7, Color("#d0c2a2"))
	_add_box(parent, "ColumnCapital", Vector3(x, 3.12, z), Vector3(0.94, 0.25, 0.94), BRASS)

func _build_hud() -> void:
	var shade_top := ColorRect.new()
	shade_top.color = Color(0.02, 0.045, 0.05, 0.34)
	shade_top.anchor_right = 1.0
	shade_top.anchor_bottom = 0.25
	shade_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade_top)
	var shade_bottom := ColorRect.new()
	shade_bottom.color = Color(0.015, 0.035, 0.04, 0.26)
	shade_bottom.anchor_top = 0.76
	shade_bottom.anchor_right = 1.0
	shade_bottom.anchor_bottom = 1.0
	shade_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade_bottom)

	# TOP LEFT — minimap
	var map_panel := _panel("MinimapPanel", Vector2(10, 9), Vector2(104, 66))
	_add_text(map_panel, "LOCAL MAP", 8, BRASS, Vector2(7, 3), Vector2(90, 12))
	_add_text(map_panel, "N", 7, IVORY, Vector2(88, 3), Vector2(10, 12), HORIZONTAL_ALIGNMENT_CENTER)
	var map_field := ColorRect.new()
	map_field.position = Vector2(7, 18)
	map_field.size = Vector2(90, 40)
	map_field.color = Color("#112729")
	map_panel.add_child(map_field)
	var route := ColorRect.new()
	route.position = Vector2(16, 35)
	route.size = Vector2(72, 2)
	route.color = Color("#8a8d72", 0.7)
	map_field.add_child(route)
	var route_b := ColorRect.new()
	route_b.position = Vector2(47, 7)
	route_b.size = Vector2(2, 30)
	route_b.color = Color("#8a8d72", 0.7)
	map_field.add_child(route_b)
	var player_dot := ColorRect.new()
	player_dot.position = Vector2(42, 23)
	player_dot.size = Vector2(6, 6)
	player_dot.color = Color("#e8dec2")
	map_field.add_child(player_dot)
	var objective_dot := ColorRect.new()
	objective_dot.position = Vector2(70, 10)
	objective_dot.size = Vector2(5, 5)
	objective_dot.color = BRASS
	map_field.add_child(objective_dot)

	# TOP CENTER — district and objective
	var title_panel := _panel("AreaObjective", Vector2(128, 9), Vector2(184, 43))
	_add_text(title_panel, "CLOUDREACH  /  DISTRICT 01", 7, BRASS, Vector2(4, 3), Vector2(176, 12), HORIZONTAL_ALIGNMENT_CENTER)
	_add_text(title_panel, "THE SUNKEN PROMENADE", 9, IVORY, Vector2(4, 15), Vector2(176, 14), HORIZONTAL_ALIGNMENT_CENTER)
	_add_text(title_panel, "Reach the next Rift Well", 6, MUTED, Vector2(4, 29), Vector2(176, 10), HORIZONTAL_ALIGNMENT_CENTER)

	# TOP RIGHT — exactly two firearm and two Vigor slots
	var gear := _panel("EquipmentTray", Vector2(337, 9), Vector2(133, 82))
	_add_cycle_control(gear, "GUN", "firearm", Vector2(4, 1), BRASS)
	_add_cycle_control(gear, "VIGOR", "vigor", Vector2(69, 1), VIGOR_PURPLE)
	_add_gear_slot(gear, "I", "PISTOL", Vector2(4, 17), BRASS, true, "firearm", 0)
	_add_gear_slot(gear, "II", "RIFLE", Vector2(4, 49), BRASS, false, "firearm", 1)
	_add_gear_slot(gear, "✦", "KISS", Vector2(69, 17), VIGOR_PURPLE, true, "vigor", 0)
	_add_gear_slot(gear, "◉", "POSSESS", Vector2(69, 49), VIGOR_PURPLE, false, "vigor", 1)

	# BOTTOM LEFT — touch movement joystick
	var joystick := Control.new()
	joystick.name = "MovementJoystick"
	joystick.position = Vector2(17, 178)
	joystick.size = Vector2(76, 76)
	joystick.mouse_filter = Control.MOUSE_FILTER_STOP
	joystick.gui_input.connect(_on_joystick_input)
	add_child(joystick)
	joystick_knob = joystick.size * 0.5
	joystick.draw.connect(func() -> void:
		joystick.draw_circle(Vector2(38, 38), 36, Color("#071316", 0.74))
		joystick.draw_arc(Vector2(38, 38), 33, 0, TAU, 64, Color(BRASS, 0.92), 2.0, true)
		joystick.draw_circle(Vector2(38, 38), 23, Color("#244044", 0.72))
		joystick.draw_circle(joystick_knob, 13, Color("#c7964f", 0.95))
		joystick.draw_arc(joystick_knob, 9, 0, TAU, 48, IVORY, 1.4, true)
	)
	_add_text(self, "MOVE", 6, BRASS, Vector2(28, 254), Vector2(54, 10), HORIZONTAL_ALIGNMENT_CENTER)

	# BOTTOM CENTER — HP, Shield, Salt
	var resources := _panel("ResourceBar", Vector2(151, 224), Vector2(178, 39))
	_add_text(resources, "HP", 6, HP_RED, Vector2(7, 4), Vector2(15, 9))
	hp_value_label = _add_text(resources, "240 / 300", 6, IVORY, Vector2(23, 4), Vector2(48, 9))
	var hp_track := _meter_track(resources, Vector2(7, 15), Vector2(66, 4))
	hp_fill = _meter_fill(hp_track, Vector2(52, 4), HP_RED)
	_add_text(resources, "SH", 6, SHIELD_BLUE, Vector2(82, 4), Vector2(16, 9))
	shield_value_label = _add_text(resources, "80 / 100", 6, IVORY, Vector2(99, 4), Vector2(48, 9))
	var shield_track := _meter_track(resources, Vector2(82, 15), Vector2(65, 4))
	shield_fill = _meter_fill(shield_track, Vector2(52, 4), SHIELD_BLUE)
	_add_text(resources, "SALT", 6, BRASS, Vector2(7, 23), Vector2(27, 10))
	salt_value_label = _add_text(resources, "125", 7, IVORY, Vector2(36, 22), Vector2(35, 11))
	_add_text(resources, "RUN RESOURCE", 5, MUTED, Vector2(104, 23), Vector2(65, 10), HORIZONTAL_ALIGNMENT_RIGHT)

	# BOTTOM RIGHT — four fixed actions. FIRE becomes INTERACT only in range.
	_add_action("CastButton", "CAST", "✦", Vector2(375, 194), Vector2(43, 43), VIGOR_PURPLE, _on_cast)
	_add_action("MeleeButton", "MELEE", "×", Vector2(423, 194), Vector2(43, 43), IVORY, _on_melee)
	_add_action("DodgeButton", "DODGE", "➤", Vector2(375, 235), Vector2(43, 34), SHIELD_BLUE, _on_dodge)
	fire_button = _action_button("FireButton", "FIRE", "✣", Vector2(423, 235), Vector2(43, 34), BRASS)
	fire_button.pressed.connect(_on_fire)
	add_child(fire_button)
	fire_label = fire_button.get_node("ActionLabel") as Label

	# Small unobtrusive pause control; not a combat action.
	var pause := Button.new()
	pause.name = "PauseButton"
	pause.text = "Ⅱ"
	pause.position = Vector2(315, 10)
	pause.size = Vector2(18, 18)
	pause.add_theme_font_size_override("font_size", 9)
	pause.add_theme_color_override("font_color", IVORY)
	pause.add_theme_stylebox_override("normal", _style(PANEL, BRASS, 2))
	pause.pressed.connect(_toggle_pause)
	add_child(pause)

	pickup_prompt = _add_text(self, "", 7, IVORY, Vector2(112, 157), Vector2(256, 17), HORIZONTAL_ALIGNMENT_CENTER)
	pickup_prompt.visible = false
	status_label = _add_text(self, "", 7, IVORY, Vector2(125, 194), Vector2(220, 16), HORIZONTAL_ALIGNMENT_CENTER)
	status_label.visible = false
	status_timer = Timer.new()
	status_timer.one_shot = true
	status_timer.wait_time = 2.0
	status_timer.timeout.connect(func() -> void: status_label.visible = false)
	add_child(status_timer)

func _panel(node_name: String, at: Vector2, dimensions: Vector2) -> Panel:
	var p := Panel.new()
	p.name = node_name
	p.position = at
	p.size = dimensions
	p.add_theme_stylebox_override("panel", _style(PANEL, Color(BRASS, 0.78), 1))
	add_child(p)
	return p

func _style(fill: Color, edge: Color, border: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(border)
	s.set_corner_radius_all(3)
	s.shadow_color = Color(0, 0, 0, 0.38)
	s.shadow_size = 2
	return s

func _add_text(parent: Control, value: String, font_size: int, tint: Color, at: Vector2, dimensions: Vector2, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = value
	l.position = at
	l.size = dimensions
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", tint)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", 1)
	parent.add_child(l)
	return l

func _add_cycle_control(parent: Control, caption: String, slot_type: String, at: Vector2, tint: Color) -> void:
	var button := Button.new()
	button.name = "%sCycleButton" % slot_type.capitalize()
	button.text = "%s  ↻" % caption
	button.position = at
	button.size = Vector2(59, 14)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 7)
	button.add_theme_color_override("font_color", tint)
	button.add_theme_stylebox_override("normal", _style(Color("#071316", 0.92), Color(tint, 0.75), 1))
	button.add_theme_stylebox_override("pressed", _style(Color(tint, 0.3), tint, 2))
	parent.add_child(button)
	cycle_buttons[slot_type] = button
	var progress := ColorRect.new()
	progress.name = "HoldProgress"
	progress.position = Vector2(0, 12)
	progress.size = Vector2(0, 2)
	progress.color = tint
	button.add_child(progress)
	cycle_progress[slot_type] = progress
	var hold_timer := Timer.new()
	hold_timer.one_shot = true
	hold_timer.wait_time = 0.58
	hold_timer.timeout.connect(_on_cycle_hold_complete.bind(slot_type))
	add_child(hold_timer)
	cycle_timers[slot_type] = hold_timer
	cycle_hold_completed[slot_type] = false
	button.button_down.connect(_on_cycle_button_down.bind(slot_type))
	button.button_up.connect(_on_cycle_button_up.bind(slot_type))

func _on_cycle_button_down(slot_type: String) -> void:
	cycle_hold_completed[slot_type] = false
	cycle_started_ms[slot_type] = Time.get_ticks_msec()
	(cycle_timers[slot_type] as Timer).start()
	_show_status("HOLD %s NEAR A DROP TO REPLACE" % ("GUN" if slot_type == "firearm" else "VIGOR"))

func _on_cycle_button_up(slot_type: String) -> void:
	var hold_timer := cycle_timers[slot_type] as Timer
	if hold_timer.time_left > 0.0:
		hold_timer.stop()
		(cycle_progress[slot_type] as ColorRect).size.x = 0.0
		_cycle_equipment(slot_type)
	cycle_started_ms.erase(slot_type)

func _on_cycle_hold_complete(slot_type: String) -> void:
	cycle_hold_completed[slot_type] = true
	(cycle_progress[slot_type] as ColorRect).size.x = 59.0
	if nearby_drop_type == slot_type and nearby_drop_name != "":
		_replace_selected_equipment(slot_type, nearby_drop_name)
	else:
		_show_status("NO COMPATIBLE %s NEARBY" % ("GUN" if slot_type == "firearm" else "VIGOR"))

func _update_cycle_progress() -> void:
	for slot_type in cycle_started_ms:
		if not cycle_hold_completed.get(slot_type, false):
			var elapsed := float(Time.get_ticks_msec() - int(cycle_started_ms[slot_type])) / 580.0
			(cycle_progress[slot_type] as ColorRect).size.x = 59.0 * clampf(elapsed, 0.0, 1.0)

func _cycle_equipment(slot_type: String) -> void:
	if slot_type == "firearm":
		selected_firearm = (selected_firearm + 1) % 2
	else:
		selected_vigor = (selected_vigor + 1) % 2
	_refresh_equipment_selection()
	var current_name: String = firearm_names[selected_firearm] if slot_type == "firearm" else vigor_names[selected_vigor]
	_show_status("%s SELECTED" % current_name)

func _add_gear_slot(parent: Control, symbol: String, caption: String, at: Vector2, tint: Color, selected: bool, slot_type: String, slot_index: int) -> void:
	var slot := Button.new()
	slot.name = "%s_%s" % [slot_type.capitalize(), caption]
	slot.position = at
	slot.size = Vector2(59, 28)
	slot.focus_mode = Control.FOCUS_NONE
	slot.set_meta("slot_type", slot_type)
	slot.set_meta("slot_index", slot_index)
	slot.set_meta("tint", tint)
	equipment_slots.append(slot)
	slot.add_theme_stylebox_override("normal", _style(Color("#193033") if selected else Color("#071316", 0.94), tint if selected else Color(tint, 0.55), 2 if selected else 1))
	slot.add_theme_stylebox_override("pressed", _style(Color(tint, 0.3), tint.lightened(0.25), 2))
	slot.add_theme_stylebox_override("hover", _style(Color("#203a3d"), tint.lightened(0.18), 2))
	parent.add_child(slot)
	_add_text(slot, symbol, 12, tint, Vector2(3, 1), Vector2(18, 25), HORIZONTAL_ALIGNMENT_CENTER)
	var name_label := _add_text(slot, caption, 7, IVORY, Vector2(21, 1), Vector2(35, 25), HORIZONTAL_ALIGNMENT_CENTER)
	equipment_labels.append(name_label)
	slot.pressed.connect(_on_equipment_slot.bind(slot_type, slot_index))

func _on_equipment_slot(slot_type: String, slot_index: int) -> void:
	if slot_type == "firearm":
		selected_firearm = slot_index
	else:
		selected_vigor = slot_index
	_refresh_equipment_selection()
	var names: Array = firearm_names if slot_type == "firearm" else vigor_names
	_show_status("%s SELECTED" % names[slot_index])

func _refresh_equipment_selection() -> void:
	for slot in equipment_slots:
		var slot_type: String = slot.get_meta("slot_type")
		var slot_index: int = slot.get_meta("slot_index")
		var is_selected := slot_index == (selected_firearm if slot_type == "firearm" else selected_vigor)
		var tint: Color = slot.get_meta("tint")
		slot.add_theme_stylebox_override("normal", _style(Color("#193033") if is_selected else Color("#071316", 0.94), tint if is_selected else Color(tint, 0.55), 2 if is_selected else 1))

func _update_nearby_pickup() -> void:
	if not is_instance_valid(player):
		return
	var next_type := ""
	var next_name := ""
	var next_distance := 1.65
	if is_instance_valid(firearm_drop):
		var d := player.global_position.distance_to(firearm_drop.global_position)
		if d < next_distance:
			next_distance = d
			next_type = "firearm"
			next_name = "SHOTGUN"
	if is_instance_valid(vigor_drop):
		var d := player.global_position.distance_to(vigor_drop.global_position)
		if d < next_distance:
			next_distance = d
			next_type = "vigor"
			next_name = "DEVIL'S KISS"
	if next_type != nearby_drop_type or next_name != nearby_drop_name:
		nearby_drop_type = next_type
		nearby_drop_name = next_name
	if not is_instance_valid(pickup_prompt):
		return
	if nearby_drop_type == "":
		pickup_prompt.visible = false
		return
	var is_empty := false
	if nearby_drop_type == "firearm":
		is_empty = firearm_names.has("")
	else:
		is_empty = vigor_names.has("")
	var control_name := "GUN" if nearby_drop_type == "firearm" else "VIGOR"
	pickup_prompt.text = "%s  ·  %s" % [nearby_drop_name, "EMPTY SLOT — AUTO-COLLECT" if is_empty else "HOLD %s TO REPLACE SELECTED" % control_name]
	pickup_prompt.visible = true
	if is_empty:
		_replace_selected_equipment(nearby_drop_type, nearby_drop_name)

func _replace_selected_equipment(slot_type: String, item_name: String) -> void:
	var names: Array = firearm_names if slot_type == "firearm" else vigor_names
	var selected_index := selected_firearm if slot_type == "firearm" else selected_vigor
	var empty_index := names.find("")
	if empty_index >= 0:
		selected_index = empty_index
		names[selected_index] = item_name
		if slot_type == "firearm":
			selected_firearm = selected_index
		else:
			selected_vigor = selected_index
	else:
		names[selected_index] = item_name
	var label_index := selected_index if slot_type == "firearm" else selected_index + 2
	if label_index >= 0 and label_index < equipment_labels.size():
		equipment_labels[label_index].text = item_name
	_refresh_equipment_selection()
	if slot_type == "firearm":
		if is_instance_valid(firearm_drop):
			firearm_drop.queue_free()
			firearm_drop = null
	else:
		if is_instance_valid(vigor_drop):
			vigor_drop.queue_free()
			vigor_drop = null
	if is_instance_valid(pickup_prompt):
		pickup_prompt.visible = false
	nearby_drop_type = ""
	nearby_drop_name = ""
	_show_status("%s EQUIPPED  /  MOCK PICKUP" % item_name)

func _meter_track(parent: Control, at: Vector2, dimensions: Vector2) -> ColorRect:
	var track := ColorRect.new()
	track.position = at
	track.size = dimensions
	track.color = Color("#26383b")
	parent.add_child(track)
	return track

func _meter_fill(track: ColorRect, dimensions: Vector2, tint: Color) -> ColorRect:
	var fill := ColorRect.new()
	fill.size = dimensions
	fill.color = tint
	track.add_child(fill)
	return fill

func _action_button(node_name: String, caption: String, glyph: String, at: Vector2, dimensions: Vector2, tint: Color) -> Button:
	var b := Button.new()
	b.name = node_name
	b.position = at
	b.size = dimensions
	b.add_theme_stylebox_override("normal", _style(Color("#0a1b1e", 0.94), tint, 2))
	b.add_theme_stylebox_override("pressed", _style(Color(tint, 0.34), tint.lightened(0.3), 2))
	b.add_theme_stylebox_override("hover", _style(Color("#1b3032"), tint.lightened(0.2), 2))
	b.add_theme_color_override("font_color", IVORY)
	var icon := _add_text(b, glyph, 15, tint, Vector2(2, 0), Vector2(dimensions.x - 4, dimensions.y * 0.58), HORIZONTAL_ALIGNMENT_CENTER)
	icon.name = "ActionGlyph"
	var label := _add_text(b, caption, 6, IVORY, Vector2(1, dimensions.y * 0.58), Vector2(dimensions.x - 2, dimensions.y * 0.3), HORIZONTAL_ALIGNMENT_CENTER)
	label.name = "ActionLabel"
	return b

func _add_action(node_name: String, caption: String, glyph: String, at: Vector2, dimensions: Vector2, tint: Color, callback: Callable) -> void:
	var b := _action_button(node_name, caption, glyph, at, dimensions, tint)
	b.pressed.connect(callback)
	add_child(b)

func _on_joystick_input(event: InputEvent) -> void:
	var stick := get_node("MovementJoystick") as Control
	if event is InputEventScreenTouch:
		if event.pressed and active_touch == -1:
			active_touch = event.index
			_update_stick(event.position, stick)
		elif not event.pressed and event.index == active_touch:
			active_touch = -1
			move_vector = Vector2.ZERO
			joystick_knob = stick.size * 0.5
			stick.queue_redraw()
	elif event is InputEventScreenDrag and event.index == active_touch:
		_update_stick(event.position, stick)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and active_touch == -1:
			active_touch = -2
			_update_stick(event.position, stick)
		elif not event.pressed and active_touch == -2:
			active_touch = -1
			move_vector = Vector2.ZERO
			joystick_knob = stick.size * 0.5
			stick.queue_redraw()
	elif event is InputEventMouseMotion and active_touch == -2 and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_update_stick(event.position, stick)

func _update_stick(local_pos: Vector2, stick: Control) -> void:
	var delta := (local_pos - stick.size * 0.5).limit_length(28.0)
	joystick_knob = stick.size * 0.5 + delta
	move_vector = Vector2(delta.x, delta.y) / 28.0
	if move_vector.length() < 0.12:
		move_vector = Vector2.ZERO
	stick.queue_redraw()

func _update_context_action() -> void:
	if not is_instance_valid(fire_button):
		return
	var show_interact := interact_ready and not enemy_actionable
	var glyph := fire_button.get_node("ActionGlyph") as Label
	fire_label.text = "INTERACT" if show_interact else "FIRE"
	glyph.text = "◇" if show_interact else "✣"
	fire_button.add_theme_stylebox_override("normal", _style(Color("#0a1b1e", 0.94), SHIELD_BLUE if show_interact else BRASS, 2))

func _refresh_resources() -> void:
	if is_instance_valid(hp_fill):
		hp_fill.size.x = 66.0 * clampf(health / 300.0, 0.0, 1.0)
	if is_instance_valid(shield_fill):
		shield_fill.size.x = 65.0 * clampf(shield / 100.0, 0.0, 1.0)
	if is_instance_valid(hp_value_label):
		hp_value_label.text = "%d / 300" % roundi(health)
	if is_instance_valid(shield_value_label):
		shield_value_label.text = "%d / 100" % roundi(shield)
	if is_instance_valid(salt_value_label):
		salt_value_label.text = str(salts)

func _show_status(message: String) -> void:
	if not is_instance_valid(status_label):
		return
	status_label.text = message
	status_label.visible = true
	status_timer.start()

func _on_fire() -> void:
	if interact_ready and not enemy_actionable:
		_on_interact()
	else:
		_show_status("FIRE  /  MOCK INPUT ONLY")

func _on_interact() -> void:
	if not interact_ready:
		return
	_show_status("ARCHIVE TERMINAL  /  INTERACTION PREVIEW")

func _on_cast() -> void:
	if salts < 20:
		_show_status("NOT ENOUGH SALTS")
		return
	salts -= 20
	_refresh_resources()
	_show_status("CAST VIGOR  /  20 SALTS SPENT (MOCK)")

func _on_dodge() -> void:
	_show_status("DODGE  /  MOCK INPUT ONLY")

func _on_melee() -> void:
	_show_status("MELEE  /  MOCK INPUT ONLY")

func _toggle_pause() -> void:
	if is_instance_valid(paused_overlay):
		paused_overlay.queue_free()
		paused_overlay = null
		return
	paused_overlay = ColorRect.new()
	paused_overlay.name = "PausePreview"
	paused_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paused_overlay.color = Color(0.01, 0.025, 0.03, 0.88)
	add_child(paused_overlay)
	var card := Panel.new()
	card.position = Vector2(166, 75)
	card.size = Vector2(148, 120)
	card.add_theme_stylebox_override("panel", _style(PANEL, BRASS, 2))
	paused_overlay.add_child(card)
	_add_text(card, "PAUSED", 11, BRASS, Vector2(0, 8), Vector2(148, 20), HORIZONTAL_ALIGNMENT_CENTER)
	_add_text(card, "HUDTEST PREVIEW", 7, IVORY, Vector2(0, 34), Vector2(148, 16), HORIZONTAL_ALIGNMENT_CENTER)
	var resume := Button.new()
	resume.text = "RESUME"
	resume.position = Vector2(28, 72)
	resume.size = Vector2(92, 28)
	resume.pressed.connect(_toggle_pause)
	resume.add_theme_stylebox_override("normal", _style(PANEL_SOFT, BRASS, 1))
	card.add_child(resume)
