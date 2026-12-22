extends RefCounted
class_name EmberRogueliteRun

# Deterministic stage graph and economy model for the new pre-1.0 campaign.
# Room content is authored; a seed only changes eligible branch/shop placement.
const ROOM_IDS := ["entrance", "combat_01", "junction", "west_gallery", "east_foundry", "elite", "checkpoint", "guardian", "rift_sanctum"]
const SHOP_SOCKETS := ["west_gallery", "east_foundry"]
const STAGE_DATA := [
    {"id":"cloudreach", "name":"Cloudreach", "district":"Floating Civic Quarter"},
    {"id":"gilded_ward", "name":"Gilded Ward", "district":"The Grand Promenade"},
    {"id":"undertow", "name":"The Undertow", "district":"Pressureworks"},
    {"id":"rift_scar", "name":"The Rift Scar", "district":"Fracture Boundary"}
]

var seed_value: int = 0
var stage_index: int = 0
var rooms: Array[Dictionary] = []
var current_room_id: String = "entrance"
var merchant_room_id: String = ""
var run_currency: int = 0
var banked_currency: int = 0
var run_items: Array[String] = []
var permanent_upgrades: Dictionary = {"vitality": 0, "edge": 0, "ward": 0, "voltage": 0, "rift_mastery": 0}
var checkpoint_room_id: String = "entrance"
var checkpoint_activations: int = 0
var checkpoint_activated: bool = false
var boss_defeated: bool = false
var run_active: bool = false
var rng := RandomNumberGenerator.new()

func begin_run(run_seed: int = -1, selected_stage: int = 0) -> void:
    seed_value = run_seed if run_seed >= 0 else int(Time.get_unix_time_from_system()) ^ randi()
    rng.seed = seed_value
    stage_index = clampi(selected_stage, 0, STAGE_DATA.size() - 1)
    run_currency = 0
    run_items.clear()
    current_room_id = "entrance"
    checkpoint_room_id = "entrance"
    checkpoint_activations = 0
    checkpoint_activated = false
    boss_defeated = false
    run_active = true
    _build_stage_graph()

func _build_stage_graph() -> void:
    var socket_index := rng.randi_range(0, SHOP_SOCKETS.size() - 1)
    merchant_room_id = SHOP_SOCKETS[socket_index]
    rooms.clear()
    var links := {
        "entrance": ["combat_01"],
        "combat_01": ["entrance", "junction"],
        "junction": ["combat_01", "west_gallery", "east_foundry"],
        "west_gallery": ["junction", "elite"],
        "east_foundry": ["junction", "elite"],
        "elite": ["west_gallery", "east_foundry", "checkpoint"],
        "checkpoint": ["elite", "guardian"],
        "guardian": ["checkpoint", "rift_sanctum"],
        "rift_sanctum": ["guardian"]
    }
    for room_id in ROOM_IDS:
        rooms.append({
            "id": room_id,
            "links": links[room_id].duplicate(),
            "kind": _room_kind(room_id),
            "has_merchant": room_id == merchant_room_id,
            "visited": room_id == "entrance"
        })

func _room_kind(room_id: String) -> String:
    if room_id == "entrance":
        return "entrance"
    if room_id == "checkpoint":
        return "checkpoint"
    if room_id == "guardian":
        return "guardian"
    if room_id == "rift_sanctum":
        return "sanctum"
    if room_id == "elite":
        return "elite"
    if room_id == merchant_room_id:
        return "merchant"
    if room_id in ["west_gallery", "east_foundry"]:
        return "branch"
    return "combat"

func get_room(room_id: String) -> Dictionary:
    for room in rooms:
        if str(room.get("id", "")) == room_id:
            return room
    return {}

func get_stage() -> Dictionary:
    return STAGE_DATA[stage_index].duplicate(true)

func can_travel_to(room_id: String) -> bool:
    var current := get_room(current_room_id)
    if room_id == "rift_sanctum" and not boss_defeated:
        return false
    return room_id in current.get("links", [])

func travel_to(room_id: String) -> bool:
    if not can_travel_to(room_id):
        return false
    current_room_id = room_id
    for index in range(rooms.size()):
        if str(rooms[index].get("id", "")) == room_id:
            rooms[index]["visited"] = true
            break
    return true

func collect_run_currency(amount: int) -> int:
    if not run_active or amount <= 0:
        return run_currency
    run_currency = mini(999999, run_currency + amount)
    return run_currency

func spend_run_currency(amount: int) -> bool:
    if amount <= 0 or run_currency < amount:
        return false
    run_currency -= amount
    return true

func buy_shop_item(cost: int, item_id: String) -> bool:
    var room := get_room(current_room_id)
    if not bool(room.get("has_merchant", false)) or cost <= 0 or run_currency < cost:
        return false
    if item_id.strip_edges().is_empty():
        return false
    run_currency -= cost
    run_items.append(item_id)
    return true

