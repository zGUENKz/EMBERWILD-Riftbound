extends RefCounted
class_name EmberRogueliteEdgarLayout

## Converts the current run graph into an Edgar.Godot layout, then maps its
## grid-space room bounds onto the game's XZ plane. The gameplay graph remains
## owned by EmberRogueliteRun; Edgar is responsible only for spatial placement.

const EDGAR_GENERATOR_PATH := "res://addons/edgar.godot/kernel/edgar_godot_generator.gd"
const ROOM_HALF_EXTENT := 12
const WORLD_UNITS_PER_GRID := 1.0
const TEMPLATE_NAME := "emberwild_room_24"

static func generate(room_ids: Array, corridor_links: Array, seed_value: int) -> Dictionary:
    if room_ids.is_empty() or corridor_links.is_empty():
        return {}
    if not ResourceLoader.exists(EDGAR_GENERATOR_PATH):
        return {}

    var nodes: Dictionary = {}
    for room_value in room_ids:
        var room_id := str(room_value)
        if room_id.is_empty() or nodes.has(room_id):
            return {}
        nodes[room_id] = {
            "edgar_layer": 0,
            "is_corridor_room": false
        }

    var edges: Array[Dictionary] = []
    var edge_keys: Dictionary = {}
    for link_value in corridor_links:
        if not link_value is Array or link_value.size() != 2:
            return {}
        var from_room := str(link_value[0])
        var to_room := str(link_value[1])
        if from_room == to_room or not nodes.has(from_room) or not nodes.has(to_room):
            return {}
        var edge_key := from_room + "|" + to_room if from_room < to_room else to_room + "|" + from_room
        if edge_keys.has(edge_key):
            return {}
        edge_keys[edge_key] = true
        edges.append({"from_node": from_room, "to_node": to_room})

    var generator_script := load(EDGAR_GENERATOR_PATH) as Script
    if generator_script == null:
        return {}
    var templates := [{
        TEMPLATE_NAME: _room_template()
    }]
    var generator_value: Variant = generator_script.call("cons", nodes, edges, templates, 0, 0, 0)
    if not generator_value is RefCounted:
        push_warning("EDGAR_DEBUG: cons did not return RefCounted: " + str(generator_value))
        return {}
    var generator: RefCounted = generator_value
    var edgar_seed := int(posmod(seed_value, 4294967296))
    var layout_value: Variant = generator.call("generate_layout_with_seed_injection", edgar_seed)
    if not layout_value is Dictionary or layout_value.is_empty():
        push_warning("EDGAR_DEBUG: generator returned empty layout for seed " + str(edgar_seed))
        return {}
    var layout: Dictionary = layout_value
    var generated_rooms: Variant = layout.get("rooms", [])
    if not generated_rooms is Array or generated_rooms.size() != nodes.size():
        push_warning("EDGAR_DEBUG: room count mismatch " + str(generated_rooms))
        return {}

    var centers: Dictionary = {}
    var sizes: Dictionary = {}
    for room_value in generated_rooms:
        if not room_value is Dictionary:
            return {}
        var room: Dictionary = room_value
        var room_id := str(room.get("room", ""))
        var room_position: Variant = room.get("position", null)
        var outline: Variant = room.get("outline", [])
        if not nodes.has(room_id) or centers.has(room_id):
            return {}
        if not (room_position is Vector2 or room_position is Vector2i):
            return {}
        if not (outline is Array or outline is PackedVector2Array) or outline.size() < 4:
            return {}

        var min_x := INF
        var max_x := -INF
        var min_y := INF
        var max_y := -INF
        for point_value in outline:
            if not (point_value is Vector2 or point_value is Vector2i):
                return {}
            var point := Vector2(point_value)
            min_x = minf(min_x, point.x)
            max_x = maxf(max_x, point.x)
            min_y = minf(min_y, point.y)
            max_y = maxf(max_y, point.y)

        var local_center := Vector2((min_x + max_x) * 0.5, (min_y + max_y) * 0.5)
        var center_grid := Vector2(room_position) + local_center
        var room_width := (max_x - min_x) * WORLD_UNITS_PER_GRID
        var room_depth := (max_y - min_y) * WORLD_UNITS_PER_GRID
        if room_width <= 0.0 or room_depth <= 0.0:
            return {}
        centers[room_id] = Vector3(
            center_grid.x * WORLD_UNITS_PER_GRID,
            0.0,
            center_grid.y * WORLD_UNITS_PER_GRID
        )
        sizes[room_id] = Vector2(room_width, room_depth)

    if centers.size() != nodes.size():
        return {}
    for room_id in nodes:
        if not centers.has(room_id) or not sizes.has(room_id):
            return {}

    # Reject any malformed output that would overlap two room footprints.
    print("EDGAR_DEBUG centers=", centers, " sizes=", sizes)
    var room_keys: Array = centers.keys()
    for first_index in range(room_keys.size()):
        var first_id := str(room_keys[first_index])
        var first_center: Vector3 = centers[first_id]
        var first_size: Vector2 = sizes[first_id]
        for second_index in range(first_index + 1, room_keys.size()):
            var second_id := str(room_keys[second_index])
            var second_center: Vector3 = centers[second_id]
            var second_size: Vector2 = sizes[second_id]
            var overlap_x := absf(first_center.x - second_center.x) < (first_size.x + second_size.x) * 0.5 - 0.01
            var overlap_z := absf(first_center.z - second_center.z) < (first_size.y + second_size.y) * 0.5 - 0.01
            if overlap_x and overlap_z:
                push_warning("EDGAR_DEBUG: overlapping rooms " + first_id + " / " + second_id + " centers=" + str(first_center) + " / " + str(second_center))
                return {}

    return {
        "centers": centers,
        "room_sizes": sizes,
        "seed": edgar_seed,
        "backend": str(generator.call("get_backend"))
    }


static func _room_template() -> Dictionary:
    var extent := ROOM_HALF_EXTENT
    return {
        "boundary": [
            Vector2i(-extent, -extent),
            Vector2i(extent, -extent),
            Vector2i(extent, extent),
            Vector2i(-extent, extent)
        ],
        "doors": [
            [Vector2i(-2, -extent), Vector2i(2, -extent)],
            [Vector2i(extent, -2), Vector2i(extent, 2)],
            [Vector2i(2, extent), Vector2i(-2, extent)],
            [Vector2i(-extent, 2), Vector2i(-extent, -2)]
        ],
        "transformations": [0, 1, 2, 3, 4, 5, 6, 7]
    }
