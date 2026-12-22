extends Node
class_name EmberAudioManager

# Imported Vorbis streams with bounded AudioStreamPlayer pools.
# The old AudioStreamGenerator implementation was removed after an Android
# AudioTrack callback crash. No procedural audio is used at runtime.

const MUSIC_PATH := "res://assets/audio/runtime/cloudreach_ambience.ogg"
const MENU_SFX_PATH := "res://assets/audio/runtime/menu_bell.ogg"
const IMPACT_SFX_PATH := "res://assets/audio/runtime/melee_impact.ogg"
const RIFT_SFX_PATH := "res://assets/audio/runtime/rift_activation.ogg"
const FIRE_SFX_PATH := "res://assets/audio/runtime/fire_shot.ogg"
const SFX_POOL_SIZE := 4

var music_enabled := true
var sfx_enabled := true
var music_mode := "camp"
var music_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []
var sfx_streams: Dictionary = {}
var next_sfx_player := 0

func _ready() -> void:
    music_player = AudioStreamPlayer.new()
    music_player.name = "MusicPlayer"
    music_player.volume_db = -17.0
    add_child(music_player)
    var music_stream: AudioStream = load(MUSIC_PATH)
    if music_stream is AudioStreamOggVorbis:
        music_stream.loop = true
        music_player.stream = music_stream

    sfx_streams = {
        "menu": load(MENU_SFX_PATH),
        "pickup": load(MENU_SFX_PATH),
        "impact": load(IMPACT_SFX_PATH),
        "rift": load(RIFT_SFX_PATH),
        "fire": load(FIRE_SFX_PATH)
    }
    for index in range(SFX_POOL_SIZE):
        var player := AudioStreamPlayer.new()
        player.name = "SfxPlayer%d" % index
        player.volume_db = -5.0
        add_child(player)
        sfx_players.append(player)

func set_music_enabled(enabled: bool) -> void:
    music_enabled = enabled
    _sync_music()

func set_music_mode(mode: String) -> void:
    if mode == "camp" or mode == "expedition":
        music_mode = mode
        if is_instance_valid(music_player):
            music_player.pitch_scale = 1.0 if mode == "camp" else 0.96

func set_sfx_enabled(enabled: bool) -> void:
    sfx_enabled = enabled

func play_sfx(kind: String) -> void:
    if not sfx_enabled or sfx_players.is_empty():
        return
    var stream_key := ""
    match kind:
        "attack", "hit", "enemy_down":
            stream_key = "impact"
        "boss":
            stream_key = "rift"
        "fire":
            stream_key = "fire"
        "pickup":
            stream_key = "pickup"
        "menu":
            stream_key = "menu"
        _:
            return
    var stream: AudioStream = sfx_streams.get(stream_key)
    if stream == null:
        return
    var player := sfx_players[next_sfx_player]
    next_sfx_player = (next_sfx_player + 1) % sfx_players.size()
    player.stop()
    player.stream = stream
    player.play()

func _sync_music() -> void:
    if not is_instance_valid(music_player) or music_player.stream == null:
        return
    if music_enabled:
        if not music_player.playing:
            music_player.play()
    elif music_player.playing:
        music_player.stop()
