extends Node3D
## One container coming apart: cracked squash, white flash, then its own pieces
## thrown away from the blow, with splinters or shards, dust and a fading stain.

const Vfx = preload("res://scripts/vfx.gd")
const GRAVITY := 13.0
const CRACK_SECONDS := 0.09
const FLASH_SECONDS := 0.05
const LIFETIME := 2.2
const SPARKS := [
    {"crate": Color("#e0a862"), "urn": Color("#f4efe0"), "glow": Color("#8fd8ff")},
    {"crate": Color("#e8bc50"), "urn": Color("#d8485c"), "glow": Color("#ffd27a")},
    {"crate": Color("#6fb8a4"), "urn": Color("#58c8b0"), "glow": Color("#7ff0ff")},
    {"crate": Color("#6a5890"), "urn": Color("#8a68b8"), "glow": Color("#d070ff")},
]

static var _dot: ImageTexture
static var _star: ImageTexture
static var _ring: ImageTexture

var source := "melee"
var flashes: Array = [] # short-lived swipe, star and shockwave sprites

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

## Four-point sparkle.
static func star() -> ImageTexture:
    if _star == null:
        var image := Image.create(17, 17, false, Image.FORMAT_RGBA8)
        for y in 17:
            for x in 17:
                var dx := absf(x - 8.0)
                var dy := absf(y - 8.0)
                if dx * dy <= 3.0 and dx + dy <= 8.0 or dx + dy <= 3.0:
                    image.set_pixel(x, y, Color.WHITE)
        _star = ImageTexture.create_from_image(image)
    return _star

static func ring() -> ImageTexture:
    if _ring == null:
        var image := Image.create(48, 48, false, Image.FORMAT_RGBA8)
        for y in 48:
            for x in 48:
                var radius := Vector2(x - 23.5, y - 23.5).length()
                if radius <= 23.5 and radius >= 20.0:
                    image.set_pixel(x, y, Color.WHITE)
        _ring = ImageTexture.create_from_image(image)
    return _ring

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
        body.position = lean + Vector3(randf_range(-0.05, 0.05), 0, randf_range(-0.05, 0.05))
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
    for flash in flashes:
        var node: Sprite3D = flash["node"]
        var t := clampf((age - float(flash["born"])) / float(flash["time"]), 0.0, 1.0)
        node.scale = (flash["from"] as Vector3).lerp(flash["to"], 1.0 - (1.0 - t) * (1.0 - t))
        node.modulate.a = float(flash["alpha"]) * (1.0 - t * t)
    if is_instance_valid(stain):
        stain.modulate.a = 0.5 * clampf((LIFETIME - age) / 0.6, 0.0, 1.0)
    if age >= LIFETIME:
        queue_free()

func _shatter() -> void:
    shattered = true
    body.queue_free()
    _impact_mark()
    if source != "melee":
        Vfx.spawn(self, "impact_shotgun", global_position + Vector3(0, 0.6, 0), 1.6, 0.2)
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
    _district_scatter(colors)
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

