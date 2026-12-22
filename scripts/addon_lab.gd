extends Node3D

const JoystickScript = preload("res://scripts/analog_joystick.gd")

var actor: CharacterBody3D
var joystick: Control
var move_vector := Vector2.ZERO
var daicon_available := false
var tilemap_available := false
var addon_status: Label

func _ready() -> void:
    _build_world()
    _build_hud()
    _detect_addons()

func _build_world() -> void:
    var world_environment := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    environment.sky = Sky.new()
    environment.sky.sky_material = ProceduralSkyMaterial.new()
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color("#8fa7ad")
    environment.ambient_light_energy = 0.65
    world_environment.environment = environment
    add_child(world_environment)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
    sun.light_energy = 1.15
    add_child(sun)

    var camera := Camera3D.new()
    camera.name = "LabCamera"
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = 18.0
    camera.position = Vector3(0.0, 14.0, 18.0)
    add_child(camera)
    camera.look_at(Vector3.ZERO)
    camera.make_current()

    _add_floor(Vector3(0.0, -0.35, 0.0), Vector3(20.0, 0.5, 13.0), Color("#263c40"))

    _add_station(Vector3(-6.0, 0.0, 0.0), "DAICON / ACTOR TEST", Color("#775a46"))
    _add_station(Vector3(0.0, 0.0, 0.0), "TILEMAPLAYER3D / TILE TEST", Color("#496b68"))
    _add_station(Vector3(6.0, 0.0, 0.0), "OFFICIAL 2.5D / DEPTH TEST", Color("#6c5a7d"))

    _build_tile_grid()
    _build_daicon_actor()
    _build_25d_actor()

func _add_floor(pos: Vector3, dimensions: Vector3, tint: Color) -> void:
    var body := StaticBody3D.new()
    body.position = pos
    var mesh_instance := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = dimensions
    mesh_instance.mesh = box
    mesh_instance.material_override = _material(tint)
    body.add_child(mesh_instance)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = dimensions
    collision.shape = shape
    body.add_child(collision)
    add_child(body)

func _add_station(center: Vector3, caption: String, tint: Color) -> void:
    _add_floor(center + Vector3(0.0, 0.05, 0.0), Vector3(5.5, 0.2, 8.5), tint)
    var label := Label3D.new()
    label.text = caption
    label.font_size = 32
    label.pixel_size = 0.006
    label.position = center + Vector3(0.0, 1.1, -3.5)
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    label.modulate = Color("#f2dfb4")
    add_child(label)

func _build_tile_grid() -> void:
    # Static 3D tile/collision fallback used to validate the baked output path.
    # The actual TileMapLayer3D extension is detected separately below.
    for x in range(5):
        for z in range(5):
            var tile := StaticBody3D.new()
            tile.position = Vector3((x - 2) * 0.72, 0.25, (z - 2) * 0.72)
            var mesh_node := MeshInstance3D.new()
            var mesh := BoxMesh.new()
            mesh.size = Vector3(0.68, 0.5, 0.68)
            mesh_node.mesh = mesh
            mesh_node.material_override = _material(Color("#9a8060") if (x + z) % 2 == 0 else Color("#526c69"))
            tile.add_child(mesh_node)
            var collider := CollisionShape3D.new()
            var shape := BoxShape3D.new()
            shape.size = mesh.size
            collider.shape = shape
            tile.add_child(collider)
            add_child(tile)

func _build_daicon_actor() -> void:
    actor = CharacterBody3D.new()
    actor.name = "DaiconActorCompatibilityProxy"
    actor.position = Vector3(-6.0, 1.0, 0.0)
    var mesh_node := MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.42
    capsule.height = 1.6
    mesh_node.mesh = capsule
    mesh_node.material_override = _material(Color("#d5b77f"))
    actor.add_child(mesh_node)
    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.42
    shape.height = 1.6
    collision.shape = shape
    actor.add_child(collision)
    add_child(actor)

func _build_25d_actor() -> void:
    var demo_actor := Node3D.new()
    demo_actor.name = "Node25D_Concept"
    demo_actor.position = Vector3(6.0, 0.0, 0.0)
    var sprite := Sprite3D.new()
    sprite.name = "BillboardActorSprite"
    sprite.texture = _make_pixel_actor_texture()
    sprite.pixel_size = 0.035
    sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    sprite.position.y = 1.25
    demo_actor.add_child(sprite)
    var shadow := MeshInstance3D.new()
    var disc := CylinderMesh.new()
    disc.top_radius = 0.48
    disc.bottom_radius = 0.48
    disc.height = 0.025
    shadow.mesh = disc
    shadow.position.y = 0.03
    shadow.material_override = _material(Color(0.025, 0.035, 0.04, 0.62), true)
    demo_actor.add_child(shadow)
    add_child(demo_actor)

