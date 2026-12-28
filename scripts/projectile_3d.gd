extends Node3D
## Simple emissive bolt; hit checks are planar for predictable mobile combat.

var game: Variant
var direction := Vector3.FORWARD
var speed := 14.0
var damage := 22
var lifetime := 1.5
var hit_radius := 0.72
var is_enemy_projectile := false
var is_possessed_projectile := false
var source_enemy: Node3D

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
    var previous_position := global_position
    global_position += direction.normalized() * speed * delta
    if is_enemy_projectile:
        var player: CharacterBody3D = game.get("player")
        if is_instance_valid(player):
            var distance_squared := _distance_squared_to_segment(player.global_position, previous_position, global_position)
            if distance_squared <= pow(hit_radius + 0.25, 2.0):
                game.take_player_damage(damage)
                queue_free()
        return
    for enemy in game.enemies.duplicate():
        if not is_instance_valid(enemy) or enemy == source_enemy:
            continue
        if is_possessed_projectile and float(enemy.get("possessed_time")) > 0.0:
            continue
        var distance_squared := _distance_squared_to_segment(enemy.global_position, previous_position, global_position)
        if distance_squared <= hit_radius * hit_radius:
            enemy.take_damage(damage)
            queue_free()
            return
    var breakable_props: Array[Node3D] = game.call("get_breakable_props")
    for prop in breakable_props.duplicate():
        if not is_instance_valid(prop):
            breakable_props.erase(prop)
            continue
        var prop_offset: Vector3 = prop.global_position - global_position
        var vertical_gap := absf((prop.global_position.y + 0.55) - global_position.y)
        prop_offset.y = 0.0
        if prop_offset.length() <= hit_radius + 0.22 and vertical_gap <= 1.1:
            prop.call("take_hit", 1)
            queue_free()
            return


func _distance_squared_to_segment(point: Vector3, segment_start: Vector3, segment_end: Vector3) -> float:
    var planar_point := Vector3(point.x, 0.0, point.z)
    var planar_start := Vector3(segment_start.x, 0.0, segment_start.z)
    var planar_end := Vector3(segment_end.x, 0.0, segment_end.z)
    var segment := planar_end - planar_start
    var segment_length_squared := segment.length_squared()
    if segment_length_squared <= 0.000001:
        return planar_point.distance_squared_to(planar_start)
    var along_segment := clampf((planar_point - planar_start).dot(segment) / segment_length_squared, 0.0, 1.0)
    var closest_point := planar_start + segment * along_segment
    return planar_point.distance_squared_to(closest_point)
