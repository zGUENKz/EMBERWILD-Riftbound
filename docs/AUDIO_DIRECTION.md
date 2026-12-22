# EMBERWILD: Riftbound — Audio Direction

## Creative target

Original sound identity inspired by the contrast of BioShock's elegant civic spaces and oppressive underwater machinery. This is an original score and sound set; no BioShock recordings, samples, melodies, or assets are used.

- **Cloudreach / Camp:** restrained suspended strings, distant brass chimes, warm civic resonance and a low mechanical pulse. Beautiful, ceremonial, faintly uncanny.
- **Expedition:** the same harmonic bed is slightly more present and tense; the music manager shifts level and pitch subtly without abruptly changing tracks.
- **The Undertow:** the low pressure drone and industrial rhythm should dominate future district-specific mixes.
- **The Rift Scar:** future layers should introduce unstable spectral movement, reversed choir-like textures and spatial distortion.

## Runtime ambience

`cloudreach_ambience.ogg` is a 24-second original loop composed of:
- a deep hull/pressure resonance;
- detuned suspended chord tones;
- slow mechanical pulse;
- quiet broadband air texture;
- distant metallic bell phrases.

The file is crossfaded at the loop boundary and encoded as imported Vorbis OGG at 44.1 kHz. Runtime playback uses `AudioStreamPlayer`; the previous procedural `AudioStreamGenerator` path remains disabled because it caused an Android AudioTrack callback crash.

## Distinct gameplay cues

| Cue | Sound role |
| --- | --- |
| menu_bell | Brass-glass title/menu chime |
| melee_impact | Short metallic blade sweep and weighted impact |
| fire_shot | Mechanical coil rise and sharp discharge |
| player_hit | Low, damped body impact |
| enemy_down | Falling resonant metallic decay |
| pickup | Small high-register collectible shimmer |
| volt_discharge | Electrical crackle, arc and sub hit |
| rift_activation | Slow, choir-like harmonic sweep |
| craft | Deliberate multi-note workbench chime |
| camp_transition | Warm, stable return-to-camp chord |
| death | Descending low-frequency collapse |

The six-channel SFX pool permits overlapping actions without creating an unbounded number of audio players. Small pitch variation is applied only to short repeated cues.

## Authoring and verification

- `tools/audio/build_authoring_audio.py` creates original WAV source material and a MIDI sketch.
- Import the MIDI into LMMS to arrange the score and export a mastered WAV when a human-authored score is ready.
- Use Audacity for trimming, EQ, loudness matching, loop-boundary inspection and final mastering.
- CI converts the source WAVs into runtime OGGs and verifies each output exists.
- Automated tests verify resource import and cue routing. Actual loudness, speaker/headphone translation and Android playback quality must still be checked on the Redmi device.

## Mix guidance

- Keep the ambience below combat readability; it should create place and tension, not mask footsteps or attack transients.
- Preserve headroom; avoid clipping and excessive sub-bass on small phone speakers.
- Keep melee and fire transients short and distinct. Rift and Volt may be wider/longer, but should not overwhelm the player.
- Music and SFX toggles remain independent.
