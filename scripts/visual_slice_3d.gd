extends Node3D

const TouchPad = preload("res://scripts/touch_action_pad.gd")
const VfxLib = preload("res://scripts/vfx.gd")
## First real 3D vertical slice: authored geometry, orthographic camera and mobile analog input.
## Kept separate from the legacy 2D scene until the slice passes device QA.

const STONE := Color("#c9bda5")
const STONE_DARK := Color("#756b5c")
const BRASS := Color("#ad854c")
const GLASS := Color("#4d9b9b")
const TEAL := Color("#142d36")
const RIFT := Color("#9465c4")
const BLENDER_KIT_PATH := "res://assets/environment/cloudreach_artdeco_kit.glb"

var player: CharacterBody3D
var player_sprite: Sprite3D
var _sprite_health := 100
var camera: Camera3D
var move_vector := Vector2.ZERO
var joystick: Control
var world_root: Node3D
var enemies: Array = []
var player_facing := Vector3(0.0, 0.0, -1.0)
var player_health := 100
var player_invulnerability := 0.0
var melee_cooldown := 0.0
var fire_cooldown := 0.0
var volt_cooldown := 0.0
var dodge_remaining := 0.0
var dodge_cooldown_remaining := 0.0
var dodge_direction := Vector3.ZERO
var movement_hold_time := 0.0
var sprint_active := false
var current_move_speed := 0.0
const WALK_SPEED := 4.2
const SPRINT_SPEED := 6.4
const AUTO_SPRINT_DELAY := 1.2
const ANALOG_SPRINT_START := 0.82
const ANALOG_SPRINT_THRESHOLD := 0.96
const MOVE_ACCELERATION := 18.0
const MOVE_DECELERATION := 24.0
const DODGE_DURATION := 0.22
const DODGE_COOLDOWN := 0.9
const DODGE_SPEED := 10.5
const DODGE_IFRAMES := 0.24
var defeated_count := 0
var combat_hud: Label
var audio_manager: Node
var blender_model_loaded := false
var combat_touch_layer: Node2D
var pause_input: Node
var pause_button_layer: CanvasLayer
var pause_layer: CanvasLayer
var pause_button: Button
var pause_menu_panel: Panel
var pause_settings_panel: Panel
var pause_controls_panel: Panel
var pause_confirm_panel: Panel
var pause_confirm_message: Label
var pause_confirm_button: Button
var pause_pending_action := ""
var pause_open := false

func _ready() -> void:
    audio_manager = Node.new()
    audio_manager.set_script(load("res://scripts/audio_manager.gd"))
    audio_manager.name = "AudioManager"
    add_child(audio_manager)
    audio_manager.call("set_music_enabled", true)
    _build_world()
    _build_player()
    _build_enemies()
    _build_camera()
    _build_mobile_ui()
    _build_lighting()
    pause_input = Node.new()
    pause_input.name = "PauseInput"
    pause_input.set_script(load("res://scripts/pause_input.gd"))
    pause_input.process_mode = Node.PROCESS_MODE_ALWAYS
    pause_input.connect("pause_requested", _handle_pause_request)
    pause_input.connect("application_paused", _open_pause_menu)
    add_child(pause_input)

