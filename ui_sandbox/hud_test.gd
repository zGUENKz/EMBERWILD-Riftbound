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

class HudGlyph extends Control:
	var kind := "gun"
	var tint := Color.WHITE
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c := size * 0.5
		var light := tint.lightened(0.22)
		match kind:
			"gun":
				draw_colored_polygon(PackedVector2Array([c+Vector2(-13,-3),c+Vector2(7,-3),c+Vector2(13,-7),c+Vector2(15,-4),c+Vector2(8,1),c+Vector2(-13,1)]),tint)
				draw_colored_polygon(PackedVector2Array([c+Vector2(-5,1),c+Vector2(2,1),c+Vector2(0,10),c+Vector2(-4,10)]),light)
				draw_line(c+Vector2(10,-5),c+Vector2(17,-5),light,2.0,true)
				draw_line(c+Vector2(-13,-6),c+Vector2(-13,2),light,2.0,true)
			"shotgun":
				draw_colored_polygon(PackedVector2Array([c+Vector2(-12,-3),c+Vector2(8,-3),c+Vector2(14,-7),c+Vector2(17,-5),c+Vector2(10,1),c+Vector2(-12,1)]),tint)
				draw_line(c+Vector2(-12,-5),c+Vector2(-17,-5),light,3.0,true)
				draw_colored_polygon(PackedVector2Array([c+Vector2(-5,1),c+Vector2(3,1),c+Vector2(1,10),c+Vector2(-3,10)]),light)
			"flame":
				draw_colored_polygon(PackedVector2Array([c+Vector2(0,-13),c+Vector2(8,-2),c+Vector2(7,7),c+Vector2(0,13),c+Vector2(-8,7),c+Vector2(-7,-2),c+Vector2(-2,2)]),tint)
				draw_colored_polygon(PackedVector2Array([c+Vector2(1,-4),c+Vector2(5,4),c+Vector2(0,9),c+Vector2(-4,4)]),light)
			"possession":
				draw_colored_polygon(PackedVector2Array([c+Vector2(0,-13),c+Vector2(10,-3),c+Vector2(0,13),c+Vector2(-10,-3)]),Color(tint,0.16))
				draw_polyline(PackedVector2Array([c+Vector2(0,-13),c+Vector2(10,-3),c+Vector2(0,13),c+Vector2(-10,-3),c+Vector2(0,-13)]),tint,2.0,true)
				draw_circle(c,3.0,light)
			"cast":
				for i in range(8):
					var angle := TAU*float(i)/8.0
					draw_line(c+Vector2(cos(angle),sin(angle))*5.0,c+Vector2(cos(angle),sin(angle))*12.0,tint,2.0,true)
				draw_circle(c,4.0,light)
			"dodge":
				draw_line(c+Vector2(-13,4),c+Vector2(4,-4),tint,3.0,true)
				draw_line(c+Vector2(-8,10),c+Vector2(9,2),Color(tint,0.65),2.0,true)
				draw_polyline(PackedVector2Array([c+Vector2(0,-12),c+Vector2(13,-4),c+Vector2(3,5)]),light,3.0,true)
			"melee":
				draw_line(c+Vector2(-11,-11),c+Vector2(10,10),tint,3.0,true)
				draw_line(c+Vector2(11,-11),c+Vector2(-10,10),light,3.0,true)
				draw_line(c+Vector2(-14,-14),c+Vector2(-8,-14),tint,2.0,true)
				draw_line(c+Vector2(14,-14),c+Vector2(8,-14),light,2.0,true)
			"fire":
				draw_arc(c,9.0,0.0,TAU,32,tint,2.0,true)
				draw_line(c+Vector2(-16,0),c+Vector2(-5,0),light,2.0,true)
				draw_line(c+Vector2(5,0),c+Vector2(16,0),light,2.0,true)
				draw_line(c+Vector2(0,-16),c+Vector2(0,-5),light,2.0,true)
				draw_line(c+Vector2(0,5),c+Vector2(0,16),light,2.0,true)
				draw_circle(c,2.5,light)
			"empty":
				draw_arc(c,9.0,0.0,TAU,32,Color(tint,0.45),1.5,true)


