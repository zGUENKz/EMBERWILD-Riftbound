extends RefCounted
class_name EmberSaveSystem

const SAVE_PATH := "user://emberwild_save.json"
const SAVE_VERSION := 1

static func save_game(data: Dictionary) -> bool:
    var payload := data.duplicate(true)
    payload["save_version"] = SAVE_VERSION
    payload["saved_at_unix"] = int(Time.get_unix_time_from_system())
    var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file == null:
        push_error("Unable to open save file: %s" % FileAccess.get_open_error())
        return false
    file.store_string(JSON.stringify(payload, "\t"))
    file.close()
    return true

static func load_game() -> Dictionary:
    if not FileAccess.file_exists(SAVE_PATH):
        return {}
    var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if file == null:
        push_error("Unable to read save file: %s" % FileAccess.get_open_error())
        return {}
    var raw := file.get_as_text()
    file.close()
    var parsed: Variant = JSON.parse_string(raw)
    if typeof(parsed) != TYPE_DICTIONARY:
        push_warning("Save file is invalid; starting a new game.")
        return {}
    var data: Dictionary = parsed
    if int(data.get("save_version", 0)) != SAVE_VERSION:
        push_warning("Unsupported save version; starting a new game.")
        return {}
    return data
