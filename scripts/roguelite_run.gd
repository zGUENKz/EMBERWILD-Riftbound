extends RefCounted
class_name EmberRogueliteRun

# Campaign state is split into transient run state and deliberate safe-point saves.
const StageData = preload("res://scripts/roguelite_stage_data.gd")
const ROOM_IDS := StageData.ROOM_IDS
const SHOP_SOCKETS := StageData.SHOP_SOCKETS
const MINIBOSS_ROOMS := StageData.MINIBOSS_ROOMS
const SAVE_VERSION := 9
const Arsenal = preload("res://scripts/infinite_arsenal.gd")
const STAGE_DATA := StageData.STAGES

var seed_value: int = 0
var map_seed_value: int = 0
var stage_index: int = 0
var rooms: Array[Dictionary] = []
var room_centers: Dictionary = {}
var room_sizes: Dictionary = {}
var corridor_links: Array = []
var corridor_placements: Array[Dictionary] = []
var layout_backend := "fallback"
var layout_variant: int = 0
var current_room_id: String = "entrance"
var merchant_room_id: String = ""
var miniboss_room_id: String = "elite"
var miniboss_vigor_claimed: bool = false # One Vigor reward per district per campaign stage.
var boss_equipment_reward_kind: String = ""
var boss_equipment_reward_id: String = ""
var run_currency: int = 0
var banked_currency: int = 0
var run_items: Array[String] = [] # All firearms and Vigors ever collected this campaign.
var equipped_firearms: Array[String] = []
var equipped_vigors: Array[String] = []
var permanent_upgrades: Dictionary = {"vitality": 0, "salt_capacity": 0, "shield": 0}
var special_skills: Dictionary = {}
var vigor_abilities: Dictionary = {}
var boss_skill_points: int = 0
var boss_skill_point_awarded: bool = false
var weapon_upgrades: Dictionary = {}

var checkpoint_room_id: String = "entrance"
var checkpoint_activations: int = 0
var checkpoint_activated: bool = false
var boss_defeated: bool = false
var purged_rooms: Array = [] # combat areas emptied this district; breaks the Guardian seal
var save_point_id: String = ""
var run_active: bool = false

func begin_run(run_seed: int = -1, selected_stage: int = 0) -> void:
    seed_value = run_seed if run_seed >= 0 else int(Time.get_ticks_usec()) ^ randi()
    map_seed_value = seed_value
    stage_index = clampi(selected_stage, 0, STAGE_DATA.size() - 1)
    run_currency = 0
    run_items.clear()
    equipped_firearms.clear()
    equipped_vigors.clear()
    boss_skill_points = 0
    boss_skill_point_awarded = false
    weapon_upgrades.clear()
    vigor_abilities.clear()
    special_skills.clear()
    current_room_id = "entrance"
    checkpoint_room_id = "entrance"
    checkpoint_activations = 0
    checkpoint_activated = false
    boss_defeated = false
    purged_rooms = []
    boss_skill_point_awarded = false
    save_point_id = ""
    miniboss_vigor_claimed = false
    boss_equipment_reward_kind = ""
    boss_equipment_reward_id = ""
    run_active = true
    _build_stage_graph()

func reroll_stage_content() -> void:
    # A deliberate SAFE rest refreshes the travelling merchant and all run loot.
    var previous_merchant := merchant_room_id
    var previous_miniboss_room := miniboss_room_id
    var previous_room := current_room_id
    var previous_seed := seed_value
    # A SAFE rest may reroll the travelling merchant and roaming miniboss,
    # but must never mutate the map seed: Continue reconstructs this exact layout.
    seed_value = int(Time.get_ticks_usec()) ^ randi() ^ previous_seed
    if seed_value == previous_seed:
        seed_value += 1
    var reroll_rng := RandomNumberGenerator.new()
    reroll_rng.seed = seed_value ^ 0x4D455243
    var eligible_sockets: Array[String] = []
    for socket in SHOP_SOCKETS:
        if socket != previous_merchant:
            eligible_sockets.append(socket)
    merchant_room_id = eligible_sockets[reroll_rng.randi_range(0, eligible_sockets.size() - 1)]
    var miniboss_candidates: Array[String] = []
    for candidate in MINIBOSS_ROOMS:
        if candidate != previous_miniboss_room and candidate != merchant_room_id:
            miniboss_candidates.append(candidate)
    miniboss_room_id = miniboss_candidates[reroll_rng.randi_range(0, miniboss_candidates.size() - 1)]
    for index in range(rooms.size()):
        var room_id := str(rooms[index].get("id", ""))
        rooms[index]["has_merchant"] = room_id == merchant_room_id
        rooms[index]["kind"] = _room_kind(room_id)
    current_room_id = previous_room