class MiniMapPreview extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var w := size.x
		var h := size.y
		var col := Color("#78958e")
		var faint := Color("#78958e",0.35)
		draw_line(Vector2(w*0.08,h*0.18),Vector2(w*0.92,h*0.18),faint,1.0,true)
		draw_line(Vector2(w*0.08,h*0.82),Vector2(w*0.92,h*0.82),faint,1.0,true)
		draw_polyline(PackedVector2Array([Vector2(w*0.08,h*0.72),Vector2(w*0.28,h*0.72),Vector2(w*0.28,h*0.48),Vector2(w*0.47,h*0.48),Vector2(w*0.47,h*0.25),Vector2(w*0.72,h*0.25),Vector2(w*0.72,h*0.52),Vector2(w*0.92,h*0.52)]),col,2.0,true)
		draw_polyline(PackedVector2Array([Vector2(w*0.08,h*0.35),Vector2(w*0.26,h*0.35),Vector2(w*0.26,h*0.48),Vector2(w*0.47,h*0.48)]),faint,1.0,true)
		draw_circle(Vector2(w*0.47,h*0.48),2.2,Color("#d4b47b"))
		draw_colored_polygon(PackedVector2Array([Vector2(w*0.72,h*0.36),Vector2(w*0.72-4,h*0.45),Vector2(w*0.72+4,h*0.45)]),Color("#e3c17c"))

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
var weapons: Array[String] = ["RIFT-CARBINE", "BROADSIDE"]
var vigors: Array[String] = ["DEVIL'S KISS", "POSSESSION"]
var weapon_collection: Array[String] = ["RIFT-CARBINE", "BROADSIDE"]
var vigor_collection: Array[String] = ["DEVIL'S KISS", "POSSESSION"]
var pending_weapon := ""
var pending_vigor := ""
var interact_available := false
var toast_timer: Timer
var health_label: Label
var shield_label: Label
var ammo_label: Label
var ammo_weapon_label: Label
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
var player_body: CharacterBody3D
var world_camera: Camera3D
var world_terminal: Node3D
var move_vector := Vector2.ZERO
var interaction_forced := false

func _ready() -> void:
	_build_world_preview()
	_build_canvas()
	_build_hud()
	_build_scenario_tools()
	_refresh_all()
	_show_toast("HUD DESIGN PREVIEW  ·  MOCK DATA ONLY")

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F9:
		_toggle_scenario_panel()

func _process(delta: float) -> void:
	if vigor_cooldown > 0.0:
		vigor_cooldown = maxf(0.0, vigor_cooldown - delta)
		_refresh_vigor_status()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player_body):
		return
	var input_vector := move_vector
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input_vector.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input_vector.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input_vector.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input_vector.y += 1.0
	input_vector = input_vector.limit_length(1.0)
	var direction := Vector3.ZERO
	if input_vector.length_squared() > 0.001:
		var forward := -world_camera.global_transform.basis.z
		forward.y = 0.0
		forward = forward.normalized()
		var right := world_camera.global_transform.basis.x
		right.y = 0.0
		right = right.normalized()
		direction = (right * input_vector.x + forward * -input_vector.y).normalized()
	player_body.velocity.x = direction.x * 3.1
	player_body.velocity.z = direction.z * 3.1
	player_body.velocity.y = 0.0
	player_body.move_and_slide()
	if direction.length_squared() > 0.01:
		player_body.rotation.y = lerp_angle(player_body.rotation.y, atan2(direction.x, direction.z), clampf(delta * 10.0, 0.0, 1.0))
	var camera_target := player_body.global_position + Vector3(0.0, 8.0, 9.0)
	world_camera.global_position = world_camera.global_position.lerp(camera_target, clampf(delta * 5.0, 0.0, 1.0))
	world_camera.look_at(player_body.global_position + Vector3(0.0, 0.85, 0.0), Vector3.UP)
	if not interaction_forced and is_instance_valid(world_terminal) and is_instance_valid(interact_button):
		var in_range := player_body.global_position.distance_to(world_terminal.global_position) <= 2.6
		if in_range != interact_available:
			interact_available = in_range
			interact_button.visible = in_range

