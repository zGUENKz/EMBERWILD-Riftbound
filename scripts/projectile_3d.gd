extends Node3D
## Sprite bullet; hit checks are planar for predictable mobile combat.

const Vfx = preload("res://scripts/vfx.gd")

var game: Variant
var direction := Vector3.FORWARD
var speed := 14.0
var damage := 22
var lifetime := 1.5
var hit_radius := 0.72
var is_enemy_projectile := false
var is_possessed_projectile := false
var source_enemy: Node3D

var visual_id := ""

## Rockets burst: the struck target takes full damage, neighbours a share.
const SPLASH_SHARE := 0.6
var splash_radius := 0.0

func _ready() -> void:
    var kind := "enemy" if is_enemy_projectile else str(Vfx.BULLETS.get(visual_id, "pistol"))
    var sprite: Sprite3D = Vfx.make("bullet_" + kind, 1.5, true)
    sprite.attach(self, Vector3.ZERO)
    sprite.follow = null
    sprite.seconds = 0.2
    add_child(sprite)
    sprite.rotation.y = atan2(-direction.z, direction.x)

func _impact(at: Vector3) -> void:
    var kind := "hurt" if is_enemy_projectile else str(Vfx.BULLETS.get(visual_id, "pistol"))
    var width := 5.0 if kind == "rpg" else (2.4 if kind == "cannon" else 1.6)
    Vfx.spawn(game, "impact_" + kind, at, width, 0.36)

## Solid level geometry stops bullets; characters are resolved by distance.
func _wall_hit(from: Vector3, to: Vector3) -> Dictionary:
    if not is_inside_tree():
        return {}
    var query := PhysicsRayQueryParameters3D.create(from, to, 1)
    var excluded: Array[RID] = []
    for body in [game.get("player")] + game.enemies:
        if is_instance_valid(body) and body is CollisionObject3D:
            excluded.append((body as CollisionObject3D).get_rid())
    query.exclude = excluded
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    return hit if not hit.is_empty() and hit["collider"] is StaticBody3D else {}

func _physics_process(delta: float) -> void:
    if not is_instance_valid(game):
        queue_free()
        return
    lifetime -= delta
    if lifetime <= 0.0:
        if splash_radius > 0.0:
            _impact(global_position)
            _burst(global_position)
        queue_free()
        return
    var previous_position := global_position
    global_position += direction.normalized() * speed * delta
    var wall := _wall_hit(previous_position, global_position)
    if not wall.is_empty():
        global_position = wall["position"]
    if is_enemy_projectile:
        # The shop ward also stops shots fired into it from outside.
        if game.has_method("outside_sanctuary") and game.call("outside_sanctuary", global_position) != global_position:
            _impact(global_position)
            queue_free()
            return
        var player: CharacterBody3D = game.get("player")
        if is_instance_valid(player):
            var distance_squared := _distance_squared_to_segment(player.global_position, previous_position, global_position)
            if distance_squared <= pow(hit_radius + 0.25, 2.0):
                game.take_player_damage(damage)
                _impact(player.global_position + Vector3(0, 1.0, 0))
                queue_free()
                return
        if not wall.is_empty():
            _impact(global_position)
            queue_free()
        return
    for enemy in game.enemies.duplicate():
        if not is_instance_valid(enemy) or enemy == source_enemy:
            continue
        if is_possessed_projectile and float(enemy.get("possessed_time")) > 0.0:
            continue
        var distance_squared := _distance_squared_to_segment(enemy.global_position, previous_position, global_position)
        if distance_squared <= hit_radius * hit_radius:
            var center: Vector3 = enemy.global_position
            _impact(center + Vector3(0, 1.0, 0))
            _burst(center, enemy)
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
            _impact(global_position)
            prop.call("take_hit", 1, "shot", direction)
            _burst(global_position, null, prop)
            queue_free()
            return
    if not wall.is_empty():
        _impact(global_position)
        # Step back off the surface so the wall itself does not shield the blast.
        _burst(global_position - direction.normalized() * 0.15)
        queue_free()


## Splash damage around a rocket. Falls off to half at the rim, never crosses walls.
func _burst(center: Vector3, direct: Node3D = null, struck_prop: Node3D = null) -> void:
    if splash_radius <= 0.0 or is_enemy_projectile:
        return
    var from := Vector3(center.x, 1.0, center.z)
    for enemy in game.enemies.duplicate():
        if not is_instance_valid(enemy) or enemy == direct or enemy == source_enemy:
            continue
        if is_possessed_projectile and float(enemy.get("possessed_time")) > 0.0:
            continue
        var to := Vector3(enemy.global_position.x, 1.0, enemy.global_position.z)
        var reach := from.distance_to(to)
        if reach > splash_radius or not _wall_hit(from, to).is_empty():
            continue
        enemy.take_damage(maxi(1, int(round(damage * SPLASH_SHARE * (1.0 - 0.5 * reach / splash_radius)))))
    for prop in game.call("get_breakable_props").duplicate():
        if not is_instance_valid(prop) or prop == struck_prop:
            continue
        var at := Vector3(prop.global_position.x, 1.0, prop.global_position.z)
        if from.distance_to(at) <= splash_radius:
            prop.call("take_hit", 1, "blast", at - from)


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
