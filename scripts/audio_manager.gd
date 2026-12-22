extends Node
class_name EmberAudioManager

# Imported OGG streams only. Keep playback on AudioStreamPlayer: the old
# AudioStreamGenerator path was removed after an Android AudioTrack callback crash.
const MUSIC_PATH := "res://assets/audio/runtime/cloudreach_ambience.ogg"
const SFX_PATHS := {
    "menu": "res://assets/audio/runtime/menu_bell.ogg",
    "pickup": "res://assets/audio/runtime/pickup.ogg",
    "attack": "res://assets/audio/runtime/melee_impact.ogg",
    "hit": "res://assets/audio/runtime/player_hit.ogg",
    "enemy_down": "res://assets/audio/runtime/enemy_down.ogg",
    "rift": "res://assets/audio/runtime/rift_activation.ogg",
    "fire": "res://assets/audio/runtime/fire_shot.ogg",
    "volt": "res://assets/audio/runtime/volt_discharge.ogg",
    "craft": "res://assets/audio/runtime/craft.ogg",
    "camp": "res://assets/audio/runtime/camp_transition.ogg",
    "death": "res://assets/audio/runtime/death.ogg"
}
const SFX_POOL_SIZE := 6
# Audio is intentionally muted during the visual/gameplay redesign. Re-enable only after user review.
const AUDIO_ENABLED := false

var music_enabled := false
var sfx_enabled := false
var music_mode := "camp"
var music_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []
var sfx_streams: Dictionary = {}
var next_sfx_player := 0

func _ready() -> void:
    music_player = AudioStreamPlayer.new()
    music_player.name = "MusicPlayer"
    music_player.volume_db = -15.0
    add_child(music_player)
    if not AUDIO_ENABLED:
        return
    var music_stream: AudioStream = load(MUSIC_PATH)
    if music_stream is AudioStreamOggVorbis:
        music_stream.loop = true
        music_player.stream = music_stream
    for key in SFX_PATHS:
        sfx_streams[key] = load(SFX_PATHS[key])
    for index in range(SFX_POOL_SIZE):
        var player := AudioStreamPlayer.new()
        player.name = "SfxPlayer%d" % index
        player.volume_db = -3.0
        add_child(player)
        sfx_players.append(player)

func set_music_enabled(_enabled: bool) -> void:
    music_enabled = false
    if is_instance_valid(music_player):
        music_player.stop()

func set_music_mode(mode: String) -> void:
    if mode == "camp" or mode == "expedition":
        music_mode = mode
        if is_instance_valid(music_player):
            music_player.pitch_scale = 1.0 if mode == "camp" else 0.965
            music_player.volume_db = -15.0 if mode == "camp" else -12.5

func set_sfx_enabled(_enabled: bool) -> void:
    sfx_enabled = false
    for player in sfx_players:
        if is_instance_valid(player):
            player.stop()

func play_sfx(kind: String) -> void:
    if not AUDIO_ENABLED or not sfx_enabled or sfx_players.is_empty():
        return
    var key := kind
    if kind == "boss":
        key = "rift"
    elif kind == "heal":
        key = "pickup"
    if not sfx_streams.has(key):
        return
    var stream: AudioStream = sfx_streams[key]
    if stream == null:
        return
    var player := sfx_players[next_sfx_player]
    next_sfx_player = (next_sfx_player + 1) % sfx_players.size()
    player.stop()
    player.stream = stream
    player.pitch_scale = randf_range(0.96, 1.04) if key in ["attack", "pickup", "enemy_down"] else 1.0
    player.play()

func _sync_music() -> void:
    if not AUDIO_ENABLED:
        if is_instance_valid(music_player):
            music_player.stop()
        return
    if not is_instance_valid(music_player) or music_player.stream == null:
        return
    if music_enabled:
        if not music_player.playing:
            music_player.play()
    elif music_player.playing:
        music_player.stop()
