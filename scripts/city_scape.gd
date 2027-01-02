extends Node3D
## City around the route: shop-front walls on every room, street lamps on the
## walkways and towers rising from below. Walls that hide the player, and the
## camera-side walls of the room being visited, turn 90% transparent.

const MapTheme = preload("res://scripts/map_theme.gd")
const TO_CAMERA := Vector3(10.0, 13.0, 10.0) / 19.22
const HEIGHT := 3.2
const THICK := 0.4
const STEP := 2.0
const RUN := 3          # wall steps merged into one mesh
const GHOST_ALPHA := 0.1

var stage := 0
var walls: Array = []   # {mesh, cap, box, room, near}
var floors: Array = []  # {body, half, name}
var rooms: Array = []   # {rect: Rect2, name}
var solid_front: StandardMaterial3D
var solid_cap: StandardMaterial3D
var ghost_front: StandardMaterial3D
var ghost_cap: StandardMaterial3D
var wait := 0.0
var _shared := {}      # one material per look, so decor can be merged

func build(world_root: Node3D, district: int) -> void:
    stage = clampi(district, 0, 3)
    name = "CityScape"
    world_root.add_child(self)
    _collect(world_root)
    solid_front = MapTheme.material(stage, "front", Color.WHITE, HEIGHT)
    solid_cap = MapTheme.material(stage, "wall", Color(1.0, 0.96, 0.9), 2.4)
    ghost_front = _ghost(solid_front)
    ghost_cap = _ghost(solid_cap)
    for room in rooms:
        _streets(room["rect"])
        _wall_room(room)
    _street_lamps()
    _skyline()
    _bake()

func _ghost(source: StandardMaterial3D) -> StandardMaterial3D:
    var material := source.duplicate() as StandardMaterial3D
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    material.albedo_color.a = GHOST_ALPHA
    return material

func _collect(world_root: Node3D) -> void:
    for child in world_root.get_children():
        var label := str(child.name)
        if not child is StaticBody3D or not (label.begins_with("Room floor") or label.begins_with("Room Link Bridge") or label.begins_with("Marble corridor")):
            continue
        for part in child.get_children():
            if part is CollisionShape3D and part.shape is BoxShape3D:
                var half: Vector3 = part.shape.size * 0.5
                floors.append({"inverse": (child as Node3D).transform.affine_inverse(), "half": half, "body": child})
                if label.begins_with("Room floor"):
                    var at: Vector3 = child.position
                    rooms.append({"rect": Rect2(at.x - half.x, at.z - half.z, half.x * 2.0, half.z * 2.0), "floor": child})

## Whether any floor other than `except` lies under this point.
func _walkable(point: Vector3, except: Node = null, margin: float = 0.0) -> bool:
    for piece in floors:
        if piece["body"] == except:
            continue
        var local: Vector3 = (piece["inverse"] as Transform3D) * point
        var half: Vector3 = piece["half"]
        if absf(local.x) <= half.x + margin and absf(local.z) <= half.z + margin:
            return true
    return false

func _wall_room(room: Dictionary) -> void:
    var rect: Rect2 = room["rect"]
    var middle := rect.get_center()
    for side: Vector2 in [Vector2(0, -1), Vector2(-1, 0), Vector2(0, 1), Vector2(1, 0)]:
        var along := Vector2(absf(side.y), absf(side.x))
        var length: float = rect.size.x if along.x > 0.0 else rect.size.y
        var edge: Vector2 = middle + side * (rect.size * 0.5)
        var steps := int(ceil(length / STEP))
        var step := length / steps
        var run_start := -1
        for index in steps + 1:
            var open := index == steps
            if not open:
                var centre: Vector2 = edge + along * (-length * 0.5 + step * (index + 0.5))
                # Leave a doorway wherever a walkway or neighbouring room meets the edge.
                for across in [-0.6, 0.6]:
                    for shift in [-step * 0.5, 0.0, step * 0.5]:
                        var probe: Vector2 = centre + side * float(across) + along * float(shift)
                        open = open or _walkable(Vector3(probe.x, 0, probe.y), room["floor"])
            if not open and run_start < 0:
                run_start = index
            if run_start >= 0 and (open or index - run_start >= RUN):
                var from := -length * 0.5 + step * run_start
                var to := -length * 0.5 + step * index
                var at: Vector2 = edge + along * ((from + to) * 0.5) - side * (THICK * 0.5)
                _wall(Vector3(at.x, 0, at.y), along, to - from, room, side.x + side.y > 0.0)
                run_start = -1 if open else index

func _wall(at: Vector3, along: Vector2, length: float, room: Dictionary, near: bool) -> void:
    var size := Vector3(length, HEIGHT, THICK) if along.x > 0.0 else Vector3(THICK, HEIGHT, length)
    var body := StaticBody3D.new()
    body.name = "City wall"
    body.position = at + Vector3(0, HEIGHT * 0.5, 0)
    add_child(body)
    var mesh := _block(body, Vector3.ZERO, size, solid_front)
    var cap := _block(body, Vector3(0, HEIGHT * 0.5 + 0.09, 0), Vector3(size.x + 0.16, 0.18, size.z + 0.16), solid_cap)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.add_child(collision)
    if not near:
        _furniture(at, along, walls.size())
    walls.append({"mesh": mesh, "cap": cap, "box": AABB(body.position - size * 0.5, size), "room": room["rect"], "near": near, "ghost": false})

