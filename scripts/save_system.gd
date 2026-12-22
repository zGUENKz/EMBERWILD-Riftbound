extends RefCounted
class_name EmberSaveSystem

const SAVE_PATH := "user://emberwild_save.json"
const TEMP_PATH := "user://emberwild_save.tmp"
const SAVE_VERSION := 2

static func save_game(data: Dictionary) -> bool:
    var payload := data.duplicate(true)
    payload["save_version"] = SAVE_VERSION
    payload["saved_at_unix"] = int(Time.get_unix_time_from_system())
    var file := FileAccess.open(TEMP_PATH, FileAccess.WRITE)
    if file == null:
        push_error("Unable to open temporary save file: %s" % FileAccess.get_open_error())
        return false
    file.store_string(JSON.stringify(payload, "\t"))
    file.flush()
    file.close()
    var temp_absolute := ProjectSettings.globalize_path(TEMP_PATH)
    var save_absolute := ProjectSettings.globalize_path(SAVE_PATH)
    var backup_absolute := save_absolute + ".bak"
    if FileAccess.file_exists(SAVE_PATH):
        if FileAccess.file_exists(backup_absolute):
            DirAccess.remove_absolute(backup_absolute)
        var backup_error := DirAccess.rename_absolute(save_absolute, backup_absolute)
        if backup_error != OK:
            push_error("Unable to rotate previous save: %s" % error_string(backup_error))
            return false
    var rename_error := DirAccess.rename_absolute(temp_absolute, save_absolute)
    if rename_error != OK:
        push_error("Unable to commit save file: %s" % error_string(rename_error))
        if FileAccess.file_exists(backup_absolute):
            DirAccess.rename_absolute(backup_absolute, save_absolute)
        return false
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
    # Clamp persisted progression so corrupt or edited files cannot create invalid state.
    return {
        "essence": clampi(int(data.get("essence", 0)), 0, 999999),
        "wood": clampi(int(data.get("wood", 0)), 0, 999999),
        "camp_level": clampi(int(data.get("camp_level", 1)), 1, 100),
        "weapon_level": clampi(int(data.get("weapon_level", 1)), 1, 100),
        "potions": clampi(int(data.get("potions", 0)), 0, 999),
        "music_enabled": bool(data.get("music_enabled", true)),
        "sfx_enabled": bool(data.get("sfx_enabled", true))
    }
