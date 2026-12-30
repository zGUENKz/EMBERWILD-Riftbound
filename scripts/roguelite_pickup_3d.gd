extends Area3D
## Run-currency pickup. Collected locally; never calls a network service.

var game: Node
const Vfx = preload("res://scripts/vfx.gd")
var amount: int = 3
var bob_time := 0.0

func _ready() -> void:
    collision_layer = 0
    collision_mask = 1
    var visual: Sprite3D = Vfx.make("pickup_coin", 1.3, false)
    visual.looping = true
    visual.seconds = 0.8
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

func _on_body_entered(body: Node3D) -> void:
    if body.name != "Pathfinder" or not is_instance_valid(game):
        return
    Vfx.spawn(game, "collect_coin", global_position + Vector3(0, 0.4, 0), 2.0, 0.35)
    game.call("collect_run_currency", amount)
    if game.has_method("_on_run_drop_collected"):
        game.call("_on_run_drop_collected", self)
    queue_free()