## The blow itself: a swipe for the hook, a piercing star for a bullet,
## and a shockwave on the floor either way.
func _impact_mark() -> void:
    var heart := Vector3(0, 0.6, 0) + lean * 1.2
    if source == "melee":
        for index in 2:
            var swipe := _sprite(dot(), Rect2(0, 0, 2, 2))
            swipe.pixel_size = 0.5
            swipe.position = heart + Vector3(0, index * 0.16 - 0.08, 0)
            var line := swipe.transform
            swipe.billboard = BaseMaterial3D.BILLBOARD_DISABLED
            swipe.transform = line
            swipe.rotation_degrees = Vector3(0, 45, -34 + index * 12)
            _flash(swipe, Vector3(0.4, 0.2, 1), Vector3(2.8 - index * 0.8, 0.09, 1), 0.22, 1.0)
    else:
        var burst := _sprite(star(), Rect2(0, 0, 17, 17))
        burst.position = heart
        burst.modulate = Color("#fff3c0")
        _flash(burst, Vector3.ONE * 2.0, Vector3.ONE * 7.0 if source == "blast" else Vector3.ONE * 4.5, 0.18, 1.0)
        # Debris punched out of the far side.
        for index in 10:
            var streak := _sprite(dot(), Rect2(0, 0, 2, 2))
            streak.modulate = Color("#ffe6a0")
            streak.pixel_size = 0.04
            var velocity := push * randf_range(5.0, 9.0) + Vector3(randf_range(-1.2, 1.2), randf_range(0.2, 2.0), randf_range(-1.2, 1.2))
            _throw(streak, Vector3.ZERO, 0.6, velocity, 0.0, 0.3, age + randf_range(0.18, 0.35))
    var wave := _sprite(ring(), Rect2(0, 0, 48, 48))
    wave.billboard = BaseMaterial3D.BILLBOARD_DISABLED
    wave.axis = Vector3.AXIS_Y
    wave.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
    wave.pixel_size = 0.045
    wave.position = Vector3(0, 0.06, 0)
    _flash(wave, Vector3.ONE * 0.3, Vector3.ONE * (1.7 if source == "blast" else 1.25), 0.32, 0.75)

func _flash(node: Sprite3D, from: Vector3, to: Vector3, time: float, alpha: float) -> void:
    node.scale = from
    flashes.append({"node": node, "born": age, "time": time, "from": from, "to": to, "alpha": alpha})

## What was inside differs by district: paper, coins, water or rift wisps.
func _district_scatter(colors: Dictionary) -> void:
    var district := clampi(stage, 0, SPARKS.size() - 1)
    var tones: Array = [
        [Color("#fff6e0"), Color("#cfe4ff")], [Color("#ffd860"), Color("#fff0b0")],
        [Color("#8fe8f0"), Color("#d8ffff")], [Color("#c66bff"), Color("#f0c8ff")],
    ][district]
    for index in 12:
        var piece := _sprite(dot(), Rect2(0, 0, 2, 2))
        piece.modulate = tones[index % 2]
        piece.pixel_size = randf_range(0.04, 0.07)
        var out := Vector3(cos(TAU * index / 12.0), 0, sin(TAU * index / 12.0))
        match district:
            0: # loose paper drifting down
                piece.scale = Vector3(1.6, 1.1, 1)
                _throw(piece, out * 0.2, 0.9, out * randf_range(0.8, 2.0) + Vector3(0, randf_range(2.0, 3.5), 0), randf_range(-6.0, 6.0), 0.18, randf_range(1.2, LIFETIME))
            1: # coins ringing as they bounce
                _throw(piece, out * 0.1, 0.7, out * randf_range(1.5, 3.0) + Vector3(0, randf_range(3.0, 5.0), 0), randf_range(-12.0, 12.0), 1.1, randf_range(0.9, 1.6))
            2: # a splash of seawater
                piece.scale = Vector3(0.8, 1.5, 1)
                _throw(piece, out * 0.15, 0.5, out * randf_range(2.0, 3.6) + Vector3(0, randf_range(2.5, 4.5), 0), 0.0, 1.4, randf_range(0.45, 0.8))
            _: # wisps that rise instead of falling
                piece.scale = Vector3(1, 1.8, 1)
                _throw(piece, out * 0.3, 0.3, out * 0.4 + Vector3(0, randf_range(0.8, 1.8), 0), 0.0, -0.12, randf_range(0.8, 1.6))
    # Bright sparkles where it stood.
    for index in 5:
        var glint := _sprite(star(), Rect2(0, 0, 17, 17))
        glint.modulate = colors["glow"]
        glint.position = lean + Vector3(randf_range(-0.6, 0.6), randf_range(0.2, 1.3), randf_range(-0.4, 0.4))
        _flash(glint, Vector3.ONE * randf_range(1.0, 2.0), Vector3.ZERO, randf_range(0.35, 0.7), 1.0)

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
