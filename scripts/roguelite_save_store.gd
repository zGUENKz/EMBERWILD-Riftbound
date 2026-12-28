extends RefCounted
class_name EmberRogueliteSaveStore

## Atomic-ish local profile storage for the active roguelite campaign.
## Writes a validated temporary file before rotating the current primary.
## A corrupt primary never overwrites a known-good backup.

static func save_profile(path: String, data: Dictionary, expected_version: int) -> bool:
    if path.strip_edges().is_empty() or expected_version <= 0:
        return false
    var payload := data.duplicate(true)
    if int(payload.get("profile_version", 0)) != expected_version:
        push_warning("Refusing to save a profile with an unexpected schema version.")
        return false

    var temp_path := path + ".tmp"
    var backup_path := path + ".bak"
    var file := FileAccess.open(temp_path, FileAccess.WRITE)
    if file == null:
        push_error("Unable to open temporary roguelite save: %s" % error_string(FileAccess.get_open_error()))
        return false
    file.store_string(JSON.stringify(payload, "\t"))
    file.flush()
    file.close()

    if _read_valid_profile(temp_path, expected_version).is_empty():
        _remove_file(temp_path)
        push_error("Temporary roguelite save failed validation.")
        return false

    if FileAccess.file_exists(path):
        var current_profile := _read_valid_profile(path, expected_version)
        if current_profile.is_empty():
            # Preserve an existing backup when the primary is already corrupt.
            _remove_file(path)
        else:
            _remove_file(backup_path)
            var backup_error := DirAccess.rename_absolute(
                ProjectSettings.globalize_path(path),
                ProjectSettings.globalize_path(backup_path)
            )
            if backup_error != OK:
                _remove_file(temp_path)
                push_error("Unable to rotate roguelite save backup: %s" % error_string(backup_error))
                return false

    var commit_error := DirAccess.rename_absolute(
        ProjectSettings.globalize_path(temp_path),
        ProjectSettings.globalize_path(path)
    )
    if commit_error != OK:
        if not FileAccess.file_exists(path) and FileAccess.file_exists(backup_path):
            DirAccess.rename_absolute(
                ProjectSettings.globalize_path(backup_path),
                ProjectSettings.globalize_path(path)
            )
        push_error("Unable to commit roguelite save: %s" % error_string(commit_error))
        return false
    return true

static func load_profile(path: String, expected_version: int) -> Dictionary:
    var temp_path := path + ".tmp"
    var primary := _read_valid_profile(path, expected_version)
    if not primary.is_empty():
        # A leftover temporary file was never committed. The primary remains
        # authoritative; discard the interrupted write rather than replay it.
        _remove_file(temp_path)
        return primary

    var backup := load_backup_profile(path, expected_version)
    if not backup.is_empty():
        # Recover only the last-known-good committed snapshot. A newer .tmp
        # may be incomplete or may represent an operation that never finished.
        _remove_file(temp_path)
        push_warning("Primary roguelite save is invalid; recovered the last valid backup.")
        return backup

    # No committed snapshot is available. Never promote an orphaned temp file.
    _remove_file(temp_path)
    if FileAccess.file_exists(path):
        push_warning("Roguelite save and backup are invalid; starting a fresh campaign.")
    return {}

## Exposes the last-known-good snapshot so the run model can try it when the
## primary JSON is valid but fails semantic checkpoint validation.
static func load_backup_profile(path: String, expected_version: int) -> Dictionary:
    if path.strip_edges().is_empty() or expected_version <= 0:
        return {}
    return _read_valid_profile(path + ".bak", expected_version)

static func _read_valid_profile(path: String, expected_version: int) -> Dictionary:
    if not FileAccess.file_exists(path):
        return {}
    var file := FileAccess.open(path, FileAccess.READ)
    if file == null:
        return {}
    var parser := JSON.new()
    var parse_result := parser.parse(file.get_as_text())
    file.close()
    if parse_result != OK:
        return {}
    var parsed: Variant = parser.data
    if not parsed is Dictionary:
        return {}
    if int(parsed.get("profile_version", 0)) != expected_version:
        return {}
    return parsed

static func _remove_file(path: String) -> void:
    if FileAccess.file_exists(path):
        DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