func _physics_process(delta: float) -> void:
    if not is_instance_valid(player):
        return
    melee_cooldown = maxf(0.0, melee_cooldown - delta)
    fire_cooldown = maxf(0.0, fire_cooldown - delta)
    volt_cooldown = maxf(0.0, volt_cooldown - delta)
    dodge_cooldown_remaining = maxf(0.0, dodge_cooldown_remaining - delta)
    dodge_remaining = maxf(0.0, dodge_remaining - delta)
    player_invulnerability = maxf(0.0, player_invulnerability - delta)
    if Input.is_action_just_pressed("attack"):
        perform_melee()
    if Input.is_action_pressed("fire"):
        fire_weapon()
    if Input.is_action_just_pressed("volt"):
        cast_volt()
    var input_dir := move_vector
    var analog_input := input_dir.length() >= 0.08
    if not analog_input:
        input_dir = Vector2(
            Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
            Input.get_action_strength("move_down") - Input.get_action_strength("move_up")
        )
    var input_strength := minf(input_dir.length(), 1.0)
    input_dir = input_dir.limit_length(1.0)
    if input_strength > 0.08:
        if analog_input:
            movement_hold_time = 0.0
            sprint_active = input_strength >= ANALOG_SPRINT_THRESHOLD
        else:
            movement_hold_time += delta
            sprint_active = movement_hold_time >= AUTO_SPRINT_DELAY
    else:
        movement_hold_time = 0.0
        sprint_active = false
    var target_move_speed := movement_target_speed(input_strength, analog_input, movement_hold_time)
    var speed_change := MOVE_ACCELERATION if target_move_speed > current_move_speed else MOVE_DECELERATION
    current_move_speed = move_toward(current_move_speed, target_move_speed, speed_change * delta)
    if Input.is_action_just_pressed("dodge"):
        begin_dodge(input_dir)
    # Camera-relative ground movement. The camera looks from the south-east.
    var forward := Vector3(-0.707, 0.0, -0.707)
    var right := Vector3(0.707, 0.0, -0.707)
    var wish := (right * input_dir.x + forward * -input_dir.y).normalized()
    if dodge_remaining > 0.0:
        player.velocity.x = dodge_direction.x * DODGE_SPEED
        player.velocity.z = dodge_direction.z * DODGE_SPEED
    else:
        player.velocity.x = wish.x * current_move_speed
        player.velocity.z = wish.z * current_move_speed
    player.velocity.y -= 18.0 * delta
    player.move_and_slide()
    _update_player_sprite()
    if wish.length() > 0.05:
        player_facing = wish.normalized()
        player.rotation.y = atan2(wish.x, wish.z)
    if is_instance_valid(combat_hud):
        combat_hud.text = "PATHFINDER  %d / 100     RIFTBOUND HOSTILES  %d     DEFEATED  %d     %s" % [player_health, enemies.size(), defeated_count, "RUN" if sprint_active else "WALK"]
    if is_instance_valid(camera):
        camera.global_position = camera.global_position.lerp(player.global_position + Vector3(10.0, 13.0, 10.0), minf(1.0, delta * 5.0))
        camera.look_at(player.global_position + Vector3(0.0, 0.8, 0.0), Vector3.UP)

func _update_player_sprite() -> void:
    if not is_instance_valid(player_sprite):
        return
    if player_health <= 0:
        player_sprite.call("play", "death", 0.9, true)
    elif player_sprite.get("anim") == "death":
        player_sprite.call("revive")
    elif player_health < _sprite_health:
        player_sprite.call("play", "hurt", 0.22)
        VfxLib.spawn(self, "impact_hurt", player.global_position + Vector3(0, 1.1, 0), 1.8, 0.3)
    _sprite_health = player_health
    player_sprite.modulate = Color(1, 1, 1) if player_invulnerability <= 0.0 or dodge_remaining > 0.0 or fmod(player_invulnerability, 0.16) > 0.08 else Color(1.6, 1.0, 1.0)

func _melee_arc() -> void:
    VfxLib.spawn(self, "slash", player.global_position + Vector3(0, 0.9, 0), 4.3, 0.22, true, player_facing)

## Flavour poses never cut off an attack or dodge already playing.
func animate_player_if_free(anim_name: String, seconds: float) -> void:
    if is_instance_valid(player_sprite) and not player_sprite.is_busy():
        animate_player(anim_name, seconds)

func animate_player(anim_name: String, seconds: float) -> void:
    if is_instance_valid(player_sprite):
        player_sprite.call("play", anim_name, seconds)

