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
var openings: Array = []   # gaps in the Guardian room's walls
var seals: Array = []      # barrier bodies across them
var warned := 0.0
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
    _kerbs()
    _safe_zone()
    if stage == 0:
        _sky_islands()
    else:
        _skyline()
    _bake()
    _build_seals()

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
                    rooms.append({"rect": Rect2(at.x - half.x, at.z - half.z, half.x * 2.0, half.z * 2.0), "floor": child, "id": label.trim_prefix("Room floor ")})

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
                if open and str(room["id"]) == "guardian":
                    openings.append({"at": Vector3(centre.x, 0, centre.y), "along": along, "length": step})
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
        if child is StaticBody3D or child is Label3D:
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

## Low kerbs with posts along every walkway edge that hangs over open air.
func _kerbs() -> void:
    var stone := _flat([Color("#8d8574"), Color("#a7804a"), Color("#4f7076"), Color("#55447a")][stage])
    var post := _flat(Color("#3a3630"))
    for piece in floors:
        var body: Node3D = piece["body"]
        if str(body.name).begins_with("Room floor"):
            continue
        var half: Vector3 = piece["half"]
        var long_x := half.x > half.z
        var reach := half.x if long_x else half.z
        var wide := half.z if long_x else half.x
        var offset := -reach + 0.5
        var index := 0
        while offset < reach:
            for side in [-1.0, 1.0]:
                var local := Vector3(offset, 0, side * (wide - 0.12)) if long_x else Vector3(side * (wide - 0.12), 0, offset)
                var at: Vector3 = body.transform * local
                at.y = 0.0
                if _walkable(at, body, 0.1):
                    continue
                var kerb := _block(self, at + Vector3(0, 0.07, 0), Vector3(1.02, 0.18, 0.24) if long_x else Vector3(0.24, 0.18, 1.02), stone)
                kerb.rotation.y = body.rotation.y
                if index % 3 == 0:
                    _block(self, at + Vector3(0, 0.45, 0), Vector3(0.16, 0.7, 0.16), post)
            offset += 1.0
            index += 1

## The save room is unmistakable: green ring, corner lights and a sign.
func _safe_zone() -> void:
    for room in rooms:
        if str(room["id"]) != "checkpoint":
            continue
        var middle: Vector2 = (room["rect"] as Rect2).get_center()
        var centre := Vector3(middle.x, 0, middle.y)
        var green := _flat(Color("#5cf2a0"), true)
        for index in 40:
            var angle := TAU * index / 40.0
            var dash := _block(self, centre + Vector3(cos(angle) * 6.0, 0.03, sin(angle) * 6.0), Vector3(0.28, 0.05, 0.7), green)
            dash.rotation.y = -angle
        for side in [-1.0, 1.0]:
            for end in [-1.0, 1.0]:
                _block(self, centre + Vector3(side * 5.5, 0.9, end * 5.5), Vector3(0.14, 1.8, 0.14), _flat(Color("#2f3038")))
                _block(self, centre + Vector3(side * 5.5, 2.0, end * 5.5), Vector3(0.42, 0.42, 0.42), green)
        var sign_label := Label3D.new()
        sign_label.name = "SafeSign"
        sign_label.text = "SAFE ZONE"
        sign_label.font_size = 64
        sign_label.outline_size = 16
        sign_label.pixel_size = 0.01
        sign_label.modulate = Color("#8dffc0")
        sign_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        sign_label.position = centre + Vector3(0, 3.4, 0)
        add_child(sign_label)

