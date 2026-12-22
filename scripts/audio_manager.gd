extends Node
class_name EmberAudioManager

# Android stability hotfix: procedural playback is temporarily disabled.
# The device report points into Android AudioTrack's native callback.
# Keep settings and call sites stable while moving to imported, tested OGG assets.

var music_enabled := true
var sfx_enabled := true
var music_mode := "camp"

func set_music_enabled(enabled: bool) -> void:
    music_enabled = enabled

func set_music_mode(mode: String) -> void:
    if mode == "camp" or mode == "expedition":
        music_mode = mode

func set_sfx_enabled(enabled: bool) -> void:
    sfx_enabled = enabled

func play_sfx(_kind: String) -> void:
    pass