func _build_world() -> void:
    world_root = Node3D.new()
    world_root.name = "CloudreachArtDecoDistrict"
    add_child(world_root)
    if ResourceLoader.exists(BLENDER_KIT_PATH):
        var blender_scene: PackedScene = load(BLENDER_KIT_PATH)
        if blender_scene != null:
            var blender_model := blender_scene.instantiate()
            blender_model.name = "BlenderCloudreachArtDecoKit"
            world_root.add_child(blender_model)
            blender_model_loaded = true
    _box("Marble promenade", Vector3(0, -0.35, 0), Vector3(28, 0.7, 28), STONE, true)
    # Large raised plinths, visible side faces and brass cornices anchor buildings to world space.
    _building(Vector3(-7.0, 0.0, -7.0), Vector3(7.0, 5.2, 7.0), STONE_DARK)
    _building(Vector3(8.0, 0.0, -8.0), Vector3(6.0, 4.0, 8.0), Color("#a69b85"))
    _building(Vector3(-9.0, 0.0, 8.0), Vector3(5.0, 3.5, 6.0), Color("#5b6a68"))
    # Deco pilasters, inset illuminated windows and stepped roofline.
    for x in [-9.5, -7.0, -4.5]:
        _column(Vector3(x, 0.0, -10.56), 4.8)
        _window(Vector3(x, 2.8, -10.62))
    for x in [6.0, 8.0, 10.0]:
        _column(Vector3(x, 0.0, -12.08), 3.6)
        _window(Vector3(x, 2.1, -12.14))
    # Grand monumental arch: two piers, lintel and inset glowing portal.
    _box("Arch left pier", Vector3(-1.9, 2.0, -9.0), Vector3(0.8, 4.0, 0.9), STONE_DARK, true)
    _box("Arch right pier", Vector3(1.9, 2.0, -9.0), Vector3(0.8, 4.0, 0.9), STONE_DARK, true)
    _box("Arch crown", Vector3(0, 4.0, -9.0), Vector3(4.6, 0.8, 0.9), BRASS, true)
    _box("Rift glass", Vector3(0, 1.9, -9.48), Vector3(2.6, 3.0, 0.08), GLASS, false)
    # Elevated transit bridge and railings.
    _box("Elevated transit bridge", Vector3(0, 3.1, 5.8), Vector3(17, 0.45, 2.2), STONE_DARK, true)
    for x in range(-8, 9, 2):
        _box("Bridge baluster", Vector3(float(x), 3.65, 4.82), Vector3(0.18, 0.65, 0.18), BRASS, true)
        _box("Bridge baluster", Vector3(float(x), 3.65, 6.78), Vector3(0.18, 0.65, 0.18), BRASS, true)
    # Fixed street furniture: all props are children of the world, never camera/player.
    for z in [-3.0, 2.0, 9.0]:
        _street_lamp(Vector3(4.0, 0.0, z))
        _street_lamp(Vector3(-4.0, 0.0, z))
    _pressure_pipe(Vector3(-12.0, 1.8, 0.0), Vector3(0.35, 0.35, 22.0))
    _box("Brass pipe band", Vector3(-12.0, 2.15, 0.0), Vector3(0.48, 0.12, 22.0), BRASS, false)
    _rift_seam(Vector3(3.0, 0.02, -1.0))

func _build_player() -> void:
    player = CharacterBody3D.new()
    player.name = "Pathfinder"
    player.position = Vector3(0, 0.0, 2.0)
    add_child(player)
    var collider := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.38
    capsule.height = 1.55
    collider.shape = capsule
    collider.position.y = 0.78
    player.add_child(collider)
    player_sprite = preload("res://scripts/sprite_actor.gd").new()
    player_sprite.setup("detective")
    player.add_child(player_sprite)
    var shadow := MeshInstance3D.new()
    var shadow_mesh := CylinderMesh.new()
    shadow_mesh.top_radius = 0.55
    shadow_mesh.bottom_radius = 0.55
    shadow_mesh.height = 0.025
    shadow.mesh = shadow_mesh
    shadow.material_override = _material(Color("#111820"), 1.0)
    shadow.position.y = 0.015
    player.add_child(shadow)

func _build_camera() -> void:
    camera = Camera3D.new()
    camera.name = "OrthographicIsometricCamera"
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = 17.0
    camera.position = Vector3(10, 13, 12)
    add_child(camera)
    camera.current = true
    camera.look_at(Vector3.ZERO, Vector3.UP)

func _build_lighting() -> void:
    var environment_node := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.background_color = Color("#8fa5a7")
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color("#82939a")
    environment.ambient_light_energy = 0.48
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    environment_node.environment = environment
    add_child(environment_node)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -35, 0)
    sun.light_color = Color("#f5dfb9")
    sun.light_energy = 1.35
    sun.shadow_enabled = true
    add_child(sun)

func _build_enemies() -> void:
    _spawn_enemy(Vector3(5.0, 0.0, 0.0))
    _spawn_enemy(Vector3(-5.0, 0.0, 2.0))
    _spawn_enemy(Vector3(0.0, 0.0, -5.0))

