extends Area3D
## Small local pickup for healing, run currency, weapons and powers.

var game: Node
var item_kind := "currency"
var item_id := ""
var amount := 0
var bob_time := 0.0
var rest_height := 0.55
var magnet_radius := 3.4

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
    var visual := MeshInstance3D.new()
    if item_kind == "currency":
        var orb := SphereMesh.new()
        orb.radius = 0.24
        orb.height = 0.48
        visual.mesh = orb
        visual.material_override = _mat(Color("#e7bd70"), Color("#c98b3d"))
    elif item_kind == "health":
        var crystal := BoxMesh.new()
        crystal.size = Vector3(0.32, 0.58, 0.32)
        visual.mesh = crystal
        visual.material_override = _mat(Color("#e86f75"), Color("#c83c58"))
    elif item_kind == "ammo":
        var ammo_mesh := BoxMesh.new()
        ammo_mesh.size = Vector3(0.42, 0.28, 0.28)
        visual.mesh = ammo_mesh
        visual.material_override = _mat(Color("#d5b45f"), Color("#b58b35"))
    elif item_kind == "boss_sigil":
        var sigil_mesh := PrismMesh.new()
        sigil_mesh.size = Vector3(0.38, 0.72, 0.38)
        visual.mesh = sigil_mesh
        visual.material_override = _mat(Color("#c59aff"), Color("#9e58e8"))
    elif item_kind == "salts":
        var salts_mesh := SphereMesh.new()
        salts_mesh.radius = 0.27
        salts_mesh.height = 0.54
        visual.mesh = salts_mesh
        visual.material_override = _mat(Color("#77b9c7"), Color("#4c9ab3"))
    elif item_kind == "firearm":
        var weapon := BoxMesh.new()
        weapon.size = Vector3(0.75, 0.18, 0.24)
        visual.mesh = weapon
        visual.material_override = _mat(Color("#d0a45f"), Color("#e7bd70"))
    else:
        var power := SphereMesh.new()
        power.radius = 0.29
        power.height = 0.58
        visual.mesh = power
        visual.material_override = _mat(Color("#9b70d0"), Color("#9465c4"))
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
    rotation.y += delta * 1.25

func _physics_process(delta: float) -> void:
    if not can_magnetize(item_kind) or not is_instance_valid(game):
        return
    var player: Node3D = game.get("player")
    if not is_instance_valid(player):
        return
    var offset := player.global_position - global_position
    offset.y = 0.0
    var distance := offset.length()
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
