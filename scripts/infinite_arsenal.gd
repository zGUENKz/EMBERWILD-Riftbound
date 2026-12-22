extends RefCounted
class_name EmberwildInfiniteArsenal

# Original gameplay data referencing BioShock Infinite's weapon/Vigor identities.
# Visual models and animation sets are intentionally deferred.
const MELEE := {
    "sky_hook": {"name":"Sky-Hook", "damage":30, "range":2.55, "cooldown":0.48}
}
const FIREARMS := {
    "broadsider_pistol": {"name":"Broadsider Pistol", "damage":24, "cooldown":0.38, "speed":24.0, "pellets":1, "spread":0.0},
    "machine_gun": {"name":"Machine Gun", "damage":13, "cooldown":0.12, "speed":25.0, "pellets":1, "spread":0.035},
    "china_broom_shotgun": {"name":"China Broom Shotgun", "damage":11, "cooldown":0.82, "speed":21.0, "pellets":7, "spread":0.20},
    "huntsman_carbine": {"name":"Huntsman Carbine", "damage":34, "cooldown":0.62, "speed":30.0, "pellets":1, "spread":0.012},
    "hand_cannon": {"name":"Hand Cannon", "damage":48, "cooldown":0.76, "speed":26.0, "pellets":1, "spread":0.0},
    "repeater": {"name":"Repeater", "damage":18, "cooldown":0.20, "speed":24.0, "pellets":1, "spread":0.025},
    "volley_gun": {"name":"Volley Gun", "damage":15, "cooldown":0.95, "speed":18.0, "pellets":5, "spread":0.24},
    "heater": {"name":"The Heater", "damage":42, "cooldown":0.70, "speed":20.0, "pellets":1, "spread":0.015},
    "birdseye_sniper": {"name":"Bird's Eye Sniper Rifle", "damage":72, "cooldown":1.05, "speed":38.0, "pellets":1, "spread":0.0},
    "rpg": {"name":"RPG", "damage":85, "cooldown":1.25, "speed":16.0, "pellets":1, "spread":0.0}
}
const VIGORS := {
    "possession": {"name":"Possession", "cost":32, "cooldown":7.0, "radius":7.0, "damage":0},
    "devils_kiss": {"name":"Devil's Kiss", "cost":28, "cooldown":4.5, "radius":4.5, "damage":34},
    "murder_of_crows": {"name":"Murder of Crows", "cost":26, "cooldown":5.5, "radius":5.5, "damage":22},
    "bucking_bronco": {"name":"Bucking Bronco", "cost":24, "cooldown":5.0, "radius":5.0, "damage":12},
    "shock_jockey": {"name":"Shock Jockey", "cost":22, "cooldown":2.8, "radius":6.0, "damage":28},
    "undertow": {"name":"Undertow", "cost":30, "cooldown":5.8, "radius":6.5, "damage":18}
}
const STARTING_SALTS := 100
const MAX_SALTS := 100

static func firearm_ids() -> Array[String]:
    var result: Array[String] = []
    for key in FIREARMS.keys():
        result.append(str(key))
    result.sort()
    return result

static func firearm(id: String) -> Dictionary:
    return FIREARMS.get(id, FIREARMS["broadsider_pistol"]).duplicate(true)

static func vigor(id: String) -> Dictionary:
    return VIGORS.get(id, VIGORS["shock_jockey"]).duplicate(true)

static func firearm_name(id: String) -> String:
    return str(firearm(id).get("name", "Brodside Pistol"))

static func vigor_name(id: String) -> String:
    return str(vigor(id).get("name", "Shock Jockey"))
