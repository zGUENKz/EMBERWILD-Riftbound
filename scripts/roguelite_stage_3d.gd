extends "res://scripts/visual_slice_3d.gd"
## First playable stage-based Cloudreach slice. Uses the established 3D combat
## foundation, but replaces the open field with connected rooms and a run loop.

const RunModel = preload("res://scripts/roguelite_run.gd")
const StageData = preload("res://scripts/roguelite_stage_data.gd")
const ProfileStore = preload("res://scripts/roguelite_save_store.gd")
const Arsenal = preload("res://scripts/infinite_arsenal.gd")
const LootTable = preload("res://scripts/roguelite_loot_table.gd")
const PROFILE_PATH := "user://emberwild_roguelite.json"
const ARCHIVE_ZONE_SCENE: PackedScene = preload("res://scenes/cloudreach_archive_zone.tscn")
const LoadingScreen = preload("res://scripts/loading_screen.gd")
const EnemyScript = preload("res://scripts/enemy_3d.gd")
const SpriteActor = preload("res://scripts/sprite_actor.gd")
const RiftBackdrop = preload("res://scripts/rift_backdrop.gd")
const CityScape = preload("res://scripts/city_scape.gd")
const VIEW_SCALE := 1.15 # Pulled back a little so districts read as larger.
var look_counter := 0
var room_centers: Dictionary = {}
var room_sizes: Dictionary = {}
const ROOM_TINTS := StageData.ROOM_TINTS
const MapTheme = preload("res://scripts/map_theme.gd")
const Vfx = preload("res://scripts/vfx.gd")
const GameHud = preload("res://scripts/game_hud.gd")
const HudArt = preload("res://scripts/hud_art.gd")
const SetDressing = preload("res://scripts/set_dressing.gd")
## Hostiles never come closer than this to the middle of the merchant room.
const SANCTUARY_RADIUS := 9.6
const HUD_TEXT_COLOR := Color("#F7FBFF")
const HUD_ACCENT_COLOR := Color("#A9F0E7")
const SwapCard = preload("res://scripts/swap_card.gd")
const HUD_NOTICE_COLOR := Color("#FFD98B")
const HUD_TEXT_OUTLINE := Color("#07151D")

var run_model: RefCounted
var active_room_id := "entrance"
var archive_zone: Node3D
var in_archive_zone := false
var suspended_collision_states: Array[Dictionary] = []
var run_damage_bonus := 0
var room_cleared: Dictionary = {}
var room_gate_areas: Array[Area3D] = []
var breakable_props: Array[Node3D] = []
var run_drops: Array[Node3D] = []
var nearby_equipment_pickups: Array[Area3D] = []
var pending_equipment_pickup: Area3D
var stage_container_records: Array[Dictionary] = []
var stage_rng := RandomNumberGenerator.new() # Container placement/type stream.
var currency_rng := RandomNumberGenerator.new() # Independent deterministic currency stream.
var encounter_rng := RandomNumberGenerator.new()
var ranged_firearm_drop_chance := 0.35
var mastery_rng := RandomNumberGenerator.new()
var boss_loadout_rng := RandomNumberGenerator.new()
var fire_unlocked := false
var volt_unlocked := false
var current_weapon := "Sky-Hook"
var current_firearm_id := "broadsider_pistol"
var current_vigor_id := "shock_jockey"
var unlocked_firearms: Array[String] = [] # Full campaign collection.
var unlocked_vigors: Array[String] = [] # Full campaign collection.
var equipped_firearms: Array[String] = []
var equipped_vigors: Array[String] = []
var salts := Arsenal.STARTING_SALTS
var shield_value := 40.0
var shield_regen_delay_remaining := 0.0
const SHIELD_REGEN_DELAY := 3.0
const SHIELD_REGEN_PER_SECOND := 20.0
var reload_time_remaining := 0.0
var reload_in_progress := false
var ammo_reserves: Dictionary = {}
var magazine_ammo: Dictionary = {}
var ammo_hud: Label
var game_hud: Control
var reload_button: Button
var shop_weapon_upgrade_button: Button
var shop_ammo_button: Button
var hub_weapon_one_button: Button
var hub_weapon_two_button: Button
var hub_vigor_select_button: Button
var hub_vigor_ability_button: Button
var sanctum_passive_tab: Button
var sanctum_firearms_tab: Button
var sanctum_vigors_tab: Button
var sanctum_category := "passive"
var armory_firearms_label: Label
var armory_vigors_label: Label
var hub_mode_button: Button
var loadout_firearm_one_button: Button
var loadout_firearm_two_button: Button
var loadout_vigor_one_button: Button
var loadout_vigor_two_button: Button
var hub_selected_firearm_index := 0
var hub_selected_vigor_index := 0
var hub_loadout_mode := false
var salt_capacity_button: Button
var shield_button: Button
var reapers_due_button: Button
var ammo_scavenger_button: Button
var salt_harvest_button: Button
var electric_touch_button: Button
var gate_lock := 0.0
var run_hud: Label
var shop_brass_button: Button
var shop_tonic_button: Button
var checkpoint_button: Button
var chronicle_save_button: Button
var vitality_button: Button
var voltage_button: Button
var mastery_button: Button
var firearm_cycle_button: Button
var vigor_cycle_button: Button
var room_notice: Label
var interact_button: Button
var close_interaction_button: Button
var interaction_panel: Panel
var interaction_title: Label
var interaction_target := ""
var interaction_open := false
var firearm_hold_timer: Timer
var vigor_hold_timer: Timer
var firearm_hold_consumed := false
var vigor_hold_consumed := false
var death_handled := false
var victory := false
var last_floor_position := Vector3(0, 0.1, 3)
var next_district_button: Button
var profile_saved := false
var pending_notice := ""

func get_breakable_props() -> Array[Node3D]:
    return breakable_props

const Story = preload("res://scripts/story_state.gd")
const PASSAGES := ["", "ACROSS THE BROKEN SKY-TRAM, CAR BY CAR.", "A PRESSURE LIFT DROPS PAST THE DROWNED TOWERS.", "A CORRIDOR REPEATS THE ROOMS YOU ALREADY LEFT."]
const DOOR_SPOTS := {"rift_door": Vector3(6.5, 0.1, 3.5), "home_door": Vector3(-6.5, 0.1, 3.5)}
const FIND_OFFSET := Vector3(4.5, 0.1, 4.5)
const SURVIVOR_DISTRICT := 2

var story_marker: Node3D
var story_marker_id := ""
var story_marker_key := "" # Room last checked, so the story file is not read every frame.
var home_door_armed := false

func _ready() -> void:
    run_model = RunModel.new()
    var profile := _read_profile()
    var profile_loaded := false
    if not profile.is_empty():
        profile_loaded = bool(run_model.call("load_checkpoint_data", profile))
    # JSON/schema validity is not enough: a profile may still violate the
    # campaign's SAFE/Sanctum checkpoint rules. Try the last-known-good
    # snapshot before falling back to a fresh campaign.
    if not profile_loaded:
        var backup_profile := _read_backup_profile()
        if not backup_profile.is_empty():
            profile = backup_profile
            profile_loaded = bool(run_model.call("load_checkpoint_data", backup_profile))
    if not profile_loaded:
        profile = {}
        run_model.call("begin_run")
        _apply_carried_progress()
    active_room_id = str(run_model.get("current_room_id"))
    room_centers = run_model.get("room_centers").duplicate(true)
    room_sizes = run_model.get("room_sizes").duplicate(true)
    # A loaded checkpoint starts a fresh temporary run; its seed drives every
    # stage-side random decision, including merchant stock and ground loot.
    _seed_run_random_streams()
    super._ready()
    # A Sanctum Continue must rebuild the return portal in the detached
    # overworld so the player can leave and later re-enter the Hub.
    if bool(run_model.get("boss_defeated")):
        _build_archive_portal()
    # Continue must place the player at the exact safe zone, not at the
    # default entrance transform used for a brand-new campaign.
    var saved_upgrades: Dictionary = run_model.get("permanent_upgrades")
    player_health = _max_player_health()
    run_damage_bonus = 0
    shield_value = _max_shield()
    player.global_position = room_centers[active_room_id] + Vector3(0, 0.1, 3)
    player.velocity = Vector3.ZERO
    last_floor_position = player.global_position
    _build_room_gates()
    _enter_room(active_room_id, true)
    _build_roguelite_ui()
    # The UI builder hides locked actions by default; apply persisted unlocks
    # only after those controls exist and their default visibility is set.
    _restore_run_loadout()
    salts = clampi(int(profile.get("salts", Arsenal.STARTING_SALTS)), 0, _max_salts())
    shield_value = clampf(float(profile.get("shield_value", _max_shield())), 0.0, _max_shield())
    shield_regen_delay_remaining = 0.0
    var saved_ammo_reserves: Variant = profile.get("ammo_reserves", {})
    var saved_magazines: Variant = profile.get("magazine_ammo", {})
    ammo_reserves = saved_ammo_reserves.duplicate(true) if saved_ammo_reserves is Dictionary else {}
    magazine_ammo = saved_magazines.duplicate(true) if saved_magazines is Dictionary else {}
    _ensure_ammo_for_unlocked_weapons(false)
    var saved_firearm := str(profile.get("equipped_firearm", current_firearm_id))
    var saved_vigor := str(profile.get("equipped_vigor", current_vigor_id))
    if equipped_firearms.has(saved_firearm):
        current_firearm_id = saved_firearm
        current_weapon = Arsenal.firearm_name(saved_firearm)
    if equipped_vigors.has(saved_vigor):
        current_vigor_id = saved_vigor
    if active_room_id == "rift_sanctum" and bool(run_model.get("boss_defeated")):
        _enter_archive_zone()
    _refresh_run_ui()
    # Runs while the loading card still covers the screen.
    _warm_district_art()
    animate_player("respawn", 0.8)
    var settings: Dictionary = preload("res://scripts/save_system.gd").load_game()
    audio_manager.call("set_music_enabled", bool(settings.get("music_on", true)))
    audio_manager.call("set_sfx_enabled", bool(settings.get("sfx_on", true)))

func _seed_run_random_streams() -> void:
    var content_seed := int(run_model.get("seed_value"))
    stage_rng.seed = content_seed ^ 0x2D3A71
    currency_rng.seed = content_seed ^ 0xC017A2
    encounter_rng.seed = content_seed ^ 0xE11E5
    mastery_rng.seed = content_seed ^ 0xB055

func _restore_run_loadout() -> void:
    # Collection and equipped combat slots are separate.
    var items: Array = run_model.get("run_items")
    unlocked_firearms.clear()
    unlocked_vigors.clear()
    equipped_firearms.clear()
    equipped_vigors.clear()
    for item in items:
        var item_id := str(item)
        if Arsenal.FIREARMS.has(item_id) and not unlocked_firearms.has(item_id):
            unlocked_firearms.append(item_id)
        if Arsenal.VIGORS.has(item_id) and not unlocked_vigors.has(item_id):
            unlocked_vigors.append(item_id)
    for firearm_id in run_model.get("equipped_firearms"):
        if equipped_firearms.size() < 2 and unlocked_firearms.has(str(firearm_id)):
            equipped_firearms.append(str(firearm_id))
    for vigor_id in run_model.get("equipped_vigors"):
        if equipped_vigors.size() < 2 and unlocked_vigors.has(str(vigor_id)):
            equipped_vigors.append(str(vigor_id))
    if equipped_firearms.is_empty() and not unlocked_firearms.is_empty():
        equipped_firearms.append(unlocked_firearms[0])
    fire_unlocked = not equipped_firearms.is_empty()
    volt_unlocked = not equipped_vigors.is_empty()
    if fire_unlocked:
        current_firearm_id = equipped_firearms[0]
        current_weapon = Arsenal.firearm_name(current_firearm_id)
    else:
        current_weapon = "Sky-Hook"
    if volt_unlocked:
        current_vigor_id = equipped_vigors[0]
    _set_action_unlocked("fire", fire_unlocked)
    _set_action_unlocked("volt", volt_unlocked)

func _build_world() -> void:
    world_root = Node3D.new()
    world_root.name = "CloudreachStageWorld"
    add_child(world_root)
    _apply_stage_sky()

    # Eight arena platforms and connecting marble corridors form a readable
    # stage route. Architecture remains world-space and never follows the camera.
    for room_id in StageData.ROOM_IDS:
        if room_id == "rift_sanctum":
            continue
        var center: Vector3 = room_centers[room_id]
        var tint: Color = ROOM_TINTS[room_id]
        var room_size: Vector2 = room_sizes[room_id]
        _box("Room floor " + room_id, center + Vector3(0, -0.36, 0), Vector3(room_size.x, 0.72, room_size.y), tint, true)
        _room_trim(room_id, center, room_size)
        _room_landmark(room_id, center)

    var generated_corridors: Array = run_model.get("corridor_placements")
    for corridor_data in generated_corridors:
        _build_corridor_piece(
            str(corridor_data.get("id", "Generated corridor")),
            corridor_data.get("center", Vector3.ZERO),
            corridor_data.get("size", Vector2(6.0, 24.0))
        )

    # Edgar's solved passages are retained for the randomized layout, but the
    # game also lays a collision-safe bridge for every authoritative campaign
    # edge. This prevents a rotated/offset passage template from disconnecting
    # SAFE, Guardian, or the post-boss Sanctum route.
    for link in run_model.call("get_corridor_links"):
        _build_room_link_bridge(str(link[0]), str(link[1]))

    # The Rift aperture follows the generated Guardian room instead of a fixed world coordinate.
    var rift_center: Vector3 = room_centers["guardian"] + Vector3(0, 0, -8.0)
    _box("Cloudreach monumental arch left", rift_center + Vector3(-3.0, 2.6, 0), Vector3(0.85, 5.2, 1.0), Color("#756a5b"), true)
    _box("Cloudreach monumental arch right", rift_center + Vector3(3.0, 2.6, 0), Vector3(0.85, 5.2, 1.0), Color("#756a5b"), true)
    _box("Cloudreach monumental arch crown", rift_center + Vector3(0, 5.2, 0), Vector3(6.8, 0.8, 1.0), Color("#bd965c"), true)
    SetDressing.archway(world_root, rift_center, 6.0, 5.2, Color("#a974ff"))
    SetDressing.vortex(world_root, rift_center + Vector3(0, 2.6, -0.5), Vector2(5.2, 5.0), Color("#f0d8ff"), Color("#3a1f66"))
    var rift_light := OmniLight3D.new()
    rift_light.position = rift_center + Vector3(0, 2.0, 0)
    rift_light.light_color = Color("#9465c4")
    rift_light.light_energy = 1.6
    rift_light.omni_range = 7.0
    world_root.add_child(rift_light)

    _populate_procedural_room_cover()
    _populate_stage_loot()
    CityScape.new().build(world_root, _stage_theme())


func _build_lighting() -> void:
    super._build_lighting()
    _apply_stage_sky()

func _apply_stage_sky() -> void:
    var backdrop: CanvasLayer = get_node_or_null("Backdrop")
    if backdrop == null:
        backdrop = RiftBackdrop.new()
        add_child(backdrop)
    backdrop.set("camera", camera)
    backdrop.call("set_stage", _stage_theme())
    for child in get_children():
        if child is WorldEnvironment:
            var stage := clampi(_stage_theme(), 0, 3)
            child.environment.background_color = MapTheme.SKY[stage]
            child.environment.background_mode = Environment.BG_CANVAS
            child.environment.background_canvas_max_layer = backdrop.layer
            child.environment.ambient_light_color = MapTheme.AMBIENT[stage]
            child.environment.ambient_light_energy = 0.62
        elif child is DirectionalLight3D:
            child.light_energy = 0.95

func _stage_theme() -> int:
    return int(run_model.get("stage_index"))

## Thin brass kerb around the room edge plus a central deco medallion.
func _room_trim(room_id: String, center: Vector3, room_size: Vector2) -> void:
    var brass := Color("#a7804a")
    var half := room_size * 0.5
    for side in [-1.0, 1.0]:
        _box("Room brass border " + room_id, center + Vector3(0, 0.004, side * (half.y - 0.1)), Vector3(room_size.x, 0.02, 0.2), brass, false)
        _box("Room brass border " + room_id, center + Vector3(side * (half.x - 0.1), 0.006, 0), Vector3(0.2, 0.02, room_size.y), brass, false)
    _box("Room medallion " + room_id, center + Vector3(0, 0.003, 0), Vector3(6.0, 0.012, 6.0), Color.WHITE, false)

## Texture procedural geometry by role; emissive glass and thin brass stay flat.
func _box(label: String, at: Vector3, dimensions: Vector3, tint: Color, solid: bool) -> void:
    super._box(label, at, dimensions, tint, solid)
    var holder := world_root.get_child(world_root.get_child_count() - 1)
    var mesh_node := holder.get_child(0) as MeshInstance3D
    if mesh_node == null:
        return
    var stage := _stage_theme()
    if label.begins_with("Room floor"):
        var shade := Color(0.78, 0.77, 0.76) if tint.get_luminance() > 0.55 else Color(0.64, 0.64, 0.7)
        mesh_node.material_override = MapTheme.material(stage, "floor_a", shade, 5.0)
    elif label.begins_with("Room medallion"):
        mesh_node.material_override = MapTheme.material(stage, "inlay", Color.WHITE, 3.0)
    elif label.contains("brass border") or label.contains("portal") or label.contains("glass") or label.contains("crystal") or label.contains("core") or label.contains("beacon") or label.contains("aperture"):
        return
    else:
        var wall_tint := Color.WHITE.lerp(tint, 0.25).lightened(0.15)
        mesh_node.material_override = MapTheme.material(stage, "wall", wall_tint, 2.4)

func _build_corridor_piece(corridor_name: String, center: Vector3, dimensions: Vector2) -> void:
    var corridor := StaticBody3D.new()
    corridor.name = "Marble corridor " + corridor_name
    corridor.position = center + Vector3(0, -0.36, 0)
    world_root.add_child(corridor)

    var mesh_node := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(dimensions.x, 0.72, dimensions.y)
    mesh_node.mesh = mesh
    mesh_node.material_override = MapTheme.material(_stage_theme(), "floor_b", Color.WHITE, 5.0)
    mesh_node.position.y = -0.012
    corridor.add_child(mesh_node)

    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = mesh.size
    collision.shape = shape
    corridor.add_child(collision)

    var inlay := MeshInstance3D.new()
    var inlay_mesh := BoxMesh.new()
    inlay_mesh.size = Vector3(dimensions.x, 0.06, 0.18) if dimensions.x > dimensions.y else Vector3(0.18, 0.06, dimensions.y)
    inlay_mesh.material = _material(Color("#c49a5b"), 0.48)
    inlay.mesh = inlay_mesh
    inlay.position = Vector3(0, 0.395, 0)
    inlay.visible = false
    corridor.add_child(inlay)
 
