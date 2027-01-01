extends CanvasLayer
## Painted view behind the 3D arena: a far picture with slight parallax and a
## drifting layer of clouds, glints, bubbles or rift shards.

const NAMES := ["cloudreach", "gilded", "undertow", "riftscar"]
## Screen pixels per second.
const DRIFT := [Vector2(7, 0), Vector2(2, -5), Vector2(3, -14), Vector2(-6, -4)]
const TILE := 512.0
const MARGIN := 48.0

var stage := 0
var camera: Camera3D
var clock := 0.0
var origin := Vector3.ZERO
var far := TextureRect.new()
var drift := TextureRect.new()

func _init() -> void:
    name = "Backdrop"
    layer = -10
    for rect in [far, drift]:
        rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
        rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
        add_child(rect)
    far.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    drift.stretch_mode = TextureRect.STRETCH_TILE
    # The tile is drawn at 2x to match the far picture's pixel size.
    drift.scale = Vector2(2, 2)

func set_stage(index: int) -> void:
    stage = clampi(index, 0, NAMES.size() - 1)
    far.texture = load("res://assets/backdrops/%s.png" % NAMES[stage])
    drift.texture = load("res://assets/backdrops/%s_drift.png" % NAMES[stage])

func _process(delta: float) -> void:
    clock += delta
    var view := get_viewport().get_visible_rect().size
    var shift := Vector2.ZERO
    if is_instance_valid(camera):
        if origin == Vector3.ZERO:
            origin = camera.global_position
        var moved := camera.global_position - origin
        var basis := camera.global_transform.basis
        # Wrapped into a soft range so long walks never expose an edge.
        shift = Vector2(-sin(moved.dot(basis.x) * 0.02), sin(moved.dot(basis.y) * 0.02)) * MARGIN * 0.8
    far.position = Vector2(-MARGIN, -MARGIN) + shift
    far.size = view + Vector2(MARGIN, MARGIN) * 2.0
    var travel: Vector2 = DRIFT[stage] * clock + shift * 1.6
    drift.position = Vector2(fposmod(travel.x, TILE) - TILE, fposmod(travel.y, TILE) - TILE)
    drift.size = (view + Vector2(TILE, TILE)) / 2.0
