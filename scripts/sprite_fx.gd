extends "res://scripts/sprite_actor.gd"
## One-shot spawn / shatter effect that frees itself. It faces using its own
## rotation and is anchored at a world position (or follows a node).

var follow: Node3D
var anchor: Node3D

static func spawn_at(host: Node, sheet_name: String, anim_name: String, at: Vector3, yaw: float, seconds: float, scale_factor: float = 1.0, follow_node: Node3D = null) -> Node3D:
    var marker := Node3D.new()
    marker.name = "SpriteFx"
    host.add_child(marker)
    marker.global_position = at
    marker.rotation.y = yaw
    var fx: Sprite3D = load("res://scripts/sprite_fx.gd").new()
    fx.setup(sheet_name, scale_factor)
    fx.follow = follow_node
    marker.add_child(fx)
    fx.play(anim_name, seconds, true)
    return marker

func _process(delta: float) -> void:
    if is_instance_valid(follow):
        (get_parent() as Node3D).global_position = follow.global_position
    super._process(delta)
    if clock >= duration:
        get_parent().queue_free()
