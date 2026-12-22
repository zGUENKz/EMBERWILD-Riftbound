#!/usr/bin/env python3
"""Build original MIDI and WAV source material for LMMS and Audacity.

Run: python3 tools/audio/build_authoring_audio.py
- Import assets/audio/emberwild_cloudreach_theme.mid into LMMS, assign instruments,
  arrange/extend, then export a 48 kHz WAV master.
- Open generated WAV cues in Audacity for trimming, EQ, dynamics and OGG export.
Generated WAVs are authoring sources. CI converts the original cues to imported OGG
runtime assets; physical Android AudioTrack verification remains mandatory.
"""
from pathlib import Path
import math
import random
import struct
import wave

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "audio"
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
    for tick, priority, payload in events:
        data.extend(vlq(tick - previous))
        data.extend(payload)
        previous = tick
    data.extend(b"\x00\xff\x2f\x00")
    return b"MTrk" + struct.pack(">I", len(data)) + data

def build_midi():
    # Original D-minor / suspended harmony: Dm - Bb - F - Csus.
    tempo = round(60_000_000 / 84)
    conductor = [(0, 0, b"\xff\x51\x03" + tempo.to_bytes(3, "big")),
                 (0, 1, b"\xff\x58\x04\x04\x02\x18\x08")]
    melody = []
    pad = []
    bass = []
    chords = [
        ([50, 53, 57, 60], 38),
        ([46, 50, 53, 58], 34),
        ([53, 57, 60, 65], 41),
        ([48, 53, 55, 62], 36),
    ]
    motif = [74, 77, 81, 84, 81, 77, 76, 74]
    for bar, (notes, root) in enumerate(chords):
        start = bar * PPQ * 4
        for note in notes:
            pad.extend([(start, 1, bytes([0x90, note, 48])),
                        (start + PPQ * 4 - 8, 0, bytes([0x80, note, 0]))])
        bass.extend([(start, 1, bytes([0x91, root, 65])),
                     (start + PPQ * 2 - 8, 0, bytes([0x81, root, 0])),
                     (start + PPQ * 2, 1, bytes([0x91, root + 7, 50])),
                     (start + PPQ * 4 - 8, 0, bytes([0x81, root + 7, 0]))])
        for beat in range(4):
            if (bar + beat) % 2 == 0:
                note = motif[(bar * 2 + beat) % len(motif)]
                at = start + beat * PPQ
                melody.extend([(at, 1, bytes([0x92, note, 58])),
                               (at + PPQ * 3 // 4, 0, bytes([0x82, note, 0]))])
    tracks = [make_track(conductor), make_track(pad), make_track(bass), make_track(melody)]
    header = b"MThd" + struct.pack(">IHHH", 6, 1, len(tracks), PPQ)
    (OUT / "emberwild_cloudreach_theme.mid").write_bytes(header + b"".join(tracks))

def write_wav(name, seconds, synth):
    rate = 44100
    frames = int(rate * seconds)
    path = OUT / name
    with wave.open(str(path), "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(rate)
        chunk = bytearray()
        for i in range(frames):
            t = i / rate
            sample = max(-1.0, min(1.0, synth(t, seconds)))
            chunk.extend(struct.pack("<h", int(sample * 32767)))
        wav.writeframes(chunk)


def build_music():
    chords = [
        [73.42, 110.00, 146.83, 174.61, 220.00],
        [58.27, 87.31, 116.54, 146.83, 174.61],
        [87.31, 130.81, 174.61, 220.00, 261.63],
        [65.41, 98.00, 130.81, 164.81, 196.00],
    ]
    bells = [(0.75, 440.00), (2.65, 523.25), (4.75, 392.00), (6.65, 493.88)]
    def ambience(t, duration):
        chord = chords[min(3, int(t / 2.0))]
        fade = min(1.0, t / 0.45, (duration - t) / 0.45)
        pad = 0.0
        for index, frequency in enumerate(chord):
            pad += math.sin(2 * math.pi * frequency * t + index * 0.17) * (0.045 if index < 2 else 0.026)
            pad += math.sin(2 * math.pi * frequency * 1.003 * t) * 0.009
        bell_layer = 0.0
        for start, frequency in bells:
            local = t - start
            if 0.0 <= local < 1.25:
                bell_layer += math.exp(-3.4 * local) * math.sin(2 * math.pi * frequency * local) * 0.11
        slow_pulse = 0.78 + 0.22 * math.sin(2 * math.pi * 0.25 * t)
        return fade * slow_pulse * (pad + bell_layer) * 0.62
    write_wav("cloudreach_ambience_source.wav", 8.0, ambience)

def build_sfx():
    rng = random.Random(4182)
    noise = [rng.uniform(-1, 1) for _ in range(44100)]
    def bell(t, d):
        env = math.exp(-5.2 * t) * min(1.0, t * 90)
        return env * (0.55 * math.sin(2 * math.pi * 660 * t) +
                      0.24 * math.sin(2 * math.pi * 990 * t))
    def impact(t, d):
        env = math.exp(-20 * t)
        return env * (0.48 * math.sin(2 * math.pi * (105 - 48*t) * t) +
                      0.12 * noise[min(int(t * 44100), 44099)])
    def fire(t, d):
        env = math.exp(-18.0 * t)
        return env * (0.36 * math.sin(2 * math.pi * (240 - 90 * t) * t) + 0.18 * noise[min(int(t * 44100), 44099)])
    def rift(t, d):
        env = math.sin(math.pi * min(1.0, t / d)) ** 1.5
        sweep = 115 + 420 * t / d
        return env * (0.28 * math.sin(2 * math.pi * sweep * t) +
                      0.11 * math.sin(2 * math.pi * 2.03 * sweep * t))
    write_wav("menu_bell_source.wav", 0.9, bell)
    write_wav("melee_impact_source.wav", 0.32, impact)
    write_wav("rift_activation_source.wav", 1.8, rift)
    write_wav("fire_shot_source.wav", 0.24, fire)

OUT.mkdir(parents=True, exist_ok=True)
build_midi()
build_music()
build_sfx()
print("Generated original MIDI theme, ambient music and three WAV cues in", OUT)
