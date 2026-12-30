extends RefCounted
## Original Art Deco set pieces built from simple meshes and pixel textures.
## Every piece stands on y = 0 and faces +Z (towards the camera). Visual only:
## callers add collision where the player must be stopped.

const HudArt = preload("res://ui_sandbox/hud/hud_art.gd")

const BRASS_DARK := Color("#7a5a2e")
const CREAM := Color("#f4d69c")
const INK := Color("#14222c")

static var _textures := {}
static var _materials := {}

static func _texture(name: String) -> Texture2D:
    if not _textures.has(name):
        var image: Image = (load("res://assets/props/%s.png" % name) as Texture2D).get_image()
        image.generate_mipmaps()
        _textures[name] = ImageTexture.create_from_image(image)
    return _textures[name]

## Tiling surface: one texture repeat every `metres` in world space.
static func surface(name: String, tint: Color = Color.WHITE, metres: float = 1.0) -> StandardMaterial3D:
    if name == "brass":
        tint *= Color(0.82, 0.8, 0.76)
    var key := "s:%s:%s:%s" % [name, tint, metres]
    if not _materials.has(key):
        var m := StandardMaterial3D.new()
        m.albedo_texture = _texture(name)
        m.albedo_color = tint
        m.roughness = 0.8
        m.uv1_triplanar = true
        m.uv1_world_triplanar = true
        m.uv1_scale = Vector3.ONE / metres
        m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
        _materials[key] = m
    return _materials[key]

static func flat(tint: Color, glow: float = 0.0) -> StandardMaterial3D:
    var key := "f:%s:%s" % [tint, glow]
    if not _materials.has(key):
        var m := StandardMaterial3D.new()
        m.albedo_color = tint
        m.roughness = 0.75
        if glow > 0.0:
            m.emission_enabled = true
            m.emission = tint
            m.emission_energy_multiplier = glow
        _materials[key] = m
    return _materials[key]

