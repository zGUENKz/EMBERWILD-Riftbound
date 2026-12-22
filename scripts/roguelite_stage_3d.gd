extends "res://scripts/visual_slice_3d.gd"
## First playable stage-based Cloudreach slice. Uses the established 3D combat
## foundation, but replaces the open field with connected rooms and a run loop.

const RunModel = preload("res://scripts/roguelite_run.gd")
const PROFILE_PATH := "user://emberwild_roguelite.json"
const ROOM_CENTERS := {
    "entrance": Vector3(0, 0, 0),
    "combat_01": Vector3(0, 0, -24),
    "junction": Vector3(0, 0, -48),
    "west_gallery": Vector3(-24, 0, -72),
    "east_foundry": Vector3(24, 0, -72),
    "elite": Vector3(0, 0, -96),
    "checkpoint": Vector3(0, 0, -120),
    "guardian": Vector3(0, 0, -144)
}
const ROOM_TINTS := {
    "entrance": Color("#c9bda5"),
    "combat_01": Color("#b9ad96"),
    "junction": Color("#c2b79f"),
    "west_gallery": Color("#c9b68d"),
    "east_foundry": Color("#647c7a"),
    "elite": Color("#8d8171"),
    "checkpoint": Color("#d0bd92"),
    "guardian": Color("#76618e")
}

var run_model: RefCounted
var active_room_id := "entrance"
var room_cleared: Dictionary = {}
var room_gate_areas: Array[Area3D] = []
var gate_lock := 0.0
var run_hud: Label
var shop_brass_button: Button
var shop_tonic_button: Button
var checkpoint_button: Button
var vitality_button: Button
var edge_button: Button
var room_notice: Label
var death_handled := false
var victory := false
var profile_saved := false

func _ready() -> void:
    run_model = RunModel.new()
    var profile := _read_profile()
    if profile.is_empty():
        run_model.call("begin_run")
    else:
        run_model.call("load_checkpoint_data", profile)
    active_room_id = str(run_model.get("current_room_id"))
    super._ready()
    _build_room_gates()
    _enter_room(active_room_id, true)
    _build_roguelite_ui()
    _refresh_run_ui()

func _build_world() -> void:
    world_root = Node3D.new()
    world_root.name = "CloudreachStageWorld"
    add_child(world_root)

    # Eight arena platforms and connecting marble corridors form a readable
    # stage route. Architecture remains world-space and never follows the camera.
    for room_id in ROOM_CENTERS:
        var center: Vector3 = ROOM_CENTERS[room_id]
        var tint: Color = ROOM_TINTS[room_id]
        _box("Room floor " + room_id, center + Vector3(0, -0.36, 0), Vector3(19, 0.72, 19), tint, true)
        _box("Room brass border " + room_id, center + Vector3(0, 0.035, 0), Vector3(19.3, 0.07, 19.3), Color("#a7804a"), false)
        for x in [-8.0, 8.0]:
            for z in [-8.0, 8.0]:
                _box("Art Deco corner pier", center + Vector3(x, 1.65, z), Vector3(0.72, 3.3, 0.72), Color("#796e5d"), true)
                _box("Pier brass cap", center + Vector3(x, 3.36, z), Vector3(1.05, 0.18, 1.05), Color("#bd965c"), false)
        _room_landmark(room_id, center)

    var links := [
        ["entrance", "combat_01"], ["combat_01", "junction"],
        ["junction", "west_gallery"], ["junction", "east_foundry"],
        ["west_gallery", "elite"], ["east_foundry", "elite"],
        ["elite", "checkpoint"], ["checkpoint", "guardian"]
    ]
    for link in links:
        var from_center: Vector3 = ROOM_CENTERS[link[0]]
        var to_center: Vector3 = ROOM_CENTERS[link[1]]
        var offset := to_center - from_center
        var length := Vector2(offset.x, offset.z).length()
        var midpoint := (from_center + to_center) * 0.5
        var corridor := StaticBody3D.new()
        corridor.name = "Marble corridor %s to %s" % [link[0], link[1]]
        corridor.position = midpoint + Vector3(0, -0.36, 0)
        corridor.rotation.y = atan2(offset.x, offset.z)
        world_root.add_child(corridor)
        var mesh_node := MeshInstance3D.new()
        var mesh := BoxMesh.new()
        mesh.size = Vector3(5.5, 0.72, length + 1.0)
        mesh_node.mesh = mesh
        mesh_node.material_override = _material(Color("#a99e89"), 0.72)
        corridor.add_child(mesh_node)
        var collision := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = mesh.size
        collision.shape = shape
        corridor.add_child(collision)
        _box("Corridor brass inlay", midpoint + Vector3(0, 0.035, 0), Vector3(0.18, 0.06, length), Color("#c49a5b"), false)

    # Large architectural arch and a visible Rift aperture at the far end.
    _box("Cloudreach monumental arch left", Vector3(-3.0, 2.6, -139.0), Vector3(0.85, 5.2, 1.0), Color("#756a5b"), true)
    _box("Cloudreach monumental arch right", Vector3(3.0, 2.6, -139.0), Vector3(0.85, 5.2, 1.0), Color("#756a5b"), true)
    _box("Cloudreach monumental arch crown", Vector3(0, 5.2, -139.0), Vector3(6.8, 0.8, 1.0), Color("#bd965c"), true)
    _box("Rift portal", Vector3(0, 2.4, -139.55), Vector3(3.8, 4.2, 0.08), Color("#9465c4"), false)
    var rift_light := OmniLight3D.new()
    rift_light.position = Vector3(0, 2.0, -139.0)
    rift_light.light_color = Color("#9465c4")
    rift_light.light_energy = 1.6
    rift_light.omni_range = 7.0
    world_root.add_child(rift_light)

