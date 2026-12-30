extends MeshInstance3D
## Ground warning that matches an elite attack's real hit area. The inner fill
## grows with the wind-up so the player can read when it lands.

var fill: MeshInstance3D
var duration := 0.6
var elapsed := 0.0

static func build(pattern: String, boss: bool) -> Mesh:
    var points := PackedVector3Array()
    match pattern:
        "elite_slam":
            _fan(points, 5.0 if boss else 3.8, PI)
        "elite_sweep":
            _fan(points, 5.0 if boss else 4.0, acos(0.35))
        "elite_charge":
            var length := 10.0 if boss else 7.0
            var half := 1.9 if boss else 1.5
            points.append_array([Vector3(-half, 0, 0), Vector3(half, 0, 0), Vector3(half, 0, length),
                Vector3(-half, 0, 0), Vector3(half, 0, length), Vector3(-half, 0, length)])
        _:
            return null
    var arrays: Array = []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = points
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    return mesh

## Fan centred on +Z spanning +/- half_angle.
static func _fan(points: PackedVector3Array, radius: float, half_angle: float) -> void:
    var steps := 36
    for i in steps:
        var a := -half_angle + 2.0 * half_angle * i / steps
        var b := -half_angle + 2.0 * half_angle * (i + 1) / steps
        points.append(Vector3.ZERO)
        points.append(Vector3(sin(a), 0, cos(a)) * radius)
        points.append(Vector3(sin(b), 0, cos(b)) * radius)

static func tint(alpha: float) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(1.0, 0.27, 0.16, alpha)
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.cull_mode = BaseMaterial3D.CULL_DISABLED
    return material

func setup(shape: Mesh, seconds: float) -> void:
    name = "AttackZone"
    top_level = true
    mesh = shape
    duration = maxf(0.01, seconds)
    material_override = tint(0.2)
    fill = MeshInstance3D.new()
    fill.mesh = shape
    fill.material_override = tint(0.35)
    fill.position.y = 0.01
    add_child(fill)

func _process(delta: float) -> void:
    elapsed += delta
    var t := clampf(elapsed / duration, 0.05, 1.0)
    fill.scale = Vector3(t, 1.0, t)