func _build_room_link_bridge(from_room_id: String, to_room_id: String) -> void:
    if not room_centers.has(from_room_id) or not room_centers.has(to_room_id):
        return
    var from_center: Vector3 = room_centers[from_room_id]
    var to_center: Vector3 = room_centers[to_room_id]
    var direction := to_center - from_center
    direction.y = 0.0
    # Edgar can place linked room boundaries directly against one another.
    # Keep a deterministic orientation even when their centers coincide so
    # every authoritative campaign edge still receives a physical bridge.
    if direction.length_squared() < 0.001:
        direction = Vector3(0.0, 0.0, -1.0) if from_room_id < to_room_id else Vector3(0.0, 0.0, 1.0)
    else:
        direction = direction.normalized()

    var from_size: Vector2 = room_sizes[from_room_id]
    var to_size: Vector2 = room_sizes[to_room_id]
    var from_edge := minf(
        from_size.x * 0.5 / maxf(absf(direction.x), 0.0001),
        from_size.y * 0.5 / maxf(absf(direction.z), 0.0001)
    )
    var to_edge := minf(
        to_size.x * 0.5 / maxf(absf(direction.x), 0.0001),
        to_size.y * 0.5 / maxf(absf(direction.z), 0.0001)
    )
    # Extend the bridge slightly into both room floors to avoid hairline gaps.
    var start := from_center + direction * maxf(0.0, from_edge - 0.8)
    var finish := to_center - direction * maxf(0.0, to_edge - 0.8)
    var segment := finish - start
    segment.y = 0.0
    var length := segment.length()
    var bridge_center := (start + finish) * 0.5
    if length < 0.5:
        # A zero-gap edge is still a real graph connection. Lay a short,
        # collision-safe connector across the shared room boundary instead
        # of silently omitting the bridge node.
        bridge_center = (from_center + to_center) * 0.5
        length = 2.0

    var bridge_body := StaticBody3D.new()
    bridge_body.name = "Room Link Bridge %s to %s" % [from_room_id, to_room_id]
    bridge_body.position = bridge_center + Vector3(0, -0.365, 0)
    bridge_body.rotation.y = atan2(direction.x, direction.z)
    world_root.add_child(bridge_body)

    var bridge_mesh := BoxMesh.new()
    bridge_mesh.size = Vector3(9.0, 0.72, length + 1.6)
    var bridge_visual := MeshInstance3D.new()
    bridge_visual.mesh = bridge_mesh
    bridge_visual.material_override = MapTheme.material(_stage_theme(), "floor_b", Color.WHITE, 5.0)
    bridge_visual.position.y = -0.02
    bridge_body.add_child(bridge_visual)

    var bridge_collision := CollisionShape3D.new()
    var bridge_shape := BoxShape3D.new()
    bridge_shape.size = bridge_mesh.size
    bridge_collision.shape = bridge_shape
    bridge_body.add_child(bridge_collision)

    var bridge_inlay := MeshInstance3D.new()
    var inlay_mesh := BoxMesh.new()
    inlay_mesh.size = Vector3(0.18, 0.06, length + 1.6)
    inlay_mesh.material = _material(Color("#c49a5b"), 0.48)
    bridge_inlay.mesh = inlay_mesh
    bridge_inlay.position = Vector3(0, 0.395, 0)
    bridge_inlay.visible = false
    bridge_body.add_child(bridge_inlay)

func _populate_procedural_room_cover() -> void:
    # Stable per-room streams keep obstacle placement independent from loot/enemy RNG.
    # A Continue after SAFE rest rebuilds exactly the same cover from map_seed_value.
    for room_id in StageData.ROOM_IDS:
        if room_id in ["entrance", "checkpoint", "guardian", "rift_sanctum", str(run_model.get("merchant_room_id"))]:
            continue
        var room_rng := RandomNumberGenerator.new()
        room_rng.seed = int(run_model.get("map_seed_value")) ^ room_id.hash() ^ (int(run_model.get("stage_index")) * 104729)
        var center: Vector3 = room_centers[room_id]
        var cover_count := room_rng.randi_range(1, 3)
        var placed_offsets: Array[Vector3] = []
        for cover_index in range(cover_count):
            var size := Vector3(room_rng.randf_range(1.8, 2.8), room_rng.randf_range(1.1, 1.7), room_rng.randf_range(1.3, 2.2))
            var offset := Vector3.ZERO
            var accepted := false
            for attempt in range(40):
                var candidate := Vector3(room_rng.randf_range(-7.0, 7.0), 0.75, room_rng.randf_range(-7.0, 7.0))
                if absf(candidate.x) < 3.2 and absf(candidate.z) < 3.2:
                    continue
                if room_id == str(run_model.get("merchant_room_id")) and candidate.distance_to(Vector3(0, 0.75, -5.8)) < 5.5:
                    continue
                var overlaps := false
                for previous in placed_offsets:
                    if Vector2(candidate.x, candidate.z).distance_to(Vector2(previous.x, previous.z)) < 3.8:
                        overlaps = true
                        break
                if overlaps:
                    continue
                offset = candidate
                accepted = true
                break
            if not accepted:
                continue
            placed_offsets.append(offset)
            var cover_tint: Color = ROOM_TINTS[room_id].darkened(0.18 + room_rng.randf_range(0.0, 0.12))
            _box("Procedural cover %s %d" % [room_id, cover_index], center + offset, size, cover_tint, true)
            _hide_last_box()
            SetDressing.cargo_cover(world_root, center + Vector3(offset.x, offset.y - size.y * 0.5, offset.z), size, room_id.length() + cover_index)

func _populate_stage_loot() -> void:
    stage_container_records.clear()
    var candidate_regions := ["entrance", "combat_01", "junction", "west_gallery", "east_foundry", "elite"]
    var positions: Array[Vector3] = []
    var attempts := 0
    while positions.size() < 14 and attempts < 500:
        attempts += 1
        var region_id: String = candidate_regions[stage_rng.randi_range(0, candidate_regions.size() - 1)]
        var center: Vector3 = room_centers[region_id]
        var candidate := center + Vector3(stage_rng.randf_range(-8.0, 8.0), 0.0, stage_rng.randf_range(-8.0, 8.0))
        if region_id == str(run_model.get("merchant_room_id")) and candidate.distance_to(center + Vector3(0, 0, -5.8)) < 5.0:
            continue
        var spaced := true
        for existing in positions:
            if candidate.distance_to(existing) < 3.2:
                spaced = false
                break
        if spaced:
            positions.append(candidate)
    # Container ammo follows the current zone's unlocked firearm progression.
    # Containers never contain firearms or Vigors.
    var drop_kinds: Array[String] = ["salts"]
    var allowed_ammo_types: Array[String] = []
    for firearm_id in run_model.call("get_zone_firearm_pool"):
        var ammo_type := str(Arsenal.firearm(str(firearm_id)).get("ammo_type", "pistol"))
        if not allowed_ammo_types.has(ammo_type):
            allowed_ammo_types.append(ammo_type)
            drop_kinds.append("ammo_" + ammo_type)
    for index in range(6):
        drop_kinds.append("currency")
    for index in range(4):
        drop_kinds.append("health")
    while drop_kinds.size() < 14:
        drop_kinds.append("currency")
    _seeded_shuffle(drop_kinds)
    _seeded_shuffle(positions)
    for index in range(mini(positions.size(), drop_kinds.size())):
        stage_container_records.append({
            "position": positions[index],
            "is_crate": stage_rng.randf() < 0.42,
            "drop_kind": drop_kinds[index],
            "currency_amount": LootTable.roll_currency_amount(int(run_model.get("stage_index")), currency_rng, "container") if drop_kinds[index] == "currency" else 0
        })
    _restore_stage_loot()
func _seeded_shuffle(values: Array) -> void:
    for index in range(values.size() - 1, 0, -1):
        var swap_index := stage_rng.randi_range(0, index)
        var temporary: Variant = values[index]
        values[index] = values[swap_index]
        values[swap_index] = temporary

func _restore_stage_loot() -> void:
    # Rebuild from the current run's immutable seeded records. A bonfire rest
    # restores breakables but does not reroll their contents; a new run does.
    for drop in run_drops.duplicate():
        if is_instance_valid(drop):
            drop.queue_free()
    run_drops.clear()
    for prop in breakable_props.duplicate():
        if is_instance_valid(prop):
            prop.queue_free()
    breakable_props.clear()
    for record in stage_container_records:
        _spawn_breakable_prop(record["position"], bool(record["is_crate"]), str(record["drop_kind"]), int(record.get("currency_amount", 0)))

func _room_landmark(room_id: String, center: Vector3) -> void:
    var tint: Color = ROOM_TINTS[room_id]
    if room_id == str(run_model.get("merchant_room_id")):
        _build_merchant_stall(center)
    elif room_id == "west_gallery":
        _box("Gallery stained glass", center + Vector3(0, 2.2, -8.7), Vector3(5.0, 4.0, 0.25), Color("#c9a76b"), false)
        _hide_last_box()
        SetDressing.gallery_window(world_root, center + Vector3(0, 0, -8.7))
        _box("Gallery display plinth", center + Vector3(0, 0.8, 0), Vector3(3.2, 1.6, 2.4), Color("#8f7958"), true)
        _hide_last_box()
        SetDressing.display_case(world_root, center, Vector3(3.2, 1.6, 2.4))
    elif room_id == "east_foundry":
        _box("Foundry pressure tank", center + Vector3(0, 2.1, -5.8), Vector3(3.8, 4.2, 3.8), Color("#345b5d"), true)
        _hide_last_box()
        SetDressing.pressure_tank(world_root, center + Vector3(0, 0, -5.8))
        _box("Foundry copper pipe", center + Vector3(-6.5, 2.8, 0), Vector3(0.5, 0.5, 12), Color("#b47b47"), false)
        _hide_last_box()
        SetDressing.pipe_run(world_root, center + Vector3(-6.5, 0, 0), 12.0)
    elif room_id == "checkpoint":
        _box("Checkpoint sanctuary plinth", center + Vector3(0, 0.65, 0), Vector3(4.0, 1.3, 4.0), Color("#b18b55"), true)
        _hide_last_box()
        _box("Checkpoint beacon", center + Vector3(0, 3.2, 0), Vector3(0.65, 5.2, 0.65), Color("#e6d0a2"), false)
        _hide_last_box()
        SetDressing.rest_beacon(world_root, center)
    elif room_id == "guardian":
        _box("Guardian altar", center + Vector3(0, 0.55, -5.5), Vector3(6.0, 1.1, 3.2), Color("#57435f"), true)
        # The altar block stays as collision; the set piece is what is seen.
        _hide_last_box()
        SetDressing.rift_altar(world_root, center + Vector3(0, 0, -5.5))
    elif room_id == "rift_sanctum":
        _box("Sanctum dais", center + Vector3(0, 0.45, -2.0), Vector3(7.0, 0.9, 6.0), Color("#51415f"), true)
        _box("Skill altar", center + Vector3(0, 1.8, -5.0), Vector3(1.0, 3.6, 1.0), Color("#c5a3e8"), false)
        _box("Skill altar core", center + Vector3(0, 2.0, -5.65), Vector3(0.42, 0.42, 0.42), Color("#d9a8ff"), false)
    elif room_id == "elite":
        _box("Elite arena dais", center + Vector3(0, 0.4, 0), Vector3(5.0, 0.8, 5.0), Color("#88745e"), true)
        _hide_last_box()
        SetDressing.arena_dais(world_root, center, Vector3(5.0, 0.8, 5.0))
    else:
        _box("District monument", center + Vector3(0, 1.7, -6.0), Vector3(2.0, 3.4, 0.7), tint.darkened(0.25), true)
        _hide_last_box()
        SetDressing.monument(world_root, center + Vector3(0, 0, -6.0), tint.lightened(0.35))

## Blockout boxes keep their collision; a set piece is what is seen.
func _hide_last_box() -> void:
    var holder := world_root.get_child(world_root.get_child_count() - 1)
    (holder.get_child(0) as MeshInstance3D).visible = false

func _build_enemies() -> void:
    # Rooms spawn encounters only when entered; the entrance is a safe staging area.
    pass

func _build_archive_portal() -> void:
    # A real, deliberate doorway into a separately loaded PackedScene.
    if world_root.find_child("PostBossSanctumPortal", true, false) != null:
        return
    var portal := Node3D.new()
    portal.name = "PostBossSanctumPortal"
    portal.position = room_centers["guardian"] + Vector3(0, 0, -8.0)
    world_root.add_child(portal)
    _box("Archive portal left pier", portal.position + Vector3(-1.8, 2.0, 0), Vector3(0.42, 4.0, 0.65), Color("#a7804a"), true)
    _box("Archive portal right pier", portal.position + Vector3(1.8, 2.0, 0), Vector3(0.42, 4.0, 0.65), Color("#a7804a"), true)
    _box("Archive portal crown", portal.position + Vector3(0, 4.0, 0), Vector3(4.0, 0.42, 0.65), Color("#c49a5b"), true)
    _box("Archive portal aperture", portal.position + Vector3(0, 2.0, -0.08), Vector3(2.9, 3.45, 0.08), Color("#426c7c"), false)
    SetDressing.archway(portal, Vector3.ZERO, 3.6, 4.0, Color("#6fe0d8"))
    SetDressing.vortex(portal, Vector3(0, 1.95, 0.0), Vector2(3.0, 3.7), Color("#e8fff8"), Color("#14555e"))
    # Portal geometry is runtime-generated, so keep its meshes visible even
    # when the imported Blender district kit replaces procedural blockout art.
    for part_name in ["Archive portal left pier", "Archive portal right pier", "Archive portal crown", "Archive portal aperture"]:
        var portal_part := world_root.find_child(part_name, true, false)
        if portal_part != null:
            for portal_child in portal_part.get_children():
                if portal_child is MeshInstance3D:
                    portal_child.visible = true

func _enter_archive_zone() -> void:
    if in_archive_zone or not bool(run_model.get("boss_defeated")):
        return
    if str(run_model.get("current_room_id")) != "rift_sanctum":
        if not run_model.call("travel_to", "rift_sanctum"):
            return
    active_room_id = "rift_sanctum"
    archive_zone = ARCHIVE_ZONE_SCENE.instantiate() as Node3D
    add_child(archive_zone)
    _texture_sanctum()
    _build_sanctum_doors()
    in_archive_zone = true
    _suspend_overworld_physics(true)
    player.global_position = Vector3(0, 0.1, 0.0)
    player.velocity = Vector3.ZERO
    interaction_open = false
    interaction_target = ""
    _rest_at_checkpoint()
    _save_profile()
    _show_notice("RIFT SANCTUM — CENTRAL HUB · SAVE SECURED")

## The Sanctum shares the current district's stonework.
func _texture_sanctum() -> void:
    var surfaces := {
        "ZoneFloor": ["floor_a", Color(0.55, 0.55, 0.58)],
        "BackWall": ["wall", Color(0.7, 0.7, 0.72)],
        "LeftWall": ["wall", Color(0.8, 0.8, 0.82)],
        "RightWall": ["wall", Color(0.8, 0.8, 0.82)]
    }
    for part_name in surfaces:
        var part := archive_zone.get_node_or_null(NodePath(part_name)) as MeshInstance3D
        if part != null:
            part.material_override = MapTheme.material(_stage_theme(), surfaces[part_name][0], surfaces[part_name][1])

func _exit_archive_zone() -> void:
    if not in_archive_zone:
        return
    if is_instance_valid(archive_zone):
        archive_zone.queue_free()
    archive_zone = null
    in_archive_zone = false
    _suspend_overworld_physics(false)
    if str(run_model.get("current_room_id")) == "rift_sanctum":
        run_model.call("travel_to", "guardian")
    active_room_id = "guardian"
    player.global_position = room_centers["guardian"] + Vector3(0, 0.1, -3.0)
    player.velocity = Vector3.ZERO
    interaction_open = false
    interaction_target = ""
    _show_notice("CLOUDREACH — RETURNED THROUGH THE SANCTUM RIFT")

func _suspend_overworld_physics(suspended: bool) -> void:
    if not is_instance_valid(world_root):
        return
    if suspended:
        suspended_collision_states.clear()
        for collision_node in world_root.find_children("*", "CollisionObject3D", true, false):
            if collision_node is CollisionObject3D:
                suspended_collision_states.append({
                    "node": collision_node,
                    "layer": collision_node.collision_layer,
                    "mask": collision_node.collision_mask
                })
                collision_node.collision_layer = 0
                collision_node.collision_mask = 0
        world_root.visible = false
    else:
        for state in suspended_collision_states:
            var collision_node: Variant = state.get("node")
            if is_instance_valid(collision_node) and collision_node is CollisionObject3D:
                collision_node.collision_layer = int(state.get("layer", 1))
                collision_node.collision_mask = int(state.get("mask", 1))
        suspended_collision_states.clear()
        world_root.visible = true

func _build_room_gates() -> void:
    # Soft region sensors update encounter context. They do not block or teleport.
    for room_id in room_centers:
        if room_id == "entrance" or room_id == "rift_sanctum":
            continue
        var zone := Area3D.new()
        zone.name = "Region_" + room_id
        zone.position = room_centers[room_id] + Vector3(0, 1.0, 0)
        zone.collision_layer = 0
        zone.collision_mask = player.collision_layer if is_instance_valid(player) else 1
        zone.monitoring = true
        var collision := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        var room_size: Vector2 = room_sizes[room_id]
        shape.size = Vector3(maxf(16.0, room_size.x - 3.0), 3.0, maxf(16.0, room_size.y - 3.0))
        collision.shape = shape
        zone.add_child(collision)
        # Deferred: room entry spawns bodies, which is illegal while physics is flushing queries.
        zone.body_entered.connect(_on_region_body_entered.bind(room_id), CONNECT_DEFERRED)
        world_root.add_child(zone)
        room_gate_areas.append(zone)

func _on_region_body_entered(body: Node3D, room_id: String) -> void:
    if body != player or victory or active_room_id == room_id:
        return
    if not run_model.call("arrive_at", room_id):
        return
    _enter_room(room_id)
 
func _sync_room_region_from_position() -> void:
    if in_archive_zone or victory or not is_instance_valid(player):
        return
    var player_position := player.global_position
    for room_id_value in StageData.ROOM_IDS:
        var room_id := str(room_id_value)
        if room_id in ["entrance", "rift_sanctum"] or room_id == active_room_id:
            continue
        var center: Vector3 = room_centers.get(room_id, Vector3.ZERO)
        var size: Vector2 = room_sizes.get(room_id, Vector2.ZERO)
        # Polling complements Area3D signals so a missed body_entered event
        # cannot strand the player before SAFE or the Guardian encounter.
        if absf(player_position.x - center.x) > size.x * 0.46:
            continue
        if absf(player_position.z - center.z) > size.y * 0.46:
            continue
        if run_model.call("arrive_at", room_id):
            _enter_room(room_id)
        return

func _enter_room(room_id: String, initial: bool = false) -> void:
    active_room_id = room_id
    # Each room has an independent encounter stream, so revisiting or continuing
    # cannot change its enemy composition based on how many earlier rooms were rolled.
    var room_seed := int(run_model.get("seed_value")) ^ room_id.hash() ^ (int(run_model.get("stage_index")) * 104729)
    encounter_rng.seed = room_seed ^ 0xE11E5
    mastery_rng.seed = room_seed ^ 0xB055
    var count := int(run_model.call("get_room_encounter_count", room_id))
    if room_id == "checkpoint":
        _show_notice("SANCTUARY — REST, BANK & CHARACTER STATS")
    elif room_id == "guardian" and guardian_sealed():
        _show_notice("GUARDIAN SEALED — CLEAR %d MORE AREAS" % areas_left().size())
    elif room_id == "guardian":
        _show_notice("%s — DEFEAT THE GUARDIAN" % _guardian_name())
    elif room_id == "rift_sanctum":
        _show_notice("RIFT SANCTUM — BOSS SIGILS / SPECIAL MASTERY")
    elif bool(run_model.call("get_room", room_id).get("has_merchant", false)):
        _show_notice("THE WAYFARER — SUPPLIES & UPGRADES")
    elif not initial:
        _show_notice(str(run_model.call("get_stage").get("name", "CLOUDREACH")).to_upper() + " / " + room_id.replace("_", " ").to_upper())
    if not room_cleared.has(room_id):
        if room_id == "guardian":
            pass
        elif count > 0:
            room_cleared[room_id] = false
            var composition: Array = run_model.call("get_room_encounter_composition", room_id)
            for index in range(count):
                var spawn: Vector3 = _environmental_spawn_position(room_id, index, count)
                var role: Dictionary = composition[index] if index < composition.size() else {}
                _spawn_stage_enemy(
                    spawn,
                    false,
                    bool(role.get("is_miniboss", false)),
                    true,
                    role
                )
                enemies[-1].set_meta("home_room", room_id)
        else:
            room_cleared[room_id] = true
    if room_id == "guardian":
        _wake_guardian()
    # Reaching SAFE always secures the campaign, whatever is left uncleared.
    if room_id == "checkpoint":
        var first := not bool(run_model.get("checkpoint_activated"))
        if bool(run_model.call("activate_checkpoint")) and _save_profile():
            audio_manager.call("play_sfx", "camp")
            _show_notice("SAFE ZONE — PROGRESS SAVED" if not first else "FIRST SAFE ARRIVAL — CAMPAIGN AUTOSAVED")
    _refresh_run_ui()

