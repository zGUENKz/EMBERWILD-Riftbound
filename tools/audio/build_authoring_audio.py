#!/usr/bin/env python3
"""Generate original EMBERWILD audio source stems for LMMS/Audacity and OGG runtime.

The ambience is a 24-second, softly crossfaded Art-Deco/underwater sound bed:
submerged pressure drone, suspended strings, distant brass chimes and machinery.
All material is original synthesis; no game soundtrack samples are used.
"""
from pathlib import Path
import math
import random
import struct
import wave

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "audio"
RATE = 44100
PPQ = 480

def vlq(value: int) -> bytes:
    buffer = value & 0x7F
    result = bytearray()
    while value >> 7:
        value >>= 7
        buffer <<= 8
        buffer |= ((value & 0x7F) | 0x80)
    while True:
        result.append(buffer & 0xFF)
        if buffer & 0x80:
            buffer >>= 8
        else:
            break
    return bytes(result)

def make_track(events):
    events.sort(key=lambda e: (e[0], e[1]))
    data = bytearray()
    previous = 0
    for tick, _, payload in events:
        data.extend(vlq(tick - previous))
        data.extend(payload)
        previous = tick
    data.extend(b"\x00\xff\x2f\x00")
    return b"MTrk" + struct.pack(">I", len(data)) + data

