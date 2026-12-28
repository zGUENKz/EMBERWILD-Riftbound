extends RefCounted
class_name EmberRogueliteEdgarLayout

## Converts the campaign graph into an Edgar.Godot graph with explicit passage
## nodes, then maps solved chamber and passage bounds onto the game's XZ plane.

const EDGAR_GENERATOR_PATH := "res://addons/edgar.godot/kernel/edgar_godot_generator.gd"
static var generation_enabled := true
const GRID_UNITS_TO_WORLD := 24.0 / 9.0
const ROOM_TEMPLATE_SQUARE := "emberwild_chamber"
const ROOM_TEMPLATE_OSSUARY := "emberwild_ossuary"
const ROOM_TEMPLATE_CHAPEL := "emberwild_chapel"
const CORRIDOR_TEMPLATE_NAME := "emberwild_passage"

static func generate(room_ids: Array, corridor_links: Array, seed_value: int) -> Dictionary:
    if not generation_enabled or room_ids.is_empty() or corridor_links.is_empty():
        return {}
    if not ResourceLoader.exists(EDGAR_GENERATOR_PATH):
        return {}

    var nodes: Dictionary = {}
    for room_value in room_ids:
        var room_id := str(room_value)
        if room_id.is_empty() or nodes.has(room_id):
            return {}
        nodes[room_id] = {"edgar_layer": 0, "is_corridor_room": false}

    # Edgar solves a spanning tree of the authoritative campaign graph. Extra
    # gameplay shortcuts are preserved and rendered as secondary connectors.
    var layout_links := _build_spanning_tree(room_ids, corridor_links)
    if layout_links.size() != room_ids.size() - 1:
        return {}

    var edges: Array[Dictionary] = []
    var corridor_connections: Dictionary = {}
    var edge_keys: Dictionary = {}
    for link_index in range(layout_links.size()):
        var link_value: Variant = layout_links[link_index]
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

        var passage_id := "__passage_%02d" % link_index
        nodes[passage_id] = {"edgar_layer": 1, "is_corridor_room": true}
        corridor_connections[passage_id] = [from_room, to_room]
        edges.append({"from_node": from_room, "to_node": passage_id})
        edges.append({"from_node": passage_id, "to_node": to_room})

    var generator_script := load(EDGAR_GENERATOR_PATH) as Script
    if generator_script == null:
        return {}
    var room_templates := {
        ROOM_TEMPLATE_SQUARE: _room_template_square(),
        ROOM_TEMPLATE_OSSUARY: _room_template_ossuary(),
        ROOM_TEMPLATE_CHAPEL: _room_template_chapel()
    }
    var corridor_templates := {
        CORRIDOR_TEMPLATE_NAME: _corridor_template()
    }
    var layers := [room_templates, corridor_templates]
    var generator_value: Variant = generator_script.call("cons", nodes, edges, layers, 1, 0, 0)
    if not generator_value is RefCounted:
        return {}
    var generator: RefCounted = generator_value
    var edgar_seed := int(posmod(seed_value, 4294967296))
    var layout_value: Variant = generator.call("generate_layout_with_seed_injection", edgar_seed)
    if not layout_value is Dictionary or layout_value.is_empty():
        return {}
    var layout: Dictionary = layout_value
    var generated_rooms: Variant = layout.get("rooms", [])
    if not generated_rooms is Array or generated_rooms.size() != nodes.size():
        return {}

    var centers: Dictionary = {}
    var sizes: Dictionary = {}
    var corridor_placements: Array[Dictionary] = []
    for room_value in generated_rooms:
        if not room_value is Dictionary:
            return {}
        var room: Dictionary = room_value
        var room_id := str(room.get("room", ""))
        var room_position: Variant = room.get("position", null)
        var outline: Variant = room.get("outline", [])
        if not nodes.has(room_id):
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
        var room_width := (max_x - min_x) * GRID_UNITS_TO_WORLD
        var room_depth := (max_y - min_y) * GRID_UNITS_TO_WORLD
        if room_width <= 0.0 or room_depth <= 0.0:
            return {}
        var world_center := Vector3(
            center_grid.x * GRID_UNITS_TO_WORLD,
            0.0,
            center_grid.y * GRID_UNITS_TO_WORLD
        )
        var world_size := Vector2(room_width, room_depth)

        if corridor_connections.has(room_id):
            corridor_placements.append({
                "id": room_id,
                "from_room": corridor_connections[room_id][0],
                "to_room": corridor_connections[room_id][1],
                "center": world_center,
                "size": world_size
            })
        else:
            if centers.has(room_id):
                return {}
            centers[room_id] = world_center
            sizes[room_id] = world_size

    if centers.size() != room_ids.size() or corridor_placements.size() != layout_links.size():
        push_warning("EDGAR_DIAG placement counts centers=%d/%d corridors=%d/%d generated=%s" % [
            centers.size(), room_ids.size(), corridor_placements.size(), layout_links.size(),
            str(generated_rooms.map(func(item: Dictionary) -> String: return str(item.get("room", "?"))))
        ])
        return {}
    for room_value in room_ids:
        var room_id := str(room_value)
        if not centers.has(room_id) or not sizes.has(room_id):
            return {}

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
                push_warning("EDGAR_DIAG room overlap %s and %s at %s / %s" % [first_id, second_id, str(first_center), str(second_center)])
                return {}

    return {
        "centers": centers,
        "room_sizes": sizes,
        "corridor_placements": corridor_placements,
        "layout_links": layout_links,
        "seed": edgar_seed,
        "backend": str(generator.call("get_backend"))
    }