## Cloudreach floats: rock under every room, little islands of houses around
## the route, cloud banks between them and moored balloons.
func _sky_islands() -> void:
    var rock := _flat(Color("#8a6a58"))
    var deep := _flat(Color("#6a5060"))
    var grass := _flat(Color("#7fae6a"))
    var cloud := _flat(Color("#f4f8ff"), true)
    var cloud_shade := _flat(Color("#d4e4f8"), true)
    var walls_tint := [_flat(Color("#e8d8b8")), _flat(Color("#c8786a")), _flat(Color("#8fb0c8"))]
    var roof := [_flat(Color("#a8452f")), _flat(Color("#3f5f8a")), _flat(Color("#b07a30"))]
    var window := _flat(Color("#ffe2a0"), true)
    var bounds := Rect2(rooms[0]["rect"])
    for room in rooms:
        bounds = bounds.merge(room["rect"])
        var rect: Rect2 = room["rect"]
        var at := Vector3(rect.get_center().x, -0.75, rect.get_center().y)
        var radius := minf(rect.size.x, rect.size.y) * 0.5
        _rock(at, radius * 0.98, radius * 0.6, 4.0, rock)
        _rock(at + Vector3(0, -4.0, 0), radius * 0.6, 0.5, 6.0, deep)
    bounds = bounds.grow(22.0)
    var random := RandomNumberGenerator.new()
    random.seed = 977
    var spacing := 10.0
    for column in int(ceil(bounds.size.x / spacing)):
        for line in int(ceil(bounds.size.y / spacing)):
            var at := Vector3(bounds.position.x + column * spacing + random.randf_range(0.0, 3.0), 0,
                bounds.position.y + line * spacing + random.randf_range(0.0, 3.0))
            var radius := random.randf_range(2.4, 3.8)
            var clear := true
            for dx in [-1.0, 0.0, 1.0]:
                for dz in [-1.0, 0.0, 1.0]:
                    clear = clear and not _walkable(at + Vector3(radius * dx, 0, radius * dz), null, 1.0)
            if not clear:
                continue
            var behind_clear := true
            for distance in range(2, 22, 2):
                for sideways in [-4.0, 0.0, 4.0]:
                    behind_clear = behind_clear and not _walkable(at + Vector3(-distance + sideways, 0, -distance - sideways))
            at.y = random.randf_range(-2.0, 1.5) if behind_clear else random.randf_range(-9.0, -6.0)
            if random.randf() < 0.35:
                _cloud(at + Vector3(0, -3.0 if behind_clear else 0.0, 0), random, cloud, cloud_shade)
                continue
            _block(self, at, Vector3(radius * 1.7, 0.35, radius * 1.7), grass)
            _rock(at + Vector3(0, -0.2, 0), radius * 1.15, radius * 0.5, 2.4, rock)
            _rock(at + Vector3(0, -2.6, 0), radius * 0.5, 0.2, 3.2, deep)
            var pick := random.randi_range(0, 2)
            for house in random.randi_range(1, 3):
                var size := Vector3(random.randf_range(1.6, 2.4), random.randf_range(1.4, 3.0), random.randf_range(1.6, 2.4))
                var spot := at + Vector3((house - 1) * 1.9, 0.17 + size.y * 0.5, random.randf_range(-1.4, 1.4))
                _block(self, spot, size, walls_tint[(pick + house) % 3])
                var top := MeshInstance3D.new()
                var prism := PrismMesh.new()
                prism.size = Vector3(size.x + 0.4, 1.0, size.z + 0.4)
                top.mesh = prism
                top.material_override = roof[(pick + house) % 3]
                top.position = spot + Vector3(0, size.y * 0.5 + 0.5, 0)
                add_child(top)
                _block(self, spot + Vector3(0, 0, size.z * 0.5 + 0.02), Vector3(0.5, 0.6, 0.04), window)
                _block(self, spot + Vector3(size.x * 0.5 + 0.02, 0, 0), Vector3(0.04, 0.6, 0.5), window)
            if behind_clear and random.randf() < 0.3:
                var lift := at + Vector3(0, random.randf_range(6.0, 8.0), 0)
                _block(self, (at + lift) * 0.5, Vector3(0.05, lift.y - at.y, 0.05), deep)
                var balloon := MeshInstance3D.new()
                var ball := SphereMesh.new()
                ball.radius = 1.3
                ball.height = 3.0
                ball.radial_segments = 10
                ball.rings = 6
                balloon.mesh = ball
                balloon.material_override = roof[pick]
                balloon.position = lift
                add_child(balloon)

func _rock(at: Vector3, top: float, bottom: float, depth: float, material: Material) -> void:
    var mesh := MeshInstance3D.new()
    var cone := CylinderMesh.new()
    cone.top_radius = top
    cone.bottom_radius = bottom
    cone.height = depth
    cone.radial_segments = 7
    cone.rings = 1
    mesh.mesh = cone
    mesh.material_override = material
    mesh.position = at - Vector3(0, depth * 0.5, 0)
    add_child(mesh)