def build_midi():
    tempo = round(60_000_000 / 78)
    conductor = [(0, 0, b"\xff\x51\x03" + tempo.to_bytes(3, "big")),
                 (0, 1, b"\xff\x58\x04\x04\x02\x18\x08")]
    pad, bass, melody = [], [], []
    chords = [
        ([50, 53, 57, 60, 64], 38),
        ([46, 50, 53, 58, 62], 34),
        ([53, 57, 60, 65, 69], 41),
        ([48, 53, 55, 62, 65], 36),
    ]
    motif = [74, 77, 81, 84, 81, 77, 76, 74]
    for bar, (notes, root) in enumerate(chords):
        start = bar * PPQ * 4
        for note in notes:
            pad.extend([(start, 1, bytes([0x90, note, 43])),
                        (start + PPQ * 4 - 8, 0, bytes([0x80, note, 0]))])
        bass.extend([(start, 1, bytes([0x91, root, 58])),
                     (start + PPQ * 2 - 8, 0, bytes([0x81, root, 0])),
                     (start + PPQ * 2, 1, bytes([0x91, root + 7, 42])),
                     (start + PPQ * 4 - 8, 0, bytes([0x81, root + 7, 0]))])
        for beat in range(4):
            if (bar + beat) % 2 == 0:
                note = motif[(bar * 2 + beat) % len(motif)]
                at = start + beat * PPQ
                melody.extend([(at, 1, bytes([0x92, note, 48])),
                               (at + PPQ * 3 // 4, 0, bytes([0x82, note, 0]))])
    tracks = [make_track(conductor), make_track(pad), make_track(bass), make_track(melody)]
    header = b"MThd" + struct.pack(">IHHH", 6, 1, len(tracks), PPQ)
    (OUT / "emberwild_cloudreach_theme.mid").write_bytes(header + b"".join(tracks))

def write_wav(name, seconds, synth):
    frames = int(RATE * seconds)
    with wave.open(str(OUT / name), "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(RATE)
        chunk = bytearray()
        for i in range(frames):
            t = i / RATE
            sample = max(-0.96, min(0.96, synth(t, seconds)))
            chunk.extend(struct.pack("<h", int(sample * 32767)))
        wav.writeframes(chunk)

def env(t, attack=0.01, decay=1.0):
    return min(1.0, t / max(attack, 0.0001)) * math.exp(-t / max(decay, 0.0001))

def build_music():
    # 24 seconds; harmonic layers and pulse rates align at the loop boundary.
    chords = [
        [73.42, 110.00, 146.83, 174.61, 220.00],
        [58.27, 87.31, 116.54, 146.83, 174.61],
        [87.31, 130.81, 174.61, 220.00, 261.63],
        [65.41, 98.00, 130.81, 164.81, 196.00],
    ]
    chimes = [(1.5, 440.0), (5.4, 523.25), (9.3, 392.0),
              (13.5, 493.88), (17.4, 440.0), (21.2, 587.33)]
    rng = random.Random(9137)
    noise = [rng.uniform(-1.0, 1.0) for _ in range(RATE * 2)]
    def ambience(t, duration):
        bar = int(t / 6.0) % 4
        local = t % 6.0
        fade = min(1.0, t / 0.28, (duration - t) / 0.28)
        pad = 0.0
        for index, frequency in enumerate(chords[bar]):
            slow = 1.0 + 0.012 * math.sin(2 * math.pi * (0.035 + index * 0.006) * t)
            phase = 2 * math.pi * frequency * slow * t
            pad += math.sin(phase + index * 0.21) * (0.024 if index < 2 else 0.014)
            pad += math.sin(phase * 2.003) * 0.0035
        # Deep hull resonance and a slow mechanical pressure cycle.
        drone = math.sin(2 * math.pi * 41.2 * t) * 0.034
        drone += math.sin(2 * math.pi * 55.0 * t + math.sin(t * 0.31)) * 0.018
        pulse = 0.82 + 0.18 * math.sin(2 * math.pi * 0.25 * t)
        machinery = (math.sin(2 * math.pi * 0.5 * t) ** 12) * 0.022
        air = noise[int(t * RATE) % RATE] * 0.004
        bell_layer = 0.0
        for start, frequency in chimes:
            age = t - start
            if 0 <= age < 2.6:
                bell_layer += math.exp(-2.1 * age) * (
                    0.045 * math.sin(2 * math.pi * frequency * age) +
                    0.018 * math.sin(2 * math.pi * frequency * 2.76 * age)
                )
        return fade * pulse * (pad + drone + machinery + air + bell_layer)
    write_wav("cloudreach_ambience_source.wav", 24.0, ambience)

def build_sfx():
    rng = random.Random(4182)
    noise = [rng.uniform(-1, 1) for _ in range(RATE)]
    def bell(t, d):
        e = env(t, 0.004, 1.05)
        return e * (0.42 * math.sin(2*math.pi*659.25*t) +
                    0.21 * math.sin(2*math.pi*987.77*t) +
                    0.09 * math.sin(2*math.pi*1318.5*t))
    def melee(t, d):
        e = env(t, 0.002, 0.12)
        swish = math.sin(2*math.pi*(420-210*t)*t) * 0.20
        metal = math.sin(2*math.pi*(128-32*t)*t) * 0.38
        grit = noise[int(t*RATE)] * 0.12
        return e * (swish + metal + grit)
    def player_hit(t, d):
        e = env(t, 0.001, 0.19)
        return e * (0.48*math.sin(2*math.pi*(92-35*t)*t) +
                    0.19*noise[int(t*RATE)])
    def enemy_down(t, d):
        e = env(t, 0.004, 0.42)
        return e * (0.26*math.sin(2*math.pi*(360-180*t)*t) +
                    0.12*math.sin(2*math.pi*720*t))
    def fire(t, d):
        e = env(t, 0.002, 0.20)
        coil = math.sin(2*math.pi*(190+520*math.exp(-8*t))*t) * 0.28
        crack = noise[int(t*RATE)] * 0.17
        return e * (coil + crack)
    def rift(t, d):
        fade = math.sin(math.pi * min(1.0, t/d)) ** 1.3
        sweep = 72 + 260*t/d
        choir = math.sin(2*math.pi*sweep*t) * 0.20
        overtone = math.sin(2*math.pi*sweep*1.498*t) * 0.10
        shimmer = math.sin(2*math.pi*(820+500*t/d)*t) * 0.035
        return fade * (choir + overtone + shimmer)
    def volt(t, d):
        e = env(t, 0.001, 0.22)
        crackle = noise[int(t*RATE)] * 0.22
        arcs = math.sin(2*math.pi*(1100-620*t)*t) * 0.22
        sub = math.sin(2*math.pi*58*t) * 0.18
        return e * (crackle + arcs + sub)
    def pickup(t, d):
        e = env(t, 0.002, 0.20)
        return e * (0.28*math.sin(2*math.pi*880*t) +
                    0.16*math.sin(2*math.pi*1320*t))
    def craft(t, d):
        e = env(t, 0.004, 0.35)
        return e * (0.24*math.sin(2*math.pi*523.25*t) +
                    0.18*math.sin(2*math.pi*783.99*t) +
                    0.12*math.sin(2*math.pi*1046.5*t))
    def camp(t, d):
        e = env(t, 0.02, 0.8)
        return e * (0.20*math.sin(2*math.pi*293.66*t) +
                    0.13*math.sin(2*math.pi*440*t))
    def death(t, d):
        e = math.sin(math.pi*min(1.0,t/d)) * math.exp(-1.0*t)
        return e * (0.28*math.sin(2*math.pi*(180-95*t)*t) +
                    0.12*math.sin(2*math.pi*55*t))
    cues = {
        "menu_bell_source.wav": (1.0, bell),
        "melee_impact_source.wav": (0.32, melee),
        "player_hit_source.wav": (0.42, player_hit),
        "enemy_down_source.wav": (0.52, enemy_down),
        "fire_shot_source.wav": (0.34, fire),
        "rift_activation_source.wav": (1.8, rift),
        "volt_discharge_source.wav": (0.46, volt),
        "pickup_source.wav": (0.28, pickup),
        "craft_source.wav": (0.55, craft),
        "camp_transition_source.wav": (0.9, camp),
        "death_source.wav": (1.2, death),
    }
    for name, (duration, synth) in cues.items():
        write_wav(name, duration, synth)

OUT.mkdir(parents=True, exist_ok=True)
build_midi()
build_music()
build_sfx()
print("Generated original Cloudreach ambience, MIDI theme and eleven cinematic WAV cues.")
