extends Node3D
## One container coming apart: cracked squash, white flash, then its own pieces
## thrown away from the blow, with splinters or shards, dust and a fading stain.

const Vfx = preload("res://scripts/vfx.gd")
const GRAVITY := 13.0
const CRACK_SECONDS := 0.07
const FLASH_SECONDS := 0.05
const LIFETIME := 1.5
const SPARKS := [
    {"crate": Color("#e0a862"), "urn": Color("#f4efe0"), "glow": Color("#8fd8ff")},
    {"crate": Color("#e8bc50"), "urn": Color("#d8485c"), "glow": Color("#ffd27a")},
    {"crate": Color("#6fb8a4"), "urn": Color("#58c8b0"), "glow": Color("#7ff0ff")},
    {"crate": Color("#6a5890"), "urn": Color("#8a68b8"), "glow": Color("#d070ff")},
]

static var _dot: ImageTexture

var art: Dictionary
var atlas: Texture2D
var kind := "urn"
var stage := 0
var push := Vector3.ZERO
var lean := Vector3.ZERO # toward the camera, so ground never clips a billboard
var pixel := 1.0 / 69.6
var age := 0.0
var shattered := false
var body: Sprite3D
var bits: Array = []
var stain: Sprite3D

static func dot() -> ImageTexture:
    if _dot == null:
        var image := Image.create(2, 2, false, Image.FORMAT_RGBA8)
        image.fill(Color.WHITE)
        _dot = ImageTexture.create_from_image(image)
    return _dot

func _ready() -> void:
    var frame: Array = art["frame"]
    body = _sprite(atlas, Rect2(float(frame[0]) + 2.0, 0, frame[0], frame[1]))
    body.offset = Vector2(art["offset"][0], -float(art["offset"][1]))
    body.position = lean
    body.scale = Vector3(1.2, 0.82, 1.0)

func _process(delta: float) -> void:
    age += delta
    if not shattered:
        var frame: Array = art["frame"]
        if age >= CRACK_SECONDS:
            body.region_rect.position.x = (float(frame[0]) + 2.0) * 2.0
            body.scale = Vector3(1.1, 1.12, 1.0)
        if age >= CRACK_SECONDS + FLASH_SECONDS:
            _shatter()
        return
    for bit in bits:
        var node: Sprite3D = bit["node"]
        var velocity: Vector3 = bit["velocity"]
        var height: float = bit["height"]
        velocity.y -= GRAVITY * float(bit["weight"]) * delta
        bit["ground"] += Vector3(velocity.x, 0, velocity.z) * delta
        height += velocity.y * delta
        if height < 0.04:
            # Bounce, losing speed, until the piece rests.
            height = 0.04
            velocity = Vector3(velocity.x * 0.5, -velocity.y * 0.34 if velocity.y < -1.4 else 0.0, velocity.z * 0.5)
            bit["spin"] = float(bit["spin"]) * 0.4
        bit["height"] = height
        bit["velocity"] = velocity
        node.position = (bit["ground"] as Vector3) + Vector3(0, height, 0) + lean
        node.rotation.z += float(bit["spin"]) * delta
        node.modulate.a = clampf((float(bit["life"]) - age) / 0.35, 0.0, 1.0)
    if is_instance_valid(stain):
        stain.modulate.a = 0.5 * clampf((LIFETIME - age) / 0.6, 0.0, 1.0)
    if age >= LIFETIME:
        queue_free()

func _shatter() -> void:
    shattered = true
    body.queue_free()
    Vfx.spawn(self, "impact_cannon" if kind == "crate" else "impact_shotgun", global_position + Vector3(0, 0.6, 0), 2.6, 0.24)
    var colors: Dictionary = SPARKS[clampi(stage, 0, SPARKS.size() - 1)]
    for shard in art["shards"]:
        var node := _sprite(atlas, Rect2(shard[0], shard[1], shard[2], shard[3]))
        # Each piece starts exactly where it sat on the whole container.
        var side: float = float(shard[4]) * pixel
        var rise: float = maxf(0.05, -float(shard[5]) * pixel)
        var right := Vector3(0.7071, 0, -0.7071)
        var velocity := right * (side * randf_range(3.0, 5.5)) + push * randf_range(1.2, 3.6)
        velocity += Vector3(randf_range(-0.9, 0.9), randf_range(1.6, 3.4) + rise, randf_range(-0.9, 0.9))
        _throw(node, right * side, rise, velocity, randf_range(-11.0, 11.0), 1.0, randf_range(1.0, LIFETIME))
    for index in 18:
        var chip := _sprite(dot(), Rect2(0, 0, 2, 2))
        chip.modulate = colors[kind] if index < 14 else colors["glow"]
        chip.pixel_size = randf_range(0.035, 0.065)
        if kind == "crate" and index < 14:
            chip.scale = Vector3(2.4, 0.6, 1.0) # splinters
        var out := Vector3(randf_range(-1.0, 1.0), 0, randf_range(-1.0, 1.0)).normalized()
        var glowing := index >= 14
        var velocity := out * randf_range(1.0, 4.2) + push * randf_range(0.5, 3.0) + Vector3(0, randf_range(2.0, 5.5), 0)
        _throw(chip, Vector3.ZERO, randf_range(0.25, 0.8), velocity, randf_range(-14.0, 14.0), 0.35 if glowing else 1.0, randf_range(0.5, 1.1))
    # Dust rolling outward along the floor.
    for index in 8:
        var puff := _sprite(dot(), Rect2(0, 0, 2, 2))
        puff.modulate = Color(0.85, 0.8, 0.7, 0.8) if kind == "crate" else Color(colors["glow"], 0.75)
        puff.pixel_size = randf_range(0.1, 0.16)
        var out := Vector3(cos(TAU * index / 8.0), 0, sin(TAU * index / 8.0))
        _throw(puff, out * 0.2, 0.15, out * randf_range(1.8, 2.8) + Vector3(0, 0.5, 0), 0.0, 0.05, randf_range(0.28, 0.45))
    stain = _sprite(dot(), Rect2(0, 0, 2, 2))
    stain.billboard = BaseMaterial3D.BILLBOARD_DISABLED
    stain.axis = Vector3.AXIS_Y
    stain.rotation.y = randf() * TAU
    stain.pixel_size = 0.42
    stain.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
    stain.modulate = Color(0.08, 0.05, 0.08, 0.5)
    stain.position = Vector3(0, 0.03, 0)

func _throw(node: Sprite3D, ground: Vector3, height: float, velocity: Vector3, spin: float, weight: float, life: float) -> void:
    node.position = ground + Vector3(0, height, 0) + lean
    bits.append({"node": node, "ground": ground, "height": height, "velocity": velocity, "spin": spin, "weight": weight, "life": life})

func _sprite(texture: Texture2D, region: Rect2) -> Sprite3D:
    var sprite := Sprite3D.new()
    sprite.texture = texture
    sprite.region_enabled = true
    sprite.region_rect = region
    sprite.pixel_size = pixel
    sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
    sprite.shaded = false
    add_child(sprite)
    return sprite