func _build_stage_graph() -> void:
    # Each run gets a deterministic graph/layout from its seed. The same seed
    # always reconstructs the same stage, including on Continue.
    var graph_rng := RandomNumberGenerator.new()
    graph_rng.seed = map_seed_value ^ (0x51A7E5 + stage_index * 7919)
    layout_variant = graph_rng.randi_range(0, 2)
    merchant_room_id = SHOP_SOCKETS[graph_rng.randi_range(0, SHOP_SOCKETS.size() - 1)]
    var miniboss_candidates: Array[String] = []
    for candidate in MINIBOSS_ROOMS:
        if candidate != merchant_room_id:
            miniboss_candidates.append(candidate)
    miniboss_room_id = miniboss_candidates[graph_rng.randi_range(0, miniboss_candidates.size() - 1)]

    var branch_first := "west_gallery" if graph_rng.randi_range(0, 1) == 0 else "east_foundry"
    var branch_second := "east_foundry" if branch_first == "west_gallery" else "west_gallery"
    var graph: Dictionary = {}
    for room_id in ROOM_IDS:
        graph[room_id] = []
    _connect_rooms(graph, "entrance", "combat_01")
    _connect_rooms(graph, "combat_01", "junction")
    match layout_variant:
        0:
            _connect_rooms(graph, "junction", "west_gallery")
            _connect_rooms(graph, "junction", "east_foundry")
            _connect_rooms(graph, "west_gallery", "elite")
            _connect_rooms(graph, "east_foundry", "elite")
        1:
            _connect_rooms(graph, "junction", "west_gallery")
            _connect_rooms(graph, "junction", "east_foundry")
            _connect_rooms(graph, "west_gallery", "elite")
            _connect_rooms(graph, "east_foundry", "elite")
            _connect_rooms(graph, branch_first, branch_second)
        2:
            _connect_rooms(graph, "junction", "west_gallery")
            _connect_rooms(graph, "junction", "east_foundry")
            _connect_rooms(graph, "west_gallery", "elite")
            _connect_rooms(graph, "east_foundry", "elite")
            _connect_rooms(graph, "junction", "elite")
    # SAFE is a side-room, never a mandatory gate before the Guardian.
    # Keep the familiar Elite approach, but give every run a direct boss route
    # and a seeded alternate approach to the checkpoint from the earlier map.
    _connect_rooms(graph, "elite", "checkpoint")
    _connect_rooms(graph, "elite", "guardian")
    _connect_rooms(graph, "checkpoint", "guardian")
    var checkpoint_approach_pool: Array[String] = ["junction", "west_gallery", "east_foundry"]
    var checkpoint_approach := checkpoint_approach_pool[graph_rng.randi_range(0, checkpoint_approach_pool.size() - 1)]
    _connect_rooms(graph, checkpoint_approach, "checkpoint")
    _connect_rooms(graph, "guardian", "rift_sanctum")

    # Geometry has its own stream so topology edits cannot perturb room placement.
    var layout_rng := RandomNumberGenerator.new()
    layout_rng.seed = map_seed_value ^ (0x1A70F1 + stage_index * 3571)
    var depth_step := layout_rng.randf_range(21.0, 27.0)
    var lateral_shift := layout_rng.randf_range(-4.0, 4.0)
    room_centers = {
        "entrance": Vector3(0, 0, 0),
        "combat_01": Vector3(lateral_shift * 0.35, 0, -depth_step),
        "junction": Vector3(lateral_shift, 0, -depth_step * 2.0),
        "west_gallery": Vector3(-layout_rng.randf_range(22.0, 29.0), 0, -depth_step * 3.0 - layout_rng.randf_range(-3.0, 3.0)),
        "east_foundry": Vector3(layout_rng.randf_range(22.0, 29.0), 0, -depth_step * 3.0 - layout_rng.randf_range(-3.0, 3.0)),
        "elite": Vector3(-lateral_shift * 0.5, 0, -depth_step * 4.0),
        "checkpoint": Vector3(lateral_shift * 0.25, 0, -depth_step * 5.0),
        "guardian": Vector3(-lateral_shift * 0.25, 0, -depth_step * 6.0),
        "rift_sanctum": Vector3(0, 0, -depth_step * 7.0)
    }
    room_sizes.clear()
    for room_id in ROOM_IDS:
        var size_rng := RandomNumberGenerator.new()
        size_rng.seed = map_seed_value ^ room_id.hash() ^ (stage_index * 65537) ^ 0x61B9
        var width := 25.0 if room_id in ["entrance", "checkpoint"] else (29.0 if room_id in ["elite", "guardian"] else size_rng.randf_range(21.0, 28.0))
        var depth := 25.0 if room_id in ["entrance", "checkpoint"] else (29.0 if room_id in ["elite", "guardian"] else size_rng.randf_range(21.0, 28.0))
        room_sizes[room_id] = Vector2(width, depth)
    corridor_links.clear()
    corridor_placements.clear()
    rooms.clear()
    for room_id in ROOM_IDS:
        var room_links: Array = graph[room_id].duplicate()
        room_links.sort()
        rooms.append({
            "id": room_id,
            "links": room_links,
            "kind": _room_kind(room_id),
            "has_merchant": room_id == merchant_room_id,
            "visited": room_id == "entrance",
            "layout_variant": layout_variant
        })
    # Guard against a malformed future graph edit before it reaches the scene.
    assert(_has_route(graph, "entrance", "rift_sanctum"), "Generated stage graph must connect entrance to the Sanctum")
    for room_id in ROOM_IDS:
        for linked_room in graph[room_id]:
            if room_id < str(linked_room):
                corridor_links.append([room_id, str(linked_room)])

    # Edgar owns spatial placement only. The campaign graph, room identities,
    # SAFE/Guardian rules and progression remain defined by this run model.
    var edgar_layout := EmberRogueliteEdgarLayout.generate(
        ROOM_IDS,
        corridor_links,
        map_seed_value ^ (0xED6A + stage_index * 7919)
    )
    if not edgar_layout.is_empty():
        room_centers = edgar_layout["centers"].duplicate(true)
        room_sizes = edgar_layout["room_sizes"].duplicate(true)
        corridor_placements = edgar_layout["corridor_placements"].duplicate(true)
        layout_backend = "edgar"
    else:
        # Keep the established deterministic layout as a safe fallback if the
        # add-on is missing or rejects a future graph/template combination.
        corridor_placements.clear()
        layout_backend = "fallback"

