extends Node3D
const SetDressing = preload("res://scripts/set_dressing.gd")
## First authored Cloudreach interior zone. Kept independent from the district
## overworld so it can be loaded/unloaded without replacing the player or HUD.

func _ready() -> void:
    name = "RiftSanctumCentralRefuge"
    _build_architecture()
    _build_set_pieces()
    _build_archive_keeper()

func _mat(color: Color, metallic: float = 0.0) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.metallic = metallic
    material.roughness = 0.72
    return material

func _block(parent: Node3D, node_name: String, at: Vector3, size: Vector3, color: Color, metallic: float = 0.0) -> MeshInstance3D:
    var mesh_node := MeshInstance3D.new()
    mesh_node.name = node_name
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_node.mesh = mesh
    mesh_node.position = at
    mesh_node.material_override = _mat(color, metallic)
    parent.add_child(mesh_node)
    # Every architectural block has a matching physics body so the player
    # cannot fall through the floor or walk through the sanctum walls.
    var body := StaticBody3D.new()
    body.name = node_name + "_Collision"
    body.position = at
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.add_child(collision)
    parent.add_child(body)
    return mesh_node

func _build_architecture() -> void:
    _block(self, "ZoneFloor", Vector3(0, -0.35, 0), Vector3(18, 0.7, 20), Color("#b9ad96"))
    _block(self, "BackWall", Vector3(0, 3.2, -9.8), Vector3(18, 6.4, 0.5), Color("#33434a"))
    _block(self, "LeftWall", Vector3(-8.8, 3.2, 0), Vector3(0.5, 6.4, 20), Color("#45545a"))
    _block(self, "RightWall", Vector3(8.8, 3.2, 0), Vector3(0.5, 6.4, 20), Color("#45545a"))
    _block(self, "CeilingRib", Vector3(0, 6.0, -1.5), Vector3(17, 0.35, 0.55), Color("#b18a50"), 0.65)
    for x in [-6.0, 6.0]:
        _block(self, "BrassColumn", Vector3(x, 2.8, -6.8), Vector3(0.65, 5.6, 0.65), Color("#a7804a"), 0.72)
    _block(self, "SanctumServiceDesk", Vector3(0, 0.75, -5.4), Vector3(4.2, 1.5, 1.2), Color("#4c3830"))
    _block(self, "DeskBrassEdge", Vector3(0, 1.52, -5.4), Vector3(4.25, 0.12, 1.24), Color("#c49a5b"), 0.78)
    # A separate Chronicle desk gives the player a dedicated manual-save
    # station, away from the Skill Sanctum and Armory service points.
    _block(self, "ChronicleDesk", Vector3(-5.0, 0.72, -2.8), Vector3(2.9, 1.44, 1.25), Color("#49362e"))
    _block(self, "ChronicleDeskBrassTop", Vector3(-5.0, 1.48, -2.8), Vector3(3.02, 0.12, 1.34), Color("#c49a5b"), 0.82)
    _block(self, "ChronicleLedger", Vector3(-5.0, 1.67, -2.72), Vector3(0.9, 0.12, 0.78), Color("#d7c49a"), 0.08)
    _block(self, "ChronicleLedgerSpine", Vector3(-5.0, 1.76, -2.72), Vector3(0.1, 0.08, 0.8), Color("#8c4d38"), 0.18)
    var chronicle_light := OmniLight3D.new()
    chronicle_light.name = "ChronicleDeskLight"
    chronicle_light.position = Vector3(-5.0, 2.35, -2.8)
    chronicle_light.light_color = Color("#d8b77d")
    chronicle_light.light_energy = 0.72
    chronicle_light.omni_range = 4.5
    add_child(chronicle_light)
    var chronicle_sign := Label3D.new()
    chronicle_sign.name = "ChronicleDeskSign"
    chronicle_sign.text = "RIFTBOUND CHRONICLE  /  SAVE"
    chronicle_sign.font_size = 20
    chronicle_sign.pixel_size = 0.006
    chronicle_sign.position = Vector3(-5.0, 2.55, -3.45)
    chronicle_sign.modulate = Color("#f4d69c")
    add_child(chronicle_sign)
    # A separate armory station makes weapon upgrades a physical Hub service,
    # distinct from the Keeper's Sigil / Vigor mastery altar.
    _block(self, "HubArmoryBench", Vector3(5.0, 0.72, -2.8), Vector3(3.7, 1.44, 1.35), Color("#3b302d"), 0.48)
    _block(self, "HubArmoryBrassTop", Vector3(5.0, 1.48, -2.8), Vector3(3.82, 0.12, 1.42), Color("#c49a5b"), 0.82)
    _block(self, "HubArmoryBackRack", Vector3(5.0, 2.65, -4.15), Vector3(3.55, 2.35, 0.22), Color("#263b43"), 0.55)
    for index in range(3):
        var rack_weapon := MeshInstance3D.new()
        rack_weapon.name = "ArmoryDisplayWeapon_%d" % index
        var weapon_mesh := BoxMesh.new()
        weapon_mesh.size = Vector3(1.15, 0.13, 0.16)
        rack_weapon.mesh = weapon_mesh
        rack_weapon.position = Vector3(3.85 + float(index) * 1.15, 2.55 + float(index % 2) * 0.55, -3.98)
        rack_weapon.material_override = _mat(Color("#c49a5b"), 0.72)
        add_child(rack_weapon)
    var armory_sign := Label3D.new()
    armory_sign.name = "HubArmorySign"
    armory_sign.text = "MERIDIAN WORKS  /  ARMORY"
    armory_sign.font_size = 28
    armory_sign.pixel_size = 0.006
    armory_sign.position = Vector3(5.0, 4.15, -4.0)
    armory_sign.modulate = Color("#f4d69c")
    add_child(armory_sign)
    _block(self, "SanctumWindowFrame", Vector3(0, 3.1, -9.48), Vector3(5.0, 3.4, 0.16), Color("#c49a5b"), 0.7)
    _block(self, "SanctumWindowGlass", Vector3(0, 3.1, -9.36), Vector3(4.55, 2.95, 0.08), Color("#315f70"), 0.25)
    _block(self, "ExitPortalFrame", Vector3(0, 2.2, 8.9), Vector3(3.2, 4.4, 0.4), Color("#bd965c"), 0.65)
    _block(self, "ExitPortalLight", Vector3(0, 2.2, 8.65), Vector3(2.35, 3.45, 0.08), Color("#9465c4"), 0.15)
    var light := OmniLight3D.new()
    light.name = "SanctumWarmLight"
    light.position = Vector3(0, 4.8, -2.0)
    light.light_color = Color("#e5c58c")
    light.light_energy = 1.15
    light.omni_range = 15.0
    add_child(light)