func _block(parent: Node3D, at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = size
    mesh.mesh = box
    mesh.material_override = material
    mesh.position = at
    parent.add_child(mesh)
    return mesh

func _flat(colour: Color, glow: bool = false) -> StandardMaterial3D:
    var key := "%s:%s" % [colour, glow]
    if not _shared.has(key):
        var material := StandardMaterial3D.new()
        material.albedo_color = colour
        if glow:
            material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        _shared[key] = material
    return _shared[key]

## Merges all fixed decoration into one mesh per material to keep draw calls low.
func _bake() -> void:
    var groups := {}
    var spent: Array[Node] = []
    for child in get_children():
        if child is StaticBody3D:
            continue # walls change material on their own
        var meshes: Array = [child] if child is MeshInstance3D else child.get_children()
        for part: MeshInstance3D in meshes:
            var place: Transform3D = part.transform if part == child else (child as Node3D).transform * part.transform
            if not groups.has(part.material_override):
                groups[part.material_override] = SurfaceTool.new()
            (groups[part.material_override] as SurfaceTool).append_from(part.mesh, 0, place)
        spent.append(child)
    for node in spent:
        remove_child(node)
        node.free()
    for material in groups:
        var merged := MeshInstance3D.new()
        merged.name = "City decor"
        merged.mesh = (groups[material] as SurfaceTool).commit()
        merged.material_override = material
        add_child(merged)

## A paved crossroad through each room, so the plazas read as city blocks.
func _streets(rect: Rect2) -> void:
    if not _shared.has("paving"):
        _shared["paving"] = MapTheme.material(stage, "floor_b", Color(0.86, 0.86, 0.9), 5.0)
    var paving: StandardMaterial3D = _shared["paving"]
    var kerb := _flat([Color("#8d8574"), Color("#c49a5b"), Color("#6f8f94"), Color("#6c4898")][stage])
    var middle := rect.get_center()
    _block(self, Vector3(middle.x, 0.004, middle.y), Vector3(rect.size.x - 0.5, 0.008, 4.6), paving)
    _block(self, Vector3(middle.x, 0.006, middle.y), Vector3(4.6, 0.008, rect.size.y - 0.5), paving)
    for side in [-1.0, 1.0]:
        for end in [-1.0, 1.0]:
            var along_x: float = (rect.size.x * 0.5 - 2.3) * 0.5 + 1.15
            var along_z: float = (rect.size.y * 0.5 - 2.3) * 0.5 + 1.15
            _block(self, Vector3(middle.x + end * along_x, 0.012, middle.y + side * 2.38), Vector3(rect.size.x * 0.5 - 2.55, 0.012, 0.16), kerb)
            _block(self, Vector3(middle.x + side * 2.38, 0.012, middle.y + end * along_z), Vector3(0.16, 0.012, rect.size.y * 0.5 - 2.55), kerb)

## Planters, benches, crate stacks and lamps hugging the far walls.
func _furniture(at: Vector3, along: Vector2, index: int) -> void:
    var inward := Vector3(along.y, 0, along.x)
    var flow := Vector3(along.x, 0, along.y)
    var base := at + inward * (THICK * 0.5 + 0.35)
    var item := Node3D.new()
    item.position = base
    if along.y > 0.0:
        item.rotation.y = PI * 0.5
    add_child(item)
    var wood := _flat(Color("#7a4e30"))
    var iron := _flat(Color("#2f3038"))
    var stone := _flat(Color("#8a8478"))
    match index % 4:
        0: # planter
            _block(item, Vector3(0, 0.25, 0), Vector3(1.6, 0.5, 0.6), stone)
            var leaf := _flat([Color("#5f9a58"), Color("#b0884a"), Color("#3f9a8a"), Color("#8a58c0")][stage])
            for x in [-0.5, 0.0, 0.5]:
                _block(item, Vector3(x, 0.72, 0), Vector3(0.44, 0.5 + 0.18 * absf(x), 0.44), leaf)
        1: # bench
            _block(item, Vector3(0, 0.45, 0.02), Vector3(1.7, 0.12, 0.55), wood)
            _block(item, Vector3(0, 0.85, -0.22), Vector3(1.7, 0.42, 0.1), wood)
            for x in [-0.72, 0.72]:
                _block(item, Vector3(x, 0.22, 0), Vector3(0.1, 0.44, 0.5), iron)
        2: # lamp
            _block(item, Vector3(0, 1.2, 0), Vector3(0.14, 2.4, 0.14), iron)
            _block(item, Vector3(0, 2.52, 0), Vector3(0.38, 0.32, 0.38), _flat([Color("#ffe6a8"), Color("#ffc86a"), Color("#a8f4e8"), Color("#d890ff")][stage], true))
        _: # stacked goods
            _block(item, Vector3(-0.35, 0.35, 0), Vector3(0.7, 0.7, 0.6), wood)
            _block(item, Vector3(0.4, 0.28, 0.02), Vector3(0.6, 0.56, 0.55), wood)
            _block(item, Vector3(-0.28, 0.94, 0), Vector3(0.5, 0.48, 0.48), wood)
    item.position.y = 0.0

func _street_lamps() -> void:
    var iron := _flat(Color("#2a2c34"))
    var light := _flat([Color("#ffe6a8"), Color("#ffc86a"), Color("#a8f4e8"), Color("#d890ff")][stage], true)
    for piece in floors:
        var body: Node3D = piece["body"]
        var label := str(body.name)
        if label.begins_with("Room floor"):
            continue
        var half: Vector3 = piece["half"]
        var long_x := half.x > half.z
        var reach := half.x if long_x else half.z
        var offset := -reach + 2.0
        while offset < reach - 1.0:
            for side in [-1.0, 1.0]:
                var local := Vector3(offset, 0, side * (half.z - 0.25)) if long_x else Vector3(side * (half.x - 0.25), 0, offset)
                var at: Vector3 = body.transform * local
                at.y = 0.0
                if _walkable(at, body, 0.5):
                    continue
                _block(self, at + Vector3(0, 1.1, 0), Vector3(0.14, 2.2, 0.14), iron)
                _block(self, at + Vector3(0, 2.34, 0), Vector3(0.36, 0.3, 0.36), light)
            offset += 7.0

## Towers on a loose grid below the route. Only those with nothing walkable
## behind them (as the camera sees it) may rise above street level.
func _skyline() -> void:
    var bounds := Rect2(rooms[0]["rect"])
    for room in rooms:
        bounds = bounds.merge(room["rect"])
    bounds = bounds.grow(22.0)
    var random := RandomNumberGenerator.new()
    random.seed = 977 * (stage + 1)
    var front := MapTheme.material(stage, "tower", Color.WHITE, 3.2)
    var roof := MapTheme.material(stage, "wall", Color(0.6, 0.6, 0.66), 2.4)
    var spacing := 11.0
    var columns := int(ceil(bounds.size.x / spacing))
    var lines := int(ceil(bounds.size.y / spacing))
    for column in columns:
        for line in lines:
            var at := Vector3(bounds.position.x + column * spacing + random.randf_range(0.0, 2.0), 0,
                bounds.position.y + line * spacing + random.randf_range(0.0, 2.0))
            var width := random.randf_range(5.0, 7.5)
            var depth := random.randf_range(5.0, 7.5)
            var clear := true
            for dx in [-0.5, 0.0, 0.5]:
                for dz in [-0.5, 0.0, 0.5]:
                    clear = clear and not _walkable(at + Vector3(width * dx, 0, depth * dz), null, 2.0)
            if not clear:
                continue
            var tall := true
            for distance in range(2, 22, 2):
                for sideways in [-5.0, 0.0, 5.0]:
                    var behind: Vector3 = at + Vector3(-distance + sideways, 0, -distance - sideways)
                    tall = tall and not _walkable(behind)
            var top := random.randf_range(2.0, 8.0) if tall else random.randf_range(-7.0, -2.5)
            var bottom := -18.0
            _block(self, Vector3(at.x, (top + bottom) * 0.5, at.z), Vector3(width, top - bottom, depth), front)
            _block(self, Vector3(at.x, top + 0.2, at.z), Vector3(width + 0.4, 0.4, depth + 0.4), roof)
            if random.randf() < 0.5:
                _block(self, Vector3(at.x, top + 1.0, at.z), Vector3(width * 0.4, 1.4, depth * 0.4), roof)

## True when the wall stands between the camera and `point`.
func _hides(box: AABB, point: Vector3) -> bool:
    return box.grow(0.7).intersects_segment(point, point + TO_CAMERA * 14.0) != null

func refresh(at: Vector3) -> void:
    var chest := at + Vector3(0, 0.6, 0)
    var spot := Vector2(at.x, at.z)
    for wall in walls:
        var inside: bool = wall["near"] and (wall["room"] as Rect2).has_point(spot)
        var ghost := inside or _hides(wall["box"], chest)
        if ghost != wall["ghost"]:
            wall["ghost"] = ghost
            (wall["mesh"] as MeshInstance3D).material_override = ghost_front if ghost else solid_front
            (wall["cap"] as MeshInstance3D).material_override = ghost_cap if ghost else solid_cap

func _process(delta: float) -> void:
    wait -= delta
    if wait > 0.0:
        return
    wait = 0.1
    var world := get_parent()
    var game: Node = world.get_parent() if world != null else null
    if game != null and is_instance_valid(game.get("player")):
        refresh((game.get("player") as Node3D).global_position)
