extends CharacterBody3D
## Lightweight 3D Splicer/Watcher proxy for the vertical-slice combat test.

var game: Variant
var target: CharacterBody3D
var health := 48
var is_boss := false
var move_speed := 2.25
var attack_cooldown := 0.0
var flash_time := 0.0
var body_material: StandardMaterial3D
var base_body_color := Color('#76504a')

func _ready() -> void:
    if is_boss:
        _build_boss()
    else:
        _build_regular()

func _build_regular() -> void:
    var collider := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.42
    capsule.height = 1.6
    collider.shape = capsule
    collider.position.y = 0.8
    add_child(collider)

    body_material = _material(Color("#76504a"))
    base_body_color = Color("#76504a")
    var body := MeshInstance3D.new()
    var body_mesh := CapsuleMesh.new()
    body_mesh.radius = 0.42
    body_mesh.height = 1.35
    body.mesh = body_mesh
    body.material_override = body_material
    body.position.y = 0.82
    add_child(body)
    _add_sphere("Mask", Vector3(0, 1.62, 0), 0.25, Color("#293a42"), 0.45)
    _add_sphere("Amber lens", Vector3(0, 1.62, -0.22), 0.09, Color("#e2ae62"), 0.0, true)

func _build_boss() -> void:
    # Rift Warden: a readable armored silhouette with crown, broad shoulders,
    # exposed violet core and a monumental cleaver. No generic scaled cube.
    var collider := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.68
    capsule.height = 2.65
    collider.shape = capsule
    collider.position.y = 1.3
    add_child(collider)

    base_body_color = Color("#493654")
    body_material = _material(base_body_color)
    var torso := MeshInstance3D.new()
    var torso_mesh := CapsuleMesh.new()
    torso_mesh.radius = 0.68
    torso_mesh.height = 2.15
    torso.mesh = torso_mesh
    torso.material_override = body_material
    torso.position.y = 1.32
    add_child(torso)

    _add_sphere("Warden helm", Vector3(0, 2.58, 0), 0.48, Color("#252d3a"), 0.72)
    _add_box("Left pauldron", Vector3(-0.82, 2.05, 0), Vector3(0.82, 0.62, 0.78), Color("#92704f"), 0.68)
    _add_box("Right pauldron", Vector3(0.82, 2.05, 0), Vector3(0.82, 0.62, 0.78), Color("#92704f"), 0.68)
    _add_box("Chest plate", Vector3(0, 1.62, -0.54), Vector3(0.95, 0.9, 0.22), Color("#293e4b"), 0.5)
    _add_sphere("Rift heart", Vector3(0, 1.68, -0.7), 0.25, Color("#b47be4"), 0.0, true)
    _add_box("Belt", Vector3(0, 0.72, -0.03), Vector3(1.0, 0.25, 0.8), Color("#b58b53"), 0.45)
    _add_box("Left greave", Vector3(-0.36, 0.28, 0), Vector3(0.42, 0.62, 0.55), Color("#303a48"), 0.7)
    _add_box("Right greave", Vector3(0.36, 0.28, 0), Vector3(0.42, 0.62, 0.55), Color("#303a48"), 0.7)
    _add_cone("Crown left", Vector3(-0.31, 3.12, 0), 0.22, 0.9, Color("#bd965c"))
    _add_cone("Crown right", Vector3(0.31, 3.12, 0), 0.22, 0.9, Color("#bd965c"))
    _add_box("Warden cleaver haft", Vector3(1.28, 1.28, -0.12), Vector3(0.18, 2.0, 0.18), Color("#67483d"), 0.8)
    _add_box("Warden cleaver blade", Vector3(1.28, 2.28, -0.12), Vector3(0.85, 0.85, 0.24), Color("#9c80b8"), 0.35)
    _add_sphere("Eye left", Vector3(-0.18, 2.63, -0.43), 0.075, Color("#e9a85f"), 0.0, true)
    _add_sphere("Eye right", Vector3(0.18, 2.63, -0.43), 0.075, Color("#e9a85f"), 0.0, true)

func _add_box(node_name: String, at: Vector3, dimensions: Vector3, tint: Color, roughness: float) -> void:
    var part := MeshInstance3D.new()
    part.name = node_name
    var mesh := BoxMesh.new()
    mesh.size = dimensions
    part.mesh = mesh
    part.material_override = _material(tint, roughness)
    part.position = at
    add_child(part)

func _add_sphere(node_name: String, at: Vector3, radius: float, tint: Color, metallic: float, glow: bool = false) -> void:
    var part := MeshInstance3D.new()
    part.name = node_name
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    part.mesh = mesh
    var material := _material(tint, 0.35)
    material.metallic = metallic
    if glow:
        material.emission_enabled = true
        material.emission = tint
        material.emission_energy_multiplier = 1.8
    part.material_override = material
    part.position = at
    add_child(part)

func _add_cone(node_name: String, at: Vector3, radius: float, height: float, tint: Color) -> void:
    var part := MeshInstance3D.new()
    part.name = node_name
    var mesh := CylinderMesh.new()
    mesh.top_radius = 0.015
    mesh.bottom_radius = radius
    mesh.height = height
    part.mesh = mesh
    part.material_override = _material(tint, 0.4)
    part.position = at
    part.rotation.z = -0.18 if at.x < 0 else 0.18
    add_child(part)

func _material(tint: Color, roughness: float = 0.8) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = tint
    material.roughness = roughness
    return material

func _physics_process(delta: float) -> void:
    if not is_instance_valid(game) or not is_instance_valid(target):
        queue_free()
        return
    attack_cooldown = maxf(0.0, attack_cooldown - delta)
    flash_time = maxf(0.0, flash_time - delta)
    body_material.albedo_color = Color("#f1e7cf") if flash_time > 0.0 else base_body_color
    var offset := target.global_position - global_position
    offset.y = 0.0
    var distance := offset.length()
    if distance > 1.35:
        var direction := offset.normalized()
        velocity.x = direction.x * move_speed
        velocity.z = direction.z * move_speed
        rotation.y = atan2(direction.x, direction.z)
    else:
        velocity.x = 0.0
        velocity.z = 0.0
        if attack_cooldown <= 0.0:
            game.take_player_damage(8)
            attack_cooldown = 1.15
    velocity.y -= 18.0 * delta
    move_and_slide()

func take_damage(amount: int) -> void:
    if health <= 0 or not is_instance_valid(game):
        return
    health -= amount
    flash_time = 0.14
    if health <= 0:
        game.enemy_defeated(self)
        queue_free()
