extends Node3D
class_name LdtkLayoutLoader
## Loads the versioned layout manifest emitted by tools/ldtk/convert_export.py.
## LDtk coordinates are converted from pixels to metres (16 px = 1 m) and
## centred around the world origin so layouts can be composed in a 3D district.

const PIXELS_PER_METRE := 16.0
const FORMAT_ID := "emberwild.ldtk-layout.v1"

var level_identifier := ""
var entity_markers: Array[Marker3D] = []

func load_layout(path: String) -> bool:
    var file := FileAccess.open(path, FileAccess.READ)
    if file == null:
        push_error("LDtk layout could not be opened: " + path)
        return false
    var parsed: Variant = JSON.parse_string(file.get_as_text())
    file.close()
    if not parsed is Dictionary or str(parsed.get("format", "")) != FORMAT_ID:
        push_error("Unsupported LDtk layout manifest: " + path)
        return false

    _clear_layout()
    level_identifier = str(parsed.get("identifier", "UnnamedLevel"))
    var width := float(parsed.get("pixel_width", 0))
    var height := float(parsed.get("pixel_height", 0))
    for layer_data in parsed.get("layers", []):
        if not layer_data is Dictionary:
            continue
        var layer_root := Node3D.new()
        layer_root.name = str(layer_data.get("name", "Layer"))
        add_child(layer_root)
        var cell_size := maxf(1.0, float(layer_data.get("grid_size", 16)))
        var layer_name := str(layer_data.get("name", ""))
        for tile_data in layer_data.get("tiles", []):
            if not tile_data is Dictionary:
                continue
            var tile_position := Vector3(
                (float(tile_data.get("x", 0)) + cell_size * 0.5 - width * 0.5) / PIXELS_PER_METRE,
                0.0,
                (float(tile_data.get("y", 0)) + cell_size * 0.5 - height * 0.5) / PIXELS_PER_METRE
            )
            var tile_parent: Node3D = layer_root
            var is_collision := layer_name.to_lower() == "collision"
            if is_collision:
                var blocker := StaticBody3D.new()
                blocker.name = "CollisionCell_%d_%d" % [int(tile_data.get("x", 0)), int(tile_data.get("y", 0))]
                blocker.position = tile_position
                var blocker_shape := CollisionShape3D.new()
                var box_shape := BoxShape3D.new()
                box_shape.size = Vector3(cell_size / PIXELS_PER_METRE, 1.5, cell_size / PIXELS_PER_METRE)
                blocker_shape.shape = box_shape
                blocker_shape.position.y = 0.75
                blocker.add_child(blocker_shape)
                layer_root.add_child(blocker)
                tile_parent = blocker
            var tile := MeshInstance3D.new()
            var plane := PlaneMesh.new()
            plane.size = Vector2(cell_size, cell_size) / PIXELS_PER_METRE
            tile.mesh = plane
            tile.position = Vector3.ZERO if is_collision else tile_position
            tile.material_override = _layer_material(layer_name)
            tile_parent.add_child(tile)
        for entity_data in layer_data.get("entities", []):
            if not entity_data is Dictionary:
                continue
            var marker := Marker3D.new()
            marker.name = str(entity_data.get("id", "Entity"))
            marker.position = Vector3(
                (float(entity_data.get("x", 0)) - width * 0.5) / PIXELS_PER_METRE,
                0.0,
                (float(entity_data.get("y", 0)) - height * 0.5) / PIXELS_PER_METRE
            )
            marker.set_meta("ldtk_fields", entity_data.get("fields", {}))
            marker.set_meta("ldtk_size_px", Vector2(
                float(entity_data.get("width", 0)),
                float(entity_data.get("height", 0))
            ))
            layer_root.add_child(marker)
            entity_markers.append(marker)
    return true

func _clear_layout() -> void:
    entity_markers.clear()
    for child in get_children():
        remove_child(child)
        child.free()

func _layer_material(layer_name: String) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.roughness = 1.0
    match layer_name.to_lower():
        "ground":
            material.albedo_color = Color("#526b60")
        "walkable":
            material.albedo_color = Color("#9b8d70")
        "collision":
            material.albedo_color = Color(0.7, 0.2, 0.16, 0.65)
            material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        _:
            material.albedo_color = Color("#6e8790")
    return material