static func mesh(parent: Node3D, shape: Mesh, at: Vector3, material: Material, turn: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    node.mesh = shape
    node.material_override = material
    node.position = at
    node.rotation = turn
    parent.add_child(node)
    return node

static func box(parent: Node3D, at: Vector3, size: Vector3, material: Material, turn: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var shape := BoxMesh.new()
    shape.size = size
    return mesh(parent, shape, at, material, turn)

static func cyl(parent: Node3D, at: Vector3, radius: float, height: float, material: Material, top: float = -1.0, turn: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var shape := CylinderMesh.new()
    shape.bottom_radius = radius
    shape.top_radius = radius if top < 0.0 else top
    shape.height = height
    shape.radial_segments = 10
    shape.rings = 1
    return mesh(parent, shape, at, material, turn)

static func ball(parent: Node3D, at: Vector3, radius: float, material: Material) -> MeshInstance3D:
    var shape := SphereMesh.new()
    shape.radius = radius
    shape.height = radius * 2.0
    shape.radial_segments = 10
    shape.rings = 5
    return mesh(parent, shape, at, material)

## A picture on a wall (facing +Z) or lying on the floor.
static func picture(parent: Node3D, name: String, at: Vector3, size: Vector2, lie_flat: bool = false, unshaded: bool = false) -> MeshInstance3D:
    var m := StandardMaterial3D.new()
    m.albedo_texture = _texture(name)
    m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
    m.roughness = 0.9
    m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
    if unshaded:
        m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    var shape := QuadMesh.new()
    shape.size = size
    return mesh(parent, shape, at, m, Vector3(-PI * 0.5, 0, 0) if lie_flat else Vector3.ZERO)

static func lamp(parent: Node3D, at: Vector3, tint: Color, energy: float, reach: float) -> void:
    var light := OmniLight3D.new()
    light.position = at
    light.light_color = tint
    light.light_energy = energy * 0.55
    light.omni_range = reach
    parent.add_child(light)

static func sign_board(parent: Node3D, text: String, at: Vector3, width: float) -> void:
    box(parent, at, Vector3(width + 0.16, 0.66, 0.1), surface("brass"))
    box(parent, at + Vector3(0, 0, 0.04), Vector3(width, 0.52, 0.08), flat(INK))
    var label := Label3D.new()
    label.text = text
    label.font = HudArt.font("bold")
    label.font_size = 48
    label.pixel_size = 0.0065
    label.outline_size = 6
    label.modulate = CREAM
    label.position = at + Vector3(0, 0, 0.1)
    parent.add_child(label)

static func _group(parent: Node3D, node_name: String, at: Vector3) -> Node3D:
    var node := Node3D.new()
    node.name = node_name
    node.position = at
    parent.add_child(node)
    return node

## Keeper's counter: fluted front, stepped wings, green lamps and a rift orb.
static func keeper_desk(parent: Node3D, at: Vector3) -> Node3D:
    var g := _group(parent, "KeeperDeskArt", at)
    var wood := surface("wood")
    var brass := surface("brass")
    box(g, Vector3(0, 0.08, 0), Vector3(4.3, 0.16, 1.3), surface("steel"))
    box(g, Vector3(0, 0.78, 0), Vector3(3.0, 1.24, 1.05), wood)
    for side in [-1.0, 1.0]:
        box(g, Vector3(side * 1.8, 0.66, -0.05), Vector3(0.62, 1.0, 1.1), wood)
        box(g, Vector3(side * 1.8, 1.2, -0.05), Vector3(0.74, 0.1, 1.22), brass)
        cyl(g, Vector3(side * 1.8, 1.4, 0), 0.05, 0.34, brass)
        cyl(g, Vector3(side * 1.8, 1.66, 0), 0.26, 0.2, flat(Color("#3f9c7c"), 0.9), 0.1)
    for i in range(7):
        box(g, Vector3(-1.2 + i * 0.4, 0.76, 0.55), Vector3(0.07, 1.0 - absf(i - 3) * 0.12, 0.05), brass)
    box(g, Vector3(0, 1.46, 0), Vector3(3.2, 0.12, 1.22), brass)
    cyl(g, Vector3(0.9, 1.62, -0.1), 0.18, 0.2, brass, 0.08)
    ball(g, Vector3(0.9, 1.94, -0.1), 0.24, flat(Color("#9a6fe0"), 1.4))
    picture(g, "page", Vector3(-0.5, 1.53, 0.1), Vector2(0.6, 0.5), true)
    lamp(g, Vector3(0, 2.4, 0.8), Color("#e8c890"), 0.5, 4.0)
    return g

## Writing desk where the campaign is saved.
static func chronicle_desk(parent: Node3D, at: Vector3) -> Node3D:
    var g := _group(parent, "ChronicleDeskArt", at)
    var wood := surface("wood")
    var brass := surface("brass")
    for x in [-1.25, 1.25]:
        for z in [-0.48, 0.48]:
            cyl(g, Vector3(x, 0.65, z), 0.07, 1.3, wood, 0.11)
            cyl(g, Vector3(x, 0.08, z), 0.1, 0.16, brass)
    box(g, Vector3(0, 1.36, 0), Vector3(2.9, 0.14, 1.25), wood)
    box(g, Vector3(0, 1.17, 0.54), Vector3(2.4, 0.24, 0.08), wood)
    ball(g, Vector3(0, 1.17, 0.6), 0.07, brass)
    box(g, Vector3(0, 1.45, 0.05), Vector3(1.1, 0.07, 0.78), flat(Color("#6e2f2a")))
    for side in [-1.0, 1.0]:
        picture(g, "page", Vector3(side * 0.26, 1.5, 0.05), Vector2(0.48, 0.66), true)
    box(g, Vector3(0.3, 1.52, 0.1), Vector3(0.04, 0.02, 0.5), brass, Vector3(0, 0.7, 0))
    cyl(g, Vector3(0.82, 1.52, 0.22), 0.11, 0.18, flat(INK), 0.07)
    for i in range(3):
        box(g, Vector3(-1.0, 1.5 + i * 0.13, -0.2), Vector3(0.6, 0.12, 0.44), flat([Color("#356a70"), Color("#8c3f38"), Color("#b8924c")][i]), Vector3(0, i * 0.25 - 0.2, 0))
    cyl(g, Vector3(1.05, 1.47, -0.3), 0.16, 0.05, brass)
    cyl(g, Vector3(1.05, 1.68, -0.3), 0.06, 0.38, flat(Color("#efe4c6")))
    ball(g, Vector3(1.05, 1.94, -0.3), 0.08, flat(Color("#ffc25a"), 2.5))
    lamp(g, Vector3(1.0, 2.2, 0.2), Color("#ffc878"), 0.8, 4.0)
    # A round-backed reading chair behind the desk.
    box(g, Vector3(0, 0.75, -1.05), Vector3(0.9, 0.16, 0.7), flat(Color("#6e2f2a")))
    box(g, Vector3(0, 1.35, -1.38), Vector3(0.9, 1.2, 0.14), wood)
    cyl(g, Vector3(0, 1.95, -1.38), 0.45, 0.14, wood, -1.0, Vector3(PI * 0.5, 0, 0))
    sign_board(g, "CHRONICLE", Vector3(0, 3.05, -0.9), 2.0)
    return g

static func _firearm(parent: Node3D, at: Vector3, barrel: float) -> void:
    var steel := surface("steel", Color(1.5, 1.5, 1.55))
    box(parent, at + Vector3(-0.3, -0.06, 0), Vector3(0.42, 0.18, 0.12), surface("wood"), Vector3(0, 0, 0.28))
    box(parent, at, Vector3(0.36, 0.2, 0.14), steel)
    cyl(parent, at + Vector3(0.18 + barrel * 0.5, 0.04, 0), 0.055, barrel, steel, -1.0, Vector3(0, 0, PI * 0.5))
    box(parent, at + Vector3(0.02, -0.17, 0), Vector3(0.11, 0.2, 0.1), surface("brass"))

## Steel workbench with a pegboard of firearms.
static func armory_bench(parent: Node3D, at: Vector3) -> Node3D:
    var g := _group(parent, "ArmoryArt", at)
    var steel := surface("steel")
    var brass := surface("brass")
    for x in [-1.65, 0.0, 1.65]:
        box(g, Vector3(x, 0.65, 0), Vector3(0.16, 1.3, 1.1), steel)
    box(g, Vector3(0, 0.45, 0), Vector3(3.5, 0.1, 1.05), steel)
    box(g, Vector3(0, 1.38, 0), Vector3(3.75, 0.18, 1.35), surface("wood", Color(0.85, 0.8, 0.75)))
    box(g, Vector3(0, 1.31, 0.69), Vector3(3.8, 0.1, 0.05), brass)
    for x in [-1.1, 0.35]:
        box(g, Vector3(x, 0.72, 0.1), Vector3(0.85, 0.44, 0.75), surface("wood"))
        box(g, Vector3(x, 0.72, 0.49), Vector3(0.87, 0.08, 0.03), brass)
    box(g, Vector3(-1.4, 1.62, 0.2), Vector3(0.34, 0.3, 0.3), steel)
    cyl(g, Vector3(-1.4, 1.66, 0.44), 0.04, 0.45, brass, -1.0, Vector3(0, 0, PI * 0.5))
    for i in range(5):
        cyl(g, Vector3(0.9 + i * 0.16, 1.6, 0.25 - (i % 2) * 0.12), 0.05, 0.26, brass, 0.025)
    _firearm(g, Vector3(-0.2, 1.6, 0.1), 0.55)
    box(g, Vector3(0, 2.7, -0.95), Vector3(3.8, 2.3, 0.16), surface("wood", Color(0.55, 0.5, 0.48)))
    for edge in [Vector3(0, 3.89, -0.92), Vector3(0, 1.55, -0.92)]:
        box(g, edge, Vector3(3.96, 0.12, 0.24), brass)
    for x in [-1.92, 1.92]:
        box(g, Vector3(x, 1.95, -0.95), Vector3(0.14, 3.9, 0.26), steel)
    _firearm(g, Vector3(-1.1, 3.4, -0.8), 0.9)
    _firearm(g, Vector3(0.7, 3.4, -0.8), 0.45)
    _firearm(g, Vector3(-0.5, 2.7, -0.8), 1.25)
    _firearm(g, Vector3(-1.2, 2.0, -0.8), 0.4)
    _firearm(g, Vector3(0.5, 2.05, -0.8), 0.75)
    sign_board(g, "ARMORY", Vector3(0, 4.3, -0.9), 1.8)
    lamp(g, Vector3(0, 3.2, 0.6), Color("#bfe0e8"), 0.45, 4.0)
    return g

static func barrel(parent: Node3D, at: Vector3) -> void:
    cyl(parent, at + Vector3(0, 0.55, 0), 0.42, 1.1, surface("wood"))
    cyl(parent, at + Vector3(0, 0.55, 0), 0.47, 0.42, surface("wood"))
    for y in [0.18, 0.92]:
        cyl(parent, at + Vector3(0, y, 0), 0.47, 0.08, surface("steel"))

static func crate(parent: Node3D, at: Vector3, size: float, turn: float = 0.0) -> void:
    var g := _group(parent, "Crate", at)
    g.rotation.y = turn
    box(g, Vector3(0, size * 0.5, 0), Vector3.ONE * size, surface("wood", Color(1.15, 1.05, 0.95)))
    for y in [0.04, size - 0.04]:
        box(g, Vector3(0, y, 0), Vector3(size + 0.05, 0.08, size + 0.05), surface("wood", Color(0.6, 0.55, 0.5)))

static func lantern_post(parent: Node3D, at: Vector3) -> void:
    cyl(parent, at + Vector3(0, 0.1, 0), 0.3, 0.2, surface("steel"), 0.18)
    cyl(parent, at + Vector3(0, 1.35, 0), 0.07, 2.5, surface("brass"))
    box(parent, at + Vector3(0, 2.78, 0), Vector3(0.36, 0.44, 0.36), flat(Color("#ffcf7a"), 1.8))
    cyl(parent, at + Vector3(0, 3.1, 0), 0.34, 0.2, surface("brass"), 0.04)
    lamp(parent, at + Vector3(0, 2.8, 0), Color("#ffc878"), 0.9, 6.0)

static func planter(parent: Node3D, at: Vector3) -> void:
    cyl(parent, at + Vector3(0, 0.4, 0), 0.34, 0.8, surface("brass"), 0.55)
    for i in range(6):
        var angle := TAU * i / 6.0
        cyl(parent, at + Vector3(cos(angle) * 0.3, 1.25, sin(angle) * 0.3), 0.14, 1.1, flat(Color("#356b4c")), 0.01, Vector3(sin(angle) * 0.55, 0, -cos(angle) * 0.55))

static func bookshelf(parent: Node3D, at: Vector3, goods: bool = false) -> void:
    box(parent, at + Vector3(0, 1.5, 0), Vector3(2.5, 3.0, 0.5), surface("wood", Color(0.7, 0.62, 0.55)))
    picture(parent, "shelf_goods" if goods else "shelf_books", at + Vector3(0, 1.52, 0.27), Vector2(2.3, 2.8))
    box(parent, at + Vector3(0, 3.1, 0), Vector3(2.75, 0.2, 0.68), surface("brass"))

## The Wayfarer's travelling stall: awning, wares, lanterns and pack crates.
static func merchant_stall(stall: Node3D) -> void:
    var wood := surface("wood")
    var brass := surface("brass")
    box(stall, Vector3(0, 0.06, 0), Vector3(4.6, 0.12, 1.3), surface("steel"))
    box(stall, Vector3(0, 0.62, 0), Vector3(4.4, 1.0, 1.0), wood)
    box(stall, Vector3(0, 1.18, 0.02), Vector3(4.7, 0.13, 1.22), brass)
    for i in range(5):
        var x := -1.76 + i * 0.88
        box(stall, Vector3(x, 0.62, 0.52), Vector3(0.66, 0.7, 0.05), surface("wood", Color(0.68, 0.6, 0.52)))
        box(stall, Vector3(x, 0.62, 0.55), Vector3(0.18, 0.18, 0.03), brass, Vector3(0, 0, PI * 0.25))
    # Wares on the counter, leaving the centre open so the vendor is seen.
    for i in range(4):
        var x := -2.05 + i * 0.3
        var tint: Color = [Color("#c0392f"), Color("#2f8fc0"), Color("#c0392f"), Color("#58b06a")][i]
        cyl(stall, Vector3(x, 1.42, 0.1), 0.11, 0.34, flat(tint, 0.6))
        cyl(stall, Vector3(x, 1.66, 0.1), 0.045, 0.14, brass)
    for i in range(3):
        box(stall, Vector3(1.25 + i * 0.36, 1.37, 0.05), Vector3(0.3, 0.24, 0.42), flat(Color("#4f6b46")))
        box(stall, Vector3(1.25 + i * 0.36, 1.51, 0.05), Vector3(0.32, 0.05, 0.44), brass)
    for x in [-2.6, 2.6]:
        cyl(stall, Vector3(x, 1.7, -0.7), 0.09, 3.4, brass)
        cyl(stall, Vector3(x, 1.7, -2.2), 0.09, 3.4, brass)
        ball(stall, Vector3(x, 3.55, -0.7), 0.14, brass)
        box(stall, Vector3(x * 0.92, 2.45, -0.55), Vector3(0.3, 0.36, 0.3), flat(Color("#ffcf7a"), 1.8))
    var cloth := surface("awning", Color.WHITE, 1.4)
    box(stall, Vector3(0, 3.3, -1.5), Vector3(5.6, 0.12, 1.8), cloth, Vector3(0.14, 0, 0))
    for i in range(9):
        box(stall, Vector3(-2.48 + i * 0.62, 3.03, -0.62), Vector3(0.5, 0.26, 0.05), cloth)
    bookshelf(stall, Vector3(-1.3, 0, -2.45), true)
    bookshelf(stall, Vector3(1.3, 0, -2.45), true)
    sign_board(stall, "THE WAYFARER", Vector3(0, 3.95, -1.5), 3.1)
    lamp(stall, Vector3(0, 2.6, 0.4), Color("#ffc878"), 1.0, 6.0)

## Stepped Art Deco gateway with a sunburst crown.
static func archway(parent: Node3D, at: Vector3, width: float, height: float, accent: Color) -> Node3D:
    var g := _group(parent, "DecoArch", at)
    var stone := surface("steel", Color(1.25, 1.2, 1.15), 1.4)
    var brass := surface("brass")
    var half := width * 0.5
    for side in [-1.0, 1.0]:
        var x: float = side * half
        box(g, Vector3(x, 0.18, 0), Vector3(1.15, 0.36, 1.3), stone)
        box(g, Vector3(x, 0.46, 0), Vector3(0.9, 0.2, 1.05), brass)
        box(g, Vector3(x, height * 0.5, 0), Vector3(0.6, height, 0.8), stone)
        for flute in [-0.18, 0.0, 0.18]:
            box(g, Vector3(x + flute, height * 0.5 + 0.2, 0.43), Vector3(0.06, height - 1.0, 0.06), brass)
        box(g, Vector3(x + side * 0.42, height * 0.36, 0), Vector3(0.3, height * 0.72, 0.62), stone)
        box(g, Vector3(x + side * 0.42, height * 0.72, 0), Vector3(0.38, 0.14, 0.72), brass)
        ball(g, Vector3(x + side * 0.42, height * 0.72 + 0.22, 0), 0.16, flat(accent, 1.8))
        for step in range(3):
            box(g, Vector3(x - side * step * 0.2, height - 0.5 + step * 0.17, 0), Vector3(0.66, 0.17, 0.9), brass)
    box(g, Vector3(0, height + 0.12, 0), Vector3(width + 0.9, 0.36, 0.9), stone)
    box(g, Vector3(0, height + 0.34, 0), Vector3(width + 1.1, 0.12, 1.0), brass)
    var reach := minf(width * 0.32, 1.5)
    for i in range(9):
        var angle := PI * (i + 0.5) / 9.0
        var length := reach if i % 2 == 0 else reach * 0.7
        var centre := Vector3(cos(angle), sin(angle), 0) * (length * 0.5 + 0.2)
        box(g, centre + Vector3(0, height + 0.4, 0), Vector3(length, 0.11, 0.14), brass, Vector3(0, 0, angle))
    cyl(g, Vector3(0, height + 0.4, 0.05), 0.34, 0.3, brass, -1.0, Vector3(PI * 0.5, 0, 0))
    ball(g, Vector3(0, height + 0.4, 0.24), 0.17, flat(accent, 2.0))
    lamp(g, Vector3(0, height * 0.6, 0.9), accent, 1.1, width + 2.0)
    return g

## Swirling rift surface that fills a gateway.
static func vortex(parent: Node3D, at: Vector3, size: Vector2, inner: Color, outer: Color) -> MeshInstance3D:
    var shader := Shader.new()
    shader.code = """shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix;
uniform vec4 inner : source_color;
uniform vec4 outer : source_color;
void fragment() {
    vec2 p = floor(UV * 40.0) / 40.0 - 0.5;
    float r = length(p) * 2.0;
    float a = atan(p.y, p.x);
    float swirl = step(0.45, fract(a * 1.2732 + r * 2.2 - TIME * 0.7));
    ALBEDO = mix(inner.rgb, outer.rgb, clamp(r, 0.0, 1.0)) + swirl * 0.14;
    ALPHA = 0.9;
}"""
    var material := ShaderMaterial.new()
    material.shader = shader
    material.set_shader_parameter("inner", inner)
    material.set_shader_parameter("outer", outer)
    var shape := QuadMesh.new()
    shape.size = size
    return mesh(parent, shape, at, material)

## Stepped altar and floating shard in front of the Guardian's gate.
static func rift_altar(parent: Node3D, at: Vector3) -> void:
    var g := _group(parent, "RiftAltarArt", at)
    var stone := surface("steel", Color(1.05, 0.95, 1.2), 1.4)
    var brass := surface("brass")
    box(g, Vector3(0, 0.3, 0), Vector3(6.0, 0.6, 3.2), stone)
    box(g, Vector3(0, 0.62, 0), Vector3(6.1, 0.08, 3.3), brass)
    box(g, Vector3(0, 0.86, 0), Vector3(4.2, 0.44, 2.3), stone)
    box(g, Vector3(0, 1.1, 0), Vector3(4.3, 0.08, 2.4), brass)
    for i in range(9):
        box(g, Vector3(-2.4 + i * 0.6, 0.32, 1.62), Vector3(0.12, 0.44, 0.05), brass)
    for x in [-2.5, 2.5]:
        cyl(g, Vector3(x, 1.1, 0.8), 0.14, 0.9, brass)
        ball(g, Vector3(x, 1.72, 0.8), 0.2, flat(Color("#a974ff"), 2.0))
    var shard := flat(Color("#9d6ce0"), 1.1)
    cyl(g, Vector3(0, 2.65, -0.4), 0.55, 1.3, shard, 0.02)
    cyl(g, Vector3(0, 1.65, -0.4), 0.02, 0.7, shard, 0.55)
    lamp(g, Vector3(0, 2.4, 0.4), Color("#a974ff"), 1.2, 6.0)

## Everything in the Sanctum that is not a service desk.
static func sanctum_room(zone: Node3D) -> void:
    var brass := surface("brass")
    var wood := surface("wood")
    picture(zone, "rug_teal", Vector3(0, 0.012, 0.6), Vector2(7.5, 7.5), true)
    for x in [-5.0, 5.0]:
        picture(zone, "rug_red", Vector3(x, 0.014, -2.0), Vector2(4.4, 4.4), true)
    picture(zone, "rug_red", Vector3(0, 0.016, 6.6), Vector2(3.0, 4.4), true)
    picture(zone, "window", Vector3(0, 3.9, -9.47), Vector2(5.6, 4.2), false, true)
    for x in [-2.95, 2.95]:
        box(zone, Vector3(x, 3.9, -9.42), Vector3(0.24, 4.5, 0.2), brass)
    box(zone, Vector3(0, 1.72, -9.42), Vector3(6.2, 0.22, 0.3), brass)
    bookshelf(zone, Vector3(-5.9, 0, -9.25))
    bookshelf(zone, Vector3(5.9, 0, -9.25))
    # Wainscot and pilasters along the back and left walls.
    box(zone, Vector3(0, 0.55, -9.5), Vector3(17.2, 1.1, 0.14), wood)
    box(zone, Vector3(-8.5, 0.55, 0), Vector3(0.14, 1.1, 19.4), wood)
    box(zone, Vector3(0, 1.14, -9.46), Vector3(17.2, 0.1, 0.22), brass)
    box(zone, Vector3(-8.46, 1.14, 0), Vector3(0.22, 0.1, 19.4), brass)
    box(zone, Vector3(8.8, 1.38, 0), Vector3(0.66, 0.16, 20.0), brass)
    for z in [-6.0, -1.0, 4.0]:
        box(zone, Vector3(-8.42, 3.0, z), Vector3(0.24, 3.8, 0.5), brass)
        box(zone, Vector3(-8.3, 3.7, z + 2.5), Vector3(0.14, 0.5, 0.24), flat(Color("#ffcf7a"), 1.8))
        lamp(zone, Vector3(-7.8, 3.6, z + 2.5), Color("#ffc878"), 0.45, 4.5)
    for x in [-7.6, 7.6]:
        planter(zone, Vector3(x, 0, -8.2))
        planter(zone, Vector3(x, 0, 7.8))
    picture(zone, "map", Vector3(-6.0, 3.9, -9.46), Vector2(2.4, 1.8))
    picture(zone, "banner", Vector3(3.9, 3.7, -9.46), Vector2(1.3, 2.6))
    picture(zone, "banner", Vector3(-3.9, 3.7, -9.46), Vector2(1.3, 2.6))
    crate(zone, Vector3(7.4, 0, -3.6), 0.95, 0.2)
    crate(zone, Vector3(7.5, 0, -2.4), 0.7, -0.3)
    barrel(zone, Vector3(7.5, 0, -5.0))

## Dressing for the district room that hosts the Wayfarer (stall at z = -5.8).
static func merchant_room(root: Node3D) -> void:
    var brass := surface("brass")
    picture(root, "rug_red", Vector3(0, 0.02, -3.2), Vector2(7.0, 7.0), true)
    for x in [-5.0, 5.0]:
        lantern_post(root, Vector3(x, 0, -2.6))
        lantern_post(root, Vector3(x, 0, -8.4))
        planter(root, Vector3(x, 0, -5.6))
    crate(root, Vector3(-3.7, 0, -6.2), 1.1, 0.25)
    crate(root, Vector3(-3.6, 1.1, -6.2), 0.7, -0.35)
    crate(root, Vector3(-3.8, 0, -4.9), 0.75, 0.6)
    barrel(root, Vector3(3.7, 0, -6.4))
    barrel(root, Vector3(3.9, 0, -5.3))
    crate(root, Vector3(3.6, 0, -7.6), 0.9, -0.15)
    # Brass studs mark the edge of the sanctuary no hostile will cross.
    for i in range(32):
        var angle := TAU * i / 32.0
        cyl(root, Vector3(cos(angle) * 9.6, 0.04, sin(angle) * 9.6), 0.16, 0.08, brass)
