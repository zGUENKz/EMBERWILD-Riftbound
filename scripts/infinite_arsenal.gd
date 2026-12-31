extends RefCounted
class_name EmberwildInfiniteArsenal

# BioShock Infinite weapon/Vigor identities are used as gameplay references.
# Models and detailed animations remain deferred for a later art review.
const MELEE := {
    "sky_hook": {"name":"Sky-Hook", "damage":30, "range":2.55, "cooldown":0.48}
}
const FIREARMS := {
    "broadsider_pistol": {"name":"Broadsider Pistol", "damage":24, "cooldown":0.38, "reload_time":1.25, "upgrade_damage":0.08, "upgrade_magazine":1, "upgrade_fire_rate":0.04, "upgrade_reload":0.08, "speed":24.0, "pellets":1, "spread":0.0, "ammo_type":"pistol", "magazine":8, "reserve_max":40, "starting_reserve":16, "pickup_ammo":8},
    "machine_gun": {"name":"Machine Gun", "damage":13, "cooldown":0.12, "reload_time":1.8, "upgrade_damage":0.05, "upgrade_magazine":0.18, "upgrade_fire_rate":0.08, "upgrade_reload":0.06, "speed":25.0, "pellets":1, "spread":0.035, "ammo_type":"light", "magazine":30, "reserve_max":120, "starting_reserve":36, "pickup_ammo":18},
    "china_broom_shotgun": {"name":"China Broom Shotgun", "damage":11, "cooldown":0.82, "reload_time":1.65, "upgrade_damage":0.10, "upgrade_magazine":1, "upgrade_fire_rate":0.05, "upgrade_reload":0.08, "speed":21.0, "pellets":7, "spread":0.20, "ammo_type":"shells", "magazine":5, "reserve_max":30, "starting_reserve":10, "pickup_ammo":5},
    "huntsman_carbine": {"name":"Huntsman Carbine", "damage":34, "cooldown":0.62, "reload_time":1.5, "upgrade_damage":0.12, "upgrade_magazine":1, "upgrade_fire_rate":0.05, "upgrade_reload":0.06, "speed":30.0, "pellets":1, "spread":0.012, "ammo_type":"rifle", "magazine":12, "reserve_max":48, "starting_reserve":16, "pickup_ammo":8},
    "hand_cannon": {"name":"Hand Cannon", "damage":48, "cooldown":0.76, "reload_time":1.9, "upgrade_damage":0.14, "upgrade_magazine":1, "upgrade_fire_rate":0.03, "upgrade_reload":0.10, "speed":26.0, "pellets":1, "spread":0.0, "ammo_type":"heavy", "magazine":6, "reserve_max":24, "starting_reserve":8, "pickup_ammo":4},
    "repeater": {"name":"Repeater", "damage":18, "cooldown":0.20, "reload_time":1.45, "upgrade_damage":0.06, "upgrade_magazine":0.18, "upgrade_fire_rate":0.08, "upgrade_reload":0.06, "speed":24.0, "pellets":1, "spread":0.025, "ammo_type":"light", "magazine":20, "reserve_max":120, "starting_reserve":36, "pickup_ammo":18},
    "volley_gun": {"name":"Volley Gun", "damage":15, "cooldown":0.95, "reload_time":1.75, "upgrade_damage":0.09, "upgrade_magazine":1, "upgrade_fire_rate":0.04, "upgrade_reload":0.08, "speed":18.0, "pellets":5, "spread":0.24, "ammo_type":"shells", "magazine":4, "reserve_max":30, "starting_reserve":8, "pickup_ammo":5},
    "heater": {"name":"The Heater", "damage":42, "cooldown":0.70, "reload_time":1.8, "upgrade_damage":0.12, "upgrade_magazine":1, "upgrade_fire_rate":0.04, "upgrade_reload":0.08, "speed":20.0, "pellets":1, "spread":0.015, "ammo_type":"heavy", "magazine":5, "reserve_max":24, "starting_reserve":6, "pickup_ammo":4},
    "birdseye_sniper": {"name":"Bird's Eye Sniper Rifle", "damage":72, "cooldown":1.05, "reload_time":2.0, "upgrade_damage":0.15, "upgrade_magazine":0.0, "upgrade_fire_rate":0.03, "upgrade_reload":0.10, "speed":38.0, "projectile_lifetime":3.2, "camera_view_size":22.0, "pellets":1, "spread":0.0, "ammo_type":"rifle", "magazine":5, "reserve_max":48, "starting_reserve":8, "pickup_ammo":6},
    "rpg": {"name":"RPG", "damage":85, "cooldown":1.25, "reload_time":2.3, "upgrade_damage":0.12, "upgrade_magazine":0.0, "upgrade_fire_rate":0.03, "upgrade_reload":0.10, "speed":16.0, "pellets":1, "spread":0.0, "ammo_type":"explosive", "splash_radius":2.6, "magazine":2, "reserve_max":8, "starting_reserve":2, "pickup_ammo":1}
}
const AMMO_TYPES := {
    "pistol": {"name":"Pistol Rounds", "pickup":8, "max":40},
    "light": {"name":"Light Rounds", "pickup":18, "max":120},
    "shells": {"name":"Shotgun Shells", "pickup":5, "max":30},
    "rifle": {"name":"Rifle Rounds", "pickup":8, "max":48},
    "heavy": {"name":"Heavy Rounds", "pickup":4, "max":24},
    "explosive": {"name":"RPG Rockets", "pickup":1, "max":8}
}
const VIGORS := {
    "possession": {"name":"Possession", "cost":32, "cooldown":7.0, "radius":7.0, "damage":0},
    "devils_kiss": {"name":"Devil's Kiss", "cost":28, "cooldown":4.5, "radius":4.5, "damage":34},
    "murder_of_crows": {"name":"Murder of Crows", "cost":26, "cooldown":5.5, "radius":5.5, "damage":22},
    "bucking_bronco": {"name":"Bucking Bronco", "cost":24, "cooldown":5.0, "radius":5.0, "damage":12},
    "shock_jockey": {"name":"Shock Jockey", "cost":22, "cooldown":2.8, "radius":6.0, "damage":28},
    "undertow": {"name":"Undertow", "cost":30, "cooldown":5.8, "radius":6.5, "damage":18}
}
const STARTING_SALTS := 60
const MAX_SALTS := 100