func _build_world_preview() -> void:
	var layer := SubViewportContainer.new()
	layer.name = "WorldPreviewLayer"
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.stretch = true
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	var viewport := SubViewport.new()
	viewport.name = "WorldPreview"
	viewport.size = Vector2i(480, 270)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	layer.add_child(viewport)
	var world := Node3D.new()
	world.name = "WorldRoot"
	viewport.add_child(world)

	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#132b31")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#a9b6a6")
	environment.ambient_light_energy = 0.72
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_environment.environment = environment
	world.add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -28.0, 0.0)
	sun.light_color = Color("#f1d8a7")
	sun.light_energy = 1.25
	sun.shadow_enabled = false
	world.add_child(sun)

	var floor := MeshInstance3D.new()
	floor.name = "ArtDecoCourtyardFloor"
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(26.0, 26.0)
	floor.mesh = floor_mesh
	floor.material_override = _world_material(Color("#526b68"))
	floor.position.y = -0.08
	world.add_child(floor)
	for index in range(-10, 11, 2):
		_add_box(world, "FloorInlayX_%d" % index, Vector3(float(index), -0.045, 0.0), Vector3(0.035, 0.012, 22.0), Color("#9b8054"))
		_add_box(world, "FloorInlayZ_%d" % index, Vector3(0.0, -0.044, float(index)), Vector3(22.0, 0.012, 0.035), Color("#9b8054"))

	_add_box(world, "RearFacade", Vector3(0.0, 2.0, -7.2), Vector3(18.0, 4.0, 0.55), Color("#29454a"))
	_add_box(world, "RearFacadeBrassBand", Vector3(0.0, 3.55, -6.88), Vector3(18.2, 0.12, 0.12), Color("#b58a4b"))
	_add_box(world, "CentralLintel", Vector3(0.0, 3.1, -6.65), Vector3(5.4, 0.32, 0.8), Color("#d0bd91"))
	_add_box(world, "CentralDoorShadow", Vector3(0.0, 1.35, -6.88), Vector3(2.3, 2.7, 0.12), Color("#10252b"))
	for side in [-1.0, 1.0]:
		_add_deco_column(world, side * 3.0, -6.7)
		_add_deco_column(world, side * 7.0, -4.0)
		_add_deco_column(world, side * 7.0, 3.0)
	_add_box(world, "LeftBalustrade", Vector3(-7.0, 0.65, 0.0), Vector3(0.25, 1.3, 8.0), Color("#344f50"))
	_add_box(world, "RightBalustrade", Vector3(7.0, 0.65, 0.0), Vector3(0.25, 1.3, 8.0), Color("#344f50"))
	_add_box(world, "BalustradeBrassLeft", Vector3(-7.0, 1.34, 0.0), Vector3(0.32, 0.07, 8.1), Color("#b58a4b"))
	_add_box(world, "BalustradeBrassRight", Vector3(7.0, 1.34, 0.0), Vector3(0.32, 0.07, 8.1), Color("#b58a4b"))

	world_terminal = Node3D.new()
	world_terminal.name = "ContextTerminal"
	world_terminal.position = Vector3(0.0, 0.0, -3.8)
	world.add_child(world_terminal)
	_add_cylinder(world_terminal, "TerminalBase", Vector3(0.0, 0.25, 0.0), 0.72, 0.5, Color("#9b8054"))
	_add_box(world_terminal, "TerminalBody", Vector3(0.0, 1.0, 0.0), Vector3(0.78, 1.0, 0.5), Color("#29464b"))
	_add_box(world_terminal, "TerminalFace", Vector3(0.0, 1.05, 0.27), Vector3(0.48, 0.62, 0.035), Color("#78aaa2"))
	_add_box(world_terminal, "TerminalCap", Vector3(0.0, 1.58, 0.0), Vector3(1.05, 0.12, 0.72), Color("#b58a4b"))
	var terminal_label := Label3D.new()
	terminal_label.text = "ARCHIVE TERMINAL"
	terminal_label.position = Vector3(0.0, 2.05, 0.0)
	terminal_label.font_size = 24
	terminal_label.pixel_size = 0.006
	terminal_label.modulate = Color("#f0e5ce")
	world_terminal.add_child(terminal_label)

	_add_display_pedestal(world, Vector3(-4.0, 0.0, -2.6), Color("#c27b62"), "FIREARM")
	_add_display_pedestal(world, Vector3(4.0, 0.0, -2.6), Color("#a47bd0"), "VIGOR")

	player_body = CharacterBody3D.new()
	player_body.name = "PreviewPlayer"
	player_body.position = Vector3(0.0, 0.0, 2.8)
	player_body.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var collision := CollisionShape3D.new()
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.radius = 0.34
	capsule_shape.height = 1.65
	collision.shape = capsule_shape
	collision.position.y = 0.82
	player_body.add_child(collision)
	var body := MeshInstance3D.new()
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.34
	body_mesh.height = 1.45
	body.mesh = body_mesh
	body.position.y = 0.83
	body.material_override = _world_material(Color("#315c5b"))
	player_body.add_child(body)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.23
	head_mesh.height = 0.46
	head.mesh = head_mesh
	head.position.y = 1.65
	head.material_override = _world_material(Color("#d4b992"))
	player_body.add_child(head)
	_add_box(player_body, "ShoulderMantle", Vector3(0.0, 1.25, 0.0), Vector3(0.82, 0.22, 0.48), Color("#b58a4b"))
	_add_box(player_body, "BackMantle", Vector3(0.0, 0.82, 0.28), Vector3(0.62, 0.82, 0.12), Color("#243b42"))
	world.add_child(player_body)

	world_camera = Camera3D.new()
	world_camera.name = "PreviewCamera"
	world_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	world_camera.size = 13.5
	world_camera.position = player_body.position + Vector3(0.0, 8.0, 9.0)
	world_camera.current = true
	world.add_child(world_camera)
	world_camera.look_at(player_body.position + Vector3(0.0, 0.85, 0.0), Vector3.UP)

