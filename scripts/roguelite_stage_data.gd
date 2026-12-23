extends RefCounted
class_name EmberRogueliteStageData

## Single source of truth for campaign stages, room topology and Cloudreach blockout layout.
## Keep gameplay graph edges and physical corridor edges aligned; the smoke suite checks this.

const STAGES := [
    {"id": "cloudreach", "name": "Cloudreach", "district": "Floating Civic Quarter"},
    {"id": "gilded_ward", "name": "Gilded Ward", "district": "The Grand Promenade"},
    {"id": "undertow", "name": "The Undertow", "district": "Pressureworks"},
    {"id": "rift_scar", "name": "The Rift Scar", "district": "Fracture Boundary"}
]

const ROOM_IDS := [
    "entrance", "combat_01", "junction", "west_gallery", "east_foundry",
    "elite", "checkpoint", "guardian", "rift_sanctum"
]

const SHOP_SOCKETS := ["west_gallery", "east_foundry"]
const MINIBOSS_ROOMS := ["combat_01", "west_gallery", "east_foundry", "elite"]

const ROOM_LINKS := {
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

const CORRIDOR_LINKS := [
    ["entrance", "combat_01"],
    ["combat_01", "junction"],
    ["junction", "west_gallery"],
    ["junction", "east_foundry"],
    ["west_gallery", "elite"],
    ["east_foundry", "elite"],
    ["elite", "checkpoint"]
]

const ROOM_CENTERS := {
    "entrance": Vector3(0, 0, 0),
    "combat_01": Vector3(0, 0, -24),
    "junction": Vector3(0, 0, -48),
    "west_gallery": Vector3(-24, 0, -72),
    "east_foundry": Vector3(24, 0, -72),
    "elite": Vector3(0, 0, -96),
    "checkpoint": Vector3(0, 0, -120),
    "guardian": Vector3(0, 0, -144),
    "rift_sanctum": Vector3(0, 0, -168)
}

const ROOM_TINTS := {
    "entrance": Color("#c9bda5"),
    "combat_01": Color("#b9ad96"),
    "junction": Color("#c2b79f"),
    "west_gallery": Color("#c9b68d"),
    "east_foundry": Color("#647c7a"),
    "elite": Color("#8d8171"),
    "checkpoint": Color("#d0bd92"),
    "guardian": Color("#76618e"),
    "rift_sanctum": Color("#b9a2d5")
}