## Combat areas that still hold the Guardian's seal shut.
func areas_left() -> Array[String]:
    var left: Array[String] = []
    var purged: Array = run_model.get("purged_rooms")
    for room_id in ["combat_01", "junction", "west_gallery", "east_foundry", "elite"]:
        if not purged.has(room_id) and int(run_model.call("get_room_encounter_count", room_id)) > 0:
            left.append(room_id)
    return left

func guardian_sealed() -> bool:
    if bool(run_model.get("boss_defeated")) or (run_model.get("purged_rooms") as Array).has("seal_broken"):
        return false
    return not areas_left().is_empty()

## Spawns the Guardian whenever the player is in its room and it is missing.
func _wake_guardian() -> void:
    if bool(run_model.get("boss_defeated")):
        room_cleared["guardian"] = true
        return
    if guardian_sealed():
        return
    for enemy in enemies:
        if is_instance_valid(enemy) and bool(enemy.get("is_boss")) and not enemy.is_queued_for_deletion():
            return
    room_cleared["guardian"] = false
    _spawn_stage_enemy(room_centers["guardian"] + Vector3(0, 0, -2.0), true)

## Marks an area purged once the last of its own hostiles falls.
func _note_area_progress(fallen: Node3D) -> void:
    var home := str(fallen.get_meta("home_room", ""))
    if home.is_empty():
        return
    for enemy in enemies:
        if enemy != fallen and is_instance_valid(enemy) and str(enemy.get_meta("home_room", "")) == home and not enemy.is_queued_for_deletion():
            return
    room_cleared[home] = true
    var purged: Array = run_model.get("purged_rooms")
    if purged.has(home) or purged.has("seal_broken"):
        return
    purged.append(home)
    if areas_left().is_empty():
        purged.append("seal_broken")
        audio_manager.call("play_sfx", "rift")
        _show_notice("GUARDIAN SEAL BROKEN")
        if active_room_id == "guardian":
            _wake_guardian()
    else:
        _show_notice("AREA SECURED — %d LEFT" % areas_left().size())

func _room_has_been_cleared(room_id: String) -> bool:
    return bool(room_cleared.get(room_id, false)) and room_id != "guardian"

func _environmental_spawn_position(room_id: String, index: int, count: int) -> Vector3:
    var center: Vector3 = room_centers[room_id]
    # Place enemies around recognizable cover/landmarks, not in the player's face.
    var cover_offset := Vector3(0, 0, -6.0)
    match room_id:
        "west_gallery":
            cover_offset = Vector3(0, 0, -7.0)
        "east_foundry":
            cover_offset = Vector3(0, 0, -8.0)
        "elite":
            cover_offset = Vector3(0, 0, -7.5)
        "guardian":
            cover_offset = Vector3(0, 0, -8.0)
        "junction":
            cover_offset = Vector3(0, 0, -6.5)
    var base := center + cover_offset
    var angle := TAU * float(index) / float(maxi(1, count)) + encounter_rng.randf_range(-0.32, 0.32)
    var side_step := Vector3(cos(angle), 0, sin(angle)) * encounter_rng.randf_range(2.4, 3.8)
    return base + side_step

func _spawn_stage_enemy(at: Vector3, boss: bool, miniboss: bool = false, environmental: bool = false, encounter_role: Dictionary = {}) -> void:
    var enemy: Variant = CharacterBody3D.new()
    enemy.set_script(load("res://scripts/enemy_3d.gd"))
    enemy.game = self
    enemy.target = player
    enemy.position = at
    enemy.is_boss = boss
    enemy.is_miniboss = miniboss
    enemy.look_variant = look_counter
    look_counter += 1
    if boss or miniboss:
        enemy.is_ranged = false
    elif encounter_role.has("is_ranged"):
        enemy.is_ranged = bool(encounter_role.get("is_ranged"))
    else:
        enemy.is_ranged = encounter_rng.randf() < (0.30 + float(run_model.get("stage_index")) * 0.04)
    enemy.encounter_role_id = "rift_warden" if boss else ("miniboss" if miniboss else str(encounter_role.get("role_id", "marksman" if enemy.is_ranged else "frontline")))
    var vigor_pool: Array = run_model.call("get_zone_vigor_pool")
    var available_vigors: Array[String] = []
    for vigor_id in vigor_pool:
        if not unlocked_vigors.has(str(vigor_id)):
            available_vigors.append(str(vigor_id))
    var firearm_pool: Array = run_model.call("get_zone_firearm_pool")
    # Equipment is assigned only to archetypes that actually carry/use it.
    # The equipped item is the sole source of its matching equipment drop.
    enemy.firearm_id = ""
    enemy.vigor_id = ""
    if boss:
        boss_loadout_rng.seed = int(run_model.get("seed_value")) ^ (int(run_model.get("stage_index")) * 130363) ^ 0xB055
        var current_stage := int(run_model.get("stage_index"))
        # Cloudreach teaches both starter Vigors deliberately: the roaming
        # miniboss carries Devil's Kiss and the Rift Warden carries Possession.
        # Later stages retain the seeded firearm/Vigor loadout roll.
        if current_stage == 0 and not unlocked_vigors.has("possession"):
            enemy.vigor_id = "possession"
        elif boss_loadout_rng.randf() < 0.5 and not firearm_pool.is_empty():
            enemy.firearm_id = str(firearm_pool[boss_loadout_rng.randi_range(0, firearm_pool.size() - 1)])
            enemy.is_ranged = true
        elif not vigor_pool.is_empty():
            enemy.vigor_id = str(vigor_pool[boss_loadout_rng.randi_range(0, vigor_pool.size() - 1)])
        elif not firearm_pool.is_empty():
            enemy.firearm_id = str(firearm_pool[0])
            enemy.is_ranged = true
    elif miniboss and not vigor_pool.is_empty():
        var reward_pool: Array = available_vigors if not available_vigors.is_empty() else vigor_pool
        if int(run_model.get("stage_index")) == 0 and not unlocked_vigors.has("devils_kiss"):
            enemy.vigor_id = "devils_kiss"
        else:
            enemy.vigor_id = str(reward_pool[encounter_rng.randi_range(0, reward_pool.size() - 1)])
    elif enemy.is_ranged and not firearm_pool.is_empty():
        enemy.firearm_id = str(firearm_pool[encounter_rng.randi_range(0, firearm_pool.size() - 1)])
    var stage_level := int(run_model.get("stage_index"))
    var difficulty_scale := float(run_model.call("get_zone_difficulty_scale"))
    enemy.health = int(round((104.0 if boss else (78.0 if miniboss else 24.0)) * difficulty_scale))
    enemy.move_speed = (1.55 if boss else (1.8 if miniboss else (1.9 if enemy.is_ranged else 2.25))) * (1.0 + float(stage_level) * 0.055)
    enemy.ranged_attack_damage = int(round(float(7 + stage_level * 2) * difficulty_scale))
    enemy.enemy_damage_scale = difficulty_scale
    enemy.archetype_id = _stage_enemy_archetype(stage_level, bool(enemy.is_ranged), miniboss, boss)
    enemy.stage_index = stage_level
    enemy.scale = Vector3(1.55, 1.55, 1.55) if boss else (Vector3(1.22, 1.22, 1.22) if miniboss else Vector3.ONE)
    add_child(enemy)
    if environmental:
        var entry_direction: Vector3 = (at - room_centers[active_room_id]).normalized()
        if entry_direction.is_zero_approx():
            entry_direction = Vector3(0, 0, -1)
        var entry_position: Vector3 = at + entry_direction * 2.8 + Vector3(0, -0.45, 0)
        enemy.call("begin_environmental_spawn", entry_position, at)
    if miniboss:
        var vigor_title := Label3D.new()
        vigor_title.name = "MinibossVigorTitle"
        vigor_title.text = Arsenal.vigor_name(str(enemy.vigor_id)).to_upper()
        vigor_title.font_size = 28
        vigor_title.pixel_size = 0.006
        vigor_title.position = Vector3(0, 2.8, 0)
        vigor_title.modulate = HUD_NOTICE_COLOR
        vigor_title.outline_size = 8
        vigor_title.outline_modulate = HUD_TEXT_OUTLINE
        enemy.add_child(vigor_title)
    enemies.append(enemy)
func _stage_enemy_archetype(stage_level: int, ranged: bool, miniboss: bool, boss: bool) -> String:
    if boss:
        return "rift_warden"
    if miniboss:
        return ["cinder_champion", "gilded_enforcer", "undertow_reaver", "rift_harbinger"][clampi(stage_level, 0, 3)]
    var archetypes := [
        ["cloudreach_guard", "cloudreach_marksman"],
        ["gilded_enforcer", "gilded_gunhand"],
        ["undertow_raider", "undertow_harpooner"],
        ["riftbound_stalker", "riftbound_marksman"]
    ]
    return str(archetypes[clampi(stage_level, 0, 3)][1 if ranged else 0])

func _has_live_enemies() -> bool:
    for enemy in enemies:
        if is_instance_valid(enemy):
            return true
    return false

func _roll_boss_progression_reward(enemy_firearm: String, enemy_vigor: String) -> Dictionary:
    var next_stage := int(run_model.get("stage_index")) + 1
    if next_stage >= int(run_model.call("get_stage_count")):
        return {}
    var reward_rng := RandomNumberGenerator.new()
    reward_rng.seed = int(run_model.get("seed_value")) ^ (int(run_model.get("stage_index")) * 130363) ^ 0xB055
    reward_rng.randf() # Consume the boss loadout category roll.
    if not enemy_firearm.is_empty():
        var source_pool: Array = run_model.call("get_zone_firearm_pool", next_stage)
        var owned: Array = run_model.get("run_items")
        var pool: Array[String] = []
        for item_id in source_pool:
            if not owned.has(str(item_id)):
                pool.append(str(item_id))
        if pool.is_empty() or reward_rng.randf() > 0.65:
            return {}
        return {"kind": "firearm", "id": pool[reward_rng.randi_range(0, pool.size() - 1)]}
    if not enemy_vigor.is_empty():
        var source_vigor_pool: Array = run_model.call("get_zone_vigor_pool", next_stage)
        var owned_vigors: Array = run_model.get("run_items")
        var vigor_pool: Array[String] = []
        for item_id in source_vigor_pool:
            if not owned_vigors.has(str(item_id)):
                vigor_pool.append(str(item_id))
        if vigor_pool.is_empty() or reward_rng.randf() > 0.65:
            return {}
        return {"kind": "vigor", "id": vigor_pool[reward_rng.randi_range(0, vigor_pool.size() - 1)]}
    return {}

func enemy_defeated(enemy: Node3D) -> void:
    var was_boss := bool(enemy.get("is_boss"))
    var was_miniboss := bool(enemy.get("is_miniboss"))
    var was_ranged := bool(enemy.get("is_ranged"))
    var enemy_firearm := str(enemy.get("firearm_id"))
    var enemy_vigor := str(enemy.get("vigor_id"))
    var death_position := enemy.global_position
    super.enemy_defeated(enemy)
    _note_area_progress(enemy)
    if was_boss:
        _spawn_currency(death_position + Vector3(0, 0.5, 0), LootTable.roll_currency_amount(int(run_model.get("stage_index")), currency_rng, "boss"))
        run_model.call("secure_boss_rewards")
        var reward_notice := "%s DEFEATED — BOSS SIGIL DROPPED" % _guardian_name()
        # A boss drops the Vigor it actually wielded. This was previously
        # missing, so a Vigor-equipped boss could defeat the player without
        # ever making its carried Vigor available as loot.
        if not enemy_vigor.is_empty() and not unlocked_vigors.has(enemy_vigor):
            _spawn_ground_pickup(death_position + Vector3(0, 0.0, 0.8), "vigor", enemy_vigor)
            reward_notice = "%s DEFEATED — %s DROPPED" % [_guardian_name(), Arsenal.vigor_name(enemy_vigor).to_upper()]
        var progression_reward := _roll_boss_progression_reward(enemy_firearm, enemy_vigor)
        if not progression_reward.is_empty():
            run_model.set("boss_equipment_reward_kind", str(progression_reward.get("kind", "")))
            run_model.set("boss_equipment_reward_id", str(progression_reward.get("id", "")))
            _spawn_ground_pickup(death_position + Vector3(0, 0.0, -0.8), str(progression_reward.get("kind", "")), str(progression_reward.get("id", "")))
            reward_notice += " + NEXT-STAGE %s" % str(progression_reward.get("kind", "").to_upper())
        room_cleared["guardian"] = true
        _build_archive_portal()
        _spawn_ground_pickup(death_position, "boss_sigil")
        _show_notice(reward_notice)
        return
    var currency_source := "miniboss" if was_miniboss else "enemy"
    var currency_reward := LootTable.roll_currency_amount(int(run_model.get("stage_index")), currency_rng, currency_source)
    if bool(run_model.get("special_skills").get("reapers_due", false)):
        currency_reward = int(ceil(float(currency_reward) * 1.25))
    _spawn_currency(death_position + Vector3(0, 0.5, 0), currency_reward)
    _apply_on_kill_masteries(was_miniboss)
    if was_miniboss:
        if run_model.call("claim_miniboss_vigor_reward") and not unlocked_vigors.has(enemy_vigor):
            _spawn_ground_pickup(death_position, "vigor", enemy_vigor)
            _show_notice("%s DEFEATED — VIGOR RECOVERED" % Arsenal.vigor_name(enemy_vigor).to_upper())
        else:
            # The roaming miniboss can return after SAFE rest, but its Vigor is a
            # one-time district reward. Repeat defeats yield currency + Salts.
            _spawn_ground_pickup(death_position, "salts")
            _show_notice("MINIBOSS DEFEATED — RUN CURRENCY + SALTS")
    elif was_ranged:
        var enemy_weapon: Dictionary = Arsenal.firearm(enemy_firearm)
        var ammo_type := str(enemy_weapon.get("ammo_type", "light"))
        if not unlocked_firearms.has(enemy_firearm):
            # The first firearm is guaranteed; later new guns are occasional drops.
            var guaranteed_first_firearm := unlocked_firearms.is_empty()
            if guaranteed_first_firearm or encounter_rng.randf() < ranged_firearm_drop_chance:
                _spawn_ground_pickup(death_position, "firearm", enemy_firearm)
                _show_notice("RANGED HOSTILE DOWN — %s DROPPED" % Arsenal.firearm_name(enemy_firearm).to_upper())
            else:
                _spawn_ground_pickup(death_position, "salts")
                _show_notice("RANGED HOSTILE DOWN — SALTS RECOVERED")
        else:
            var ammo_amount := int(enemy_weapon.get("pickup_ammo", Arsenal.AMMO_TYPES.get(ammo_type, {}).get("pickup", 12)))
            _spawn_ground_pickup(death_position, "ammo", ammo_type, ammo_amount)
            _show_notice("RANGED HOSTILE DOWN — %s RECOVERED" % Arsenal.ammo_name(ammo_type).to_upper())
        if not _has_live_enemies():
            room_cleared[active_room_id] = true
    else:
        if encounter_rng.randf() < 0.10:
            _spawn_ground_pickup(death_position, "health")
        if not _has_live_enemies():
            room_cleared[active_room_id] = true
            _show_notice("PATROL DEFEATED — KEEP EXPLORING")
func _spawn_currency(at: Vector3, amount: int) -> void:
    var pickup := Area3D.new()
    pickup.set_script(load("res://scripts/roguelite_pickup_3d.gd"))
    pickup.game = self
    pickup.amount = amount
    pickup.position = at
    add_child(pickup)
    run_drops.append(pickup)

func _on_run_drop_collected(drop: Node3D) -> void:
    run_drops.erase(drop)

func collect_run_currency(amount: int) -> void:
    run_model.call("collect_run_currency", amount)
    _refresh_run_ui()