static func _build_spanning_tree(room_ids: Array, corridor_links: Array) -> Array:
    var adjacency: Dictionary = {}
    for room_value in room_ids:
        adjacency[str(room_value)] = []
    for link_value in corridor_links:
        if not link_value is Array or link_value.size() != 2:
            return []
        var from_room := str(link_value[0])
        var to_room := str(link_value[1])
        if not adjacency.has(from_room) or not adjacency.has(to_room):
            return []
        adjacency[from_room].append(to_room)
        adjacency[to_room].append(from_room)

    var start_room := "entrance" if adjacency.has("entrance") else str(room_ids[0])
    var pending: Array[String] = [start_room]
    var visited: Dictionary = {start_room: true}
    var tree: Array = []
    while not pending.is_empty():
        var current: String = pending.pop_front()
        for neighbor_value in adjacency[current]:
            var neighbor := str(neighbor_value)
            if visited.has(neighbor):
                continue
            visited[neighbor] = true
            pending.append(neighbor)
            tree.append([current, neighbor])
    return tree if visited.size() == room_ids.size() else []


static func _room_template_square() -> Dictionary:
    return {
        "boundary": PackedVector2Array([Vector2(0, 0), Vector2(9, 0), Vector2(9, 9), Vector2(0, 9)]),
        "doors": [
            PackedVector2Array([Vector2(3, 0), Vector2(6, 0)]),
            PackedVector2Array([Vector2(9, 3), Vector2(9, 6)]),
            PackedVector2Array([Vector2(6, 9), Vector2(3, 9)]),
            PackedVector2Array([Vector2(0, 6), Vector2(0, 3)])
        ],
        "transformations": PackedInt32Array([0])
    }


static func _room_template_ossuary() -> Dictionary:
    return {
        "boundary": PackedVector2Array([
            Vector2(2, 0), Vector2(7, 0), Vector2(7, 2), Vector2(9, 2),
            Vector2(9, 7), Vector2(7, 7), Vector2(7, 9), Vector2(2, 9),
            Vector2(2, 7), Vector2(0, 7), Vector2(0, 2), Vector2(2, 2)
        ]),
        "doors": [
            PackedVector2Array([Vector2(3, 0), Vector2(6, 0)]),
            PackedVector2Array([Vector2(9, 3), Vector2(9, 6)]),
            PackedVector2Array([Vector2(6, 9), Vector2(3, 9)]),
            PackedVector2Array([Vector2(0, 6), Vector2(0, 3)])
        ],
        "transformations": PackedInt32Array([0])
    }


static func _room_template_chapel() -> Dictionary:
    return {
        "boundary": PackedVector2Array([
            Vector2(1, 0), Vector2(8, 0), Vector2(8, 1), Vector2(9, 1),
            Vector2(9, 8), Vector2(8, 8), Vector2(8, 9), Vector2(1, 9),
            Vector2(1, 8), Vector2(0, 8), Vector2(0, 1), Vector2(1, 1)
        ]),
        "doors": [
            PackedVector2Array([Vector2(3, 0), Vector2(6, 0)]),
            PackedVector2Array([Vector2(9, 3), Vector2(9, 6)]),
            PackedVector2Array([Vector2(6, 9), Vector2(3, 9)]),
            PackedVector2Array([Vector2(0, 6), Vector2(0, 3)])
        ],
        "transformations": PackedInt32Array([0])
    }


static func _corridor_template() -> Dictionary:
    return {
        "boundary": PackedVector2Array([Vector2(0, 0), Vector2(5, 0), Vector2(5, 3), Vector2(0, 3)]),
        "doors": [
            PackedVector2Array([Vector2(0, 0), Vector2(0, 3)]),
            PackedVector2Array([Vector2(5, 0), Vector2(5, 3)])
        ],
        "transformations": PackedInt32Array([0, 1])
    }