func _connect_rooms(graph: Dictionary, room_a: String, room_b: String) -> void:
    if not graph.has(room_a) or not graph.has(room_b):
        return
    if not graph[room_a].has(room_b):
        graph[room_a].append(room_b)
    if not graph[room_b].has(room_a):
        graph[room_b].append(room_a)

func _has_route(graph: Dictionary, start_id: String, target_id: String) -> bool:
    var pending: Array[String] = [start_id]
    var visited: Array[String] = []
    while not pending.is_empty():
        var current: String = pending.pop_front()
        if current == target_id:
            return true
        if visited.has(current):
            continue
        visited.append(current)
        for neighbor in graph.get(current, []):
            if not visited.has(str(neighbor)):
                pending.append(str(neighbor))
    return false

func get_room_center(room_id: String) -> Vector3:
    return room_centers.get(room_id, Vector3.ZERO)

func get_corridor_links() -> Array:
    return corridor_links.duplicate(true)

func get_stage_count() -> int:
    return STAGE_DATA.size()

func get_zone_firearm_pool(stage_override: int = -1) -> Array[String]:
    var selected_stage := stage_index if stage_override < 0 else clampi(stage_override, 0, STAGE_DATA.size() - 1)
    match selected_stage:
        0: return ["broadsider_pistol"]
        1: return ["broadsider_pistol", "machine_gun", "china_broom_shotgun"]
        2: return ["broadsider_pistol", "machine_gun", "china_broom_shotgun", "huntsman_carbine", "hand_cannon", "repeater", "volley_gun", "heater"]
        _: return Arsenal.firearm_ids()

func get_zone_vigor_pool(stage_override: int = -1) -> Array[String]:
    var selected_stage := stage_index if stage_override < 0 else clampi(stage_override, 0, STAGE_DATA.size() - 1)
    match selected_stage:
        0: return ["devils_kiss", "possession"]
        1: return ["devils_kiss", "possession", "murder_of_crows"]
        2: return ["devils_kiss", "possession", "murder_of_crows", "bucking_bronco", "shock_jockey"]
        _:
            var all_vigors: Array[String] = []
            for vigor_id in Arsenal.VIGORS.keys():
                all_vigors.append(str(vigor_id))
            return all_vigors

func get_zone_difficulty_scale() -> float:
    return 1.0 + float(stage_index) * 0.22

