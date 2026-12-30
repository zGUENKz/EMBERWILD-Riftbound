extends Area3D
## Small local pickup for healing, run currency, weapons and powers.

var game: Node
const Vfx = preload("res://scripts/vfx.gd")
var item_kind := "currency"
var item_id := ""
var amount := 0
var bob_time := 0.0
var rest_height := 0.55
var magnet_radius := 3.4

static func icon_for(kind: String) -> String:
    return {"currency": "coin", "health": "hp", "ammo": "ammo", "boss_sigil": "sigil", "salts": "salts", "firearm": "gun"}.get(kind, "vigor")

## A Vital Fragment stays on the ground until the Pathfinder actually needs it.
func _is_wasted() -> bool:
    return item_kind == "health" and game.has_method("_max_player_health") and int(game.get("player_health")) >= int(game.call("_max_player_health"))

static func can_magnetize(kind: String) -> bool:
    return kind in ["currency", "health", "ammo", "boss_sigil", "salts"]

static func magnet_speed_for_distance(distance: float, radius: float = 3.4) -> float:
    if radius <= 0.0:
        return 0.0
    var attraction := clampf(1.0 - distance / radius, 0.0, 1.0)
    return lerpf(5.0, 14.0, attraction)

func _ready() -> void:
    rest_height = position.y
    collision_layer = 0
    collision_mask = 1
    var visual: Sprite3D = Vfx.make("pickup_" + icon_for(item_kind), 1.4, false)
    visual.looping = true
    visual.seconds = 0.9
    visual.position.y = 0.2
    add_child(visual)
    var collision := CollisionShape3D.new()
    var shape := SphereShape3D.new()
    shape.radius = 0.72
    collision.shape = shape
    add_child(collision)
    body_entered.connect(_on_body_entered)
    body_exited.connect(_on_body_exited)

func _process(delta: float) -> void:
    bob_time += delta
    position.y = rest_height + sin(bob_time * 2.8) * 0.12

func _physics_process(delta: float) -> void:
    if not can_magnetize(item_kind) or not is_instance_valid(game) or _is_wasted():
        return
    var player: Node3D = game.get("player")
    if not is_instance_valid(player):
        return
    var offset := player.global_position - global_position
    offset.y = 0.0
    var distance := offset.length()
    # body_entered does not repeat while overlapping, so collect a fragment that
    # was stepped on at full HP as soon as damage is taken.
    if item_kind == "health" and distance <= 0.8 and monitoring and overlaps_body(player):
        _on_body_entered(player)
        return
    if distance <= 0.001 or distance > magnet_radius:
        return
    var attraction_speed := magnet_speed_for_distance(distance, magnet_radius)
    global_position += offset.normalized() * attraction_speed * delta

func _on_body_entered(body: Node3D) -> void:
    if body.name != "Pathfinder" or not is_instance_valid(game):
        return
    if item_kind == "firearm" or item_kind == "vigor":
        if game.has_method("_on_equipment_pickup_entered"):
            game.call("_on_equipment_pickup_entered", self)
        return
    if _is_wasted() or is_queued_for_deletion():
        return
    Vfx.spawn(game, "collect_" + icon_for(item_kind), global_position + Vector3(0, 0.4, 0), 2.4, 0.4)
    game.call("collect_item_pickup", item_kind, item_id, amount)
    if game.has_method("_on_run_drop_collected"):
        game.call("_on_run_drop_collected", self)
    queue_free()

func _on_body_exited(body: Node3D) -> void:
    if body.name == "Pathfinder" and is_instance_valid(game) and (item_kind == "firearm" or item_kind == "vigor"):
        if game.has_method("_on_equipment_pickup_exited"):
            game.call("_on_equipment_pickup_exited", self)

func _mat(color: Color, glow: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.emission_enabled = true
    material.emission = glow
    material.emission_energy_multiplier = 1.2
    material.roughness = 0.35
    return material