static func firearm_ids() -> Array[String]:
    var result: Array[String] = []
    for key in FIREARMS.keys():
        result.append(str(key))
    result.sort()
    return result

static func firearm(id: String) -> Dictionary:
    return FIREARMS.get(id, FIREARMS["broadsider_pistol"]).duplicate(true)

static func firearm_upgraded(id: String, rank: int) -> Dictionary:
    var weapon := firearm(id)
    var level := clampi(rank, 0, 3)
    if level <= 0:
        return weapon
    var damage_step := float(weapon.get("upgrade_damage", 0.08))
    var magazine_step: Variant = weapon.get("upgrade_magazine", 1)
    var magazine_gain := int(magazine_step) * level if magazine_step is int else int(ceil(float(weapon.get("magazine", 8)) * float(magazine_step) * float(level)))
    if id == "birdseye_sniper":
        magazine_gain = int(floor(float(level) / 2.0))
    elif id == "rpg":
        magazine_gain = 1 if level >= 3 else 0
    weapon["damage"] = int(round(float(weapon.get("damage", 20)) * pow(1.0 + damage_step, float(level))))
    weapon["magazine"] = int(weapon.get("magazine", 8)) + magazine_gain
    weapon["cooldown"] = maxf(0.07, float(weapon.get("cooldown", 0.4)) * pow(1.0 - float(weapon.get("upgrade_fire_rate", 0.04)), float(level)))
    weapon["reload_time"] = maxf(0.45, float(weapon.get("reload_time", 1.5)) * pow(1.0 - float(weapon.get("upgrade_reload", 0.06)), float(level)))
    return weapon

static func weapon_upgrade_cost(rank: int) -> int:
    return int(ceil(120.0 * pow(1.65, float(clampi(rank, 0, 2)))))

static func vigor(id: String) -> Dictionary:
    return VIGORS.get(id, VIGORS["shock_jockey"]).duplicate(true)

static func vigor_with_ability(id: String, ability_unlocked: bool = false) -> Dictionary:
    var power := vigor(id)
    power["control_duration"] = 0.0
    power["stun_duration"] = 2.0
    power["burn_duration"] = 3.4
    power["launch_height"] = 6.5
    power["pull_strength"] = 1.2
    power["chain_targets"] = 1
    power["control_unlocked"] = false
    if id == "murder_of_crows":
        power["control_duration"] = 1.55
    elif id == "shock_jockey":
        power["control_duration"] = 0.85
    power["trap_variant"] = false
    if not ability_unlocked:
        return power
    match id:
        "possession":
            power["control_duration"] = 4.5
            power["control_unlocked"] = true
            power["human_control_unlocked"] = true
        "devils_kiss":
            power["burn_duration"] = 6.0
            power["fire_trap_unlocked"] = true
            power["radius"] = float(power.get("radius", 4.5)) + 1.0
        "murder_of_crows":
            power["control_duration"] = 3.0
            power["crow_trap_unlocked"] = true
        "bucking_bronco":
            power["launch_height"] = 9.0
            power["chain_targets"] = 3
        "shock_jockey":
            power["chain_targets"] = 4
        "undertow":
            power["pull_strength"] = 2.4
            power["undertow_slam_unlocked"] = true
    return power

static func vigor_ability_name(id: String) -> String:
    var names := {
        "possession": "Human Possession",
        "devils_kiss": "Afterburn",
        "murder_of_crows": "Crow Snare",
        "bucking_bronco": "Chain Lift",
        "shock_jockey": "Chain Lightning",
        "undertow": "Undertow Slam"
    }
    return str(names.get(id, "Vigor Augment"))

static func firearm_name(id: String) -> String:
    return str(firearm(id).get("name", "Broadsider Pistol"))

static func vigor_name(id: String) -> String:
    return str(vigor(id).get("name", "Shock Jockey"))

static func ammo_name(ammo_type: String) -> String:
    return str(AMMO_TYPES.get(ammo_type, {"name":"Unknown Ammo"}).get("name", "Unknown Ammo"))