func _spawn_enemy(at: Vector3) -> void:
    var enemy: Variant = CharacterBody3D.new()
    enemy.set_script(load("res://scripts/enemy_3d.gd"))
    enemy.game = self
    enemy.target = player
    enemy.position = at
    add_child(enemy)
    enemies.append(enemy)

func get_breakable_props() -> Array[Node3D]:
    return []

func enemy_defeated(enemy: Node3D) -> void:
    enemies.erase(enemy)
    defeated_count += 1
    audio_manager.call("play_sfx", "enemy_down")

func movement_target_speed(input_strength: float, analog_input: bool, held_duration: float) -> float:
    var strength := clampf(input_strength, 0.0, 1.0)
    if strength <= 0.08:
        return 0.0
    if analog_input:
        if strength < ANALOG_SPRINT_START:
            return WALK_SPEED * strength
        var sprint_blend := inverse_lerp(ANALOG_SPRINT_START, 1.0, strength)
        return lerpf(WALK_SPEED, SPRINT_SPEED, sprint_blend)
    return SPRINT_SPEED if held_duration >= AUTO_SPRINT_DELAY else WALK_SPEED

func begin_dodge(input_dir: Vector2 = Vector2.ZERO) -> bool:
    if player_health <= 0 or dodge_cooldown_remaining > 0.0:
        return false
    var direction := Vector3.ZERO
    if input_dir.length() > 0.08:
        var forward := Vector3(-0.707, 0.0, -0.707)
        var right := Vector3(0.707, 0.0, -0.707)
        direction = (right * input_dir.x + forward * -input_dir.y).normalized()
    if direction.is_zero_approx():
        direction = player_facing.normalized()
    if direction.is_zero_approx():
        direction = Vector3(0.0, 0.0, -1.0)
    dodge_direction = direction
    dodge_remaining = DODGE_DURATION
    dodge_cooldown_remaining = DODGE_COOLDOWN
    player_invulnerability = maxf(player_invulnerability, DODGE_IFRAMES)
    player.rotation.y = atan2(direction.x, direction.z)
    animate_player("dodge", DODGE_DURATION + 0.08)
    VfxLib.spawn(self, "dust", player.global_position + Vector3(0, 0.3, 0), 2.2, 0.4)
    return true

func take_player_damage(amount: int) -> void:
    if player_invulnerability > 0.0 or player_health <= 0:
        return
    player_health = maxi(0, player_health - amount)
    if player_health > 0:
        animate_player("stagger", 0.28)
    audio_manager.call("play_sfx", "hit")
    player_invulnerability = 0.72

func perform_melee() -> void:
    if melee_cooldown > 0.0 or player_health <= 0:
        return
    melee_cooldown = 0.46
    animate_player("attack", 0.34)
    _melee_arc()
    audio_manager.call("play_sfx", "attack")
    for enemy in enemies.duplicate():
        if not is_instance_valid(enemy):
            continue
        var offset: Vector3 = enemy.global_position - player.global_position
        offset.y = 0.0
        if offset.length() <= 2.15 and player_facing.dot(offset.normalized()) > -0.12:
            enemy.take_damage(26)

func fire_weapon() -> void:
    if fire_cooldown > 0.0 or player_health <= 0:
        return
    fire_cooldown = 0.34
    animate_player("attack", 0.26)
    audio_manager.call("play_sfx", "fire")
    var projectile: Variant = Node3D.new()
    projectile.set_script(load("res://scripts/projectile_3d.gd"))
    projectile.game = self
    projectile.direction = player_facing
    add_child(projectile)
    projectile.global_position = player.global_position + Vector3(0.0, 1.0, 0.0) + player_facing * 0.7

func cast_volt() -> void:
    if volt_cooldown > 0.0 or player_health <= 0:
        return
    volt_cooldown = 2.8
    audio_manager.call("play_sfx", "volt")
    for enemy in enemies.duplicate():
        if not is_instance_valid(enemy):
            continue
        var offset: Vector3 = enemy.global_position - player.global_position
        offset.y = 0.0
        if offset.length() <= 3.25:
            enemy.take_damage(18)