func get_room_encounter_count(room_id: String) -> int:
    # Encounter density is randomized per room and run seed, while the stage
    # controls the allowed range. SAFE/transition rooms and the Guardian stay
    # outside this regular encounter roll.
    var minimum_count := 0
    var maximum_count := 0
    # The Wayfarer's room is a sanctuary: nothing ever spawns there.
    if room_id == merchant_room_id:
        return 0
    match room_id:
        "combat_01":
            minimum_count = 2
            maximum_count = 4
        "west_gallery", "east_foundry":
            minimum_count = 1
            maximum_count = 3
        "elite":
            minimum_count = 3
            maximum_count = 5
        "junction":
            minimum_count = 1
            maximum_count = 2
        _:
            return 0

    var progression_bonus := floori(float(stage_index) / 2.0)
    minimum_count += progression_bonus
    maximum_count = mini(6, maximum_count + progression_bonus)
    if room_id == miniboss_room_id:
        minimum_count = maxi(2, minimum_count)
        maximum_count = maxi(minimum_count, maximum_count)

    # Use an independent deterministic stream so count rolls cannot perturb
    # enemy role composition, loot, or other encounter RNG.
    var count_rng := RandomNumberGenerator.new()
    count_rng.seed = map_seed_value ^ room_id.hash() ^ (stage_index * 65537) ^ 0xE11C0
    return count_rng.randi_range(minimum_count, maximum_count)

func get_room_encounter_composition(room_id: String) -> Array[Dictionary]:
    # Composition is tied to the immutable map seed, not the rerollable loot
    # seed. Resting at SAFE can refresh supplies without changing room tactics.
    var count := get_room_encounter_count(room_id)
    var composition: Array[Dictionary] = []
    if count <= 0:
        return composition

    var rng := RandomNumberGenerator.new()
    rng.seed = map_seed_value ^ room_id.hash() ^ (stage_index * 104729) ^ 0xC04B47

    var miniboss_in_room := room_id == miniboss_room_id
    if miniboss_in_room:
        composition.append({
            "role_id": "miniboss",
            "is_miniboss": true,
            "is_ranged": false
        })

    var regular_count := count - composition.size()
    if regular_count <= 0:
        return composition

    # Only roles already supported by enemy_3d.gd are used: frontline melee
    # pressure and ranged firearm support. No new enemy types are fabricated.
    var ranged_count := 0
    match room_id:
        "combat_01", "west_gallery", "east_foundry", "elite":
            ranged_count = 1 if regular_count >= 2 else 0
        "junction":
            ranged_count = 0
        _:
            ranged_count = 0

    # Later districts introduce a second marksman only in larger encounters.
    if stage_index >= 2 and room_id in ["combat_01", "elite"] and regular_count >= 4:
        ranged_count = 2
    elif stage_index >= 3 and room_id in ["west_gallery", "east_foundry"] and regular_count >= 3:
        ranged_count = 2
    ranged_count = mini(ranged_count, mini(2, floori(float(regular_count) / 2.0)))

    var regular_roles: Array[Dictionary] = []
    for index in range(ranged_count):
        regular_roles.append({"role_id": "marksman", "is_miniboss": false, "is_ranged": true})
    for index in range(regular_count - ranged_count):
        regular_roles.append({"role_id": "frontline", "is_miniboss": false, "is_ranged": false})

    # Deterministic Fisher-Yates shuffle varies positions without depending on
    # room-entry order or any other random stream.
    for index in range(regular_roles.size() - 1, 0, -1):
        var swap_index := rng.randi_range(0, index)
        var temporary: Dictionary = regular_roles[index]
        regular_roles[index] = regular_roles[swap_index]
        regular_roles[swap_index] = temporary

    composition.append_array(regular_roles)
    return composition

func _room_kind(room_id: String) -> String:
    if room_id == "entrance": return "entrance"
    if room_id == "checkpoint": return "checkpoint"
    if room_id == "guardian": return "guardian"
    if room_id == "rift_sanctum": return "sanctum"
    if room_id == "elite": return "elite"
    if room_id == merchant_room_id: return "merchant"
    if room_id in ["west_gallery", "east_foundry"]: return "branch"
    return "combat"

func get_room(room_id: String) -> Dictionary:
    for room in rooms:
        if str(room.get("id", "")) == room_id: return room
    return {}

func get_stage() -> Dictionary:
    return STAGE_DATA[stage_index].duplicate(true)

func can_travel_to(room_id: String) -> bool:
    var current := get_room(current_room_id)
    if room_id == "rift_sanctum" and not boss_defeated: return false
    return room_id in current.get("links", [])

## Physical presence is authoritative: a player who reaches a room by any walkway
## is in it, even when the campaign graph has no direct link.
func arrive_at(room_id: String) -> bool:
    if room_id == "rift_sanctum" or not ROOM_IDS.has(room_id):
        return false
    current_room_id = room_id
    for index in range(rooms.size()):
        if str(rooms[index].get("id", "")) == room_id:
            rooms[index]["visited"] = true
            break
    return true

func travel_to(room_id: String) -> bool:
    if not can_travel_to(room_id): return false
    current_room_id = room_id
    for index in range(rooms.size()):
        if str(rooms[index].get("id", "")) == room_id:
            rooms[index]["visited"] = true
            break
    return true

func collect_run_currency(amount: int) -> int:
    if not run_active or amount <= 0: return run_currency
    run_currency = mini(999999, run_currency + amount)
    return run_currency