func _room_landmark(room_id: String, center: Vector3) -> void:
    var tint: Color = ROOM_TINTS[room_id]
    if room_id == "west_gallery":
        _box("Gallery stained glass", center + Vector3(0, 2.2, -8.7), Vector3(5.0, 4.0, 0.25), Color("#c9a76b"), false)
        _box("Gallery display plinth", center + Vector3(0, 0.8, 0), Vector3(3.2, 1.6, 2.4), Color("#8f7958"), true)
    elif room_id == "east_foundry":
        _box("Foundry pressure tank", center + Vector3(0, 2.1, -5.8), Vector3(3.8, 4.2, 3.8), Color("#345b5d"), true)
        _box("Foundry copper pipe", center + Vector3(-6.5, 2.8, 0), Vector3(0.5, 0.5, 12), Color("#b47b47"), false)
    elif room_id == "checkpoint":
        _box("Checkpoint sanctuary plinth", center + Vector3(0, 0.65, 0), Vector3(4.0, 1.3, 4.0), Color("#b18b55"), true)
        _box("Checkpoint beacon", center + Vector3(0, 3.2, 0), Vector3(0.65, 5.2, 0.65), Color("#e6d0a2"), false)
    elif room_id == "guardian":
        _box("Guardian altar", center + Vector3(0, 0.55, -5.5), Vector3(6.0, 1.1, 3.2), Color("#57435f"), true)
        _box("Rift crystal", center + Vector3(0, 2.0, -6.0), Vector3(1.4, 3.0, 1.4), Color("#9567c8"), false)
    elif room_id == "elite":
        _box("Elite arena dais", center + Vector3(0, 0.4, 0), Vector3(5.0, 0.8, 5.0), Color("#88745e"), true)
    else:
        _box("District monument", center + Vector3(0, 1.7, -6.0), Vector3(2.0, 3.4, 0.7), tint.darkened(0.25), true)

func _build_enemies() -> void:
    # Rooms spawn encounters only when entered; the entrance is a safe staging area.

func _build_room_gates() -> void:
    for room in run_model.get("rooms"):
        var from_id := str(room.get("id", ""))
        for to_id_variant in room.get("links", []):
            var to_id := str(to_id_variant)
            if not ROOM_CENTERS.has(from_id) or not ROOM_CENTERS.has(to_id):
                continue
            var from_center: Vector3 = ROOM_CENTERS[from_id]
            var to_center: Vector3 = ROOM_CENTERS[to_id]
            var direction := (to_center - from_center).normalized()
            var gate := Area3D.new()
            gate.name = "Gate_%s_to_%s" % [from_id, to_id]
            gate.position = from_center.lerp(to_center, 0.5) + direction * 1.4 + Vector3(0, 1.0, 0)
            gate.collision_layer = 0
            gate.collision_mask = 1
            var collision := CollisionShape3D.new()
            var shape := BoxShape3D.new()
            shape.size = Vector3(3.0, 2.5, 3.0)
            collision.shape = shape
            gate.add_child(collision)
            var gate_visual := MeshInstance3D.new()
            var gate_mesh := BoxMesh.new()
            gate_mesh.size = Vector3(2.6, 2.2, 0.18)
            gate_visual.mesh = gate_mesh
            gate_visual.material_override = _material(Color("#b58e56"), 0.5)
            gate.add_child(gate_visual)
            gate.body_entered.connect(_on_gate_body_entered.bind(from_id, to_id))
            world_root.add_child(gate)
            room_gate_areas.append(gate)

