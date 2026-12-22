# LMMS + Audacity audio production

## Original source generation
Run `python3 tools/audio/build_authoring_audio.py` to create:
- `assets/audio/emberwild_cloudreach_theme.mid`: original four-bar D-minor atmospheric motif at 84 BPM, with separate pad, bass and bell/melody tracks.
- Three clean WAV cues for menu bell, melee impact and Rift activation.

## LMMS
Import the MIDI into LMMS. Replace default instruments with free built-in or CC0 instruments, arrange the motif into a full adaptive loop, and create separate Camp, Exploration, Combat and Guardian arrangements. Keep stems and the editable `.mmp` project under `assets/audio/source/`. Export a 24-bit or 32-bit float WAV master at 48 kHz.

## Audacity
Open the LMMS master and WAV cues in Audacity. Remove silence, high-pass rumble where appropriate, tame harsh transients, control peaks, and check mono phone-speaker translation. Export OGG Vorbis at a sensible quality setting for Godot. Preserve uncompressed masters and project files.

## Android safety gate
The old procedural AudioStream playback caused a native Android AudioTrack callback crash. The runtime AudioManager therefore remains silent until imported assets are integrated with bounded AudioStreamPlayer polyphony and the resulting APK is tested on the Redmi Android 16 device. Do not treat the authoring WAVs or menu toggles as proof of in-game audio.
