extends RefCounted
## Pixel-art surface materials and sky colour for each campaign stage.

const SKY := [Color("#5d7f99"), Color("#4a2a30"), Color("#10303a"), Color("#171029")]
const AMBIENT := [Color("#b8c4cc"), Color("#c9ab98"), Color("#8fb8bd"), Color("#9f8fc0")]

static var _textures := {}

static func texture(stage: int, kind: String) -> Texture2D:
    var path := "res://assets/textures/stage%d_%s.png" % [clampi(stage, 0, 3), kind]
    if not _textures.has(path):
        var image: Image = (load(path) as Texture2D).get_image()
        image.generate_mipmaps()
        _textures[path] = ImageTexture.create_from_image(image)
    return _textures[path]

## World-space triplanar mapping keeps one 64px tile = `metres` on every face.
static func material(stage: int, kind: String, tint: Color = Color.WHITE, metres: float = 3.0) -> StandardMaterial3D:
    var result := StandardMaterial3D.new()
    result.albedo_texture = texture(stage, kind)
    result.albedo_color = tint
    result.roughness = 0.85
    result.uv1_triplanar = true
    result.uv1_world_triplanar = true
    result.uv1_scale = Vector3.ONE / metres
    result.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
    return result