func _build_roguelite_ui() -> void:
    var layer := CanvasLayer.new()
    # Keep gameplay controls above the 3D world and all scene-level canvases.
    layer.layer = 20
    add_child(layer)
    run_hud = Label.new()
    run_hud.position = Vector2(10, 20)
    run_hud.size = Vector2(340, 13)
    run_hud.add_theme_font_size_override("font_size", 6)
    _apply_text_contrast(run_hud, HUD_TEXT_COLOR, 2)
    layer.add_child(run_hud)
    ammo_hud = Label.new()
    ammo_hud.position = Vector2(10, 34)
    ammo_hud.size = Vector2(230, 12)
    ammo_hud.add_theme_font_size_override("font_size", 6)
    _apply_text_contrast(ammo_hud, HUD_ACCENT_COLOR, 2)
    layer.add_child(ammo_hud)

    # Vitals, ammo and area are drawn by the HUD overlay; the labels remain
    # the single source of their text.
    run_hud.visible = false
    ammo_hud.visible = false
    combat_hud.visible = false
    game_hud = GameHud.new()
    game_hud.setup(self)
    combat_touch_layer.get_parent().add_child(game_hud)

    room_notice = Label.new()
    room_notice.position = Vector2(120, 44)
    room_notice.size = Vector2(240, 18)
    room_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    room_notice.add_theme_font_size_override("font_size", 7)
    _apply_text_contrast(room_notice, HUD_NOTICE_COLOR, 2)
    layer.add_child(room_notice)
    room_notice.text = pending_notice

    interaction_panel = Panel.new()
    interaction_panel.position = Vector2(286, 4)
    interaction_panel.size = Vector2(188, 262)
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color("#102630")
    panel_style.border_color = Color("#c9a264")
    panel_style.set_border_width_all(2)
    panel_style.set_corner_radius_all(4)
    interaction_panel.add_theme_stylebox_override("panel", panel_style)
    layer.add_child(interaction_panel)
    interaction_panel.visible = false

    interaction_title = Label.new()
    interaction_title.position = Vector2(296, 15)
    interaction_title.size = Vector2(172, 20)
    interaction_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    interaction_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    interaction_title.add_theme_font_size_override("font_size", 8)
    _apply_text_contrast(interaction_title, HUD_ACCENT_COLOR, 2)
    layer.add_child(interaction_title)

    shop_brass_button = _stage_button(layer, "AMMO PACK · 6", Vector2(300, 48), Vector2(164, 22), _buy_brass_rounds)
    shop_tonic_button = _stage_button(layer, "VITAL TONIC · 6", Vector2(300, 84), Vector2(164, 22), _buy_tonic)
    shop_weapon_upgrade_button = _stage_button(layer, "SALT VIAL +30 · 8", Vector2(300, 120), Vector2(164, 22), _buy_salts)
    shop_ammo_button = _stage_button(layer, "AMMO BUNDLE", Vector2(300, 156), Vector2(164, 22), _buy_ammo_bundle)
    checkpoint_button = _stage_button(layer, "REST & REFILL", Vector2(300, 61), Vector2(164, 22), _activate_checkpoint)
    vitality_button = _stage_button(layer, "HP +20 · 100", Vector2(300, 86), Vector2(164, 22), _upgrade_vitality)
    salt_capacity_button = _stage_button(layer, "SALT +20 · 100", Vector2(300, 111), Vector2(164, 22), _upgrade_salt_capacity)
    shield_button = _stage_button(layer, "SHIELD +20 · 200", Vector2(300, 136), Vector2(164, 22), _upgrade_shield)
    sanctum_passive_tab = _stage_button(layer, "PASSIVE", Vector2(294, 48), Vector2(58, 23), func(): _set_sanctum_category("passive"))
    sanctum_firearms_tab = _stage_button(layer, "FIREARMS", Vector2(354, 48), Vector2(58, 23), func(): _set_sanctum_category("firearms"))
    sanctum_vigors_tab = _stage_button(layer, "VIGORS", Vector2(414, 48), Vector2(56, 23), func(): _set_sanctum_category("vigors"))
    sanctum_passive_tab.add_theme_font_size_override("font_size", 7)
    sanctum_firearms_tab.add_theme_font_size_override("font_size", 7)
    sanctum_vigors_tab.add_theme_font_size_override("font_size", 7)
    voltage_button = _stage_button(layer, "WEAPON SPECIALIST · 1", Vector2(294, 80), Vector2(172, 20), _upgrade_weapon_specialist)
    mastery_button = _stage_button(layer, "BURNING HALO · 1", Vector2(294, 102), Vector2(172, 20), _upgrade_burning_halo)
    reapers_due_button = _stage_button(layer, "REAPER'S DUE · 1", Vector2(294, 124), Vector2(172, 20), _upgrade_reapers_due)
    ammo_scavenger_button = _stage_button(layer, "AMMO SCAVENGER · 1", Vector2(294, 146), Vector2(172, 20), _upgrade_ammo_scavenger)
    salt_harvest_button = _stage_button(layer, "SALT HARVEST · 1", Vector2(294, 168), Vector2(172, 20), _upgrade_salt_harvest)
    electric_touch_button = _stage_button(layer, "ELECTRIC TOUCH · 1", Vector2(294, 190), Vector2(172, 20), _upgrade_electric_touch)
    hub_mode_button = _stage_button(layer, "LOADOUT / UPGRADES", Vector2(294, 169), Vector2(172, 20), _toggle_hub_mode)
    armory_firearms_label = Label.new()
    armory_firearms_label.position = Vector2(296, 53)
    armory_firearms_label.size = Vector2(168, 16)
    armory_firearms_label.text = "FIREARM SLOTS"
    armory_firearms_label.add_theme_font_size_override("font_size", 8)
    _apply_text_contrast(armory_firearms_label, HUD_ACCENT_COLOR, 2)
    layer.add_child(armory_firearms_label)
    loadout_firearm_one_button = _stage_button(layer, "GUN SLOT 1", Vector2(294, 72), Vector2(172, 28), func(): _cycle_loadout_firearm(0))
    loadout_firearm_two_button = _stage_button(layer, "GUN SLOT 2", Vector2(294, 103), Vector2(172, 28), func(): _cycle_loadout_firearm(1))
    armory_vigors_label = Label.new()
    armory_vigors_label.position = Vector2(296, 143)
    armory_vigors_label.size = Vector2(168, 16)
    armory_vigors_label.text = "VIGOR SLOTS"
    armory_vigors_label.add_theme_font_size_override("font_size", 8)
    _apply_text_contrast(armory_vigors_label, HUD_ACCENT_COLOR, 2)
    layer.add_child(armory_vigors_label)
    loadout_vigor_one_button = _stage_button(layer, "VIGOR SLOT 1", Vector2(294, 162), Vector2(172, 28), func(): _cycle_loadout_vigor(0))
    loadout_vigor_two_button = _stage_button(layer, "VIGOR SLOT 2", Vector2(294, 193), Vector2(172, 28), func(): _cycle_loadout_vigor(1))
    hub_weapon_one_button = _stage_button(layer, "UPGRADE TARGET", Vector2(294, 88), Vector2(172, 28), _cycle_hub_weapon_selection)
    hub_weapon_two_button = _stage_button(layer, "UPGRADE FIREARM", Vector2(294, 120), Vector2(172, 28), _upgrade_selected_hub_weapon)
    hub_vigor_select_button = _stage_button(layer, "SELECT VIGOR", Vector2(294, 88), Vector2(172, 28), _cycle_hub_vigor_selection)
    hub_vigor_ability_button = _stage_button(layer, "VIGOR ABILITY", Vector2(294, 120), Vector2(172, 28), _upgrade_selected_hub_vigor)
    chronicle_save_button = _stage_button(layer, "SAVE CHRONICLE", Vector2(294, 194), Vector2(172, 26), _save_at_chronicle_desk)
    next_district_button = _stage_button(layer, "NEXT DISTRICT", Vector2(294, 100), Vector2(172, 30), _advance_stage)
    close_interaction_button = _stage_button(layer, "CLOSE", Vector2(294, 230), Vector2(172, 24), _close_interaction)
    reload_button = _stage_button(layer, "RELOAD", Vector2.ZERO, Vector2(56, 22), reload_firearm)
    reload_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    firearm_cycle_button = _stage_button(layer, "GUN", Vector2.ZERO, Vector2(64, 22), _on_firearm_cycle_button_pressed)
    firearm_cycle_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    firearm_cycle_button.button_down.connect(_on_firearm_cycle_button_down)
    firearm_cycle_button.button_up.connect(_on_firearm_cycle_button_up)
    vigor_cycle_button = _stage_button(layer, "VIGOR", Vector2.ZERO, Vector2(64, 22), _on_vigor_cycle_button_pressed)
    vigor_cycle_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    vigor_cycle_button.button_down.connect(_on_vigor_cycle_button_down)
    vigor_cycle_button.button_up.connect(_on_vigor_cycle_button_up)
    # The card draws the face; the caption stays as the button's accessible state.
    for pair in [[firearm_cycle_button, "firearm"], [vigor_cycle_button, "vigor"]]:
        var cycle: Button = pair[0]
        cycle.clip_text = true
        for slot in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color", "font_hover_pressed_color", "font_outline_color"]:
            cycle.add_theme_color_override(slot, Color.TRANSPARENT)
        cycle.add_child(SwapCard.new(self, str(pair[1])))
    firearm_hold_timer = Timer.new()
    firearm_hold_timer.name = "FirearmPickupHoldTimer"
    firearm_hold_timer.one_shot = true
    firearm_hold_timer.wait_time = 0.48
    add_child(firearm_hold_timer)
    firearm_hold_timer.timeout.connect(_on_firearm_hold_timeout)
    vigor_hold_timer = Timer.new()
    vigor_hold_timer.name = "VigorPickupHoldTimer"
    vigor_hold_timer.one_shot = true
    vigor_hold_timer.wait_time = 0.48
    add_child(vigor_hold_timer)
    vigor_hold_timer.timeout.connect(_on_vigor_hold_timeout)
    interact_button = _stage_button(layer, "INTERACT", Vector2.ZERO, Vector2(104, 34), _interact)
    interact_button.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    interact_button.visible = false
    # Reflow the action dock against the live logical viewport. This avoids
    # relying on fixed pixel coordinates across tablet aspect ratios.
    if not get_viewport().size_changed.is_connected(_layout_mobile_action_controls):
        get_viewport().size_changed.connect(_layout_mobile_action_controls)
    _layout_mobile_action_controls()
    call_deferred("_layout_mobile_action_controls")
    # FIRE and VOLT remain visible while locked and become active on unlock.
    _refresh_run_ui()

func _layout_mobile_action_controls() -> void:
    if not is_instance_valid(reload_button) or not is_instance_valid(interact_button):
        return
    # Re-apply explicit anchor offsets after Android resolves its real viewport.
    # The game uses a 480x270 logical canvas, including on 1340x800 tablets.
    var viewport_size: Vector2 = get_viewport().get_visible_rect().size
    if is_instance_valid(combat_touch_layer):
        combat_touch_layer.visible = true
        var touch_canvas := combat_touch_layer.get_parent() as CanvasLayer
        if is_instance_valid(touch_canvas):
            touch_canvas.layer = 19
        # action: [centre, radius]; arranged in the right thumb's arc.
        var w := viewport_size.x
        var h := viewport_size.y
        var touch_layout := {
            "fire": [Vector2(w - 36.0, h - 36.0), 29.0],
            "attack": [Vector2(w - 92.0, h - 29.0), 24.0],
            "dodge": [Vector2(w - 86.0, h - 79.0), 22.0],
            "volt": [Vector2(w - 31.0, h - 93.0), 24.0]
        }
        for action_name in touch_layout:
            var center: Vector2 = touch_layout[action_name][0]
            var radius: float = touch_layout[action_name][1]
            var touch_button := combat_touch_layer.get_node_or_null("Touch_" + action_name) as TouchScreenButton
            var touch_label := combat_touch_layer.get_node_or_null("Label_" + action_name) as Label
            if is_instance_valid(touch_button):
                touch_button.texture_normal = load("res://assets/ui/btn_%s.png" % action_name)
                touch_button.texture_pressed = load("res://assets/ui/btn_%s_down.png" % action_name)
                touch_button.visible = true
                touch_button.scale = Vector2.ONE * (radius / 48.0)
                # TouchScreenButton is positioned by its top-left corner.
                touch_button.position = center - Vector2.ONE * radius
            if is_instance_valid(touch_label):
                touch_label.add_theme_font_override("font", HudArt.font("bold"))
                touch_label.add_theme_font_size_override("font_size", 7)
                touch_label.position = center + Vector2(-radius, radius * 0.28)
                touch_label.size = Vector2(radius * 2.0, 11.0)
                touch_label.visible = true
    # Compact utility controls stacked in the upper-right corner.
    var switches := [
        [reload_button, Rect2(viewport_size.x - 60.0, viewport_size.y - 170.0, 56.0, 21.0)],
        [firearm_cycle_button, Rect2(viewport_size.x - 92.0, viewport_size.y - 145.0, 42.0, 22.0)],
        [vigor_cycle_button, Rect2(viewport_size.x - 46.0, viewport_size.y - 145.0, 42.0, 22.0)]
    ]
    for entry in switches:
        var control: Button = entry[0]
        var rect: Rect2 = entry[1]
        control.set_anchors_preset(Control.PRESET_TOP_LEFT)
        control.custom_minimum_size = rect.size
        control.position = rect.position
        control.size = rect.size
    interact_button.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    interact_button.offset_left = -52.0
    # Contextual Interact appears only while a valid nearby target exists.
    interact_button.offset_top = -100.0
    interact_button.offset_right = 52.0
    interact_button.offset_bottom = -68.0
    # Keep every contextual control above the inherited touch pad and world UI.
    for control in [reload_button, firearm_cycle_button, vigor_cycle_button, interact_button]:
        control.z_index = 50
        control.mouse_filter = Control.MOUSE_FILTER_STOP

func _apply_text_contrast(control: Control, text_color: Color, outline_size: int = 2) -> void:
    control.add_theme_color_override("font_color", text_color)
    control.add_theme_color_override("font_outline_color", HUD_TEXT_OUTLINE)
    control.add_theme_constant_override("outline_size", outline_size)

func _stage_button(parent: Node, caption: String, at: Vector2, dimensions: Vector2, action: Callable) -> Button:
    var button := Button.new()
    button.text = caption
    button.position = at
    button.size = dimensions
    button.custom_minimum_size = dimensions
    button.add_theme_font_override("font", HudArt.font("bold"))
    button.add_theme_font_size_override("font_size", 8)
    _apply_text_contrast(button, HUD_TEXT_COLOR, 2)
    button.add_theme_color_override("font_disabled_color", Color("#C8D3D8"))
    button.add_theme_color_override("font_outline_color", HUD_TEXT_OUTLINE)
    button.add_theme_constant_override("outline_size", 2)
    button.focus_mode = Control.FOCUS_NONE
    button.z_index = 30
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#0e1b2c")
    style.border_color = Color("#b8893e")
    style.set_border_width_all(1)
    style.set_corner_radius_all(6)
    style.corner_detail = 1 # chamfered Art Deco corners
    button.add_theme_stylebox_override("normal", style)
    button.add_theme_stylebox_override("hover", style)
    button.add_theme_stylebox_override("pressed", style)
    button.add_theme_stylebox_override("disabled", style)
    button.pressed.connect(action)
    parent.add_child(button)
    return button

func _buy_brass_rounds() -> void:
    if not _is_merchant_room() or not fire_unlocked:
        _show_notice("FIND A FIREARM AND MERCHANT")
        return
    var firearm := Arsenal.firearm(current_firearm_id)
    var ammo_type := str(firearm.get("ammo_type", "pistol"))
    var amount := int(Arsenal.AMMO_TYPES[ammo_type].get("pickup", 12))
    var cost := _ammo_shop_cost(ammo_type)
    if int(ammo_reserves.get(ammo_type, 0)) >= _ammo_reserve_cap(ammo_type):
        _show_notice("AMMO RESERVE ALREADY FULL")
    elif run_model.call("spend_run_currency", cost):
        ammo_reserves[ammo_type] = mini(_ammo_reserve_cap(ammo_type), int(ammo_reserves.get(ammo_type, 0)) + amount)
        _show_notice("%s +%d" % [Arsenal.ammo_name(ammo_type).to_upper(), amount])
    else:
        _show_notice("AMMO COST %d RUN CURRENCY" % cost)
    _refresh_run_ui()

func _buy_tonic() -> void:
    if not _is_merchant_room():
        _show_notice("NO MERCHANT IN THIS ROOM")
        return
    if run_model.call("buy_shop_item", 6, "tonic"):
        player_health = mini(_max_player_health(), player_health + 35)
        _show_notice("TONIC USED — HEALTH RESTORED")
    else:
        _show_notice("NOT ENOUGH RUN CURRENCY")
    _refresh_run_ui()

func _buy_salts() -> void:
    if not _is_merchant_room():
        _show_notice("NO MERCHANT IN THIS ROOM")
        return
    if salts >= _max_salts():
        _show_notice("SALT RESERVE ALREADY FULL")
    elif run_model.call("spend_run_currency", 8):
        salts = mini(_max_salts(), salts + 30)
        _show_notice("SALT VIAL — +30 SALTS")
    else:
        _show_notice("SALT VIAL COSTS 8 RUN CURRENCY")
    _refresh_run_ui()

func _buy_ammo_bundle() -> void:
    if not _is_merchant_room() or not fire_unlocked:
        _show_notice("FIND A FIREARM AND MERCHANT")
        return
    var firearm := Arsenal.firearm(current_firearm_id)
    var ammo_type := str(firearm.get("ammo_type", "pistol"))
    var amount := int(firearm.get("pickup_ammo", 12)) * 2
    var cost := int(ceil(float(_ammo_shop_cost(ammo_type)) * 1.7))
    if int(ammo_reserves.get(ammo_type, 0)) >= _ammo_reserve_cap(ammo_type):
        _show_notice("AMMO RESERVE ALREADY FULL")
    elif run_model.call("spend_run_currency", cost):
        ammo_reserves[ammo_type] = mini(_ammo_reserve_cap(ammo_type), int(ammo_reserves.get(ammo_type, 0)) + amount)
        _show_notice("AMMO BUNDLE — %s +%d" % [Arsenal.ammo_name(ammo_type).to_upper(), amount])
    else:
        _show_notice("AMMO BUNDLE COST %d" % cost)
    _refresh_run_ui()

func _ammo_shop_cost(ammo_type: String) -> int:
    return int({"pistol":6, "light":7, "shells":7, "rifle":8, "heavy":10, "explosive":14}.get(ammo_type, 8))

func _is_merchant_room() -> bool:
    return bool(run_model.call("get_room", active_room_id).get("has_merchant", false))

func _activate_checkpoint() -> void:
    if active_room_id != "checkpoint":
        _show_notice("CHECKPOINT IS NOT HERE")
        return
    run_model.call("activate_checkpoint")
    _rest_at_checkpoint()
    _save_profile()
    _show_notice("RESTED — HOSTILES & CONTAINERS RESET")
    _refresh_run_ui()

func _rest_at_checkpoint() -> void:
    # Bonfire behaviour: all ordinary hostiles and destructibles return.
    # A defeated guardian is a permanent world-state change and stays defeated.
    for enemy in enemies.duplicate():
        if is_instance_valid(enemy):
            enemy.queue_free()
    enemies.clear()
    # Drop the previous district's sprite sheets so memory does not pile up on phones.
    SpriteActor.clear_cache()
    room_cleared.clear()
    if bool(run_model.get("boss_defeated")):
        room_cleared["guardian"] = true
    if active_room_id == "checkpoint":
        run_model.call("reroll_stage_content")
        _seed_run_random_streams()
        for old_name in ["TRAVELLING_MERCHANT_STALL", "MerchantRoomDressing"]:
            var old_node := world_root.find_child(old_name, false, false)
            if old_node != null:
                # Free the name now so the replacement can take it.
                old_node.name = old_name + "_old"
                old_node.queue_free()
        var new_merchant_id := str(run_model.get("merchant_room_id"))
        _build_merchant_stall(room_centers[new_merchant_id])
        _populate_stage_loot()
    else:
        _restore_stage_loot()
    _ensure_boss_sigil_drop()
    player_health = _max_player_health()
    salts = _max_salts()
    shield_value = _max_shield()
    shield_regen_delay_remaining = 0.0
    player.velocity = Vector3.ZERO
    interaction_open = false
    _show_notice("SANCTUARY RESTED — HP RESTORED")

func _ensure_boss_sigil_drop() -> void:
    if not bool(run_model.get("boss_defeated")):
        return
    if not bool(run_model.get("boss_skill_point_awarded")):
        var has_sigil := false
        for drop in run_drops:
            if is_instance_valid(drop) and str(drop.get("item_kind")) == "boss_sigil":
                has_sigil = true
                break
        if not has_sigil:
            _spawn_ground_pickup(room_centers["guardian"] + Vector3(0, 0.7, -2.0), "boss_sigil")
    var reward_id := str(run_model.get("boss_equipment_reward_id"))
    var reward_kind := str(run_model.get("boss_equipment_reward_kind"))
    if reward_id.is_empty() or reward_kind.is_empty() or run_model.get("run_items").has(reward_id):
        return
    for drop in run_drops:
        if is_instance_valid(drop) and str(drop.get("item_kind")) == reward_kind and str(drop.get("item_id")) == reward_id:
            return
    _spawn_ground_pickup(room_centers["guardian"] + Vector3(0, 0.7, -3.2), reward_kind, reward_id)

func _max_player_health() -> int:
    return 100 + int(run_model.get("permanent_upgrades").get("vitality", 0)) * 20

func _max_salts() -> int:
    return 100 + int(run_model.get("permanent_upgrades").get("salt_capacity", 0)) * 20

func _max_shield() -> float:
    # Shield is absent at campaign start. The first SAFEZONE purchase grants
    # the first 20-point shield pool; each later rank adds another 20.
    return float(run_model.get("permanent_upgrades").get("shield", 0)) * 20.0

func _upgrade_vitality() -> void:
    var cost := int(run_model.call("permanent_upgrade_cost", "vitality"))
    if run_model.call("purchase_permanent_upgrade", "vitality"):
        player_health = mini(_max_player_health(), player_health + 20)
        _save_profile()
        _show_notice("MAX HP +20 · RANK %d" % int(run_model.get("permanent_upgrades").get("vitality")))
    else:
        _show_notice("HP UPGRADE COST %d · BANKED %d" % [cost, int(run_model.get("banked_currency"))])
    _refresh_run_ui()

func _upgrade_salt_capacity() -> void:
    var cost := int(run_model.call("permanent_upgrade_cost", "salt_capacity"))
    if run_model.call("purchase_permanent_upgrade", "salt_capacity"):
        salts = mini(_max_salts(), salts + 20)
        _save_profile()
        _show_notice("MAX SALTS +20 · RANK %d" % int(run_model.get("permanent_upgrades").get("salt_capacity")))
    else:
        _show_notice("SALT UPGRADE COST %d · BANKED %d" % [cost, int(run_model.get("banked_currency"))])
    _refresh_run_ui()

func _upgrade_shield() -> void:
    var cost := int(run_model.call("permanent_upgrade_cost", "shield"))
    if run_model.call("purchase_permanent_upgrade", "shield"):
        shield_value = _max_shield()
        _save_profile()
        _show_notice("SHIELD CAPACITY +20 · RANK %d" % int(run_model.get("permanent_upgrades").get("shield")) )
    else:
        _show_notice("SHIELD COST %d · BANKED %d · MAX 5" % [cost, int(run_model.get("banked_currency"))])
    _refresh_run_ui()