func _world_material(tint: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.88
	return material

func _add_box(parent: Node3D, node_name: String, at: Vector3, dimensions: Vector3, tint: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	instance.mesh = mesh
	instance.position = at
	instance.material_override = _world_material(tint)
	parent.add_child(instance)
	return instance

func _add_cylinder(parent: Node3D, node_name: String, at: Vector3, radius: float, height: float, tint: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.88
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	instance.mesh = mesh
	instance.position = at
	instance.material_override = _world_material(tint)
	parent.add_child(instance)
	return instance

func _add_deco_column(parent: Node3D, x: float, z: float) -> void:
	_add_box(parent, "ColumnFoot", Vector3(x, 0.18, z), Vector3(1.1, 0.36, 1.1), Color("#b58a4b"))
	_add_cylinder(parent, "ColumnShaft", Vector3(x, 1.75, z), 0.38, 2.8, Color("#d0c2a2"))
	_add_box(parent, "ColumnCapital", Vector3(x, 3.22, z), Vector3(0.96, 0.28, 0.96), Color("#b58a4b"))

func _add_display_pedestal(parent: Node3D, at: Vector3, glow: Color, label_text: String) -> void:
	var pedestal := Node3D.new()
	pedestal.name = label_text + "ModelStand"
	pedestal.position = at
	parent.add_child(pedestal)
	_add_cylinder(pedestal, "StandBase", Vector3(0.0, 0.2, 0.0), 0.48, 0.4, Color("#9b8054"))
	_add_cylinder(pedestal, "StandColumn", Vector3(0.0, 0.62, 0.0), 0.22, 0.48, Color("#29464b"))
	_add_cylinder(pedestal, "StandTop", Vector3(0.0, 0.9, 0.0), 0.4, 0.12, Color("#b58a4b"))
	var orb := MeshInstance3D.new()
	var orb_mesh := SphereMesh.new()
	orb_mesh.radius = 0.28
	orb_mesh.height = 0.56
	orb.mesh = orb_mesh
	orb.position.y = 1.35
	var orb_material := _world_material(glow)
	orb_material.emission_enabled = true
	orb_material.emission = glow
	orb_material.emission_energy_multiplier = 0.45
	orb.material_override = orb_material
	pedestal.add_child(orb)

func _on_joystick_move_changed(value: Vector2) -> void:
	move_vector = value.limit_length(1.0)


func _build_canvas() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Transparent edge shading keeps the 3D preview visible while preserving HUD contrast.
	var top_shade := ColorRect.new()
	top_shade.name = "TopHudShade"
	top_shade.color = Color(0.025, 0.06, 0.07, 0.36)
	top_shade.anchor_right = 1.0
	top_shade.anchor_bottom = 0.19
	top_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_shade)
	var bottom_shade := ColorRect.new()
	bottom_shade.name = "BottomHudShade"
	bottom_shade.color = Color(0.015, 0.035, 0.045, 0.18)
	bottom_shade.anchor_top = 0.89
	bottom_shade.anchor_right = 1.0
	bottom_shade.anchor_bottom = 1.0
	bottom_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bottom_shade)

func _build_hud() -> void:
	var vitals := _panel("VitalsPanel", Rect2(0.035,0.035,0.205,0.18))
	var vitals_style := StyleBoxFlat.new()
	vitals_style.bg_color=Color("#081b20",0.82)
	vitals_style.border_color=Color(BRASS,0.62)
	vitals_style.set_border_width_all(1)
	vitals_style.border_width_left=2
	vitals_style.set_corner_radius_all(4)
	vitals_style.content_margin_left=7
	vitals_style.content_margin_right=7
	vitals_style.content_margin_top=4
	vitals_style.content_margin_bottom=4
	vitals.add_theme_stylebox_override("panel",vitals_style)
	var stats := VBoxContainer.new()
	stats.add_theme_constant_override("separation",1)
	_content(vitals).add_child(stats)
	var name_row := HBoxContainer.new()
	name_row.add_child(_label("PATHFINDER",8,IVORY))
	var name_spacer := Control.new()
	name_spacer.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	name_row.add_child(name_spacer)
	name_row.add_child(_label("LV 12",7,BRASS))
	stats.add_child(name_row)
	health_label=_label("",7,IVORY)
	stats.add_child(health_label)
	health_bar=_meter(RED,6)
	stats.add_child(health_bar)
	shield_label=_label("",7,BLUE)
	stats.add_child(shield_label)
	shield_bar=_meter(BLUE,5)
	stats.add_child(shield_bar)

	var zone := _label("CLOUDREACH",12,IVORY)
	zone.anchor_left=0.285
	zone.anchor_right=0.715
	zone.anchor_top=0.035
	zone.anchor_bottom=0.095
	zone.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	zone.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	add_child(zone)
	var objective := _label("◇  FIND THE LOST SIGNAL",8,BRASS)
	objective.anchor_left=0.285
	objective.anchor_right=0.715
	objective.anchor_top=0.095
	objective.anchor_bottom=0.145
	objective.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	objective.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	add_child(objective)
	var divider := ColorRect.new()
	divider.color=Color(BRASS,0.55)
	divider.anchor_left=0.43
	divider.anchor_right=0.57
	divider.anchor_top=0.16
	divider.anchor_bottom=0.16
	divider.offset_bottom=1
	divider.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(divider)

	var map := _panel("MinimapPanel",Rect2(0.865,0.035,0.105,0.17))
	var map_style := StyleBoxFlat.new()
	map_style.bg_color=Color("#081b20",0.82)
	map_style.border_color=Color(TEAL,0.72)
	map_style.set_border_width_all(1)
	map_style.set_corner_radius_all(4)
	map_style.content_margin_left=4
	map_style.content_margin_right=4
	map_style.content_margin_top=3
	map_style.content_margin_bottom=3
	map.add_theme_stylebox_override("panel",map_style)
	var compass := _label("N",7,BRASS)
	compass.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_content(map).add_child(compass)
	var map_art := MiniMapPreview.new()
	map_art.name="MinimapArt"
	map_art.custom_minimum_size=Vector2(0,25)
	map_art.size_flags_vertical=Control.SIZE_EXPAND_FILL
	_content(map).add_child(map_art)

	var pause := _button("Ⅱ",Vector2(30,30),BRASS)
	pause.name="PauseButton"
	pause.anchor_left=0.815
	pause.anchor_right=0.815
	pause.anchor_top=0.085
	pause.anchor_bottom=0.085
	pause.offset_left=-15
	pause.offset_right=15
	pause.offset_top=-15
	pause.offset_bottom=15
	pause.pressed.connect(_toggle_pause_panel)
	add_child(pause)

	var joystick := Control.new()
	joystick.name="ThumbstickPreview"
	joystick.set_script(load("res://ui_sandbox/hud_test_joystick.gd"))
	joystick.anchor_left=0.045
	joystick.anchor_right=0.045
	joystick.anchor_top=0.54
	joystick.anchor_bottom=0.54
	joystick.offset_right=112
	joystick.offset_bottom=112
	joystick.custom_minimum_size=Vector2(112,112)
	add_child(joystick)
	joystick.connect("move_changed",Callable(self,"_on_joystick_move_changed"))

	var weapon_group := Control.new()
	weapon_group.name="WeaponLoadout"
	weapon_group.anchor_left=0.295
	weapon_group.anchor_right=0.485
	weapon_group.anchor_top=0.75
	weapon_group.anchor_bottom=0.965
	add_child(weapon_group)
	weapon_collection_label=_label("FIREARMS",7,BRASS)
	weapon_collection_label.anchor_right=1.0
	weapon_collection_label.anchor_bottom=0.15
	weapon_group.add_child(weapon_collection_label)
	var weapon_row := HBoxContainer.new()
	weapon_row.anchor_top=0.15
	weapon_row.anchor_right=1.0
	weapon_row.anchor_bottom=1.0
	weapon_row.add_theme_constant_override("separation",5)
	weapon_group.add_child(weapon_row)
	for i in range(2):
		var slot := _quick_slot(BRASS,"gun" if i==0 else "shotgun")
		slot.custom_minimum_size=Vector2(0,48)
		slot.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		slot.size_flags_vertical=Control.SIZE_EXPAND_FILL
		slot.pressed.connect(_select_weapon.bind(i))
		weapon_row.add_child(slot)
		weapon_slot_buttons.append(slot)

	var vigor_group := Control.new()
	vigor_group.name="VigorLoadout"
	vigor_group.anchor_left=0.505
	vigor_group.anchor_right=0.695
	vigor_group.anchor_top=0.75
	vigor_group.anchor_bottom=0.965
	add_child(vigor_group)
	vigor_collection_label=_label("VIGORS",7,RIFT)
	vigor_collection_label.anchor_right=1.0
	vigor_collection_label.anchor_bottom=0.15
	vigor_group.add_child(vigor_collection_label)
	var vigor_row := HBoxContainer.new()
	vigor_row.anchor_top=0.15
	vigor_row.anchor_right=1.0
	vigor_row.anchor_bottom=1.0
	vigor_row.add_theme_constant_override("separation",5)
	vigor_group.add_child(vigor_row)
	for i in range(2):
		var slot := _quick_slot(RIFT,"flame" if i==0 else "possession")
		slot.custom_minimum_size=Vector2(0,48)
		slot.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		slot.size_flags_vertical=Control.SIZE_EXPAND_FILL
		slot.pressed.connect(_select_vigor.bind(i))
		vigor_row.add_child(slot)
		vigor_slot_buttons.append(slot)

	vigor_state_label=_label("",6,RIFT)
	vigor_state_label.anchor_left=0.505
	vigor_state_label.anchor_right=0.695
	vigor_state_label.anchor_top=0.715
	vigor_state_label.anchor_bottom=0.75
	vigor_state_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	add_child(vigor_state_label)
	ammo_weapon_label=_label("",6,BRASS)
	ammo_weapon_label.anchor_left=0.295
	ammo_weapon_label.anchor_right=0.485
	ammo_weapon_label.anchor_top=0.715
	ammo_weapon_label.anchor_bottom=0.75
	ammo_weapon_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	add_child(ammo_weapon_label)
	ammo_label=_label("",7,IVORY)
	ammo_label.anchor_left=0.295
	ammo_label.anchor_right=0.485
	ammo_label.anchor_top=0.715
	ammo_label.anchor_bottom=0.75
	ammo_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	ammo_label.visible=false
	add_child(ammo_label)

	var fire := _action_button("FIRE",Vector2(72,72),RED,Vector2(0.89,0.61),"fire")
	fire.pressed.connect(_fire_weapon)
	var cast := _action_button("CAST",Vector2(58,58),RIFT,Vector2(0.75,0.61),"cast")
	cast.pressed.connect(_cast_vigor)
	var dodge := _action_button("DODGE",Vector2(58,58),TEAL,Vector2(0.75,0.85),"dodge")
	dodge.pressed.connect(_dodge_preview)
	var melee := _action_button("MELEE",Vector2(56,56),BRASS,Vector2(0.89,0.85),"melee")
	melee.name="MeleeButton"
	melee.pressed.connect(_melee_preview)

	interact_button=_button("INTERACT",Vector2(104,36),TEAL)
	interact_button.name="InteractButton"
	interact_button.anchor_left=0.52
	interact_button.anchor_right=0.52
	interact_button.anchor_top=0.56
	interact_button.anchor_bottom=0.56
	interact_button.offset_left=-52
	interact_button.offset_right=52
	interact_button.offset_top=-18
	interact_button.offset_bottom=18
	interact_button.visible=false
	interact_button.pressed.connect(_interact_preview)
	add_child(interact_button)

	pickup_hint=_label("",7,BRASS)
	pickup_hint.anchor_left=0.285
	pickup_hint.anchor_right=0.715
	pickup_hint.anchor_top=0.66
	pickup_hint.anchor_bottom=0.70
	pickup_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	pickup_hint.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	pickup_hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	add_child(pickup_hint)
	status_label=_label("",8,IVORY)
	status_label.anchor_left=0.29
	status_label.anchor_right=0.71
	status_label.anchor_top=0.42
	status_label.anchor_bottom=0.48
	status_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	add_child(status_label)
	toast_timer=_timer(2.2)
	toast_timer.timeout.connect(func() -> void: status_label.text="")

func _quick_slot(edge: Color, icon_kind: String) -> Button:
	var slot := _button("",Vector2(0,48),edge)
	var normal := StyleBoxFlat.new()
	normal.bg_color=Color("#081b20",0.84)
	normal.border_color=Color(edge,0.68)
	normal.set_border_width_all(1)
	normal.border_width_bottom=2
	normal.set_corner_radius_all(5)
	normal.content_margin_left=2
	normal.content_margin_right=2
	normal.content_margin_top=2
	normal.content_margin_bottom=2
	var active := normal.duplicate() as StyleBoxFlat
	active.bg_color=Color(edge,0.20)
	active.border_color=edge.lightened(0.28)
	active.set_border_width_all(2)
	active.border_width_bottom=3
	slot.add_theme_stylebox_override("normal",normal)
	slot.add_theme_stylebox_override("hover",active)
	slot.add_theme_stylebox_override("pressed",active)
	slot.add_theme_stylebox_override("focus",normal)
	slot.set_meta("slot_normal",normal)
	slot.set_meta("slot_active",active)
	var icon := HudGlyph.new()
	icon.name="SlotIcon"
	icon.kind=icon_kind
	icon.tint=edge.lightened(0.16)
	icon.anchor_left=0.5
	icon.anchor_right=0.5
	icon.offset_left=-14
	icon.offset_right=14
	icon.offset_top=3
	icon.offset_bottom=25
	slot.add_child(icon)
	var name_label := _label("",6,IVORY)
	name_label.name="SlotName"
	name_label.anchor_right=1.0
	name_label.anchor_top=0.58
	name_label.anchor_bottom=0.98
	name_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	name_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	slot.add_child(name_label)
	return slot

func _action_button(value: String, minimum: Vector2, edge: Color, anchor: Vector2, icon_kind: String) -> Button:
	var b := _button("",minimum,edge)
	b.name=value.to_lower().capitalize()+"Button"
	b.custom_minimum_size=minimum
	b.anchor_left=anchor.x
	b.anchor_right=anchor.x
	b.anchor_top=anchor.y
	b.anchor_bottom=anchor.y
	b.offset_left=-minimum.x*0.5
	b.offset_right=minimum.x*0.5
	b.offset_top=-minimum.y*0.5
	b.offset_bottom=minimum.y*0.5
	var normal := StyleBoxFlat.new()
	normal.bg_color=Color("#071a20",0.84)
	normal.border_color=edge
	normal.set_border_width_all(2 if value=="FIRE" else 1)
	normal.set_corner_radius_all(int(minimum.x*0.5))
	normal.shadow_color=Color(0,0,0,0.42)
	normal.shadow_size=3
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color=Color(edge,0.32)
	pressed.border_color=edge.lightened(0.3)
	b.add_theme_stylebox_override("normal",normal)
	b.add_theme_stylebox_override("hover",normal)
	b.add_theme_stylebox_override("pressed",pressed)
	b.add_theme_stylebox_override("focus",normal)
	var icon := HudGlyph.new()
	icon.name="ActionIcon"
	icon.kind=icon_kind
	icon.tint=edge.lightened(0.24)
	var icon_size := 26.0 if value=="FIRE" else 22.0
	icon.anchor_left=0.5
	icon.anchor_right=0.5
	icon.offset_left=-icon_size*0.5
	icon.offset_right=icon_size*0.5
	icon.offset_top=8 if value=="FIRE" else 6
	icon.offset_bottom=icon.offset_top+icon_size
	b.add_child(icon)
	var action_label := _label(value,7 if value=="FIRE" else 6,IVORY)
	action_label.name="ActionLabel"
	action_label.anchor_right=1.0
	action_label.anchor_top=0.67
	action_label.anchor_bottom=0.96
	action_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	action_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	b.add_child(action_label)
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
	test_button.visible = false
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
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	health_label.text="HP  %03d / %03d" % [health,max_health]
	shield_label.text="SHIELD  %03d / %03d" % [shield,max_shield]
	health_bar.value=float(health)/float(max_health)*100.0
	shield_bar.value=float(shield)/float(max_shield)*100.0
	var selected_weapon_name := weapons[selected_weapon] if selected_weapon<weapons.size() else "NO FIREARM"
	ammo_weapon_label.text="%s  ·  %02d / %02d" % [selected_weapon_name,ammo,reserve_ammo]
	ammo_label.text="%02d  /  %02d" % [ammo,reserve_ammo]
	_refresh_collection_labels()
	for i in range(2):
		var weapon_name := weapons[i] if i<weapons.size() else "EMPTY"
		var vigor_name := vigors[i] if i<vigors.size() else "EMPTY"
		var weapon_slot := weapon_slot_buttons[i]
		var vigor_slot := vigor_slot_buttons[i]
		(weapon_slot.get_node("SlotName") as Label).text=_slot_label(weapon_name)
		(vigor_slot.get_node("SlotName") as Label).text=_slot_label(vigor_name)
		var weapon_icon := weapon_slot.get_node("SlotIcon") as HudGlyph
		var vigor_icon := vigor_slot.get_node("SlotIcon") as HudGlyph
		weapon_icon.kind="empty" if weapon_name=="EMPTY" else ("gun" if i==0 else "shotgun")
		vigor_icon.kind="empty" if vigor_name=="EMPTY" else ("flame" if vigor_name=="DEVIL'S KISS" else "possession")
		weapon_icon.tint=BRASS.lightened(0.16)
		vigor_icon.tint=RIFT.lightened(0.16)
		weapon_icon.queue_redraw()
		vigor_icon.queue_redraw()
		weapon_slot.add_theme_stylebox_override("normal",weapon_slot.get_meta("slot_active") if i==selected_weapon else weapon_slot.get_meta("slot_normal"))
		vigor_slot.add_theme_stylebox_override("normal",vigor_slot.get_meta("slot_active") if i==selected_vigor else vigor_slot.get_meta("slot_normal"))
	_refresh_vigor_status()
	_refresh_pickup_hint()

func _slot_label(item_name: String) -> String:
	match item_name:
		"RIFT-CARBINE":
			return "RIFT"
		"BROADSIDE":
			return "BROAD"
		"DEVIL'S KISS":
			return "DEVIL"
		"POSSESSION":
			return "POSSESS"
		"SHOCK JOCKEY":
			return "SHOCK"
		"EMBER-REPEATER":
			return "EMBER"
		"EMPTY":
			return "—"
		_:
			return item_name

func _refresh_collection_labels() -> void:
	if is_instance_valid(weapon_collection_label):
		weapon_collection_label.text = "FIREARMS"
	if is_instance_valid(vigor_collection_label):
		vigor_collection_label.text = "VIGORS"

func _refresh_vigor_status() -> void:
	if is_instance_valid(vigor_state_label):
		var state := "READY" if vigor_cooldown <= 0.0 else "COOLDOWN %.1fs" % vigor_cooldown
		vigor_state_label.text = "%s  ·  %d SALTS" % [state, salts]

func _refresh_pickup_hint() -> void:
	var hints: Array[String] = []
	if not pending_weapon.is_empty():
		hints.append("FIREARM FOUND: %s  ·  TAP A SLOT TO REPLACE" % pending_weapon if weapons.size() >= 2 else "NEW FIREARM: %s  ·  ADDED TO EMPTY SLOT" % pending_weapon)
	if not pending_vigor.is_empty():
		hints.append("VIGOR FOUND: %s  ·  TAP A SLOT TO REPLACE" % pending_vigor if vigors.size() >= 2 else "NEW VIGOR: %s  ·  ADDED TO EMPTY SLOT" % pending_vigor)
	pickup_hint.text = "     ".join(hints)
	pickup_hint.visible = not hints.is_empty()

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
	if not pending_weapon.is_empty():
		_equip_pending_weapon(index)
		return
	if index >= weapons.size():
		_show_toast("EMPTY FIREARM SLOT")
		return
	selected_weapon = index
	_refresh_all()
	_show_toast("EQUIPPED  ·  " + weapons[index])

func _select_vigor(index: int) -> void:
	if not pending_vigor.is_empty():
		_equip_pending_vigor(index)
		return
	if index >= vigors.size():
		_show_toast("EMPTY VIGOR SLOT")
		return
	selected_vigor = index
	_refresh_all()
	_show_toast("SELECTED  ·  " + vigors[index])

func _equip_pending_weapon(index: int) -> void:
	if pending_weapon.is_empty():
		return
	var incoming := pending_weapon
	if index < weapons.size():
		var previous := weapons[index]
		if not weapon_collection.has(previous):
			weapon_collection.append(previous)
		weapons[index] = incoming
	else:
		weapons.append(incoming)
	if not weapon_collection.has(incoming):
		weapon_collection.append(incoming)
	selected_weapon = index
	pending_weapon = ""
	_refresh_all()
	_show_toast("EQUIPPED  ·  " + incoming)

func _equip_pending_vigor(index: int) -> void:
	if pending_vigor.is_empty():
		return
	var incoming := pending_vigor
	if index < vigors.size():
		var previous := vigors[index]
		if not vigor_collection.has(previous):
			vigor_collection.append(previous)
		vigors[index] = incoming
	else:
		vigors.append(incoming)
	if not vigor_collection.has(incoming):
		vigor_collection.append(incoming)
	selected_vigor = index
	pending_vigor = ""
	_refresh_all()
	_show_toast("SELECTED  ·  " + incoming)

func _dodge_preview() -> void:
	_show_toast("DODGE  ·  INPUT PREVIEW ONLY")

func _melee_preview() -> void:
	_show_toast("MELEE  ·  INPUT PREVIEW ONLY")

func _interact_preview() -> void:
	if not interact_available:
		return
	_show_toast("ARCHIVE TERMINAL  ·  INTERACTION PREVIEW ONLY")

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
	pending_weapon = "EMBER-REPEATER"
	if weapons.size() < 2:
		weapons.append(pending_weapon)
		if not weapon_collection.has(pending_weapon):
			weapon_collection.append(pending_weapon)
		pending_weapon = ""
		_show_toast("FIREARM AUTO-COLLECTED  ·  EMPTY SLOT")
	else:
		_show_toast("FIREARM NEARBY  ·  TAP A SLOT TO REPLACE")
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
		_show_toast("VIGOR NEARBY  ·  TAP A SLOT TO REPLACE")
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
	weapons = ["RIFT-CARBINE", "BROADSIDE"]
	vigors = ["DEVIL'S KISS", "POSSESSION"]
	weapon_collection = ["RIFT-CARBINE", "BROADSIDE"]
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