## The blocks above stay as collision; these pieces are what the player sees.
func _build_set_pieces() -> void:
    for node in get_children():
        var part := str(node.name)
        if node is MeshInstance3D and part not in ["ZoneFloor", "BackWall", "LeftWall", "RightWall", "BrassColumn"]:
            node.visible = false
        elif node is Label3D:
            node.visible = false
    # The near wall is cut low so it never hides the room from the camera.
    var near_wall := get_node("RightWall") as MeshInstance3D
    near_wall.scale.y = 0.2
    near_wall.position.y = 0.64
    SetDressing.sanctum_room(self)
    SetDressing.keeper_desk(self, Vector3(0, 0, -5.4))
    SetDressing.chronicle_desk(self, Vector3(-5.0, 0, -2.8))
    SetDressing.armory_bench(self, Vector3(5.0, 0, -2.8))
    SetDressing.archway(self, Vector3(0, 0, 9.0), 3.0, 3.4, Color("#a974ff"))
    SetDressing.vortex(self, Vector3(0, 1.7, 9.0), Vector2(2.4, 3.1), Color("#f0d8ff"), Color("#3a1f66"))

func _build_archive_keeper() -> void:
    var keeper := Node3D.new()
    keeper.name = "SanctumKeeper"
    keeper.position = Vector3(0, 0, -3.8)
    add_child(keeper)
    var keeper_sprite: Sprite3D = preload("res://scripts/sprite_actor.gd").new()
    keeper_sprite.setup("merchant")
    keeper.add_child(keeper_sprite)