func _set_sanctum_category(category: String) -> void:
    if not (interaction_open and interaction_target == "sanctum"):
        return
    if category not in ["passive", "firearms", "vigors"]:
        return
    sanctum_category = category
    _refresh_run_ui()

func _toggle_hub_mode() -> void:
    hub_loadout_mode = not hub_loadout_mode
    _refresh_run_ui()

func _cycle_loadout_firearm(slot: int) -> void:
    if not (in_archive_zone and interaction_open and interaction_target == "armory"):
        return
    if unlocked_firearms.is_empty():
        _show_notice("NO COLLECTED FIREARMS")
        return
    if slot == 1 and equipped_firearms.is_empty():
        slot = 0
    var other_id: String = equipped_firearms[1 - slot] if equipped_firearms.size() > 1 else (equipped_firearms[0] if slot == 1 and equipped_firearms.size() == 1 else "")
    var available := unlocked_firearms.filter(func(id: String) -> bool: return id != other_id)
    if available.is_empty():
        return
    var current_id := equipped_firearms[slot] if equipped_firearms.size() > slot else ""
    var index := available.find(current_id)
    var next_id: String = str(available[(index + 1 + available.size()) % available.size()])
    if next_id == current_id:
        return
    var replace_index := slot if equipped_firearms.size() >= 2 else -1
    if run_model.call("equip_firearm", next_id, replace_index):
        equipped_firearms = run_model.get("equipped_firearms").duplicate()
        _ensure_ammo_for_unlocked_weapons()
        if slot == 0 or current_firearm_id not in equipped_firearms:
            current_firearm_id = next_id
            current_weapon = Arsenal.firearm_name(next_id)
        fire_unlocked = not equipped_firearms.is_empty()
        _set_action_unlocked("fire", fire_unlocked)
        _save_profile()
        _show_notice("FIREARM LOADOUT UPDATED")
    _refresh_run_ui()

func _cycle_loadout_vigor(slot: int) -> void:
    if not (in_archive_zone and interaction_open and interaction_target == "armory"):
        return
    if unlocked_vigors.is_empty():
        _show_notice("NO COLLECTED VIGORS")
        return
    if slot == 1 and equipped_vigors.is_empty():
        slot = 0
    var other_id: String = equipped_vigors[1 - slot] if equipped_vigors.size() > 1 else (equipped_vigors[0] if slot == 1 and equipped_vigors.size() == 1 else "")
    var available := unlocked_vigors.filter(func(id: String) -> bool: return id != other_id)
    if available.is_empty():
        return
    var current_id := equipped_vigors[slot] if equipped_vigors.size() > slot else ""
    var index := available.find(current_id)
    var next_id: String = str(available[(index + 1 + available.size()) % available.size()])
    if next_id == current_id:
        return
    var replace_index := slot if equipped_vigors.size() >= 2 else -1
    if run_model.call("equip_vigor", next_id, replace_index):
        equipped_vigors = run_model.get("equipped_vigors").duplicate()
        if slot == 0 or current_vigor_id not in equipped_vigors:
            current_vigor_id = next_id
        volt_unlocked = not equipped_vigors.is_empty()
        _set_action_unlocked("volt", volt_unlocked)
        _save_profile()
        _show_notice("VIGOR LOADOUT UPDATED")
    _refresh_run_ui()

func _cycle_hub_weapon_selection() -> void:
    if not (in_archive_zone and interaction_open and interaction_target == "sanctum"):
        return
    if unlocked_firearms.is_empty():
        return
    hub_selected_firearm_index = (hub_selected_firearm_index + 1) % unlocked_firearms.size()
    _refresh_run_ui()

func _upgrade_selected_hub_weapon() -> void:
    if not (in_archive_zone and interaction_open and interaction_target == "sanctum"):
        return
    if unlocked_firearms.is_empty():
        return
    _upgrade_hub_weapon(unlocked_firearms[hub_selected_firearm_index])

func _cycle_hub_vigor_selection() -> void:
    if not (in_archive_zone and interaction_open and interaction_target == "sanctum"):
        return
    if unlocked_vigors.is_empty():
        return
    hub_selected_vigor_index = (hub_selected_vigor_index + 1) % unlocked_vigors.size()
    _refresh_run_ui()

func _upgrade_selected_hub_vigor() -> void:
    if not (in_archive_zone and interaction_open and interaction_target == "sanctum"):
        return
    if unlocked_vigors.is_empty():
        return
    var vigor_id := unlocked_vigors[hub_selected_vigor_index]
    if run_model.call("purchase_vigor_ability", vigor_id, 1):
        _save_profile()
        _show_notice("%s UNLOCKED" % Arsenal.vigor_ability_name(vigor_id).to_upper())
    else:
        _show_notice("AUGMENT OWNED OR NEED 1 BOSS SKILL POINT")
    _refresh_run_ui()

func _upgrade_hub_weapon_one() -> void:
    if unlocked_firearms.size() >= 1:
        _upgrade_hub_weapon(unlocked_firearms[0])

func _upgrade_hub_weapon_two() -> void:
    if unlocked_firearms.size() >= 2:
        _upgrade_hub_weapon(unlocked_firearms[1])

func _upgrade_hub_weapon(firearm_id: String) -> void:
    var rank := int(run_model.get("weapon_upgrades").get(firearm_id, 0))
    var cost := Arsenal.weapon_upgrade_cost(rank)
    var previous_weapon := Arsenal.firearm_upgraded(firearm_id, rank)
    if run_model.call("purchase_weapon_upgrade", firearm_id):
        var upgraded_weapon := Arsenal.firearm_upgraded(firearm_id, rank + 1)
        var magazine_delta := int(upgraded_weapon.get("magazine", 8)) - int(previous_weapon.get("magazine", 8))
        magazine_ammo[firearm_id] = mini(int(upgraded_weapon.get("magazine", 8)), int(magazine_ammo.get(firearm_id, 0)) + magazine_delta)
        _save_profile()
        _show_notice("%s UPGRADED · RANK %d" % [Arsenal.firearm_name(firearm_id).to_upper(), rank + 1])
    else:
        _show_notice("ARMORY UPGRADE COST %d · BANKED %d" % [cost, int(run_model.get("banked_currency"))])
    _refresh_run_ui()

func _upgrade_weapon_specialist() -> void:
    if unlocked_firearms.is_empty():
        _show_notice("COLLECT A FIREARM FIRST")
        return
    var firearm_id := unlocked_firearms[hub_selected_firearm_index % unlocked_firearms.size()]
    var skill_id := "weapon_specialist:" + firearm_id
    if run_model.call("purchase_special_upgrade", skill_id, 1):
        _save_profile()
        _show_notice("%s SPECIALIST UNLOCKED" % Arsenal.firearm_name(firearm_id).to_upper())
    else:
        _show_notice("SPECIALIST OWNED OR NEED 1 BOSS SKILL POINT")
    _refresh_run_ui()

func _upgrade_burning_halo() -> void:
    _purchase_mastery("burning_halo", "BURNING HALO")

func _upgrade_electric_touch() -> void:
    _purchase_mastery("electric_touch", "ELECTRIC TOUCH")

func _upgrade_reapers_due() -> void:
    _purchase_mastery("reapers_due", "REAPER'S DUE")

func _upgrade_ammo_scavenger() -> void:
    _purchase_mastery("ammo_scavenger", "AMMO SCAVENGER")

func _upgrade_salt_harvest() -> void:
    _purchase_mastery("salt_harvest", "SALT HARVEST")

func _purchase_mastery(skill_id: String, display_name: String) -> void:
    if run_model.call("purchase_special_upgrade", skill_id, 1):
        _save_profile()
        _show_notice("%s UNLOCKED" % display_name)
    else:
        _show_notice("ALREADY OWNED OR NEED 1 BOSS SKILL POINT")
    _refresh_run_ui()

func _apply_on_kill_masteries(was_miniboss: bool) -> void:
    var skills: Dictionary = run_model.get("special_skills")
    if bool(skills.get("ammo_scavenger", false)) and fire_unlocked and mastery_rng.randf() < 0.20:
        var weapon: Dictionary = Arsenal.firearm(current_firearm_id)
        var ammo_type := str(weapon.get("ammo_type", "pistol"))
        ammo_reserves[ammo_type] = mini(_ammo_reserve_cap(ammo_type), int(ammo_reserves.get(ammo_type, 0)) + 1)
    if bool(skills.get("salt_harvest", false)) and mastery_rng.randf() < 0.20:
        salts = mini(_max_salts(), salts + (8 if was_miniboss else 5))
func _refresh_run_ui() -> void:
    if not is_instance_valid(run_hud):
        return
    _dim_locked_actions()
    var stage: Dictionary = run_model.call("get_stage")
    run_hud.text = "%s  HP %d/%d  S %d/%d  SH %d/%d  R %d  B %d" % [str(stage.get("name", "CLOUDREACH")).to_upper(), player_health, _max_player_health(), salts, _max_salts(), int(round(shield_value)), int(_max_shield()), int(run_model.get("run_currency")), int(run_model.get("banked_currency"))]
    if fire_unlocked:
        var firearm: Dictionary = Arsenal.firearm_upgraded(current_firearm_id, int(run_model.get("weapon_upgrades").get(current_firearm_id, 0)))
        var ammo_type := str(firearm.get("ammo_type", "pistol"))
        ammo_hud.text = "%s  %d/%d  RESERVE %d" % [current_weapon.to_upper(), int(magazine_ammo.get(current_firearm_id, int(firearm.get("magazine", 8)))), int(firearm.get("magazine", 8)), int(ammo_reserves.get(ammo_type, 0))]
    else:
        ammo_hud.text = "SKY-HOOK  ·  MELEE ONLY"
    var merchant_menu := interaction_open and interaction_target == "merchant"
    var checkpoint_menu := interaction_open and interaction_target == "checkpoint"
    var sanctum_menu := interaction_open and interaction_target == "sanctum"
    var armory_menu := interaction_open and interaction_target == "armory"
    if is_instance_valid(interaction_panel):
        interaction_panel.visible = interaction_open
        interaction_title.visible = interaction_open
        if merchant_menu:
            interaction_title.text = "THE WAYFARER"
        elif sanctum_menu:
            interaction_title.text = "RIFT SANCTUM · %d SIGILS" % int(run_model.get("boss_skill_points"))
        elif armory_menu:
            interaction_title.text = "RIFT ARMORY · %d BANK" % int(run_model.get("banked_currency"))
        elif interaction_open and interaction_target == "chronicle":
            interaction_title.text = "RIFTBOUND CHRONICLE"
        else:
            interaction_title.text = "CLOUDREACH SANCTUARY"
    if is_instance_valid(firearm_cycle_button):
        # Utility controls are contextual: hide unavailable actions entirely.
        firearm_cycle_button.visible = not interaction_open and equipped_firearms.size() >= 2
        firearm_cycle_button.disabled = false
        vigor_cycle_button.visible = not interaction_open and equipped_vigors.size() >= 2
        vigor_cycle_button.disabled = false
        var can_reload := false
        if fire_unlocked:
            var active_firearm := Arsenal.firearm_upgraded(current_firearm_id, int(run_model.get("weapon_upgrades").get(current_firearm_id, 0)))
            var ammo_type := str(active_firearm.get("ammo_type", "pistol"))
            var magazine_size := int(active_firearm.get("magazine", 8))
            var loaded_ammo := int(magazine_ammo.get(current_firearm_id, magazine_size))
            can_reload = loaded_ammo < magazine_size and int(ammo_reserves.get(ammo_type, 0)) > 0
        reload_button.visible = not interaction_open and (can_reload or reload_in_progress)
        reload_button.disabled = reload_in_progress or not can_reload
        reload_button.text = "LOADING" if reload_in_progress else "RELOAD"
        firearm_cycle_button.text = "HOLD GUN" if _has_pending_full_equipment_pickup("firearm") else "GUN"
        vigor_cycle_button.text = "HOLD VIGOR" if _has_pending_full_equipment_pickup("vigor") else "VIGOR"
    if is_instance_valid(shop_brass_button):
        shop_brass_button.visible = merchant_menu
        shop_tonic_button.visible = merchant_menu
        shop_weapon_upgrade_button.visible = merchant_menu
        shop_ammo_button.visible = merchant_menu
        shop_weapon_upgrade_button.text = "SALT VIAL +30 · 8"
        var equipped_ammo_type := str(Arsenal.firearm(current_firearm_id).get("ammo_type", "pistol"))
        shop_brass_button.text = "AMMO PACK · %d" % _ammo_shop_cost(equipped_ammo_type) if fire_unlocked else "AMMO PACK · FIND GUN"
        shop_ammo_button.text = "AMMO BUNDLE · %d" % int(ceil(float(_ammo_shop_cost(equipped_ammo_type)) * 1.7)) if fire_unlocked else "AMMO BUNDLE · FIND GUN"
        checkpoint_button.visible = checkpoint_menu
        chronicle_save_button.visible = interaction_open and interaction_target == "chronicle"
        if is_instance_valid(next_district_button):
            next_district_button.visible = false # Travel goes through the rift door.
            next_district_button.text = "NEXT DISTRICT" if int(run_model.get("stage_index")) < int(run_model.call("get_stage_count")) - 1 else "COMPLETE RUN"
        vitality_button.visible = checkpoint_menu
        salt_capacity_button.visible = checkpoint_menu
        shield_button.visible = checkpoint_menu
        sanctum_passive_tab.visible = sanctum_menu
        sanctum_firearms_tab.visible = sanctum_menu
        sanctum_vigors_tab.visible = sanctum_menu
        sanctum_passive_tab.modulate = Color("#f2d49a") if sanctum_category == "passive" else Color("#ffffff")
        sanctum_firearms_tab.modulate = Color("#f2d49a") if sanctum_category == "firearms" else Color("#ffffff")
        sanctum_vigors_tab.modulate = Color("#f2d49a") if sanctum_category == "vigors" else Color("#ffffff")
        voltage_button.visible = sanctum_menu and sanctum_category == "passive"
        mastery_button.visible = sanctum_menu and sanctum_category == "passive"
        reapers_due_button.visible = sanctum_menu and sanctum_category == "passive"
        ammo_scavenger_button.visible = sanctum_menu and sanctum_category == "passive"
        salt_harvest_button.visible = sanctum_menu and sanctum_category == "passive"
        electric_touch_button.visible = sanctum_menu and sanctum_category == "passive"
        var skills: Dictionary = run_model.get("special_skills")
        var selected_specialist := "weapon_specialist:" + (unlocked_firearms[hub_selected_firearm_index % unlocked_firearms.size()] if not unlocked_firearms.is_empty() else "")
        voltage_button.text = "WEAPON SPECIALIST · OWNED" if bool(skills.get(selected_specialist, false)) else "WEAPON SPECIALIST · 1 SP"
        voltage_button.disabled = bool(skills.get(selected_specialist, false)) or unlocked_firearms.is_empty()
        mastery_button.text = "BURNING HALO · OWNED" if bool(skills.get("burning_halo", false)) else "BURNING HALO · 1 SP"
        mastery_button.disabled = bool(skills.get("burning_halo", false))
        reapers_due_button.text = "REAPER'S DUE · OWNED" if bool(skills.get("reapers_due", false)) else "REAPER'S DUE · 1 SP"
        reapers_due_button.disabled = bool(skills.get("reapers_due", false))
        ammo_scavenger_button.text = "AMMO SCAVENGER · OWNED" if bool(skills.get("ammo_scavenger", false)) else "AMMO SCAVENGER · 1 SP"
        ammo_scavenger_button.disabled = bool(skills.get("ammo_scavenger", false))
        salt_harvest_button.text = "SALT HARVEST · OWNED" if bool(skills.get("salt_harvest", false)) else "SALT HARVEST · 1 SP"
        salt_harvest_button.disabled = bool(skills.get("salt_harvest", false))
        electric_touch_button.text = "ELECTRIC TOUCH · OWNED" if bool(skills.get("electric_touch", false)) else "ELECTRIC TOUCH · 1 SP"
        electric_touch_button.disabled = bool(skills.get("electric_touch", false))
        # The Armory is strictly for equipment loadout management.
        # All firearm and Vigor upgrades live at the post-boss Skill Sanctum.
        hub_mode_button.visible = false
        armory_firearms_label.visible = armory_menu
        armory_vigors_label.visible = armory_menu
        var show_loadout := armory_menu
        loadout_firearm_one_button.visible = show_loadout
        loadout_firearm_two_button.visible = show_loadout
        loadout_vigor_one_button.visible = show_loadout
        loadout_vigor_two_button.visible = show_loadout
        loadout_firearm_one_button.text = "GUN 1 · " + (Arsenal.firearm_name(equipped_firearms[0]).to_upper().substr(0, 12) if equipped_firearms.size() > 0 else "EMPTY")
        loadout_firearm_two_button.text = "GUN 2 · " + (Arsenal.firearm_name(equipped_firearms[1]).to_upper().substr(0, 12) if equipped_firearms.size() > 1 else "EMPTY")
        loadout_vigor_one_button.text = "VIGOR 1 · " + (Arsenal.vigor_name(equipped_vigors[0]).to_upper().substr(0, 12) if equipped_vigors.size() > 0 else "EMPTY")
        loadout_vigor_two_button.text = "VIGOR 2 · " + (Arsenal.vigor_name(equipped_vigors[1]).to_upper().substr(0, 12) if equipped_vigors.size() > 1 else "EMPTY")
        hub_weapon_one_button.visible = sanctum_menu and sanctum_category == "firearms" and not unlocked_firearms.is_empty()
        hub_weapon_two_button.visible = sanctum_menu and sanctum_category == "firearms" and not unlocked_firearms.is_empty()
        hub_vigor_select_button.visible = sanctum_menu and sanctum_category == "vigors" and not unlocked_vigors.is_empty()
        hub_vigor_ability_button.visible = sanctum_menu and sanctum_category == "vigors" and not unlocked_vigors.is_empty()
        if not unlocked_firearms.is_empty():
            hub_selected_firearm_index = clampi(hub_selected_firearm_index, 0, unlocked_firearms.size() - 1)
            var selected_firearm := unlocked_firearms[hub_selected_firearm_index]
            var firearm_rank := int(run_model.get("weapon_upgrades").get(selected_firearm, 0))
            hub_weapon_one_button.text = "TARGET: " + Arsenal.firearm_name(selected_firearm).to_upper().substr(0, 10)
            hub_weapon_two_button.text = "UPGRADE +%d · %d" % [firearm_rank, Arsenal.weapon_upgrade_cost(firearm_rank)]
            hub_weapon_two_button.disabled = firearm_rank >= 3
        if not unlocked_vigors.is_empty():
            hub_selected_vigor_index = clampi(hub_selected_vigor_index, 0, unlocked_vigors.size() - 1)
            var selected_vigor := unlocked_vigors[hub_selected_vigor_index]
            var ability_owned := bool(run_model.get("vigor_abilities").get(selected_vigor, false))
            hub_vigor_select_button.text = "VIGOR: " + Arsenal.vigor_name(selected_vigor).to_upper().substr(0, 13)
            hub_vigor_ability_button.text = "AUGMENT OWNED" if ability_owned else Arsenal.vigor_ability_name(selected_vigor).to_upper().substr(0, 16) + " · 1 SP"
            hub_vigor_ability_button.disabled = ability_owned
        var hp_cost := int(run_model.call("permanent_upgrade_cost", "vitality"))
        var salt_cost := int(run_model.call("permanent_upgrade_cost", "salt_capacity"))
        var shield_cost := int(run_model.call("permanent_upgrade_cost", "shield"))
        vitality_button.text = ("HP MAX" if hp_cost < 0 else "HP +20 · %d" % hp_cost)
        salt_capacity_button.text = ("SALT MAX" if salt_cost < 0 else "SALT +20 · %d" % salt_cost)
        shield_button.text = ("SHIELD MAX" if shield_cost < 0 else "SHIELD +20 · %d" % shield_cost)
        vitality_button.disabled = hp_cost < 0
        salt_capacity_button.disabled = salt_cost < 0
        shield_button.disabled = shield_cost < 0
        close_interaction_button.visible = interaction_open
