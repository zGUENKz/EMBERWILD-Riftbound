extends RefCounted
## Story progress that outlives the run save: deaths, memories, the missing man and
## whatever the detective carried home. Death wipes the campaign but never this file.

const PATH := "user://emberwild_story.json"
const WORLD_BREAK_DEATHS := 10
const MEMORY_COUNT := 4

static func defaults() -> Dictionary:
    return {"started": false, "case_accepted": false, "deaths": 0, "memories": [], "survivor_found": false, "ending": "", "carry": {}}

static func load_state() -> Dictionary:
    var state := defaults()
    if FileAccess.file_exists(PATH):
        var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
        if parsed is Dictionary:
            state.merge(parsed, true)
    state["deaths"] = int(state["deaths"])
    return state

static func save_state(state: Dictionary) -> void:
    var file := FileAccess.open(PATH, FileAccess.WRITE)
    if file == null:
        push_error("Unable to write story state: %s" % error_string(FileAccess.get_open_error()))
        return
    file.store_string(JSON.stringify(state, "\t"))

static func reset() -> void:
    var state := defaults()
    state["started"] = true
    save_state(state)

static func set_value(key: String, value: Variant) -> void:
    var state := load_state()
    state[key] = value
    save_state(state)

static func record_death() -> int:
    var state := load_state()
    state["deaths"] = int(state["deaths"]) + 1
    state["carry"] = {}
    if state["deaths"] >= WORLD_BREAK_DEATHS:
        state["ending"] = "collapse"
    save_state(state)
    return state["deaths"]

static func add_memory(district: int) -> void:
    var state := load_state()
    var memories: Array = state["memories"]
    for held in memories:
        if int(held) == district:
            return
    memories.append(district)
    save_state(state)

static func has_memory(state: Dictionary, district: int) -> bool:
    for held in state["memories"]:
        if int(held) == district:
            return true
    return false

## Office and cat wear: 0 deaths, 1-2, 3-4, 5+.
static func wear_level(deaths: int) -> int:
    if deaths <= 0:
        return 0
    if deaths <= 2:
        return 1
    return 2 if deaths <= 4 else 3

static func ending_for(state: Dictionary) -> String:
    var deaths := int(state["deaths"])
    if deaths >= WORLD_BREAK_DEATHS:
        return "collapse"
    if not bool(state["survivor_found"]):
        return "too_late"
    if deaths >= 4:
        return "price"
    return "secret" if (state["memories"] as Array).size() >= MEMORY_COUNT else "home"

const ENDINGS := {
    "home": ["HOME AGAIN", "TUNDE IS BACK WITH HIS SISTER. THE OFFICE IS WARM."],
    "price": ["THE PRICE", "TUNDE IS HOME. YOU CANNOT REMEMBER HIS FACE, OR HERS."],
    "too_late": ["TOO LATE", "THE CASE IS CLOSED. NOBODY CAME BACK."],
    "secret": ["YOUR OWN FILE", "ONE MORE MISSING PERSON FILE. THE NAME ON IT IS YOURS."],
    "collapse": ["THE WORLD BREAKS", "TOO MANY RETURNS. THE RIFT CAN NO LONGER HOLD."],
}