func _make_pixel_actor_texture() -> Texture2D:
    var img := Image.create(16, 24, false, Image.FORMAT_RGBA8)
    img.fill(Color(0, 0, 0, 0))
    var coat := Color("#315b5a")
    var brass := Color("#d5b77f")
    var skin := Color("#e0bd98")
    for x in range(5, 11):
        for y in range(1, 7):
            img.set_pixel(x, y, skin)
    for x in range(3, 13):
        for y in range(8, 19):
            img.set_pixel(x, y, coat)
    for x in range(4, 7):
        for y in range(19, 24):
            img.set_pixel(x, y, Color("#242d35"))
        for y in range(8, 17):
            img.set_pixel(x, y, brass)
    for x in range(9, 12):
        for y in range(19, 24):
            img.set_pixel(x, y, Color("#242d35"))
    return ImageTexture.create_from_image(img)

func _build_hud() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var title := Label.new()
    title.text = "EMBERWILD  /  ADD-ON LAB     •     PRE-1.0 TEST BUILD"
    title.position = Vector2(12, 8)
    title.add_theme_color_override("font_color", Color("#f2dfb4"))
    title.add_theme_font_size_override("font_size", 14)
    layer.add_child(title)

    addon_status = Label.new()
    addon_status.name = "AddonStatus"
    addon_status.position = Vector2(12, 30)
    addon_status.size = Vector2(455, 54)
    addon_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    addon_status.add_theme_color_override("font_color", Color("#d4d9cb"))
    addon_status.add_theme_font_size_override("font_size", 10)
    addon_status.text = "Checking optional add-ons..."
    layer.add_child(addon_status)

    var back := Button.new()
    back.text = "BACK TO TITLE"
    back.position = Vector2(12, 222)
    back.size = Vector2(112, 34)
    back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main.tscn"))
    layer.add_child(back)

    joystick = Control.new()
    joystick.set_script(JoystickScript)
    joystick.position = Vector2(300, 112)
    joystick.size = Vector2(160, 150)
    joystick.move_changed.connect(_on_move_changed)
    layer.add_child(joystick)

    var help := Label.new()
    help.text = "Drag joystick to move • change direction without lifting"
    help.position = Vector2(130, 236)
    help.size = Vector2(350, 20)
    help.add_theme_font_size_override("font_size", 9)
    help.add_theme_color_override("font_color", Color("#d4d9cb"))
    layer.add_child(help)

func _detect_addons() -> void:
    daicon_available = _plugin_present(["res://addons/daicon/plugin.cfg", "res://addons/Daicon/plugin.cfg"])
    tilemap_available = _plugin_present(["res://addons/tilemaplayer3d/plugin.cfg", "res://addons/TileMapLayer3D/plugin.cfg", "res://addons/tile_map_layer_3d/plugin.cfg"])
    addon_status.text = "DAICON: %s  |  TILEMAPLAYER3D: %s  |  OFFICIAL DEMO CONCEPT: BUILT-IN\n%s" % [
        "PLUGIN FOUND" if daicon_available else "NOT INSTALLED (proxy bay active)",
        "PLUGIN FOUND" if tilemap_available else "NOT INSTALLED (baked-tile proxy active)",
        "Move the left actor with the on-screen joystick. Middle bay validates static tile meshes + collision. Right bay demonstrates billboard sprite depth and shadow concepts."
    ]

func _plugin_present(paths: Array[String]) -> bool:
    for path in paths:
        if FileAccess.file_exists(path):
            return true
    return false

func _on_move_changed(value: Vector2) -> void:
    move_vector = value

func _physics_process(_delta: float) -> void:
    if actor == null:
        return
    var direction := Vector3(move_vector.x, 0.0, move_vector.y)
    actor.velocity.x = direction.x * 4.0
    actor.velocity.z = direction.z * 4.0
    actor.move_and_slide()

func _material(tint: Color, transparent := false) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = tint
    mat.roughness = 0.82
    if transparent:
        mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    return mat