func _update_interaction_target() -> void:
    var next_target := ""
    if in_archive_zone:
        if player.global_position.distance_to(Vector3(0, 0.1, 8.0)) <= 4.2:
            next_target = "archive_exit"
        elif player.global_position.distance_to(Vector3(5.0, 0.1, -2.8)) <= 3.2:
            next_target = "armory"
        elif player.global_position.distance_to(Vector3(-5.0, 0.1, -2.8)) <= 3.2:
            next_target = "chronicle"
        elif player.global_position.distance_to(Vector3(0, 0.1, -5.0)) <= 5.0:
            next_target = "sanctum"
        for door_id in DOOR_SPOTS:
            if player.global_position.distance_to(DOOR_SPOTS[door_id]) <= 2.4:
                next_target = door_id
    elif bool(run_model.get("boss_defeated")) and active_room_id == "guardian":
        var portal_position: Vector3 = room_centers["guardian"] + Vector3(0, 0.1, -8.0)
        if player.global_position.distance_to(portal_position) <= 4.2:
            next_target = "archive_portal"
    if next_target.is_empty() and not in_archive_zone and _is_merchant_room():
        var merchant_position: Vector3 = room_centers[active_room_id] + Vector3(0, 0, -5.8)
        if player.global_position.distance_to(merchant_position) <= 5.4:
            next_target = "merchant"
    if next_target.is_empty() and not in_archive_zone and active_room_id == "checkpoint":
        if player.global_position.distance_to(room_centers["checkpoint"]) <= 5.0:
            next_target = "checkpoint"
    var find_id := _sync_story_marker()
    if next_target.is_empty() and not find_id.is_empty() and player.global_position.distance_to(story_marker.global_position) <= 2.4:
        next_target = find_id
    if next_target != interaction_target:
        home_door_armed = false
        if interaction_open:
            _close_interaction()
        interaction_target = next_target
    if is_instance_valid(interact_button):
        # Show only when a usable target is inside interaction range.
        interact_button.visible = not interaction_target.is_empty() and not interaction_open
        interact_button.disabled = not interact_button.visible
        if interaction_target.is_empty():
            interact_button.text = "INTERACT"
        elif interaction_target == "merchant":
            interact_button.text = "SHOP"
        elif interaction_target == "checkpoint":
            interact_button.text = "SAFE"
        elif interaction_target == "sanctum":
            interact_button.text = "SKILLS"
        elif interaction_target == "chronicle":
            interact_button.text = "SAVE"
        elif interaction_target == "armory":
            interact_button.text = "ARMORY"
        elif interaction_target == "archive_portal":
            interact_button.text = "ENTER SANCTUM"
        elif interaction_target == "archive_exit":
            interact_button.text = "LEAVE SANCTUM"
        elif interaction_target == "rift_door":
            interact_button.text = "GO DEEPER"
        elif interaction_target == "home_door":
            interact_button.text = "GO HOME"
        elif interaction_target == "memory":
            interact_button.text = "REMEMBER"
        elif interaction_target == "survivor":
            interact_button.text = "TALK"

func _interact() -> void:
    if interaction_target.is_empty() or interaction_open:
        return
    animate_player_if_free("interact", 0.35)
    if interaction_target == "archive_portal":
        _enter_archive_zone()
        return
    if interaction_target == "archive_exit":
        _exit_archive_zone()
        return
    if interaction_target == "rift_door":
        _travel_deeper()
        return
    if interaction_target == "home_door":
        if not home_door_armed:
            home_door_armed = true
            _show_notice("HOME KEEPS UPGRADES AND BANK, LOSES WEAPONS — PRESS AGAIN")
            return
        _go_home()
        return
    if interaction_target == "memory":
        Story.add_memory(int(run_model.get("stage_index")))
        story_marker_key = "stale"
        _show_notice("A MEMORY RETURNS: A NAME TAG, AND YOUR OWN HANDWRITING")
        return
    if interaction_target == "survivor":
        Story.set_value("survivor_found", true)
        story_marker_key = "stale"
        _show_notice("TUNDE: \"LINA SENT YOU? THEN I'LL WALK OUT WHEN YOU DO.\"")
        return
    if interaction_target == "checkpoint":
        if not run_model.call("activate_checkpoint"):
            _show_notice("CHECKPOINT COULD NOT BE SECURED")
            return
        _rest_at_checkpoint()
        _save_profile()
        _show_notice("CHECKPOINT SECURED — RUN BANKED & WORLD RESET")
    elif interaction_target == "merchant":
        _show_notice("THE WAYFARER — SELECT YOUR SUPPLIES")
    elif interaction_target == "armory":
        _show_notice("RIFT ARMORY — FIREARM & VIGOR MASTERY")
    elif interaction_target == "sanctum":
        _rest_at_checkpoint()
        _save_profile()
        _show_notice("RIFT SANCTUM — SAFE POINT SECURED")
    elif interaction_target == "chronicle":
        _show_notice("RIFTBOUND CHRONICLE — YOUR JOURNEY, PRESERVED")
    interaction_open = true
    if interaction_target == "sanctum":
        sanctum_category = "passive"
    _refresh_run_ui()

func _open_equipment_pickup() -> void:
    # Kept as a compatibility entry point: a full loadout swaps the currently selected slot.
    _confirm_equipment_pickup(-1)

func _has_pending_full_equipment_pickup(kind: String) -> bool:
    if not is_instance_valid(pending_equipment_pickup):
        return false
    if str(pending_equipment_pickup.get("item_kind")) != kind:
        return false
    if not is_instance_valid(player) or player.global_position.distance_to(pending_equipment_pickup.global_position) > 2.4:
        return false
    var item_id := str(pending_equipment_pickup.get("item_id"))
    if kind == "firearm":
        return equipped_firearms.size() >= 2 and not unlocked_firearms.has(item_id)
    if kind == "vigor":
        return equipped_vigors.size() >= 2 and not unlocked_vigors.has(item_id)
    return false

func _on_firearm_cycle_button_down() -> void:
    firearm_hold_consumed = false
    if _has_pending_full_equipment_pickup("firearm") and is_instance_valid(firearm_hold_timer):
        firearm_hold_timer.start()

func _on_firearm_cycle_button_up() -> void:
    if is_instance_valid(firearm_hold_timer):
        firearm_hold_timer.stop()

func _on_firearm_cycle_button_pressed() -> void:
    if firearm_hold_consumed:
        firearm_hold_consumed = false
        return
    _on_firearm_cycle_button_up()
    _cycle_firearm()

func _on_firearm_hold_timeout() -> void:
    if _has_pending_full_equipment_pickup("firearm"):
        firearm_hold_consumed = true
        _confirm_equipment_pickup(-1)

func _on_vigor_cycle_button_down() -> void:
    vigor_hold_consumed = false
    if _has_pending_full_equipment_pickup("vigor") and is_instance_valid(vigor_hold_timer):
        vigor_hold_timer.start()

func _on_vigor_cycle_button_up() -> void:
    if is_instance_valid(vigor_hold_timer):
        vigor_hold_timer.stop()

func _on_vigor_cycle_button_pressed() -> void:
    if vigor_hold_consumed:
        vigor_hold_consumed = false
        return
    _on_vigor_cycle_button_up()
    _cycle_vigor()

func _on_vigor_hold_timeout() -> void:
    if _has_pending_full_equipment_pickup("vigor"):
        vigor_hold_consumed = true
        _confirm_equipment_pickup(-1)

func _confirm_equipment_pickup(slot_index: int = -1) -> void:
    if not is_instance_valid(pending_equipment_pickup):
        return
    var pickup := pending_equipment_pickup
    var kind := str(pickup.get("item_kind"))
    if not _has_pending_full_equipment_pickup(kind):
        return
    collect_item_pickup(kind, str(pickup.get("item_id")), int(pickup.get("amount")), slot_index)
    nearby_equipment_pickups.erase(pickup)
    _on_run_drop_collected(pickup)
    pending_equipment_pickup = null
    pickup.queue_free()
    for candidate in nearby_equipment_pickups:
        if not is_instance_valid(candidate):
            continue
        pending_equipment_pickup = candidate
        if _has_pending_full_equipment_pickup(str(candidate.get("item_kind"))):
            break
        pending_equipment_pickup = null
    _refresh_run_ui()

func _on_equipment_pickup_entered(pickup: Area3D) -> void:
    if not is_instance_valid(pickup):
        return
    if not nearby_equipment_pickups.has(pickup):
        nearby_equipment_pickups.append(pickup)
    var pickup_kind := str(pickup.get("item_kind"))
    var pickup_id := str(pickup.get("item_id"))
    var already_owned := unlocked_firearms.has(pickup_id) if pickup_kind == "firearm" else unlocked_vigors.has(pickup_id)
    var equipped_count := equipped_firearms.size() if pickup_kind == "firearm" else equipped_vigors.size()
    if already_owned or equipped_count < 2:
        collect_item_pickup(pickup_kind, pickup_id, int(pickup.get("amount")))
        nearby_equipment_pickups.erase(pickup)
        _on_run_drop_collected(pickup)
        pickup.queue_free()
        _refresh_run_ui()
        return
    if not is_instance_valid(pending_equipment_pickup):
        pending_equipment_pickup = pickup
    _refresh_run_ui()

func _on_equipment_pickup_exited(pickup: Area3D) -> void:
    nearby_equipment_pickups.erase(pickup)
    if pending_equipment_pickup == pickup:
        pending_equipment_pickup = null
        for candidate in nearby_equipment_pickups:
            if not is_instance_valid(candidate):
                continue
            pending_equipment_pickup = candidate
            if _has_pending_full_equipment_pickup(str(candidate.get("item_kind"))):
                break
            pending_equipment_pickup = null
        _refresh_run_ui()

func _close_interaction() -> void:
    interaction_open = false
    if is_instance_valid(interaction_panel):
        interaction_panel.visible = false
    if is_instance_valid(interact_button):
        interact_button.visible = true
        interact_button.disabled = interaction_target.is_empty()
    _refresh_run_ui()

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_E:
            if interaction_open:
                _close_interaction()
            else:
                _interact()
            get_viewport().set_input_as_handled()
        elif event.keycode == KEY_R:
            reload_firearm()
            get_viewport().set_input_as_handled()
func _show_notice(message: String) -> void:
    if is_instance_valid(room_notice):
        room_notice.text = message
    else:
        pending_notice = message
        print(message)

func _physics_process(delta: float) -> void:
    super._physics_process(delta)
    gate_lock = maxf(0.0, gate_lock - delta)
    if player_health > 0:
        _rescue_fallen_player()
        _sync_room_region_from_position()
        _update_interaction_target()
    if player_health <= 0 and not death_handled:
        _reset_after_death()
    elif player_health > 0:
        death_handled = false
    if is_instance_valid(combat_hud):
        combat_hud.text = "CLOUDREACH  ·  ROOM %s  ·  HOSTILES %d  ·  %s" % [active_room_id.replace("_", " ").to_upper(), enemies.size(), "RUN" if sprint_active else "WALK"]
    _refresh_run_ui()

## Brief card over the respawned run so a death never reads as a glitch teleport.
func _show_death_screen() -> void:
    var layer: Node = combat_touch_layer.get_parent() if is_instance_valid(combat_touch_layer) else null
    if layer == null:
        return
    var previous := layer.get_node_or_null("DeathScreen")
    if previous != null:
        previous.free()
    var screen := ColorRect.new()
    screen.name = "DeathScreen"
    screen.color = Color(0.08, 0.03, 0.05, 0.92)
    screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
    screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(screen)
    var lines := [["THE RIFT PULLS YOU BACK", 16, Color("#e0554a"), -20.0],
        ["CAMPAIGN LOST  ·  THE OFFICE REMEMBERS", 7, Color("#ede3c8"), 8.0]]
    for line in lines:
        var label := Label.new()
        label.text = line[0]
        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        label.add_theme_font_size_override("font_size", line[1])
        _apply_text_contrast(label, line[2], 3)
        label.set_anchors_and_offsets_preset(Control.PRESET_HCENTER_WIDE)
        label.anchor_top = 0.5
        label.anchor_bottom = 0.5
        label.offset_top = line[3]
        label.offset_bottom = float(line[3]) + 22.0
        screen.add_child(label)
    var fade := screen.create_tween()
    fade.tween_interval(1.8)
    fade.tween_property(screen, "modulate:a", 0.0, 0.7)
    fade.tween_callback(screen.queue_free)

func _reset_after_death() -> void:
    death_handled = true
    _show_death_screen()
    var deaths: int = Story.record_death()
    run_model.call("die_and_reset_run")
    # Death is a full campaign wipe, unlike quitting at a deliberate safe point.
    # The backup must go too, or the next launch would resurrect the dead run.
    for suffix in ["", ".bak", ".tmp"]:
        if FileAccess.file_exists(PROFILE_PATH + suffix):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(PROFILE_PATH + suffix))
    active_room_id = "entrance"
    _seed_run_random_streams()
    for old_enemy in enemies.duplicate():
        if is_instance_valid(old_enemy):
            old_enemy.queue_free()
    enemies.clear()
    room_cleared.clear()
    run_damage_bonus = 0
    fire_unlocked = false
    volt_unlocked = false
    current_weapon = "Sky-Hook"
    current_firearm_id = "broadsider_pistol"
    current_vigor_id = "shock_jockey"
    unlocked_firearms.clear()
    unlocked_vigors.clear()
    equipped_firearms.clear()
    equipped_vigors.clear()
    salts = Arsenal.STARTING_SALTS
    shield_value = _max_shield()
    shield_regen_delay_remaining = 0.0
    dodge_remaining = 0.0
    dodge_cooldown_remaining = 0.0
    dodge_direction = Vector3.ZERO
    player_invulnerability = 0.0
    reload_in_progress = false
    reload_time_remaining = 0.0
    ammo_reserves.clear()
    magazine_ammo.clear()
    _set_action_unlocked("fire", false)
    _set_action_unlocked("volt", false)
    player_health = 100
    # A death starts a genuinely new run, so rebuild every world-space
    # element from the new map seed rather than retaining the previous layout.
    _rebuild_world_at_entrance()
    _enter_room("entrance", true)
    _show_notice("YOU DIED — ENTIRE RUN LOST · NEW JOURNEY")
    if deaths >= Story.WORLD_BREAK_DEATHS:
        _show_ending("collapse")
    elif get_tree().current_scene == self:
        get_tree().create_timer(2.5).timeout.connect(_return_to_office)

func _rebuild_world_at_entrance() -> void:
    for gate in room_gate_areas:
        if is_instance_valid(gate):
            gate.queue_free()
    room_gate_areas.clear()
    if is_instance_valid(world_root):
        # Hide immediately; queue_free removes the old world and its colliders
        # safely at frame end without mutating the physics space mid-step.
        world_root.visible = false
        world_root.queue_free()
    room_centers = run_model.get("room_centers").duplicate(true)
    room_sizes = run_model.get("room_sizes").duplicate(true)
    _build_world()
    _build_room_gates()
    nearby_equipment_pickups.clear()
    pending_equipment_pickup = null
    player.global_position = room_centers["entrance"] + Vector3(0, 0.1, 3)
    player.velocity = Vector3.ZERO
    last_floor_position = player.global_position
    interaction_open = false
    interaction_target = ""

## Leaves the post-boss Sanctum for the next campaign district.
func _advance_stage() -> void:
    if not (in_archive_zone and interaction_open and interaction_target == "chronicle"):
        return
    _travel_deeper()

func _travel_deeper() -> void:
    if not in_archive_zone:
        return
    # Unclaimed Guardian rewards travel with the player instead of being lost.
    run_model.call("collect_boss_skill_point")
    var reward_id := str(run_model.get("boss_equipment_reward_id"))
    if not reward_id.is_empty() and run_model.call("add_run_item", reward_id):
        if Arsenal.FIREARMS.has(reward_id):
            unlocked_firearms.append(reward_id)
        else:
            unlocked_vigors.append(reward_id)
    if not run_model.call("complete_stage"):
        _show_run_complete()
        return
    if is_instance_valid(archive_zone):
        archive_zone.queue_free()
    archive_zone = null
    in_archive_zone = false
    suspended_collision_states.clear()
    for enemy in enemies.duplicate():
        if is_instance_valid(enemy):
            enemy.queue_free()
    enemies.clear()
    room_cleared.clear()
    active_room_id = "entrance"
    _seed_run_random_streams()
    _rebuild_world_at_entrance()
    _apply_stage_sky()
    player_health = _max_player_health()
    salts = _max_salts()
    shield_value = _max_shield()
    _enter_room("entrance", true)
    var district_card := LoadingScreen.new()
    district_card.setup(int(run_model.get("stage_index")), "")
    district_card.passage = PASSAGES[clampi(int(run_model.get("stage_index")), 0, PASSAGES.size() - 1)]
    get_tree().root.add_child(district_card)
    # Wait until the card is on screen, then load behind it.
    get_tree().create_timer(0.15).timeout.connect(_warm_district_art)
    _show_notice("DISTRICT %d — %s" % [int(run_model.get("stage_index")) + 1, str(run_model.call("get_stage").get("name", "CLOUDREACH")).to_upper()])

## Shown after the last district. It only reports the result: the save is kept.
func _show_run_complete() -> void:
    var layer: Node = combat_touch_layer.get_parent() if is_instance_valid(combat_touch_layer) else null
    if layer == null or layer.has_node("RunCompleteScreen"):
        return
    _save_profile()
    var screen := ColorRect.new()
    screen.name = "RunCompleteScreen"
    screen.color = Color(0.03, 0.06, 0.11, 0.96)
    screen.z_index = 60
    screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(screen)
    var lines := [["ALL DISTRICTS CLEARED", 18, Color("#d9b36a"), -74.0],
        ["BANK %d  ·  SIGILS %d" % [int(run_model.get("banked_currency")), int(run_model.get("boss_skill_points"))], 8, Color("#ede3c8"), -40.0]]
    var story: Dictionary = Story.load_state()
    var ending: String = Story.ending_for(story)
    Story.set_value("ending", ending)
    lines.append([Story.ENDINGS[ending][0], 12, Color("#d9a0ff"), -24.0])
    lines.append([Story.ENDINGS[ending][1], 6, Color("#ede3c8"), -7.0])
    for line in lines:
        var label := Label.new()
        label.text = line[0]
        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        label.add_theme_font_override("font", HudArt.font("bold"))
        label.add_theme_font_size_override("font_size", line[1])
        _apply_text_contrast(label, line[2], 3)
        label.set_anchors_and_offsets_preset(Control.PRESET_HCENTER_WIDE)
        label.anchor_top = 0.5
        label.anchor_bottom = 0.5
        label.offset_top = line[3]
        label.offset_bottom = float(line[3]) + 24.0
        screen.add_child(label)
    var choices := [["BACK TO SANCTUM", 14.0, screen.queue_free],
        ["RETURN TO OFFICE", 48.0, _return_to_office]]
    for choice in choices:
        var button := _stage_button(screen, choice[0], Vector2.ZERO, Vector2(172, 28), choice[2])
        button.set_anchors_preset(Control.PRESET_CENTER)
        button.offset_left = -86.0
        button.offset_right = 86.0
        button.offset_top = choice[1]
        button.offset_bottom = float(choice[1]) + 28.0

func _warm_district_art() -> void:
    SpriteActor.warm(EnemyScript.district_sheets(int(run_model.get("stage_index"))))
    Vfx.warm()

func _guardian_name() -> String:
    var names: Array = EnemyScript.BOSS_NAMES
    return names[clampi(int(run_model.get("stage_index")), 0, names.size() - 1)]