func _build_mobile_ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    combat_hud = Label.new()
    combat_hud.position = Vector2(16, 12)
    combat_hud.size = Vector2(330, 16)
    combat_hud.add_theme_font_size_override("font_size", 7)
    combat_hud.add_theme_color_override("font_color", Color("#F7FBFF"))
    combat_hud.add_theme_color_override("font_outline_color", Color("#07151D"))
    combat_hud.add_theme_constant_override("outline_size", 2)
    layer.add_child(combat_hud)

    joystick = Control.new()
    joystick.set_script(load("res://scripts/analog_joystick.gd"))
    joystick.name = "AnalogJoystick"
    joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    joystick.size = Vector2(124, 124)
    joystick.position = Vector2(12, -136)
    joystick.move_changed.connect(_on_joystick_changed)
    layer.add_child(joystick)

    var hint := Label.new()
    hint.text = "MOVE"
    hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    hint.position = Vector2(18, -145)
    hint.add_theme_color_override("font_color", Color("#A9F0E7"))
    hint.add_theme_color_override("font_outline_color", Color("#07151D"))
    hint.add_theme_constant_override("outline_size", 2)
    hint.add_theme_font_size_override("font_size", 7)
    hint.visible = false
    layer.add_child(hint)

    # Compact, edge-anchored multi-touch controls preserve the central combat view.
    combat_touch_layer = Node2D.new()
    combat_touch_layer.name = "MultiTouchCombatPad"
    layer.add_child(combat_touch_layer)
    var view_size: Vector2 = get_viewport().get_visible_rect().size
    TouchPad.add_button(combat_touch_layer, "attack", "MELEE", Vector2(view_size.x - 43.0, view_size.y - 38.0), 24.0)
    TouchPad.add_button(combat_touch_layer, "dodge", "DODGE", Vector2(view_size.x - 96.0, view_size.y - 38.0), 24.0)
    TouchPad.add_button(combat_touch_layer, "fire", "FIRE", Vector2(view_size.x - 149.0, view_size.y - 38.0), 24.0)
    TouchPad.add_button(combat_touch_layer, "volt", "VOLT", Vector2(view_size.x - 202.0, view_size.y - 38.0), 24.0)
    pause_button_layer = CanvasLayer.new()
    pause_button_layer.name = "PauseButtonLayer"
    pause_button_layer.layer = 90
    pause_button_layer.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(pause_button_layer)
    pause_button = Button.new()
    pause_button.name = "PauseButton"
    pause_button.text = "II"
    pause_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    pause_button.position = Vector2(-34, 6)
    pause_button.size = Vector2(28, 26)
    pause_button.add_theme_font_size_override("font_size", 7)
    pause_button.add_theme_color_override("font_color", Color("#F7FBFF"))
    pause_button.add_theme_color_override("font_outline_color", Color("#07151D"))
    pause_button.add_theme_constant_override("outline_size", 2)
    var title_style := StyleBoxFlat.new()
    title_style.bg_color = Color("#142c36")
    title_style.border_color = Color("#c9a264")
    title_style.set_border_width_all(2)
    title_style.set_corner_radius_all(5)
    pause_button.add_theme_stylebox_override("normal", title_style)
    pause_button.add_theme_stylebox_override("hover", title_style)
    pause_button.add_theme_stylebox_override("pressed", title_style)
    pause_button.pressed.connect(_open_pause_menu)
    pause_button_layer.add_child(pause_button)
    _build_pause_menu()

func _action_button(parent: Node, caption: String, offset: Vector2, action: Callable) -> void:
    var button := Button.new()
    button.text = caption
    button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    button.position = offset
    button.size = Vector2(72, 56)
    button.add_theme_font_size_override("font_size", 10)
    button.add_theme_color_override("font_color", Color("#F7FBFF"))
    button.add_theme_color_override("font_outline_color", Color("#07151D"))
    button.add_theme_constant_override("outline_size", 2)
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#142c36")
    style.border_color = Color("#c9a264")
    style.set_border_width_all(2)
    style.set_corner_radius_all(5)
    button.add_theme_stylebox_override("normal", style)
    button.add_theme_stylebox_override("pressed", style)
    button.pressed.connect(action)
    parent.add_child(button)