func spend_run_currency(amount: int) -> bool:
    if amount <= 0 or run_currency < amount: return false
    run_currency -= amount
    return true

func buy_shop_item(cost: int, item_id: String) -> bool:
    var room := get_room(current_room_id)
    if not bool(room.get("has_merchant", false)) or cost <= 0 or run_currency < cost or item_id.strip_edges().is_empty(): return false
    run_currency -= cost
    run_items.append(item_id)
    return true

func add_run_item(item_id: String) -> bool:
    if not run_active or item_id.strip_edges().is_empty():
        return false
    if item_id not in Arsenal.FIREARMS and item_id not in Arsenal.VIGORS:
        return false
    if run_items.has(item_id):
        return false
    run_items.append(item_id)
    return true

func equip_firearm(firearm_id: String, replace_slot: int = -1) -> bool:
    if not run_items.has(firearm_id) or firearm_id not in Arsenal.FIREARMS:
        return false
    if equipped_firearms.has(firearm_id):
        return true
    if equipped_firearms.size() < 2:
        equipped_firearms.append(firearm_id)
        return true
    if replace_slot < 0 or replace_slot >= equipped_firearms.size():
        return false
    equipped_firearms[replace_slot] = firearm_id
    return true

func equip_vigor(vigor_id: String, replace_slot: int = -1) -> bool:
    if current_room_id != "checkpoint" and current_room_id != "rift_sanctum":
        return false
    if not run_items.has(vigor_id) or vigor_id not in Arsenal.VIGORS:
        return false
    if equipped_vigors.has(vigor_id):
        return true
    if equipped_vigors.size() < 2:
        equipped_vigors.append(vigor_id)
        return true
    if replace_slot < 0 or replace_slot >= equipped_vigors.size():
        return false
    equipped_vigors[replace_slot] = vigor_id
    return true

func set_firearm_loadout(slot_one: String, slot_two: String) -> bool:
    if current_room_id != "checkpoint" and current_room_id != "rift_sanctum":
        return false
    var requested: Array[String] = []
    for firearm_id in [slot_one, slot_two]:
        if firearm_id.is_empty():
            continue
        if not run_items.has(firearm_id) or firearm_id not in Arsenal.FIREARMS or requested.has(firearm_id):
            return false
        requested.append(firearm_id)
    equipped_firearms = requested
    return true

func equip_vigor_from_pickup(vigor_id: String, replace_slot: int = 0) -> bool:
    if not run_items.has(vigor_id) or vigor_id not in Arsenal.VIGORS:
        return false
    if equipped_vigors.has(vigor_id):
        return true
    if equipped_vigors.size() < 2:
        equipped_vigors.append(vigor_id)
        return true
    if replace_slot < 0 or replace_slot >= equipped_vigors.size():
        replace_slot = 0
    equipped_vigors[replace_slot] = vigor_id
    return true

func claim_miniboss_vigor_reward() -> bool:
    if miniboss_vigor_claimed:
        return false
    miniboss_vigor_claimed = true
    return true

func set_vigor_loadout(slot_one: String, slot_two: String) -> bool:
    if current_room_id != "checkpoint" and current_room_id != "rift_sanctum":
        return false
    var requested: Array[String] = []
    for vigor_id in [slot_one, slot_two]:
        if vigor_id.is_empty():
            continue
        if not run_items.has(vigor_id) or vigor_id not in Arsenal.VIGORS or requested.has(vigor_id):
            return false
        requested.append(vigor_id)
    equipped_vigors = requested
    return true

func activate_checkpoint(room_id: String = "checkpoint") -> bool:
    if room_id != "checkpoint" or current_room_id != room_id: return false
    banked_currency = mini(999999, banked_currency + run_currency)
    run_currency = 0
    checkpoint_room_id = room_id
    checkpoint_activations += 1
    checkpoint_activated = true
    save_point_id = "checkpoint"
    return true

func permanent_upgrade_cost(upgrade_id: String) -> int:
    var level := int(permanent_upgrades.get(upgrade_id, 0))
    if upgrade_id in ["vitality", "salt_capacity"]:
        if level >= 10:
            return -1
        return int(ceil(100.0 * pow(1.6, float(level))))
    if upgrade_id == "shield":
        if level >= 5:
            return -1
        return 200 * int(pow(2.0, float(level)))
    return -1

func purchase_permanent_upgrade(upgrade_id: String, requested_cost: int = -1) -> bool:
    if current_room_id != "checkpoint" or upgrade_id not in ["vitality", "salt_capacity", "shield"]:
        return false
    var cost := permanent_upgrade_cost(upgrade_id)
    var level := int(permanent_upgrades.get(upgrade_id, 0))
    var level_cap := 5 if upgrade_id == "shield" else 10
    if level >= level_cap or cost <= 0 or (requested_cost >= 0 and requested_cost != cost) or banked_currency < cost:
        return false
    banked_currency -= cost
    permanent_upgrades[upgrade_id] = level + 1
    return true