func _rescue_fallen_player() -> void:
    if player.is_on_floor():
        last_floor_position = player.global_position
    if player.global_position.y > -3.0:
        return
    var center: Vector3 = Vector3.ZERO if in_archive_zone else room_centers.get(active_room_id, Vector3.ZERO)
    var safe := last_floor_position.move_toward(Vector3(center.x, last_floor_position.y, center.z), 1.5)
    player.global_position = safe + Vector3(0, 0.3, 0)
    player.velocity = Vector3.ZERO
    take_player_damage(10)
    _show_notice("YOU SLIPPED FROM THE DISTRICT — PULLED BACK")

func _process(delta: float) -> void:
    if shield_regen_delay_remaining > 0.0:
        shield_regen_delay_remaining = maxf(0.0, shield_regen_delay_remaining - delta)
    elif shield_value < _max_shield():
        shield_value = minf(_max_shield(), shield_value + SHIELD_REGEN_PER_SECOND * delta)
    if reload_in_progress:
        reload_time_remaining = maxf(0.0, reload_time_remaining - delta)
        if reload_time_remaining <= 0.0:
            _finish_reload()
    if is_instance_valid(room_notice):
        room_notice.visible = room_notice.text != "" and not victory
    if is_instance_valid(camera):
        var target_camera_size := float(Arsenal.firearm(current_firearm_id).get("camera_view_size", 17.0)) * VIEW_SCALE if not in_archive_zone else 17.0
        camera.size = lerpf(camera.size, target_camera_size, minf(1.0, delta * 4.0))
    _refresh_run_ui()

func _vigor_wave(vigor_id: String, at: Vector3, radius: float) -> void:
    if Vfx.meta().has("vigor_" + vigor_id):
        # The painted ring reaches 62 of 64 px, so scale the quad to match.
        Vfx.spawn(self, "vigor_" + vigor_id, at + Vector3(0, 0.08, 0), radius * 2.0 * 64.0 / 62.0, 0.75, true)

func elite_attack_telegraph(pattern: String, boss: bool) -> void:
    var label := "WARDEN" if boss else "CHAMPION"
    var callout: String = str({
        "elite_slam": "GROUND SLAM",
        "elite_charge": "RIFT CHARGE",
        "elite_sweep": "CLEAVER SWEEP",
        "elite_volley": "WEAPON VOLLEY"
    }.get(pattern, "HEAVY ATTACK"))
    _show_notice("%s — %s" % [label, callout])

func elite_attack(pattern: String, source_position: Vector3, attack_direction: Vector3, boss: bool, damage_scale: float) -> void:
    if player_health <= 0:
        return
    var offset := player.global_position - source_position
    offset.y = 0.0
    var distance := offset.length()
    var base_damage := 0
    var hit := false
    if pattern == "elite_slam":
        Vfx.spawn(self, "dust", source_position + Vector3(0, 0.6, 0), 6.0, 0.5)
    match pattern:
        "elite_slam":
            hit = distance <= (5.0 if boss else 3.8)
            base_damage = 25 if boss else 16
            if hit:
                player.velocity += (offset.normalized() * 4.0) + Vector3.UP * 2.0
        "elite_charge":
            var direction := attack_direction.normalized()
            if direction.is_zero_approx():
                direction = Vector3.FORWARD
            var along := offset.dot(direction)
            var lateral := (offset - direction * along).length()
            hit = along >= 0.0 and along <= (10.0 if boss else 7.0) and lateral <= (1.9 if boss else 1.5)
            base_damage = 22 if boss else 14
            if hit:
                player.velocity += direction * 5.0
        "elite_sweep":
            var facing := attack_direction.normalized()
            if facing.is_zero_approx():
                facing = Vector3.FORWARD
            hit = distance <= (5.0 if boss else 4.0) and distance > 0.1 and facing.dot(offset.normalized()) >= 0.35
            base_damage = 19 if boss else 13
            if hit:
                player.velocity += offset.normalized() * 3.0
        "elite_volley":
            for angle in [-0.16, 0.0, 0.16]:
                var projectile := Node3D.new()
                projectile.set_script(load("res://scripts/projectile_3d.gd"))
                projectile.game = self
                projectile.is_enemy_projectile = true
                projectile.damage = int(round(8.0 * damage_scale))
                projectile.speed = 15.0
                var aim := (player.global_position - (source_position + Vector3(0, 1.1, 0))).normalized()
                projectile.direction = aim.rotated(Vector3.UP, angle)
                add_child(projectile)
                projectile.global_position = source_position + Vector3(0, 1.1, 0) + projectile.direction * 0.8
            _show_notice("WARDEN FIRES A THREE-ROUND VOLLEY")
            return
    if hit:
        take_player_damage(int(round(float(base_damage) * damage_scale)))
        _show_notice("WARDEN STRIKE LANDED" if boss else "CHAMPION STRIKE LANDED")
    else:
        _show_notice("ATTACK EVADED — COUNTER WINDOW")

func miniboss_vigor_telegraph(vigor_id: String, boss: bool = false) -> void:
    _show_notice("%s CHANNELING %s" % ["WARDEN" if boss else "MINIBOSS", Arsenal.vigor_name(vigor_id).to_upper()])

func miniboss_vigor_attack(vigor_id: String, source_position: Vector3, boss: bool = false) -> void:
    if player_health <= 0:
        return
    var offset := player.global_position - source_position
    offset.y = 0.0
    var distance := offset.length()
    var radius := float(Arsenal.vigor(vigor_id).get("radius", 5.0)) + 1.5
    if distance > radius:
        return
    _vigor_wave(vigor_id, source_position, radius)
    var damage := 10
    match vigor_id:
        "possession":
            damage = 8
            player.velocity += -offset.normalized() * 3.0
        "devils_kiss":
            damage = 18
        "murder_of_crows":
            damage = 12
            player.velocity = Vector3.ZERO
        "bucking_bronco":
            damage = 12
            player.velocity.y = maxf(player.velocity.y, 7.0)
        "shock_jockey":
            damage = 16
        "undertow":
            damage = 11
            if distance > 0.1:
                player.global_position = source_position + offset.normalized() * 2.0
    take_player_damage(int(round(float(damage) * float(run_model.call("get_zone_difficulty_scale")))))
    _show_notice("%s CAST %s" % ["WARDEN" if boss else "MINIBOSS", Arsenal.vigor_name(vigor_id).to_upper()])

func take_player_damage(amount: int) -> void:
    # Resolve the shared dodge/hit-invulnerability gate before touching Shield.
    # Otherwise a hit that should be ignored can still drain Shield and restart
    # its regeneration delay even though the player takes no HP damage.
    if amount <= 0 or player_invulnerability > 0.0 or player_health <= 0:
        return
    var remaining_damage := amount
    shield_regen_delay_remaining = SHIELD_REGEN_DELAY
    if shield_value > 0.0:
        var absorbed := minf(shield_value, float(remaining_damage))
        shield_value -= absorbed
        remaining_damage -= int(ceil(absorbed))
        _show_notice("SHIELD ABSORBED %d · RECHARGING IN 3s" % int(round(absorbed)))
    if remaining_damage > 0:
        super.take_player_damage(remaining_damage)
    else:
        player_invulnerability = 0.35
    if player_health <= 0:
        _show_notice("YOU HAVE FALLEN")

func perform_melee() -> void:
    if melee_cooldown > 0.0 or player_health <= 0:
        return
    melee_cooldown = float(Arsenal.MELEE["sky_hook"]["cooldown"])
    animate_player("attack", 0.34)
    audio_manager.call("play_sfx", "attack")
    _melee_arc()
    var skills: Dictionary = run_model.get("special_skills")
    for enemy in enemies.duplicate():
        if not is_instance_valid(enemy):
            continue
        var offset: Vector3 = enemy.global_position - player.global_position
        offset.y = 0.0
        if offset.length() <= float(Arsenal.MELEE["sky_hook"]["range"]) and player_facing.dot(offset.normalized()) > -0.12:
            if bool(skills.get("burning_halo", false)):
                enemy.call("apply_burning", 3.4)
            if bool(skills.get("electric_touch", false)):
                enemy.call("apply_melee_stun", 0.9)
            enemy.take_damage(int(Arsenal.MELEE["sky_hook"]["damage"]) + run_damage_bonus)
    for prop in breakable_props.duplicate():
        if not is_instance_valid(prop):
            breakable_props.erase(prop)
            continue
        var offset: Vector3 = prop.global_position - player.global_position
        offset.y = 0.0
        if offset.length() <= 2.55 and player_facing.dot(offset.normalized()) > -0.3:
            prop.call("take_hit", 1)

func fire_weapon() -> void:
    if fire_cooldown > 0.0 or player_health <= 0 or not fire_unlocked or reload_in_progress:
        return
    var upgrade_level := int(run_model.get("weapon_upgrades").get(current_firearm_id, 0))
    var firearm := Arsenal.firearm_upgraded(current_firearm_id, upgrade_level)
    var magazine_size := int(firearm.get("magazine", 8))
    var current_magazine := int(magazine_ammo.get(current_firearm_id, magazine_size))
    if current_magazine <= 0:
        if reload_firearm():
            _show_notice("RELOADING")
        else:
            _show_notice("EMPTY — FIND %s" % Arsenal.ammo_name(str(firearm.get("ammo_type", "pistol"))).to_upper())
            fire_cooldown = 0.5
        return
    magazine_ammo[current_firearm_id] = current_magazine - 1
    fire_cooldown = float(firearm.get("cooldown", 0.4))
    animate_player("attack", 0.26)
    audio_manager.call("play_sfx", "fire")
    var pellet_count := int(firearm.get("pellets", 1))
    var spread := float(firearm.get("spread", 0.0))
    var specialist_id := "weapon_specialist:" + current_firearm_id
    var specialist_bonus := int(round(float(firearm.get("damage", 20)) * 0.15)) if bool(run_model.get("special_skills").get(specialist_id, false)) else 0
    var damage := int(firearm.get("damage", 20)) + run_damage_bonus + specialist_bonus
    var muzzle_kind := str(Vfx.BULLETS.get(current_firearm_id, "pistol"))
    Vfx.spawn(self, "muzzle_" + muzzle_kind, player.global_position + Vector3(0, 1.05, 0) + player_facing * 1.3, 2.0, 0.2, true, player_facing)
    for pellet in range(pellet_count):
        var projectile: Node3D = Node3D.new()
        projectile.set_script(load("res://scripts/projectile_3d.gd"))
        projectile.game = self
        projectile.direction = player_facing.rotated(Vector3.UP, randf_range(-spread, spread))
        projectile.damage = damage
        projectile.speed = float(firearm.get("speed", 24.0))
        projectile.visual_id = current_firearm_id
        projectile.splash_radius = float(firearm.get("splash_radius", 0.0))
        projectile.lifetime = float(firearm.get("projectile_lifetime", projectile.lifetime))
        add_child(projectile)
        projectile.global_position = player.global_position + Vector3(0, 1, 0) + projectile.direction * 0.7
    _refresh_run_ui()

func reload_firearm() -> bool:
    if not fire_unlocked or reload_in_progress:
        return false
    var firearm := Arsenal.firearm_upgraded(current_firearm_id, int(run_model.get("weapon_upgrades").get(current_firearm_id, 0)))
    var ammo_type := str(firearm.get("ammo_type", "pistol"))
    var magazine_size := int(firearm.get("magazine", 8))
    var current_magazine := int(magazine_ammo.get(current_firearm_id, magazine_size))
    if current_magazine >= magazine_size or int(ammo_reserves.get(ammo_type, 0)) <= 0:
        _refresh_run_ui()
        return false
    reload_in_progress = true
    reload_time_remaining = float(firearm.get("reload_time", 1.5))
    _show_notice("RELOADING %s" % current_weapon.to_upper())
    return true

func _finish_reload() -> void:
    if not reload_in_progress:
        return
    var firearm := Arsenal.firearm_upgraded(current_firearm_id, int(run_model.get("weapon_upgrades").get(current_firearm_id, 0)))
    var ammo_type := str(firearm.get("ammo_type", "pistol"))
    var magazine_size := int(firearm.get("magazine", 8))
    var current_magazine := int(magazine_ammo.get(current_firearm_id, magazine_size))
    var available := int(ammo_reserves.get(ammo_type, 0))
    var loaded := mini(maxi(0, magazine_size - current_magazine), available)
    magazine_ammo[current_firearm_id] = current_magazine + loaded
    ammo_reserves[ammo_type] = available - loaded
    reload_in_progress = false
    reload_time_remaining = 0.0
    _show_notice("RELOAD COMPLETE · %d ROUNDS" % loaded)
    _refresh_run_ui()

func _ammo_reserve_cap(ammo_type: String) -> int:
    return int(Arsenal.AMMO_TYPES.get(ammo_type, {"max": 60}).get("max", 60))

func _ensure_ammo_for_unlocked_weapons(fill_magazine: bool = true) -> void:
    for ammo_type in ammo_reserves.keys():
        ammo_reserves[ammo_type] = clampi(int(ammo_reserves[ammo_type]), 0, _ammo_reserve_cap(str(ammo_type)))
    for firearm_id in unlocked_firearms:
        var firearm: Dictionary = Arsenal.firearm_upgraded(firearm_id, int(run_model.get("weapon_upgrades").get(firearm_id, 0)))
        var ammo_type := str(firearm.get("ammo_type", "pistol"))
        var magazine_size := int(firearm.get("magazine", 8))
        if not magazine_ammo.has(firearm_id):
            magazine_ammo[firearm_id] = magazine_size if fill_magazine else 0
        if not ammo_reserves.has(ammo_type):
            ammo_reserves[ammo_type] = int(firearm.get("starting_reserve", 0))
func select_firearm(firearm_id: String) -> bool:
    if equipped_firearms.has(firearm_id) and firearm_id != current_firearm_id:
        animate_player_if_free("aim", 0.4)
    if reload_in_progress or not equipped_firearms.has(firearm_id) or not Arsenal.FIREARMS.has(firearm_id):
        return false
    current_firearm_id = firearm_id
    current_weapon = Arsenal.firearm_name(firearm_id)
    _refresh_run_ui()
    return true

func select_vigor(vigor_id: String) -> bool:
    if not equipped_vigors.has(vigor_id) or not Arsenal.VIGORS.has(vigor_id):
        return false
    current_vigor_id = vigor_id
    _refresh_run_ui()
    return true

func _cycle_firearm() -> void:
    if equipped_firearms.size() < 2:
        return
    var index := equipped_firearms.find(current_firearm_id)
    select_firearm(equipped_firearms[(index + 1) % equipped_firearms.size()])

func _cycle_vigor() -> void:
    if equipped_vigors.size() < 2:
        return
    var index := equipped_vigors.find(current_vigor_id)
    select_vigor(equipped_vigors[(index + 1) % equipped_vigors.size()])

func cast_volt() -> void:
    if volt_cooldown > 0.0 or player_health <= 0 or not volt_unlocked:
        return
    var vigor_ability_unlocked := bool(run_model.get("vigor_abilities").get(current_vigor_id, false))
    var vigor: Dictionary = Arsenal.vigor_with_ability(current_vigor_id, vigor_ability_unlocked)
    var upgrades: Dictionary = run_model.get("permanent_upgrades")
    var possession_target: Node3D
    if current_vigor_id == "possession":
        var closest_distance := float(vigor.get("radius", 7.0))
        for candidate in enemies:
            if not is_instance_valid(candidate) or bool(candidate.get("is_boss")) or bool(candidate.get("is_miniboss")):
                continue
            var candidate_offset: Vector3 = candidate.global_position - player.global_position
            candidate_offset.y = 0.0
            if candidate_offset.length() <= closest_distance:
                closest_distance = candidate_offset.length()
                possession_target = candidate
        if not is_instance_valid(possession_target):
            _show_notice("POSSESSION NEEDS A NEARBY HOSTILE")
            return
    var cost := int(vigor.get("cost", 22))
    if salts < cost:
        _show_notice("NOT ENOUGH SALTS")
        return
    salts -= cost
    volt_cooldown = float(vigor.get("cooldown", 3.0))
    animate_player("cast", 0.45)
    audio_manager.call("play_sfx", "volt")
    var radius := float(vigor.get("radius", 4.0))
    var damage := int(vigor.get("damage", 20))
    if current_vigor_id == "possession":
        _vigor_wave(current_vigor_id, possession_target.global_position, 1.8)
    else:
        _vigor_wave(current_vigor_id, player.global_position, radius)
    if current_vigor_id == "possession":
        if vigor_ability_unlocked:
            possession_target.call("apply_possession", float(vigor.get("control_duration", 4.5)))
            _show_notice("POSSESSION — HOSTILE TURNED ALLY")
        else:
            possession_target.call("apply_stun", float(vigor.get("stun_duration", 2.0)))
            _show_notice("POSSESSION — HOSTILE STUNNED")
    else:
        var affected_targets := 0
        var target_limit := int(vigor.get("chain_targets", 999))
        for enemy in enemies.duplicate():
            if not is_instance_valid(enemy):
                continue
            var offset: Vector3 = enemy.global_position - player.global_position
            offset.y = 0.0
            if offset.length() > radius:
                continue
            if current_vigor_id in ["shock_jockey", "bucking_bronco"] and affected_targets >= target_limit:
                continue
            match current_vigor_id:
                "devils_kiss":
                    enemy.call("apply_burning", float(vigor.get("burn_duration", 3.4)))
                    enemy.take_damage(maxi(1, damage / 2))
                "murder_of_crows":
                    enemy.call("apply_stun", float(vigor.get("control_duration", 1.55)))
                    enemy.take_damage(damage)
                "bucking_bronco":
                    enemy.call("apply_launch", float(vigor.get("launch_height", 6.5)))
                    enemy.take_damage(damage)
                "shock_jockey":
                    enemy.call("apply_stun", float(vigor.get("control_duration", 0.85)))
                    enemy.take_damage(damage)
                "undertow":
                    var undertow_damage := damage + (12 if bool(vigor.get("undertow_slam_unlocked", false)) else 0)
                    enemy.take_damage(undertow_damage)
                    if offset.length() > 0.1:
                        var pull_distance := maxf(0.8, 2.4 - float(vigor.get("pull_strength", 1.2)))
                        enemy.global_position = player.global_position + offset.normalized() * pull_distance
            affected_targets += 1

    _show_notice("%s — %d SALTS" % [Arsenal.vigor_name(current_vigor_id).to_upper(), cost])
    _refresh_run_ui()
func _build_merchant_stall(center: Vector3) -> void:
    var room := Node3D.new()
    room.name = "MerchantRoomDressing"
    room.position = center
    world_root.add_child(room)
    SetDressing.merchant_room(room)
    var stall := Node3D.new()
    stall.name = "TRAVELLING_MERCHANT_STALL"
    stall.position = center + Vector3(0, 0, -5.8)
    world_root.add_child(stall)
    SetDressing.merchant_stall(stall)
    var counter := StaticBody3D.new()
    counter.name = "StallCounterCollision"
    counter.position = Vector3(0, 0.65, 0)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(4.6, 1.3, 1.1)
    collision.shape = shape
    counter.add_child(collision)
    stall.add_child(counter)
    var vendor := Node3D.new()
    vendor.name = "Vendor"
    vendor.position = Vector3(0, 0, -1.0)
    stall.add_child(vendor)
    var vendor_sprite: Sprite3D = preload("res://scripts/sprite_actor.gd").new()
    vendor_sprite.setup("merchant")
    vendor.add_child(vendor_sprite)

## Position a hostile may occupy: anything inside the sanctuary is pushed out.
func outside_sanctuary(at: Vector3) -> Vector3:
    for room_id: String in [str(run_model.get("merchant_room_id")), "checkpoint"]:
        if not room_centers.has(room_id):
            continue
        var offset: Vector3 = at - room_centers[room_id]
        offset.y = 0.0
        var distance := offset.length()
        if distance >= SANCTUARY_RADIUS:
            continue
        var away := offset / distance if distance > 0.01 else Vector3.FORWARD
        at += away * (SANCTUARY_RADIUS - distance)
    return at