func _build_pause_menu() -> void:
    pause_layer = CanvasLayer.new()
    pause_layer.name = "PauseMenuLayer"
    pause_layer.layer = 100
    pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
    pause_layer.visible = false
    add_child(pause_layer)

    var shade := ColorRect.new()
    shade.name = "PauseBackdrop"
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shade.color = Color(0.015, 0.035, 0.045, 0.88)
    shade.mouse_filter = Control.MOUSE_FILTER_STOP
    pause_layer.add_child(shade)

    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color("#0c2029")
    panel_style.border_color = Color("#c49a5b")
    panel_style.set_border_width_all(2)
    panel_style.set_corner_radius_all(2)
    panel_style.shadow_color = Color(0, 0, 0, 0.5)
    panel_style.shadow_size = 10

    pause_menu_panel = Panel.new()
    pause_menu_panel.name = "PauseMainPanel"
    pause_menu_panel.position = Vector2(150, 19)
    pause_menu_panel.size = Vector2(180, 232)
    pause_menu_panel.add_theme_stylebox_override("panel", panel_style)
    pause_layer.add_child(pause_menu_panel)

    var heading := Label.new()
    heading.text = "PAUSED"
    heading.position = Vector2(0, 10)
    heading.size = Vector2(180, 22)
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", 15)
    heading.add_theme_color_override("font_color", Color("#A9F0E7"))
    heading.add_theme_color_override("font_outline_color", Color("#07151D"))
    heading.add_theme_constant_override("outline_size", 2)
    pause_menu_panel.add_child(heading)

    _pause_menu_button(pause_menu_panel, "RESUME", Vector2(16, 42), Vector2(148, 27), _resume_from_pause)
    _pause_menu_button(pause_menu_panel, "SETTINGS", Vector2(16, 78), Vector2(148, 27), _show_pause_settings)
    _pause_menu_button(pause_menu_panel, "CONTROLS", Vector2(16, 114), Vector2(148, 27), _show_pause_controls)
    _pause_menu_button(pause_menu_panel, "RETURN TO TITLE", Vector2(16, 150), Vector2(148, 27), func(): _request_pause_confirmation("title"))
    _pause_menu_button(pause_menu_panel, "EXIT GAME", Vector2(16, 186), Vector2(148, 27), func(): _request_pause_confirmation("exit"))

    pause_settings_panel = Panel.new()
    pause_settings_panel.name = "PauseSettingsPanel"
    pause_settings_panel.position = Vector2(150, 43)
    pause_settings_panel.size = Vector2(180, 184)
    pause_settings_panel.add_theme_stylebox_override("panel", panel_style)
    pause_layer.add_child(pause_settings_panel)
    var settings_heading := Label.new()
    settings_heading.text = "SETTINGS"
    settings_heading.position = Vector2(0, 12)
    settings_heading.size = Vector2(180, 22)
    settings_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    settings_heading.add_theme_font_size_override("font_size", 14)
    settings_heading.add_theme_color_override("font_color", Color("#f0d69c"))
    pause_settings_panel.add_child(settings_heading)
    var settings_text := Label.new()
    settings_text.text = "AUDIO PLAYBACK IS DISABLED\nPENDING AUDIO-DIRECTION REVIEW.\n\nAdditional display options are\nnot exposed in this build."
    settings_text.position = Vector2(12, 48)
    settings_text.size = Vector2(156, 82)
    settings_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    settings_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    settings_text.add_theme_font_size_override("font_size", 8)
    settings_text.add_theme_color_override("font_color", Color("#d9bd87"))
    pause_settings_panel.add_child(settings_text)
    _pause_menu_button(pause_settings_panel, "BACK", Vector2(16, 146), Vector2(148, 25), _show_pause_main)

    pause_controls_panel = Panel.new()
    pause_controls_panel.name = "PauseControlsPanel"
    pause_controls_panel.position = Vector2(150, 29)
    pause_controls_panel.size = Vector2(180, 212)
    pause_controls_panel.add_theme_stylebox_override("panel", panel_style)
    pause_layer.add_child(pause_controls_panel)
    var controls_heading := Label.new()
    controls_heading.text = "CONTROLS"
    controls_heading.position = Vector2(0, 10)
    controls_heading.size = Vector2(180, 22)
    controls_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    controls_heading.add_theme_font_size_override("font_size", 14)
    controls_heading.add_theme_color_override("font_color", Color("#f0d69c"))
    pause_controls_panel.add_child(controls_heading)
    var controls_text := Label.new()
    controls_text.text = "MOVE   WASD / ARROW KEYS / LEFT STICK\nMELEE   SPACE / MELEE BUTTON\nDODGE   SHIFT / DODGE BUTTON\nFIRE   F / FIRE BUTTON\nVIGOR   Q / VIGOR BUTTON\nINTERACT   E / TOUCH PROMPT\nPAUSE   ESC / ANDROID BACK"
    controls_text.position = Vector2(12, 40)
    controls_text.size = Vector2(156, 122)
    controls_text.add_theme_font_size_override("font_size", 7)
    controls_text.add_theme_color_override("font_color", Color("#e6dcc6"))
    pause_controls_panel.add_child(controls_text)
    _pause_menu_button(pause_controls_panel, "BACK", Vector2(16, 176), Vector2(148, 24), _show_pause_main)

    pause_confirm_panel = Panel.new()
    pause_confirm_panel.name = "PauseConfirmationPanel"
    pause_confirm_panel.position = Vector2(130, 73)
    pause_confirm_panel.size = Vector2(220, 124)
    pause_confirm_panel.add_theme_stylebox_override("panel", panel_style)
    pause_layer.add_child(pause_confirm_panel)
    var confirm_heading := Label.new()
    confirm_heading.text = "CONFIRM"
    confirm_heading.position = Vector2(0, 8)
    confirm_heading.size = Vector2(220, 20)
    confirm_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    confirm_heading.add_theme_font_size_override("font_size", 12)
    confirm_heading.add_theme_color_override("font_color", Color("#f0d69c"))
    pause_confirm_panel.add_child(confirm_heading)
    pause_confirm_message = Label.new()
    pause_confirm_message.position = Vector2(10, 31)
    pause_confirm_message.size = Vector2(200, 48)
    pause_confirm_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    pause_confirm_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    pause_confirm_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    pause_confirm_message.add_theme_font_size_override("font_size", 7)
    pause_confirm_message.add_theme_color_override("font_color", Color("#e6dcc6"))
    pause_confirm_panel.add_child(pause_confirm_message)
    _pause_menu_button(pause_confirm_panel, "CANCEL", Vector2(10, 88), Vector2(92, 24), _cancel_pause_confirmation)
    pause_confirm_button = _pause_menu_button(pause_confirm_panel, "CONFIRM", Vector2(118, 88), Vector2(92, 24), _confirm_pause_action)

    pause_settings_panel.visible = false
    pause_controls_panel.visible = false
    pause_confirm_panel.visible = false