func purchase_special_upgrade(upgrade_id: String, cost: int = 1) -> bool:
    if current_room_id != "rift_sanctum" or not boss_defeated or cost != 1 or boss_skill_points < 1:
        return false
    var skill_id := upgrade_id
    if upgrade_id.begins_with("weapon_specialist:"):
        var firearm_id := upgrade_id.trim_prefix("weapon_specialist:")
        if firearm_id not in Arsenal.FIREARMS or not run_items.has(firearm_id):
            return false
    elif upgrade_id not in ["burning_halo", "electric_touch", "reapers_due", "ammo_scavenger", "salt_harvest"]:
        return false
    if bool(special_skills.get(skill_id, false)):
        return false
    boss_skill_points -= 1
    special_skills[skill_id] = true
    return true

func purchase_vigor_ability(vigor_id: String, requested_cost: int = 1) -> bool:
    if current_room_id != "rift_sanctum" or not boss_defeated or requested_cost != 1 or boss_skill_points < 1:
        return false
    if vigor_id.strip_edges().is_empty() or not run_items.has(vigor_id) or vigor_id not in Arsenal.VIGORS:
        return false
    if bool(vigor_abilities.get(vigor_id, false)):
        return false
    boss_skill_points -= 1
    vigor_abilities[vigor_id] = true
    return true

func purchase_weapon_upgrade(firearm_id: String, requested_cost: int = -1) -> bool:
    if current_room_id != "rift_sanctum" or not boss_defeated:
        return false
    if firearm_id.strip_edges().is_empty() or not run_items.has(firearm_id) or firearm_id not in Arsenal.FIREARMS:
        return false
    var level := int(weapon_upgrades.get(firearm_id, 0))
    var cost := Arsenal.weapon_upgrade_cost(level)
    if level >= 3 or (requested_cost >= 0 and requested_cost != cost) or banked_currency < cost:
        return false
    banked_currency -= cost
    weapon_upgrades[firearm_id] = level + 1
    return true



func complete_stage() -> bool:
    if current_room_id != "rift_sanctum" or not boss_defeated or stage_index >= STAGE_DATA.size() - 1: return false
    banked_currency = mini(999999, banked_currency + run_currency)
    run_currency = 0
    stage_index += 1
    checkpoint_room_id = "entrance"
    checkpoint_activations = 0
    checkpoint_activated = false
    boss_defeated = false
    purged_rooms = []
    boss_skill_point_awarded = false
    miniboss_vigor_claimed = false
    boss_equipment_reward_kind = ""
    boss_equipment_reward_id = ""
    save_point_id = ""
    _build_stage_graph()
    current_room_id = "entrance"
    return true

func secure_boss_rewards() -> void:
    boss_defeated = true
    banked_currency = mini(999999, banked_currency + run_currency)
    run_currency = 0
    # Keep the acquired weapon and power loadout through the boss reward.
    # The Sanctum is the next explicit save point.
    run_active = true

func collect_boss_skill_point() -> bool:
    if not boss_defeated or boss_skill_point_awarded:
        return false
    boss_skill_point_awarded = true
    boss_skill_points = mini(99, boss_skill_points + 1)
    return true

func _reset_campaign_progress() -> void:
    banked_currency = 0
    boss_skill_points = 0
    boss_skill_point_awarded = false
    weapon_upgrades.clear()
    vigor_abilities.clear()
    special_skills.clear()
    permanent_upgrades = {"vitality": 0, "salt_capacity": 0, "shield": 0}
    stage_index = 0

func die_and_reset_run() -> void:
    # Death is a full campaign wipe, even after a checkpoint, boss or later stage.
    _reset_campaign_progress()
    begin_run(-1, 0)

func can_save_here() -> bool:
    return current_room_id == "checkpoint" or (current_room_id == "rift_sanctum" and boss_defeated)

