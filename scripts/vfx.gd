extends Sprite3D
## Pixel-art effect strips. `spawn()` builds one-shot or looping effects that
## are either camera billboards or flat quads lying on the ground plane.

const DIR := "res://assets/vfx/"
const BIAS := Vector3(10.0, 13.0, 10.0) * 0.6 / 19.22
const BULLETS := {
    "broadsider_pistol": "pistol", "machine_gun": "mg", "china_broom_shotgun": "shotgun",
    "huntsman_carbine": "carbine", "hand_cannon": "cannon", "repeater": "repeater",
    "volley_gun": "volley", "heater": "heater", "birdseye_sniper": "sniper", "rpg": "rpg",
}

static var _meta := {}
static var _warm: Array[Texture2D] = []

var seconds := 0.4
var elapsed := 0.0
var looping := false
var follow: Node3D
var follow_offset := Vector3.ZERO
var flat := false

static func meta() -> Dictionary:
    if _meta.is_empty():
        _meta = JSON.parse_string(FileAccess.get_file_as_string(DIR + "vfx.json"))
    return _meta

## Holds every effect strip in memory so the first shot or cast does not hitch.
static func warm() -> void:
    if _warm.is_empty():
        for fx_name in meta():
            if ResourceLoader.exists(DIR + fx_name + ".png"):
                _warm.append(load(DIR + fx_name + ".png"))

static func make(fx_name: String, width_metres: float, lie_flat: bool) -> Sprite3D:
    var info: Array = meta()[fx_name]
    var fx: Sprite3D = load("res://scripts/vfx.gd").new()
    fx.name = "Vfx_" + fx_name
    fx.texture = load(DIR + fx_name + ".png")
    fx.hframes = int(info[2])
    fx.pixel_size = width_metres / float(info[0])
    fx.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
    fx.shaded = false
    fx.flat = lie_flat
    if lie_flat:
        fx.axis = Vector3.AXIS_Y
    else:
        fx.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    return fx

## `direction` orients flat effects: image +x points along it.
static func spawn(host: Node, fx_name: String, at: Vector3, width_metres: float, duration: float, lie_flat: bool = false, direction: Vector3 = Vector3.RIGHT) -> Sprite3D:
    var fx := make(fx_name, width_metres, lie_flat)
    fx.seconds = duration
    host.add_child(fx)
    fx.global_position = at if lie_flat else at + BIAS
    if lie_flat:
        fx.rotation.y = atan2(-direction.z, direction.x)
    return fx

func attach(target: Node3D, offset_from_target: Vector3) -> void:
    looping = true
    follow = target
    follow_offset = offset_from_target

func _process(delta: float) -> void:
    elapsed += delta
    if follow != null:
        if not is_instance_valid(follow):
            queue_free()
            return
        global_position = follow.global_position + follow_offset + BIAS
    var progress := elapsed / maxf(0.01, seconds)
    if looping:
        frame = int(progress * hframes) % hframes
    elif progress >= 1.0:
        queue_free()
    else:
        frame = int(progress * hframes)
