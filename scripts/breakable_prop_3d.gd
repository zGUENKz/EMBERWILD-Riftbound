extends StaticBody3D
## Breakable environmental container. Drops are resolved locally by the run.

var game: Node
var prop_kind := "urn"
var drop_kind := "currency"
var drop_amount := 0
var health := 1
var hit_flash := 0.0
var body_mesh: MeshInstance3D

func _ready() -> void:
    collision_layer = 2
    collision_mask = 0
    var collision := CollisionShape3D.new()
    if prop_kind == "crate":
        var box := BoxShape3D.new()
        box.size = Vector3(1.05, 1.05, 1.05)
        collision.shape = box
        body_mesh = MeshInstance3D.new()
        var mesh := BoxMesh.new()
        mesh.size = Vector3(1.0, 1.0, 1.0)
        body_mesh.mesh = mesh
        var stage := int(game.run_model.get("stage_index")) if is_instance_valid(game) and game.get("run_model") != null else 0
        body_mesh.material_override = preload("res://scripts/map_theme.gd").material(stage, "hazard" if stage == 2 else "floor_b", Color("#b98a66"), 1.0)
        var band := MeshInstance3D.new()
        var band_mesh := BoxMesh.new()
        band_mesh.size = Vector3(1.06, 0.12, 1.06)
        band.mesh = band_mesh
        band.material_override = _mat(Color("#bd965c"))
        band.position.y = 0.18
        add_child(band)
    else:
        var cylinder := CylinderShape3D.new()
        cylinder.radius = 0.48
        cylinder.height = 1.15
        collision.shape = cylinder
        body_mesh = MeshInstance3D.new()
        var mesh := CylinderMesh.new()
        mesh.top_radius = 0.32
        mesh.bottom_radius = 0.48
        mesh.height = 1.05
        body_mesh.mesh = mesh
        body_mesh.material_override = _mat(Color("#547477"))
        var rim := MeshInstance3D.new()
        var rim_mesh := TorusMesh.new()
        rim_mesh.inner_radius = 0.27
        rim_mesh.outer_radius = 0.34
        rim.mesh = rim_mesh
        rim.material_override = _mat(Color("#bd965c"))
        rim.position.y = 0.5
        add_child(rim)
    body_mesh.position.y = 0.55
    add_child(body_mesh)
    collision.position.y = 0.55
    add_child(collision)
    var base := MeshInstance3D.new()
    var base_mesh := CylinderMesh.new()
    base_mesh.top_radius = 0.52
    base_mesh.bottom_radius = 0.52
    base_mesh.height = 0.08
    base.mesh = base_mesh
    base.material_override = _mat(Color("#bd965c"))
    base.position.y = 0.05
    add_child(base)

func take_hit(amount: int) -> void:
    if health <= 0:
        return
    health -= amount
    if health <= 0:
        if is_instance_valid(game):
            game.call("_on_breakable_destroyed", global_position, drop_kind, drop_amount)
        queue_free()

func _mat(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.72
    return material