func _spawn_breakable_prop(at: Vector3, is_crate: bool, drop_kind: String, drop_amount: int = 0) -> void:
    var prop := StaticBody3D.new()
    prop.set_script(load("res://scripts/breakable_prop_3d.gd"))
    prop.game = self
    prop.prop_kind = "crate" if is_crate else "urn"
    prop.drop_kind = drop_kind
    prop.drop_amount = drop_amount
    prop.position = at
    world_root.add_child(prop)
    breakable_props.append(prop)

func _spawn_ground_pickup(at: Vector3, kind: String, item_id: String = "", amount: int = 0) -> void:
    var pickup := Area3D.new()
    pickup.set_script(load("res://scripts/roguelite_item_pickup_3d.gd"))
    pickup.game = self
    pickup.item_kind = kind
    pickup.item_id = item_id
    pickup.amount = amount
    pickup.position = at + Vector3(0, 0.55, 0)
    world_root.add_child(pickup)
    run_drops.append(pickup)
func _on_breakable_destroyed(at: Vector3, drop_kind: String, drop_amount: int = 0) -> void:
    for prop in breakable_props.duplicate():
        if not is_instance_valid(prop):
            breakable_props.erase(prop)
        elif prop.global_position.distance_to(at) < 0.05:
            breakable_props.erase(prop)
    if drop_kind == "currency":
        _spawn_currency(at + Vector3(0, 0.5, 0), maxi(1, drop_amount))
    elif drop_kind.begins_with("ammo_"):
        var ammo_type := drop_kind.trim_prefix("ammo_")
        var ammo_amount := int(Arsenal.AMMO_TYPES.get(ammo_type, {}).get("pickup", 12))
        _spawn_ground_pickup(at, "ammo", ammo_type, ammo_amount)
    else:
        _spawn_ground_pickup(at, drop_kind)
func _pickup_equip_slot(equipped_items: Array, selected_item_id: String, requested_slot: int = -1) -> int:
    if requested_slot >= 0 and requested_slot < 2:
        return requested_slot
    # The loadout arrays are compact: size 0 means slot 1 is free;
    # size 1 means slot 2 is free. Only a full pair may be replaced.
    if equipped_items.size() < 2:
        return equipped_items.size()
    var selected_slot := equipped_items.find(selected_item_id)
    return selected_slot if selected_slot >= 0 else 0

func collect_item_pickup(kind: String, item_id: String = "", amount: int = 0, replace_slot: int = -1) -> void:
    animate_player_if_free("pickup", 0.35)
    audio_manager.call("play_sfx", "pickup")
    match kind:
        "health":
            player_health = mini(_max_player_health(), player_health + 28)
            Vfx.spawn(self, "heal", player.global_position + Vector3(0, 1.1, 0), 2.6, 0.7)
            _show_notice("VITAL FRAGMENT — HP RESTORED")
        "currency":
            collect_run_currency(10)
        "firearm":
            if not Arsenal.FIREARMS.has(item_id):
                return
            if unlocked_firearms.has(item_id):
                var duplicate_weapon: Dictionary = Arsenal.firearm(item_id)
                var duplicate_ammo := str(duplicate_weapon.get("ammo_type", "pistol"))
                ammo_reserves[duplicate_ammo] = mini(_ammo_reserve_cap(duplicate_ammo), int(ammo_reserves.get(duplicate_ammo, 0)) + int(duplicate_weapon.get("pickup_ammo", 12)))
                _show_notice("DUPLICATE WEAPON — AMMO RECOVERED")
            elif run_model.call("add_run_item", item_id):
                unlocked_firearms.append(item_id)
                # Fill the first empty combat slot before replacing anything.
                var firearm_slot := _pickup_equip_slot(equipped_firearms, current_firearm_id, replace_slot)
                run_model.call("equip_firearm", item_id, firearm_slot)
                equipped_firearms = run_model.get("equipped_firearms").duplicate()
                _ensure_ammo_for_unlocked_weapons()
                fire_unlocked = not equipped_firearms.is_empty()
                if fire_unlocked:
                    current_firearm_id = item_id
                    current_weapon = Arsenal.firearm_name(item_id)
                _set_action_unlocked("fire", fire_unlocked)
                _show_notice("%s COLLECTED · LOADOUT UPDATED" % Arsenal.firearm_name(item_id).to_upper())
        "volt":
            # Legacy compatibility pickup only unlocks the Vigor; equip at SAFE/Hub.
            if not unlocked_vigors.has("shock_jockey") and run_model.call("add_run_item", "shock_jockey"):
                unlocked_vigors.append("shock_jockey")
            volt_unlocked = not equipped_vigors.is_empty()
            _set_action_unlocked("volt", volt_unlocked)
        "vigor":
            if item_id.is_empty() or not Arsenal.VIGORS.has(item_id):
                return
            if not unlocked_vigors.has(item_id) and run_model.call("add_run_item", item_id):
                unlocked_vigors.append(item_id)
                # Miniboss Vigor rewards are immediately combat-ready. Fill an
                # empty slot, otherwise replace the currently selected Vigor.
                var vigor_slot := _pickup_equip_slot(equipped_vigors, current_vigor_id, replace_slot)
                run_model.call("equip_vigor_from_pickup", item_id, vigor_slot)
                equipped_vigors = run_model.get("equipped_vigors").duplicate()
                current_vigor_id = item_id
                volt_unlocked = not equipped_vigors.is_empty()
                _set_action_unlocked("volt", volt_unlocked)
                _show_notice("%s COLLECTED — EQUIPPED & READY" % Arsenal.vigor_name(item_id).to_upper())
            else:
                salts = mini(_max_salts(), salts + 25)
                _show_notice("DUPLICATE VIGOR — +25 SALTS")
            _set_action_unlocked("volt", volt_unlocked)
        "salts":
            salts = mini(_max_salts(), salts + 35)
            _show_notice("SALTS REFILLED")
        "boss_sigil":
            if run_model.call("collect_boss_skill_point"):
                _show_notice("BOSS SIGIL SECURED — +1 SANCTUM SKILL POINT")
                if run_model.call("can_save_here"):
                    _save_profile()
            else:
                _show_notice("BOSS SIGIL ALREADY CLAIMED")
        "ammo":
            if not Arsenal.AMMO_TYPES.has(item_id):
                return
            var ammo_cap := _ammo_reserve_cap(item_id)
            ammo_reserves[item_id] = mini(ammo_cap, int(ammo_reserves.get(item_id, 0)) + amount)
            _show_notice("%s +%d" % [Arsenal.ammo_name(item_id).to_upper(), amount])
    _refresh_run_ui()

## Locked powers stay in place so the layout never jumps, but read as inactive.
func _dim_locked_actions() -> void:
    if not is_instance_valid(combat_touch_layer):
        return
    var unlocked := {"fire": fire_unlocked, "volt": volt_unlocked}
    for action_name in unlocked:
        var alpha := 1.0 if unlocked[action_name] else 0.4
        for prefix in ["Touch_", "Label_"]:
            var node := combat_touch_layer.get_node_or_null(prefix + action_name) as CanvasItem
            if node != null:
                node.modulate = Color(1, 1, 1, alpha)

func _set_action_unlocked(action_name: String, unlocked: bool) -> void:
    if not is_instance_valid(combat_touch_layer):
        return
    var button := combat_touch_layer.get_node_or_null("Touch_" + action_name)
    if button != null:
        button.visible = unlocked
        button.modulate = Color(1, 1, 1, 1)
    var action_label := combat_touch_layer.get_node_or_null("Label_" + action_name)
    if action_label is Label:
        action_label.visible = unlocked
        action_label.text = action_name.to_upper()
        _apply_text_contrast(action_label, HUD_TEXT_COLOR, 2)

func _read_profile() -> Dictionary:
    # Pre-v8 profiles are intentionally rejected during pre-1.0 development.
    return ProfileStore.load_profile(PROFILE_PATH, RunModel.SAVE_VERSION)

func _read_backup_profile() -> Dictionary:
    return ProfileStore.load_backup_profile(PROFILE_PATH, RunModel.SAVE_VERSION)

func _save_at_chronicle_desk() -> void:
    if not (in_archive_zone and interaction_open and interaction_target == "chronicle"):
        return
    if _save_profile():
        _show_notice("CHRONICLE SECURED — CAMPAIGN SAVED")
    else:
        _show_notice("CHRONICLE COULD NOT BE SAVED")

func _write_profile() -> bool:
    if not run_model.call("can_save_here"):
        push_warning("Save rejected: current zone is not an approved safe point.")
        return false
    var save_data: Dictionary = run_model.call("checkpoint_save_data")
    if save_data.is_empty():
        push_warning("Save rejected: no valid safe-point snapshot.")
        return false
    save_data["salts"] = salts
    save_data["shield_value"] = shield_value
    save_data["equipped_firearm"] = current_firearm_id
    save_data["equipped_vigor"] = current_vigor_id
    save_data["equipped_firearms"] = equipped_firearms.duplicate()
    save_data["equipped_vigors"] = equipped_vigors.duplicate()
    save_data["ammo_reserves"] = ammo_reserves.duplicate(true)
    save_data["magazine_ammo"] = magazine_ammo.duplicate(true)
    if not ProfileStore.save_profile(PROFILE_PATH, save_data, RunModel.SAVE_VERSION):
        push_error("Unable to safely commit roguelite checkpoint profile.")
        return false
    profile_saved = true
    return true

func _save_profile() -> bool:
    var saved := _write_profile()
    if saved:
        # The run save now holds everything that was carried from home.
        var state: Dictionary = Story.load_state()
        if not (state["carry"] as Dictionary).is_empty():
            state["carry"] = {}
            Story.save_state(state)
    return saved

const CARRIED_KEYS := ["banked_currency", "boss_skill_points", "permanent_upgrades", "weapon_upgrades", "special_skills", "vigor_abilities"]

func _apply_carried_progress() -> void:
    var carry: Dictionary = Story.load_state()["carry"]
    for key in CARRIED_KEYS:
        if not carry.has(key):
            continue
        var value: Variant = carry[key]
        if value is Dictionary:
            var target: Dictionary = run_model.get(key)
            target.merge(value, true)
        else:
            run_model.set(key, int(value))

## Walking home ends the expedition: upgrades and bank stay, weapons and Vigors do not.
func _go_home() -> void:
    run_model.call("collect_boss_skill_point")
    run_model.set("banked_currency", mini(999999, int(run_model.get("banked_currency")) + int(run_model.get("run_currency"))))
    var carry := {}
    for key in CARRIED_KEYS:
        carry[key] = run_model.get(key)
    Story.set_value("carry", carry.duplicate(true))
    for suffix in ["", ".bak", ".tmp"]:
        if FileAccess.file_exists(PROFILE_PATH + suffix):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(PROFILE_PATH + suffix))
    _return_to_office()

func _return_to_office() -> void:
    if get_tree().current_scene == self:
        get_tree().change_scene_to_file("res://scenes/office.tscn")

func _build_sanctum_doors() -> void:
    for door_id in DOOR_SPOTS:
        var onward: bool = door_id == "rift_door"
        var door := Node3D.new()
        door.name = "RiftDoor" if onward else "HomeDoor"
        door.position = DOOR_SPOTS[door_id]
        archive_zone.add_child(door)
        _build_deco_arch(door)
        if onward:
            _build_rift_tear(door)
        else:
            _build_home_leaf(door)
        var sign_label := Label3D.new()
        sign_label.text = ("GO DEEPER" if int(run_model.get("stage_index")) < int(run_model.call("get_stage_count")) - 1 else "CLOSE THE CASE") if onward else "HOME"
        sign_label.font_size = 56
        sign_label.outline_size = 14
        sign_label.pixel_size = 0.008
        sign_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        sign_label.position = Vector3(0, 3.95, 0)
        sign_label.modulate = Color("#d9a0ff") if onward else Color("#ffd27a")
        door.add_child(sign_label)

## Fluted columns under a stepped Art Deco crown.
func _build_deco_arch(door: Node3D) -> void:
    var brass := Color("#c29448")
    var shade := Color("#6e5228")
    var stone := Color("#243447")
    for side in [-1.0, 1.0]:
        _door_part(door, Vector3(side * 1.08, 0.12, 0), Vector3(0.55, 0.24, 0.55), stone)
        _door_part(door, Vector3(side * 1.08, 1.34, 0), Vector3(0.34, 2.2, 0.34), stone)
        for flute in [-0.09, 0.0, 0.09]:
            _door_part(door, Vector3(side * 1.08 + flute, 1.34, 0.18), Vector3(0.035, 2.0, 0.03), brass)
        _door_part(door, Vector3(side * 1.08, 2.52, 0), Vector3(0.46, 0.14, 0.46), brass)
        _door_part(door, Vector3(side * 0.88, 1.3, 0), Vector3(0.07, 2.6, 0.24), shade)
    for tier in [[2.70, 2.55, 0.22, stone], [2.84, 2.5, 0.06, brass], [3.01, 1.8, 0.28, stone], [3.18, 1.75, 0.06, brass], [3.33, 1.0, 0.24, stone], [3.48, 0.95, 0.06, brass]]:
        _door_part(door, Vector3(0, tier[0], 0), Vector3(tier[1], tier[2], 0.36), tier[3])
    var keystone := _door_part(door, Vector3(0, 2.98, 0.22), Vector3(0.28, 0.28, 0.08), brass)
    keystone.rotation_degrees.z = 45.0
    for ray in [-52.0, -26.0, 26.0, 52.0]:
        var spoke := _door_part(door, Vector3(sin(deg_to_rad(ray)) * 0.42, 2.72 + cos(deg_to_rad(ray)) * 0.3, 0.2), Vector3(0.04, 0.34, 0.03), brass)
        spoke.rotation_degrees.z = -ray

## A jagged tear that breathes, with shards turning around it.
func _build_rift_tear(door: Node3D) -> void:
    _door_part(door, Vector3(0, 1.3, -0.08), Vector3(1.7, 2.6, 0.08), Color("#12081f"))
    var tear := Node3D.new()
    tear.name = "Tear"
    tear.position = Vector3(0, 1.35, 0)
    door.add_child(tear)
    for piece in [[0.0, 0.0, 0.82, 12.0], [0.08, 0.58, 0.55, -8.0], [-0.07, -0.55, 0.6, 5.0], [-0.03, 0.98, 0.32, 15.0], [0.05, -0.98, 0.34, -12.0]]:
        var outer := _door_part(tear, Vector3(piece[0], piece[1], 0), Vector3(piece[2], piece[2], 0.05), Color("#7a22c8"), 0.9)
        outer.rotation_degrees.z = 45.0 + piece[3]
        var core := _door_part(tear, Vector3(piece[0], piece[1], 0.05), Vector3(piece[2] * 0.45, piece[2] * 0.45, 0.04), Color("#efc8ff"), 1.4)
        core.rotation_degrees.z = 45.0 + piece[3]
    var breathe := tear.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
    breathe.tween_property(tear, "scale", Vector3(1.14, 1.03, 1.0), 0.7)
    breathe.tween_property(tear, "scale", Vector3(0.82, 0.97, 1.0), 0.7)
    var orbit := Node3D.new()
    orbit.position = Vector3(0, 1.35, 0.14)
    door.add_child(orbit)
    for index in 7:
        var angle := TAU * index / 7.0
        var shard := _door_part(orbit, Vector3(cos(angle) * 0.62, sin(angle) * 0.9, 0), Vector3(0.08, 0.16, 0.04), Color("#c66bff"), 1.2)
        shard.rotation = Vector3(0, 0, angle)
    var turn := orbit.create_tween().set_loops()
    turn.tween_property(orbit, "rotation:z", TAU, 6.0).from(0.0)

## Panelled double door with warm light behind its window.
func _build_home_leaf(door: Node3D) -> void:
    var wood := Color("#6e4a30")
    var dark := Color("#4a2f1e")
    var brass := Color("#d9a845")
    _door_part(door, Vector3(0, 1.3, 0), Vector3(1.7, 2.6, 0.1), wood)
    _door_part(door, Vector3(0, 1.3, 0.06), Vector3(0.03, 2.6, 0.02), dark)
    for side in [-1.0, 1.0]:
        _door_part(door, Vector3(side * 0.42, 0.62, 0.06), Vector3(0.58, 0.86, 0.03), dark)
        _door_part(door, Vector3(side * 0.42, 1.82, 0.06), Vector3(0.58, 1.08, 0.03), brass)
        _door_part(door, Vector3(side * 0.42, 1.82, 0.08), Vector3(0.48, 0.98, 0.03), Color("#ffd27a"), 0.8)
        _door_part(door, Vector3(side * 0.42, 1.82, 0.1), Vector3(0.035, 0.98, 0.02), dark)
        _door_part(door, Vector3(side * 0.42, 1.82, 0.1), Vector3(0.48, 0.035, 0.02), dark)
        _door_part(door, Vector3(side * 0.1, 1.15, 0.12), Vector3(0.07, 0.24, 0.07), brass)
    _door_part(door, Vector3(0, 0.03, 0.55), Vector3(1.5, 0.05, 0.8), Color("#7a2e36"))

func _door_part(parent: Node3D, at: Vector3, dimensions: Vector3, color: Color, glow: float = 0.0) -> MeshInstance3D:
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = dimensions
    mesh.mesh = box
    mesh.position = at
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.8
    if glow > 0.0:
        material.emission_enabled = true
        material.emission = color
        material.emission_energy_multiplier = glow
    mesh.material_override = material
    parent.add_child(mesh)
    return mesh

## One optional find per district: a lost memory, or the missing man in the safe room.
func _sync_story_marker() -> String:
    var district := int(run_model.get("stage_index"))
    var key := "" if in_archive_zone else "%d:%s:%s" % [district, active_room_id, str(run_model.get("map_seed_value"))]
    if key == story_marker_key:
        return story_marker_id
    story_marker_key = key
    var id := ""
    if active_room_id in ["east_foundry", "checkpoint"] and not in_archive_zone:
        var state: Dictionary = Story.load_state()
        if active_room_id == "east_foundry" and not Story.has_memory(state, district):
            id = "memory"
        elif active_room_id == "checkpoint" and district == SURVIVOR_DISTRICT and not bool(state["survivor_found"]):
            id = "survivor"
    if id != story_marker_id:
        if is_instance_valid(story_marker):
            story_marker.queue_free()
        story_marker = null
        story_marker_id = id
        if not id.is_empty():
            var sprite := Sprite3D.new()
            sprite.texture = load("res://assets/story/student.png" if id == "survivor" else "res://assets/story/cat_3.png")
            sprite.pixel_size = 0.017 if id == "survivor" else 0.025
            sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
            sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
            sprite.position = room_centers[active_room_id] + FIND_OFFSET + Vector3(0, 0.9, 0)
            if id == "memory":
                var label := Label3D.new()
                label.text = "MEMORY"
                label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
                label.position = Vector3(0, 0.9, 0)
                label.modulate = Color("#d9a0ff")
                sprite.add_child(label)
            add_child(sprite)
            story_marker = sprite
    return id

func _show_ending(ending: String) -> void:
    var layer := CanvasLayer.new()
    layer.name = "EndingScreen"
    layer.layer = 130
    add_child(layer)
    var screen := ColorRect.new()
    screen.color = Color(0.06, 0.01, 0.1, 0.98)
    screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(screen)
    for line in [[Story.ENDINGS[ending][0], 18, Color("#d9a0ff"), 90.0], [Story.ENDINGS[ending][1], 7, Color("#ede3c8"), 122.0]]:
        var label := Label.new()
        label.text = line[0]
        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        label.position = Vector2(0, line[3])
        label.size = Vector2(480, 24)
        label.add_theme_font_size_override("font_size", line[1])
        _apply_text_contrast(label, line[2], 3)
        screen.add_child(label)
    _stage_button(screen, "RETURN TO TITLE", Vector2(154, 180), Vector2(172, 28), func(): get_tree().change_scene_to_file("res://scenes/main.tscn"))
