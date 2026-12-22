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

func _ready() -> void:
    var collider := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.42
    capsule.height = 1.6
    collider.shape = capsule
    collider.position.y = 0.8
    add_child(collider)

    body_material = StandardMaterial3D.new()
    body_material.albedo_color = Color("#76504a")
    body_material.roughness = 0.8
    var body := MeshInstance3D.new()
    var body_mesh := CapsuleMesh.new()
    body_mesh.radius = 0.42
    body_mesh.height = 1.35
    body.mesh = body_mesh
    body.material_override = body_material
    if is_boss:
        body_material.albedo_color = Color("#513e69")
    body.position.y = 0.82
    add_child(body)

    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.25
    head_mesh.height = 0.5
    head.mesh = head_mesh
    var head_material := StandardMaterial3D.new()
    head_material.albedo_color = Color("#293a42")
    head_material.metallic = 0.45
    head.material_override = head_material
    head.position = Vector3(0, 1.62, 0)
    add_child(head)

    var lens := MeshInstance3D.new()
    var lens_mesh := SphereMesh.new()
    lens_mesh.radius = 0.09
    lens.mesh = lens_mesh
    var lens_material := StandardMaterial3D.new()
    lens_material.albedo_color = Color("#e2ae62")
    lens_material.emission_enabled = true
    lens_material.emission = Color("#c58a45")
    lens_material.emission_energy_multiplier = 1.4
    lens.material_override = lens_material
    lens.position = Vector3(0, 1.62, -0.22)
    add_child(lens)

func _physics_process(delta: float) -> void:
    if not is_instance_valid(game) or not is_instance_valid(target):
        queue_free()
        return
    attack_cooldown = maxf(0.0, attack_cooldown - delta)
    flash_time = maxf(0.0, flash_time - delta)
    body_material.albedo_color = Color("#f1e7cf") if flash_time > 0.0 else Color("#76504a")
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