func _on_gate_body_entered(body: Node3D, from_id: String, to_id: String) -> void:
    if body != player or gate_lock > 0.0 or victory:
        return
    if active_room_id != from_id:
        return
    if not bool(room_cleared.get(from_id, true)):
        _show_notice("CLEAR THE ROOM BEFORE ADVANCING")
        return
    if not run_model.call("travel_to", to_id):
        return
    var direction := (ROOM_CENTERS[to_id] - ROOM_CENTERS[from_id]).normalized()
    player.global_position = ROOM_CENTERS[to_id] - direction * 5.0 + Vector3(0, 0.1, 0)
    player.velocity = Vector3.ZERO
    gate_lock = 1.0
    _enter_room(to_id)

func _enter_room(room_id: String, initial: bool = false) -> void:
    active_room_id = room_id
    room_cleared[room_id] = true
    var count := 0
    if room_id == "combat_01":
        count = 3
    elif room_id == "west_gallery" or room_id == "east_foundry":
        count = 2
    elif room_id == "elite":
        count = 4
    elif room_id == "guardian":
        count = 1
    elif room_id == "junction":
        count = 1
    if room_id == "checkpoint":
        run_model.call("activate_checkpoint")
        _save_profile()
        _show_notice("CHECKPOINT SECURED — RUN CURRENCY BANKED")
    elif room_id == "guardian":
        _show_notice("RIFT WARDEN — DEFEAT THE GUARDIAN")
    elif bool(run_model.call("get_room", room_id).get("has_merchant", false)):
        _show_notice("A TRAVELLING MERCHANT HAS SET UP SHOP")
    elif not initial:
        _show_notice(str(run_model.call("get_stage").get("name", "CLOUDREACH")).to_upper() + " / " + room_id.replace("_", " ").to_upper())
    if room_cleared.get(room_id, false) and not initial and not _has_live_enemies():
        room_cleared[room_id] = false
    if not initial and not room_cleared.get(room_id, false):
        pass
    if room_id == "guardian":
        _spawn_stage_enemy(ROOM_CENTERS[room_id] + Vector3(0, 0, -2.0), true)
    elif count > 0 and not _room_has_been_cleared(room_id):
        room_cleared[room_id] = false
        for index in range(count):
            var angle := TAU * float(index) / float(count)
            var spawn := ROOM_CENTERS[room_id] + Vector3(cos(angle) * 5.5, 0, sin(angle) * 5.5)
            _spawn_stage_enemy(spawn, false)
    elif room_id == "guardian" and not initial:
        room_cleared[room_id] = false
    _refresh_run_ui()

func _room_has_been_cleared(room_id: String) -> bool:
    return bool(room_cleared.get(room_id, false)) and room_id != "guardian"

func _spawn_stage_enemy(at: Vector3, boss: bool) -> void:
    var enemy: CharacterBody3D = CharacterBody3D.new()
    enemy.set_script(load("res://scripts/enemy_3d.gd"))
    enemy.game = self
    enemy.target = player
    enemy.position = at
    enemy.is_boss = boss
    enemy.health = 190 if boss else 48
    enemy.move_speed = 1.55 if boss else 2.25
    enemy.scale = Vector3(1.55, 1.55, 1.55) if boss else Vector3.ONE
    add_child(enemy)
    enemies.append(enemy)

func _has_live_enemies() -> bool:
    for enemy in enemies:
        if is_instance_valid(enemy):
            return true
    return false

func enemy_defeated(enemy: Node3D) -> void:
    var was_boss: bool = bool(enemy.get("is_boss"))
    super.enemy_defeated(enemy)
    if was_boss:
        if int(run_model.get("stage_index")) < 3:
            run_model.call("complete_stage")
            room_cleared.clear()
            _save_profile()
            var next_stage: Dictionary = run_model.call("get_stage")
            player.global_position = ROOM_CENTERS["entrance"] + Vector3(0, 0.1, 3)
            player.velocity = Vector3.ZERO
            _enter_room("entrance", true)
            _show_notice("DISTRICT CLEARED — " + str(next_stage.get("name", "NEXT DISTRICT")).to_upper())
        else:
            victory = true
            run_model.call("complete_stage")
            _save_profile()
            _show_notice("THE RIFT IS STABILIZED — CLOUDREACH IS FREE")
        return
    var reward := 4 if active_room_id == "elite" else 3
    _spawn_currency(enemy.global_position + Vector3(0, 0.5, 0), reward)
    if not _has_live_enemies():
        room_cleared[active_room_id] = true
        _show_notice("ROOM CLEARED — GATE UNLOCKED")