func _cloud(at: Vector3, random: RandomNumberGenerator, light: Material, shade: Material) -> void:
    for index in 5:
        var puff := MeshInstance3D.new()
        var ball := SphereMesh.new()
        ball.radius = random.randf_range(1.3, 2.4)
        ball.height = ball.radius
        ball.radial_segments = 10
        ball.rings = 5
        puff.mesh = ball
        puff.material_override = light if index % 2 == 0 else shade
        puff.position = at + Vector3((index - 2) * 1.7, random.randf_range(-0.3, 0.5), random.randf_range(-1.2, 1.2))
        add_child(puff)

## Closes the Guardian's doorways, unless doing so would strand another room.
func _build_seals() -> void:
    var glow := _flat(Color(0.75, 0.3, 1.0, 0.45), true)
    glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    var boxes: Array = []
    for gap in openings:
        var along: Vector2 = gap["along"]
        var length: float = gap["length"]
        var size := Vector3(length, 2.4, 0.3) if along.x > 0.0 else Vector3(0.3, 2.4, length)
        boxes.append(AABB(gap["at"] + Vector3(0, 1.2, 0) - size * 0.5, size))
    if boxes.is_empty() or not unreachable(boxes, "guardian").is_empty():
        return
    for box: AABB in boxes:
        var body := StaticBody3D.new()
        body.name = "Guardian seal"
        body.position = box.get_center()
        add_child(body)
        _block(body, Vector3.ZERO, box.size, glow)
        var collision := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = box.size
        collision.shape = shape
        body.add_child(collision)
        seals.append(body)

## Rooms that cannot be walked to from the entrance with these extra blockers.
func unreachable(blockers: Array, skip: String = "") -> Array:
    var cell := 1.5
    var solid: Array = blockers.duplicate()
    for wall in walls:
        solid.append(wall["box"])
    var blocked := {}
    for box: AABB in solid:
        var grown := box.grow(0.35)
        for x in range(ceili(grown.position.x / cell), floori(grown.end.x / cell) + 1):
            for z in range(ceili(grown.position.z / cell), floori(grown.end.z / cell) + 1):
                blocked[Vector2i(x, z)] = true
    var waiting := {}
    for room in rooms:
        if str(room["id"]) != skip:
            waiting[str(room["id"])] = room["rect"]
    var start: Vector2 = (waiting.get("entrance", rooms[0]["rect"]) as Rect2).get_center()
    var queue: Array[Vector2i] = [Vector2i(roundi(start.x / cell), roundi(start.y / cell))]
    var seen := {queue[0]: true}
    var head := 0
    while head < queue.size() and not waiting.is_empty():
        var here := queue[head]
        head += 1
        var flat := Vector2(here) * cell
        for id in waiting.keys():
            if (waiting[id] as Rect2).grow(-2.0).has_point(flat):
                waiting.erase(id)
        for step: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
            var next := here + step
            if seen.has(next) or blocked.has(next):
                continue
            seen[next] = true
            if _walkable(Vector3(next.x * cell, 0, next.y * cell)):
                queue.append(next)
    return waiting.keys()

func set_sealed(sealed: bool) -> void:
    for body: StaticBody3D in seals:
        body.visible = sealed
        (body.get_child(1) as CollisionShape3D).set_deferred("disabled", not sealed)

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
                    clear = clear and not _walkable(at + Vector3(width * dx, 0, depth * dz), null, 1.0)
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
        var at: Vector3 = (game.get("player") as Node3D).global_position
        refresh(at)
        var sealed: bool = game.call("guardian_sealed")
        set_sealed(sealed)
        warned -= 0.1
        if sealed and warned <= 0.0:
            for body: StaticBody3D in seals:
                if Vector2(at.x - body.position.x, at.z - body.position.z).length() < 2.5:
                    warned = 4.0
                    game.call("_show_notice", "GUARDIAN SEALED — CLEAR %d MORE AREAS" % (game.call("areas_left") as Array).size())
                    break