func _pause_menu_button(parent: Control, caption: String, at: Vector2, dimensions: Vector2, action: Callable) -> Button:
    var button := Button.new()
    button.text = caption
    button.position = at
    button.size = dimensions
    button.add_theme_font_size_override("font_size", 8)
    button.add_theme_color_override("font_color", Color("#fff0ce"))
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#142c36")
    style.border_color = Color("#c9a264")
    style.set_border_width_all(2)
    style.set_corner_radius_all(3)
    button.add_theme_stylebox_override("normal", style)
    button.add_theme_stylebox_override("hover", style)
    button.add_theme_stylebox_override("pressed", style)
    button.pressed.connect(action)
    parent.add_child(button)
    return button

func _handle_pause_request() -> void:
    if not pause_open:
        _open_pause_menu()
    elif pause_confirm_panel.visible:
        _cancel_pause_confirmation()
    elif pause_settings_panel.visible or pause_controls_panel.visible:
        _show_pause_main()
    else:
        _resume_from_pause()

func _open_pause_menu() -> void:
    if pause_open or not is_instance_valid(pause_layer):
        return
    pause_open = true
    _show_pause_main()
    pause_layer.visible = true
    _reset_gameplay_input()
    get_tree().paused = true

func _resume_from_pause() -> void:
    if not pause_open:
        return
    get_tree().paused = false
    pause_open = false
    pause_pending_action = ""
    if is_instance_valid(pause_layer):
        pause_layer.visible = false
    _reset_gameplay_input()

func _show_pause_main() -> void:
    if not is_instance_valid(pause_menu_panel):
        return
    pause_menu_panel.visible = true
    pause_settings_panel.visible = false
    pause_controls_panel.visible = false
    pause_confirm_panel.visible = false

func _show_pause_settings() -> void:
    pause_menu_panel.visible = false
    pause_settings_panel.visible = true
    pause_controls_panel.visible = false
    pause_confirm_panel.visible = false

func _show_pause_controls() -> void:
    pause_menu_panel.visible = false
    pause_settings_panel.visible = false
    pause_controls_panel.visible = true
    pause_confirm_panel.visible = false