func checkpoint_save_data() -> Dictionary:
    if not can_save_here():
        return {}
    save_point_id = "rift_sanctum" if current_room_id == "rift_sanctum" else "checkpoint"
    return {
        "profile_version": SAVE_VERSION,
        "save_point_id": save_point_id,
        "stage_index": stage_index,
        "current_room_id": current_room_id,
        "purged_rooms": purged_rooms.duplicate(),
        "seed_value": seed_value,
        "map_seed_value": map_seed_value,
        "merchant_room_id": merchant_room_id,
        "checkpoint_room_id": checkpoint_room_id,
        "checkpoint_activated": checkpoint_activated,
        "checkpoint_activations": checkpoint_activations,
        "boss_defeated": boss_defeated,
        "miniboss_room_id": miniboss_room_id,
        "miniboss_vigor_claimed": miniboss_vigor_claimed,
        "boss_equipment_reward_kind": boss_equipment_reward_kind,
        "boss_equipment_reward_id": boss_equipment_reward_id,
        "banked_currency": banked_currency,
        "boss_skill_points": boss_skill_points,
        "boss_skill_point_awarded": boss_skill_point_awarded,
        "weapon_upgrades": weapon_upgrades.duplicate(true),
        "special_skills": special_skills.duplicate(true),
        "vigor_abilities": vigor_abilities.duplicate(true),
        "permanent_upgrades": permanent_upgrades.duplicate(true),
        "run_items": run_items.duplicate(),
        "equipped_firearms": equipped_firearms.duplicate(),
        "equipped_vigors": equipped_vigors.duplicate()
    }
func _is_whole_number(value: Variant) -> bool:
    if typeof(value) == TYPE_INT:
        return true
    if typeof(value) != TYPE_FLOAT:
        return false
    var number := float(value)
    return not is_nan(number) and not is_inf(number) and number == floor(number)