func add_run_item(item_id: String) -> bool:
    if not run_active or item_id.strip_edges().is_empty():
        return false
    run_items.append(item_id)
    return true

func activate_checkpoint(room_id: String = "checkpoint") -> bool:
    if room_id != "checkpoint" or current_room_id != room_id:
        return false
    banked_currency = mini(999999, banked_currency + run_currency)
    run_currency = 0
    checkpoint_room_id = room_id
    checkpoint_activations += 1
    checkpoint_activated = true
    return true

func purchase_permanent_upgrade(upgrade_id: String, cost: int) -> bool:
    # Checkpoints are reserved for baseline character stats, never active-skill mastery.
    if current_room_id != "checkpoint" or upgrade_id not in ["vitality", "edge", "ward"]:
        return false
    if cost <= 0 or banked_currency < cost:
        return false
    banked_currency -= cost
    permanent_upgrades[upgrade_id] = mini(99, int(permanent_upgrades.get(upgrade_id, 0)) + 1)
    return true

func purchase_special_upgrade(upgrade_id: String, cost: int) -> bool:
    if current_room_id != "rift_sanctum" or not boss_defeated:
        return false
    if upgrade_id not in ["voltage", "rift_mastery"] or cost <= 0 or banked_currency < cost:
        return false
    banked_currency -= cost
    permanent_upgrades[upgrade_id] = mini(99, int(permanent_upgrades.get(upgrade_id, 0)) + 1)
    return true

func complete_stage() -> bool:
    if current_room_id != "rift_sanctum" or not boss_defeated or stage_index >= STAGE_DATA.size() - 1:
        return false
    banked_currency = mini(999999, banked_currency + run_currency)
    run_currency = 0
    stage_index += 1
    current_room_id = "entrance"
    checkpoint_room_id = "entrance"
    checkpoint_activations = 0
    checkpoint_activated = false
    boss_defeated = false
    rng.seed = rng.randi()
    _build_stage_graph()
    return true

func secure_boss_rewards() -> void:
    boss_defeated = true
    banked_currency = mini(999999, banked_currency + run_currency)
    run_currency = 0
    run_items.clear()
    run_active = false

func die_and_reset_run() -> void:
    run_currency = 0
    run_items.clear()
    run_active = true
    current_room_id = checkpoint_room_id
    for index in range(rooms.size()):
        rooms[index]["visited"] = str(rooms[index].get("id", "")) == checkpoint_room_id

func checkpoint_save_data() -> Dictionary:
    return {
        "profile_version": 2,
        "stage_index": stage_index,
        "checkpoint_room_id": checkpoint_room_id,
        "checkpoint_activated": checkpoint_activated,
        "checkpoint_activations": checkpoint_activations,
        "boss_defeated": boss_defeated,
        "banked_currency": banked_currency,
        "permanent_upgrades": permanent_upgrades.duplicate(true)
    }

func load_checkpoint_data(data: Dictionary) -> void:
    # Pre-v2 saves are deliberately discarded during pre-1.0 development.
    # A checkpoint is valid only after the player explicitly rested there.
    var valid_profile := int(data.get("profile_version", 0)) == 2
    stage_index = clampi(int(data.get("stage_index", 0)), 0, STAGE_DATA.size() - 1) if valid_profile else 0
    var restored_checkpoint := str(data.get("checkpoint_room_id", "entrance"))
    var restored_activated := valid_profile and bool(data.get("checkpoint_activated", false))
    if not restored_activated or restored_checkpoint != "checkpoint":
        restored_checkpoint = "entrance"
    banked_currency = clampi(int(data.get("banked_currency", 0)), 0, 999999) if valid_profile else 0
    var upgrades: Variant = data.get("permanent_upgrades", {}) if valid_profile else {}
    if upgrades is Dictionary:
        for key in permanent_upgrades.keys():
            permanent_upgrades[key] = clampi(int(upgrades.get(key, 0)), 0, 99)
    run_currency = 0
    run_items.clear()
    run_active = false
    # A restored checkpoint begins a fresh run seed; transient loot and shop
    # placement must not repeat forever after each app restart.
    begin_run(-1, stage_index)
    checkpoint_room_id = restored_checkpoint
    checkpoint_activated = restored_activated
    checkpoint_activations = int(data.get("checkpoint_activations", 0)) if valid_profile else 0
    boss_defeated = valid_profile and bool(data.get("boss_defeated", false))
    current_room_id = restored_checkpoint
    for index in range(rooms.size()):
        rooms[index]["visited"] = str(rooms[index].get("id", "")) == checkpoint_room_id
