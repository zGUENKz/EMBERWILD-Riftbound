extends RefCounted
class_name EmberRogueliteLootTable

# Loot is selected from stage progression pools, never from an enemy's equipped gear.
# Weights are relative and intentionally kept data-driven for later balance passes.
const ENEMY_TABLES := {
    "melee": [
        {"kind": "currency", "weight": 28},
        {"kind": "salts", "weight": 18},
        {"kind": "ammo", "weight": 16},
        {"kind": "health", "weight": 10},
        {"kind": "firearm", "weight": 10},
        {"kind": "vigor", "weight": 8},
        {"kind": "none", "weight": 10}
    ],
    "ranged": [
        {"kind": "currency", "weight": 22},
        {"kind": "salts", "weight": 14},
        {"kind": "ammo", "weight": 24},
        {"kind": "health", "weight": 8},
        {"kind": "firearm", "weight": 16},
        {"kind": "vigor", "weight": 8},
        {"kind": "none", "weight": 8}
    ]
}

const CONTAINER_TABLE := [
    {"kind": "currency", "weight": 30},
    {"kind": "health", "weight": 20},
    {"kind": "salts", "weight": 20},
    {"kind": "ammo", "weight": 30}
]

static func _roll_entry(entries: Array, rng: RandomNumberGenerator) -> String:
    var total_weight := 0
    for entry in entries:
        total_weight += maxi(0, int(entry.get("weight", 0)))
    if total_weight <= 0:
        return ""
    var roll := rng.randi_range(1, total_weight)
    for entry in entries:
        roll -= maxi(0, int(entry.get("weight", 0)))
        if roll <= 0:
            return str(entry.get("kind", ""))
    return ""

static func _pick(values: Array, rng: RandomNumberGenerator) -> String:
    if values.is_empty():
        return ""
    return str(values[rng.randi_range(0, values.size() - 1)])

static func roll_enemy_drop(
    enemy_type: String,
    firearm_pool: Array,
    vigor_pool: Array,
    owned_firearms: Array,
    owned_vigors: Array,
    ammo_types: Array,
    rng: RandomNumberGenerator,
    guarantee_first_firearm: bool = false
) -> Dictionary:
    if guarantee_first_firearm and not firearm_pool.is_empty():
        var guaranteed_id := _pick(firearm_pool, rng)
        return {"kind": "firearm", "id": guaranteed_id, "amount": 0, "source": "progression_guarantee"}

    var table: Array = ENEMY_TABLES.get(enemy_type, ENEMY_TABLES["melee"])
    var kind := _roll_entry(table, rng)
    match kind:
        "currency":
            return {"kind": "currency", "id": "", "amount": 10, "source": enemy_type}
        "health":
            return {"kind": "health", "id": "", "amount": 28, "source": enemy_type}
        "salts":
            return {"kind": "salts", "id": "", "amount": 12, "source": enemy_type}
        "ammo":
            var ammo_type := _pick(ammo_types, rng)
            if ammo_type.is_empty():
                return {"kind": "salts", "id": "", "amount": 12, "source": "ammo_fallback"}
            return {"kind": "ammo", "id": ammo_type, "amount": 12, "source": enemy_type}
        "firearm":
            var new_firearms: Array = firearm_pool.filter(func(item: Variant) -> bool: return not owned_firearms.has(str(item)))
            if not new_firearms.is_empty():
                return {"kind": "firearm", "id": _pick(new_firearms, rng), "amount": 0, "source": enemy_type}
            var duplicate_id := _pick(firearm_pool, rng)
            if duplicate_id.is_empty():
                return {"kind": "salts", "id": "", "amount": 12, "source": "firearm_fallback"}
            var ammo_fallback := str(ArsenalAmmoType.get(duplicate_id, "pistol"))
            return {"kind": "ammo", "id": ammo_fallback, "amount": 18, "source": "duplicate_firearm"}
        "vigor":
            var new_vigors: Array = vigor_pool.filter(func(item: Variant) -> bool: return not owned_vigors.has(str(item)))
            if not new_vigors.is_empty():
                return {"kind": "vigor", "id": _pick(new_vigors, rng), "amount": 0, "source": enemy_type}
            return {"kind": "salts", "id": "", "amount": 16, "source": "duplicate_vigor"}
        _:
            return {}

# A miniboss is a deliberate Vigor reward source. Its reward is rolled independently
# from the Vigor it uses in combat, and callers enforce one claim per district.
static func roll_miniboss_vigor(vigor_pool: Array, owned_vigors: Array, rng: RandomNumberGenerator) -> Dictionary:
    var available: Array = vigor_pool.filter(func(item: Variant) -> bool: return not owned_vigors.has(str(item)))
    if available.is_empty():
        return {"kind": "salts", "id": "", "amount": 20, "source": "miniboss_duplicate"}
    return {"kind": "vigor", "id": _pick(available, rng), "amount": 0, "source": "miniboss"}

static func roll_container_drop(ammo_types: Array, rng: RandomNumberGenerator) -> String:
    var kind := _roll_entry(CONTAINER_TABLE, rng)
    if kind == "ammo":
        var ammo_type := _pick(ammo_types, rng)
        return "ammo_" + ammo_type if not ammo_type.is_empty() else "salts"
    return kind

# Keep this mapping independent from enemy equipment assignment.
const ArsenalAmmoType := {
    "broadsider_pistol": "pistol",
    "machine_gun": "light",
    "china_broom_shotgun": "shells",
    "huntsman_carbine": "rifle",
    "hand_cannon": "heavy",
    "repeater": "light",
    "volley_gun": "heavy",
    "heater": "heavy",
    "rpg": "explosive"
}