func load_checkpoint_data(data: Dictionary) -> bool:
    # Only explicit SAFE or post-boss Sanctum snapshots are valid Continue points.
    # A SAFE snapshot may also preserve the boss-defeated world state when the
    # player returns to checkpoint and rests after defeating the guardian.
    var raw_version: Variant = data.get("profile_version", 0)
    var raw_stage: Variant = data.get("stage_index", -1)
    var raw_seed: Variant = data.get("seed_value", null)
    var raw_map_seed: Variant = data.get("map_seed_value", raw_seed)
    var raw_checkpoint_activations: Variant = data.get("checkpoint_activations", 0)
    var restored_point := str(data.get("save_point_id", ""))
    var restored_room := str(data.get("current_room_id", ""))
    var restored_checkpoint_room := str(data.get("checkpoint_room_id", ""))
    var checkpoint_was_activated := bool(data.get("checkpoint_activated", false))
    var boss_was_defeated := bool(data.get("boss_defeated", false))
    var valid_header := (
        _is_whole_number(raw_version)
        and int(raw_version) == SAVE_VERSION
        and _is_whole_number(raw_stage)
        and int(raw_stage) >= 0
        and int(raw_stage) < STAGE_DATA.size()
        and _is_whole_number(raw_seed)
        and _is_whole_number(raw_map_seed)
        and _is_whole_number(raw_checkpoint_activations)
        and int(raw_checkpoint_activations) >= 0
    )
    var valid_checkpoint := (
        valid_header
        and restored_point == "checkpoint"
        and restored_room == "checkpoint"
        and restored_checkpoint_room == "checkpoint"
        and checkpoint_was_activated
        and int(raw_checkpoint_activations) >= 1
    )
    # The post-boss Sanctum is independently saveable; the player is not
    # required to have rested at the earlier SAFE checkpoint first.
    var valid_sanctum := (
        valid_header
        and restored_point == "rift_sanctum"
        and restored_room == "rift_sanctum"
        and boss_was_defeated
        and restored_checkpoint_room in ["entrance", "checkpoint"]
        and (not checkpoint_was_activated or restored_checkpoint_room == "checkpoint")
    )
    if not valid_checkpoint and not valid_sanctum:
        push_warning(
            "Rejected checkpoint profile: version=%s stage=%s seed_type=%s save_point=%s room=%s checkpoint_room=%s checkpoint_activated=%s boss_defeated=%s checkpoint_activations=%s"
            % [raw_version, raw_stage, typeof(raw_seed), restored_point, restored_room, restored_checkpoint_room, checkpoint_was_activated, boss_was_defeated, raw_checkpoint_activations]
        )
        _reset_campaign_progress()
        begin_run(-1, 0)
        return false

    var restored_stage := int(raw_stage)
    var restored_seed := int(raw_seed)
    var restored_map_seed := int(raw_map_seed)
    begin_run(restored_map_seed, restored_stage)
    seed_value = restored_seed
    map_seed_value = restored_map_seed

    banked_currency = clampi(int(data.get("banked_currency", 0)), 0, 999999)
    var upgrades: Variant = data.get("permanent_upgrades", {})
    if upgrades is Dictionary:
        for key in permanent_upgrades.keys():
            var cap := 10 if key in ["vitality", "salt_capacity"] else 5
            permanent_upgrades[key] = clampi(int(upgrades.get(key, 0)), 0, cap)

    # Restore the full campaign collection before applying any per-item upgrade
    # or equipped-slot references. Invalid and duplicate IDs are ignored.
    var saved_items: Variant = data.get("run_items", [])
    if saved_items is Array:
        for item in saved_items:
            var item_id := str(item)
            if (item_id in Arsenal.FIREARMS or item_id in Arsenal.VIGORS) and not run_items.has(item_id):
                run_items.append(item_id)

    var saved_weapon_upgrades: Variant = data.get("weapon_upgrades", {})
    if saved_weapon_upgrades is Dictionary:
        for weapon_id in saved_weapon_upgrades.keys():
            var firearm_id := str(weapon_id)
            if firearm_id in Arsenal.FIREARMS and run_items.has(firearm_id):
                weapon_upgrades[firearm_id] = clampi(int(saved_weapon_upgrades[weapon_id]), 0, 3)

    var saved_skills: Variant = data.get("special_skills", {})
    if saved_skills is Dictionary:
        for skill_id in saved_skills.keys():
            var key := str(skill_id)
            var valid_skill := key in ["burning_halo", "electric_touch", "reapers_due", "ammo_scavenger", "salt_harvest"]
            if key.begins_with("weapon_specialist:"):
                var firearm_id := key.trim_prefix("weapon_specialist:")
                valid_skill = firearm_id in Arsenal.FIREARMS and run_items.has(firearm_id)
            if valid_skill and bool(saved_skills[skill_id]):
                special_skills[key] = true

    var saved_vigor_abilities: Variant = data.get("vigor_abilities", {})
    if saved_vigor_abilities is Dictionary:
        for vigor_id in saved_vigor_abilities.keys():
            var power_id := str(vigor_id)
            if power_id in Arsenal.VIGORS and run_items.has(power_id) and bool(saved_vigor_abilities[vigor_id]):
                vigor_abilities[power_id] = true

    var saved_firearms: Variant = data.get("equipped_firearms", [])
    if saved_firearms is Array:
        for item in saved_firearms:
            var firearm_id := str(item)
            if equipped_firearms.size() < 2 and run_items.has(firearm_id) and firearm_id in Arsenal.FIREARMS and not equipped_firearms.has(firearm_id):
                equipped_firearms.append(firearm_id)

    var saved_vigors: Variant = data.get("equipped_vigors", [])
    if saved_vigors is Array:
        for item in saved_vigors:
            var vigor_id := str(item)
            if equipped_vigors.size() < 2 and run_items.has(vigor_id) and vigor_id in Arsenal.VIGORS and not equipped_vigors.has(vigor_id):
                equipped_vigors.append(vigor_id)

    var restored_merchant_room := str(data.get("merchant_room_id", merchant_room_id))
    if restored_merchant_room in SHOP_SOCKETS:
        merchant_room_id = restored_merchant_room
        for room_index in range(rooms.size()):
            var room_id := str(rooms[room_index].get("id", ""))
            rooms[room_index]["has_merchant"] = room_id == merchant_room_id
            rooms[room_index]["kind"] = _room_kind(room_id)
    var restored_miniboss_room := str(data.get("miniboss_room_id", miniboss_room_id))
    miniboss_room_id = restored_miniboss_room if restored_miniboss_room in MINIBOSS_ROOMS else miniboss_room_id
    miniboss_vigor_claimed = bool(data.get("miniboss_vigor_claimed", false))
    boss_equipment_reward_kind = str(data.get("boss_equipment_reward_kind", ""))
    boss_equipment_reward_id = str(data.get("boss_equipment_reward_id", ""))
    if boss_equipment_reward_kind == "firearm" and boss_equipment_reward_id not in Arsenal.FIREARMS:
        boss_equipment_reward_kind = ""
        boss_equipment_reward_id = ""
    elif boss_equipment_reward_kind == "vigor" and boss_equipment_reward_id not in Arsenal.VIGORS:
        boss_equipment_reward_kind = ""
        boss_equipment_reward_id = ""
    elif boss_equipment_reward_kind not in ["", "firearm", "vigor"]:
        boss_equipment_reward_kind = ""
        boss_equipment_reward_id = ""
    checkpoint_activated = checkpoint_was_activated
    checkpoint_room_id = restored_checkpoint_room
    checkpoint_activations = clampi(int(raw_checkpoint_activations), 0, 1000000)
    boss_defeated = boss_was_defeated
    boss_skill_points = clampi(int(data.get("boss_skill_points", 0)), 0, 99)
    boss_skill_point_awarded = bool(data.get("boss_skill_point_awarded", false))
    current_room_id = restored_room
    var saved_purged: Variant = data.get("purged_rooms", [])
    purged_rooms = saved_purged.duplicate() if saved_purged is Array else []
    save_point_id = restored_point
    for index in range(rooms.size()):
        rooms[index]["visited"] = str(rooms[index].get("id", "")) == current_room_id
    return true
