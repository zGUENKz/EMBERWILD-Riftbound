extends Area3D
## Run-currency pickup. Collected locally; never calls a network service.

var game: Node
var amount: int = 3
var bob_time := 0.0

func _ready() -> void:
    collision_layer = 0
    collision_mask = 1
    var visual := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = 0.22
    mesh.height = 0.44
    visual.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = Color("#e7bd70")
    material.emission_enabled = true
    material.emission = Color("#c98b3d")
    material.emission_energy_multiplier = 1.15
    visual.material_override = material
    add_child(visual)
    var shape := CollisionShape3D.new()
    var sphere := SphereShape3D.new()
    sphere.radius = 0.62
    shape.shape = sphere
    add_child(shape)
    body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
    bob_time += delta
    position.y = 0.48 + sin(bob_time * 2.4) * 0.12
    rotation.y += delta * 1.2

func _on_body_entered(body: Node3D) -> void:
    if body.name != "Pathfinder" or not is_instance_valid(game):
        return
    game.call("collect_run_currency", amount)
    if game.has_method("_on_run_drop_collected"):
        game.call("_on_run_drop_collected", self)
    queue_free()