func _spawn_currency(at: Vector3, amount: int) -> void:
    var pickup := Area3D.new()
    pickup.set_script(load("res://scripts/roguelite_pickup_3d.gd"))
    pickup.game = self
    pickup.amount = amount
    pickup.position = at
    add_child(pickup)

func collect_run_currency(amount: int) -> void:
    run_model.call("collect_run_currency", amount)
    _refresh_run_ui()

func _build_roguelite_ui() -> void:
    var layer := CanvasLayer.new()
    layer.layer = 5
    add_child(layer)
    run_hud = Label.new()
    run_hud.position = Vector2(12, 30)
    run_hud.size = Vector2(300, 34)
    run_hud.add_theme_font_size_override("font_size", 9)
    run_hud.add_theme_color_override("font_color", Color("#f5e8c8"))
    layer.add_child(run_hud)

    room_notice = Label.new()
    room_notice.position = Vector2(150, 66)
    room_notice.size = Vector2(190, 30)
    room_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    room_notice.add_theme_font_size_override("font_size", 9)
    room_notice.add_theme_color_override("font_color", Color("#e4c77e"))
    layer.add_child(room_notice)

    shop_brass_button = _stage_button(layer, "BUY BRASS ROUNDS · 5", Vector2(300, 70), Vector2(170, 25), _buy_brass_rounds)
    shop_tonic_button = _stage_button(layer, "BUY TONIC · 6", Vector2(300, 99), Vector2(170, 25), _buy_tonic)
    checkpoint_button = _stage_button(layer, "SECURE CHECKPOINT", Vector2(300, 128), Vector2(170, 25), _activate_checkpoint)
    vitality_button = _stage_button(layer, "VITALITY UPGRADE · 10", Vector2(300, 157), Vector2(170, 25), _upgrade_vitality)
    edge_button = _stage_button(layer, "EDGE UPGRADE · 10", Vector2(300, 186), Vector2(170, 25), _upgrade_edge)
    _refresh_run_ui()

func _stage_button(parent: Node, caption: String, at: Vector2, dimensions: Vector2, action: Callable) -> Button:
    var button := Button.new()
    button.text = caption
    button.position = at
    button.size = dimensions
    button.add_theme_font_size_override("font_size", 8)
    button.add_theme_color_override("font_color", Color("#fff0ce"))
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#142c36")
    style.border_color = Color("#c9a264")
    style.set_border_width_all(2)
    style.set_corner_radius_all(0)
    button.add_theme_stylebox_override("normal", style)
    button.pressed.connect(action)
    parent.add_child(button)
    return button

func _buy_brass_rounds() -> void:
    if not _is_merchant_room():
        _show_notice("NO MERCHANT IN THIS ROOM")
        return
    if run_model.call("buy_shop_item", 5, "brass_rounds"):
        run_damage_bonus += 8
        _show_notice("BRASS ROUNDS ACQUIRED — WEAPON DAMAGE +8")
    else:
        _show_notice("NOT ENOUGH RUN CURRENCY")
    _refresh_run_ui()

func _buy_tonic() -> void:
    if not _is_merchant_room():
        _show_notice("NO MERCHANT IN THIS ROOM")
        return
    if run_model.call("buy_shop_item", 6, "tonic"):
        player_health = mini(100 + int(run_model.get("permanent_upgrades").get("vitality")) * 10, player_health + 35)
        _show_notice("TONIC USED — HEALTH RESTORED")
    else:
        _show_notice("NOT ENOUGH RUN CURRENCY")
    _refresh_run_ui()

func _is_merchant_room() -> bool:
    return bool(run_model.call("get_room", active_room_id).get("has_merchant", false))

func _activate_checkpoint() -> void:
    if active_room_id != "checkpoint":
        _show_notice("CHECKPOINT IS NOT HERE")
        return
    run_model.call("activate_checkpoint")
    _save_profile()
    _show_notice("PROGRESS SECURED")
    _refresh_run_ui()

func _upgrade_vitality() -> void:
    if run_model.call("purchase_permanent_upgrade", "vitality", 10):
        player_health = mini(140, player_health + 20)
        _save_profile()
        _show_notice("VITALITY PERMANENTLY INCREASED")
    else:
        _show_notice("CHECKPOINT REQUIRED · 10 BANKED")

func _upgrade_edge() -> void:
    if run_model.call("purchase_permanent_upgrade", "edge", 10):
        run_damage_bonus += 5
        _save_profile()
        _show_notice("EDGE PERMANENTLY INCREASED")
    else:
        _show_notice("CHECKPOINT REQUIRED · 10 BANKED")

