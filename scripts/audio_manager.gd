extends Node
class_name EmberAudioManager

const SAMPLE_RATE := 22050
var music_player: AudioStreamPlayer
var music_enabled := true
var sfx_enabled := true
var music_mode := "camp"

func _exit_tree() -> void:
    for child: Node in get_children():
        if child is AudioStreamPlayer:
            var stream_player: AudioStreamPlayer = child
            stream_player.stop()
            stream_player.stream = null

func _ready() -> void:
    music_player = AudioStreamPlayer.new()
    music_player.name = "ProceduralMusic"
    music_player.volume_db = -17.0
    add_child(music_player)
    music_player.stream = _make_music_loop(music_mode)
    if music_enabled:
        music_player.play()

func set_music_enabled(enabled: bool) -> void:
    music_enabled = enabled
    if music_enabled:
        if not music_player.playing:
            music_player.play()
    else:
        music_player.stop()

func set_music_mode(mode: String) -> void:
    if mode != "camp" and mode != "expedition":
        return
    music_mode = mode
    if music_enabled:
        music_player.stop()
        music_player.stream = _make_music_loop(music_mode)
        music_player.play()

func set_sfx_enabled(enabled: bool) -> void:
    sfx_enabled = enabled

func play_sfx(kind: String) -> void:
    if not sfx_enabled:
        return
    var frequencies: Array[float] = [440.0]
    var duration := 0.12
    var volume := 0.18
    var style := "sine"
    match kind:
        "attack":
            frequencies = [520.0, 210.0]
            duration = 0.11
            volume = 0.20
            style = "sweep"
        "hit":
            frequencies = [115.0, 72.0]
            duration = 0.16
            volume = 0.28
            style = "noise"
        "enemy_down":
            frequencies = [390.0, 590.0]
            duration = 0.20
            volume = 0.18
            style = "sweep"
        "pickup":
            frequencies = [660.0, 880.0]
            duration = 0.13
            volume = 0.16
            style = "chime"
        "craft":
            frequencies = [440.0, 660.0, 880.0]
            duration = 0.34
            volume = 0.17
            style = "chime"
        "camp":
            frequencies = [330.0, 440.0]
            duration = 0.28
            volume = 0.16
            style = "chime"
        "heal":
            frequencies = [523.25, 659.25, 783.99]
            duration = 0.30
            volume = 0.18
            style = "chime"
        "boss":
            frequencies = [82.41, 123.47, 164.81]
            duration = 0.75
            volume = 0.25
            style = "sweep"
        "death":
            frequencies = [220.0, 165.0, 110.0]
            duration = 0.45
            volume = 0.22
            style = "sweep"
    var stream := _make_tone(frequencies, duration, volume, style)
    var player := AudioStreamPlayer.new()
    player.stream = stream
    player.volume_db = -5.0
    add_child(player)
    player.finished.connect(player.queue_free)
    player.play()

func _make_tone(frequencies: Array[float], duration: float, volume: float, style: String) -> AudioStreamWAV:
    var count := int(SAMPLE_RATE * duration)
    var bytes := PackedByteArray()
    bytes.resize(count * 2)
    for i in range(count):
        var t := float(i) / SAMPLE_RATE
        var envelope := minf(1.0, t * 45.0) * pow(maxf(0.0, 1.0 - t / duration), 1.4)
        var sample := 0.0
        for frequency in frequencies:
            var f: float = frequency
            if style == "sweep":
                f *= 1.0 - 0.35 * (t / duration)
            sample += sin(TAU * f * t) / float(frequencies.size())
        if style == "noise":
            sample = randf_range(-1.0, 1.0) * 0.45 + sample * 0.55
        elif style == "chime":
            sample = sample * 0.7 + sin(TAU * frequencies[0] * 2.01 * t) * 0.3
        var value := int(clampf(sample * envelope * volume, -1.0, 1.0) * 32767.0)
        bytes.encode_s16(i * 2, value)
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = SAMPLE_RATE
    stream.stereo = false
    stream.data = bytes
    return stream

func _make_music_loop(mode: String) -> AudioStreamWAV:
    var duration := 8.0
    var count := int(SAMPLE_RATE * duration)
    var bytes := PackedByteArray()
    bytes.resize(count * 2)
    var notes: Array[float] = [110.0, 164.81, 196.0, 146.83]
    if mode == "expedition":
        notes = [98.0, 116.54, 146.83, 130.81]
    for i in range(count):
        var t := float(i) / SAMPLE_RATE
        var bar := int(floor(t / 2.0)) % notes.size()
        var base: float = notes[bar]
        var phase := fmod(t, 2.0)
        var fade := minf(1.0, phase * 5.0) * minf(1.0, (2.0 - phase) * 5.0)
        var pad := sin(TAU * base * t) * 0.34
        pad += sin(TAU * base * 1.5 * t) * 0.17
        pad += sin(TAU * base * 2.0 * t) * 0.08
        var pulse := sin(TAU * base * 0.5 * t) * 0.08
        var sample := clampf((pad * fade + pulse) * 0.23, -1.0, 1.0)
        bytes.encode_s16(i * 2, int(sample * 32767.0))
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = SAMPLE_RATE
    stream.stereo = false
    stream.data = bytes
    stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
    stream.loop_begin = 0
    stream.loop_end = count
    return stream