func _request_pause_confirmation(action: String) -> void:
    if not pause_open:
        _open_pause_menu()
    pause_pending_action = action
    pause_menu_panel.visible = false
    pause_settings_panel.visible = false
    pause_controls_panel.visible = false
    pause_confirm_panel.visible = true
    if action == "title":
        pause_confirm_message.text = "Return to Title? Progress since the last SAFE / Sanctum save may be lost."
        pause_confirm_button.text = "RETURN"
    else:
        pause_confirm_message.text = "Exit Game? Progress since the last SAFE / Sanctum save may be lost."
        pause_confirm_button.text = "EXIT"

func _cancel_pause_confirmation() -> void:
    pause_pending_action = ""
    _show_pause_main()

func _confirm_pause_action() -> void:
    var action := pause_pending_action
    var tree := get_tree()
    _resume_from_pause()
    if action == "title":
        tree.change_scene_to_file("res://scenes/main.tscn")
    elif action == "exit":
        tree.quit()

func _reset_gameplay_input() -> void:
    move_vector = Vector2.ZERO
    if is_instance_valid(joystick) and joystick.has_method("reset_stick"):
        joystick.call("reset_stick")
    for action_name in ["move_up", "move_down", "move_left", "move_right", "attack", "dodge", "fire", "volt", "interact", "pause"]:
        Input.action_release(action_name)

func _return_to_title() -> void:
    _request_pause_confirmation("title")

func _on_joystick_changed(value: Vector2) -> void:
    move_vector = value

func _box(label: String, at: Vector3, dimensions: Vector3, tint: Color, solid: bool) -> void:
    var holder := StaticBody3D.new() if solid else Node3D.new()
    holder.name = label
    holder.position = at
    world_root.add_child(holder)
    var mesh_node := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = dimensions
    mesh_node.mesh = mesh
    mesh_node.material_override = _material(tint, 0.68)
    mesh_node.visible = not blender_model_loaded
    holder.add_child(mesh_node)
    if solid:
        var collision := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = dimensions
        collision.shape = shape
        holder.add_child(collision)

func _building(at: Vector3, dimensions: Vector3, tint: Color) -> void:
    _box("Art Deco building mass", at + Vector3(0, dimensions.y * 0.5, 0), dimensions, tint, true)
    _box("Stepped brass cornice", at + Vector3(0, dimensions.y + 0.12, 0), Vector3(dimensions.x + 0.6, 0.24, dimensions.z + 0.6), BRASS, false)

func _column(at: Vector3, height: float) -> void:
    _box("Fluted stone pilaster", at + Vector3(0, height * 0.5, 0), Vector3(0.48, height, 0.5), STONE, true)
    _box("Pilaster capital", at + Vector3(0, height, 0), Vector3(0.9, 0.22, 0.9), BRASS, false)

func _window(at: Vector3) -> void:
    _box("Window brass frame", at, Vector3(1.0, 1.5, 0.12), BRASS, false)
    _box("Stained glass", at + Vector3(0, 0, 0.08), Vector3(0.72, 1.2, 0.06), GLASS, false)

func _street_lamp(at: Vector3) -> void:
    _box("Lamp post", at + Vector3(0, 1.2, 0), Vector3(0.12, 2.4, 0.12), BRASS, true)
    _box("Lamp housing", at + Vector3(0, 2.5, 0), Vector3(0.55, 0.45, 0.55), Color("#e0bd7a"), false)
    var light := OmniLight3D.new()
    light.position = at + Vector3(0, 2.5, 0)
    light.light_color = Color("#f3c982")
    light.light_energy = 0.7
    light.omni_range = 5.0
    world_root.add_child(light)

func _pressure_pipe(at: Vector3, dimensions: Vector3) -> void:
    _box("Riveted pressure pipe", at, dimensions, TEAL, true)

func _rift_seam(at: Vector3) -> void:
    _box("Rift fracture", at, Vector3(0.12, 0.035, 5.0), RIFT, false)
    var glow := OmniLight3D.new()
    glow.position = at + Vector3(0, 0.5, 0)
    glow.light_color = RIFT
    glow.light_energy = 1.1
    glow.omni_range = 4.5
    world_root.add_child(glow)

func _material(tint: Color, roughness: float) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = tint
    material.roughness = roughness
    return material
