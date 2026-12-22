extends Node3D
## Simple emissive bolt; hit checks are planar for predictable mobile combat.

var game: Variant
var direction := Vector3.FORWARD
var speed := 14.0
var damage := 22
var lifetime := 1.5
var hit_radius := 0.72

func _ready() -> void:
    var bolt := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 0.16
    sphere.height = 0.32
    bolt.mesh = sphere
    var material := StandardMaterial3D.new()
    material.albedo_color = Color("#f0c36e")
    material.emission_enabled = true
    material.emission = Color("#e2a84f")
    material.emission_energy_multiplier = 2.0
    bolt.material_override = material
    add_child(bolt)

func _physics_process(delta: float) -> void:
    if not is_instance_valid(game):
        queue_free()
        return
    lifetime -= delta
    if lifetime <= 0.0:
        queue_free()
        return
    global_position += direction.normalized() * speed * delta
    for enemy in game.enemies.duplicate():
        if not is_instance_valid(enemy):
            continue
        var offset: Vector3 = enemy.global_position - global_position
        offset.y = 0.0
        if offset.length() <= hit_radius:
            enemy.take_damage(damage)
            queue_free()
            return
    # Projectiles also hit destructible urns and crates. Use the same planar
    # swept-nearby check as enemy hits so fast bolts cannot pass between frames.
    for prop in game.breakable_props.duplicate():
        if not is_instance_valid(prop):
            game.breakable_props.erase(prop)
            continue
        var prop_offset: Vector3 = prop.global_position - global_position
        var vertical_gap := absf((prop.global_position.y + 0.55) - global_position.y)
        prop_offset.y = 0.0
        if prop_offset.length() <= hit_radius + 0.22 and vertical_gap <= 1.1:
            prop.call("take_hit", 1)
            queue_free()
            return
