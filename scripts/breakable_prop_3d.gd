extends StaticBody3D
## Breakable environmental container. Drops are resolved locally by the run.

const BreakFx = preload("res://scripts/break_fx.gd")
const ART_DIR := "res://assets/props/break/"
const PIXELS_PER_METRE := 69.6
const LEAN := Vector3(10.0, 13.0, 10.0) / 19.22

static var _art := {}

var game: Node
var prop_kind := "urn"
var drop_kind := "currency"
var drop_amount := 0
var health := 1
var stage := 0
var sprite: Sprite3D
var wobble: Tween
var near := false
var glint_in := randf_range(1.0, 5.0)

static func art(key: String) -> Dictionary:
    if _art.is_empty():
        _art = JSON.parse_string(FileAccess.get_file_as_string(ART_DIR + "breakables.json"))
    return _art[key]

func _ready() -> void:
    collision_layer = 2
    collision_mask = 0
    stage = clampi(int(game.run_model.get("stage_index")), 0, 3) if is_instance_valid(game) and game.get("run_model") != null else 0
    var collision := CollisionShape3D.new()
    if prop_kind == "crate":
        var box := BoxShape3D.new()
        box.size = Vector3(1.05, 1.05, 1.05)
        collision.shape = box
    else:
        var cylinder := CylinderShape3D.new()
        cylinder.radius = 0.48
        cylinder.height = 1.15
        collision.shape = cylinder
    collision.position.y = 0.55
    add_child(collision)
    var shadow := MeshInstance3D.new()
    var disc := CylinderMesh.new()
    disc.top_radius = 0.6 if prop_kind == "crate" else 0.45
    disc.bottom_radius = disc.top_radius
    disc.height = 0.02
    shadow.mesh = disc
    var shade := StandardMaterial3D.new()
    shade.albedo_color = Color(0, 0, 0, 0.35)
    shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    shadow.material_override = shade
    shadow.position.y = 0.03
    add_child(shadow)
    var info := art("%s_%d" % [prop_kind, stage])
    sprite = Sprite3D.new()
    sprite.texture = load(ART_DIR + "%s_%d.png" % [prop_kind, stage])
    sprite.region_enabled = true
    sprite.region_rect = Rect2(0, 0, info["frame"][0], info["frame"][1])
    sprite.offset = Vector2(info["offset"][0], -float(info["offset"][1]))
    sprite.pixel_size = 1.0 / PIXELS_PER_METRE
    sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
    sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
    sprite.shaded = false
    sprite.position = LEAN
    add_child(sprite)

## Containers rattle when the player brushes past, so they read as breakable.
func _process(delta: float) -> void:
    glint_in -= delta
    if glint_in <= 0.0:
        glint_in = randf_range(3.0, 6.0)
        _glint()
    if not is_instance_valid(game) or not is_instance_valid(game.get("player")):
        return
    var player: Node3D = game.get("player")
    var is_near := player.global_position.distance_squared_to(global_position) < 2.6
    if is_near and not near:
        if wobble != null:
            wobble.kill()
        wobble = sprite.create_tween().set_trans(Tween.TRANS_SINE)
        for squash in [Vector3(1.1, 0.9, 1), Vector3(0.94, 1.07, 1), Vector3(1.03, 0.97, 1), Vector3.ONE]:
            wobble.tween_property(sprite, "scale", squash, 0.07)
    near = is_near

## A brief sparkle so containers stand out from scenery.
func _glint() -> void:
    var spark := Sprite3D.new()
    spark.texture = BreakFx.star()
    spark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    spark.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
    spark.shaded = false
    spark.pixel_size = 0.02
    spark.position = LEAN * 1.1 + Vector3(randf_range(-0.25, 0.25), randf_range(0.6, 1.0), 0)
    spark.scale = Vector3.ZERO
    add_child(spark)
    var blink := spark.create_tween()
    blink.tween_property(spark, "scale", Vector3.ONE, 0.14)
    blink.tween_property(spark, "scale", Vector3.ZERO, 0.2)
    blink.tween_callback(spark.queue_free)

## `source` picks the break effect: "melee", "shot" or "blast".
func take_hit(amount: int, source: String = "melee", direction: Vector3 = Vector3.ZERO) -> void:
    if health <= 0:
        return
    health -= amount
    if health <= 0:
        _burst_apart(source, direction)
        if is_instance_valid(game):
            game.call("_on_breakable_destroyed", global_position, drop_kind, drop_amount)
        queue_free()

func _burst_apart(source: String, direction: Vector3) -> void:
    var fx := BreakFx.new()
    fx.source = source
    fx.kind = prop_kind
    fx.stage = stage
    fx.art = art("%s_%d" % [prop_kind, stage])
    fx.atlas = sprite.texture
    fx.lean = LEAN
    # Pieces fly away from whoever struck.
    if is_instance_valid(game) and is_instance_valid(game.get("player")):
        var away: Vector3 = global_position - (game.get("player") as Node3D).global_position
        away.y = 0.0
        fx.push = away.normalized()
    # A bullet or blast throws the pieces along its own path instead.
    if Vector3(direction.x, 0, direction.z).length() > 0.01:
        fx.push = Vector3(direction.x, 0, direction.z).normalized()
    get_parent().add_child(fx)
    fx.global_position = global_position