func _refresh_run_ui() -> void:
    if not is_instance_valid(run_hud):
        return
    var stage: Dictionary = run_model.call("get_stage")
    run_hud.text = "%s   HP %d   RUN %d   BANK %d" % [str(stage.get("name", "CLOUDREACH")).to_upper(), player_health, int(run_model.get("run_currency")), int(run_model.get("banked_currency"))]
    if is_instance_valid(shop_brass_button):
        shop_brass_button.visible = _is_merchant_room()
        shop_tonic_button.visible = _is_merchant_room()
    var at_checkpoint := active_room_id == "checkpoint"
    if is_instance_valid(checkpoint_button):
        checkpoint_button.visible = at_checkpoint
        vitality_button.visible = at_checkpoint
        edge_button.visible = at_checkpoint

func _show_notice(message: String) -> void:
    if is_instance_valid(room_notice):
        room_notice.text = message
    else:
        print(message)

func _physics_process(delta: float) -> void:
    super._physics_process(delta)
    gate_lock = maxf(0.0, gate_lock - delta)
    if player_health <= 0 and not death_handled:
        death_handled = true
        run_model.call("die_and_reset_run")
        _save_profile()
        active_room_id = str(run_model.get("current_room_id"))
        enemies.clear()
        room_cleared.clear()
        player_health = 100 + int(run_model.get("permanent_upgrades").get("vitality")) * 10
        player.global_position = ROOM_CENTERS[active_room_id] + Vector3(0, 0.1, 3)
        player.velocity = Vector3.ZERO
        _enter_room(active_room_id, true)
        _show_notice("YOU FELL — RETURNED TO THE LAST CHECKPOINT")
    elif player_health > 0:
        death_handled = false
    if is_instance_valid(combat_hud):
        combat_hud.text = "CLOUDREACH  ·  ROOM %s  ·  HOSTILES %d" % [active_room_id.replace("_", " ").to_upper(), enemies.size()]
    _refresh_run_ui()

func _process(delta: float) -> void:
    super._process(delta)
    if is_instance_valid(room_notice):
        room_notice.visible = room_notice.text != "" and not victory
    _refresh_run_ui()

func take_player_damage(amount: int) -> void:
    super.take_player_damage(amount)
    if player_health <= 0:
        _show_notice("YOU HAVE FALLEN")

func perform_melee() -> void:
    if melee_cooldown > 0.0 or player_health <= 0:
        return
    melee_cooldown = 0.46
    for enemy in enemies.duplicate():
        if not is_instance_valid(enemy):
            continue
        var offset: Vector3 = enemy.global_position - player.global_position
        offset.y = 0.0
        if offset.length() <= 2.15 and player_facing.dot(offset.normalized()) > -0.12:
            enemy.take_damage(26 + run_damage_bonus + int(run_model.get("permanent_upgrades").get("edge")) * 5)

func fire_weapon() -> void:
    if fire_cooldown > 0.0 or player_health <= 0:
        return
    fire_cooldown = 0.34
    var projectile: Node3D = Node3D.new()
    projectile.set_script(load("res://scripts/projectile_3d.gd"))
    projectile.game = self
    projectile.direction = player_facing
    projectile.damage = 22 + run_damage_bonus
    add_child(projectile)
    projectile.global_position = player.global_position + Vector3(0, 1, 0) + player_facing * 0.7

func cast_volt() -> void:
    if volt_cooldown > 0.0 or player_health <= 0:
        return
    volt_cooldown = 2.8
    for enemy in enemies.duplicate():
        if not is_instance_valid(enemy):
            continue
        var offset: Vector3 = enemy.global_position - player.global_position
        offset.y = 0.0
        if offset.length() <= 3.25:
            enemy.take_damage(18 + int(run_model.get("permanent_upgrades").get("voltage")) * 4)

func _read_profile() -> Dictionary:
    if not FileAccess.file_exists(PROFILE_PATH):
        return {}
    var file := FileAccess.open(PROFILE_PATH, FileAccess.READ)
    if file == null:
        return {}
    var parsed: Variant = JSON.parse_string(file.get_as_text())
    file.close()
    return parsed if parsed is Dictionary else {}

func _save_profile() -> void:
    var file := FileAccess.open(PROFILE_PATH, FileAccess.WRITE)
    if file == null:
        push_error("Unable to write roguelite checkpoint profile.")
        return
    file.store_string(JSON.stringify(run_model.call("checkpoint_save_data"), "\t"))
    file.flush()
    file.close()
    profile_saved = true
