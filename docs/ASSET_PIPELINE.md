# EMBERWILD: Riftbound — Production Asset Pipeline

| Domain | Editable source | Runtime output | Responsibility |
|---|---|---|---|
| Character/UI/VFX pixel art | Pixelorama project | PNG sprite sheets + SpriteFrames | Pixel silhouettes, animation, icons and readable combat effects |
| District layout | LDtk project | Exported level JSON → versioned layout manifest | Connected routes, encounter sockets, secrets, shortcuts and gate links |
| 3D environment/props | Blender 4.x .blend | GLB/glTF + collision proxies | Buildings, bridges, machinery, lamps, portal architecture and modular kits |
| Music | LMMS .mmp + MIDI | 48 kHz WAV master → OGG | Camp, exploration, combat, guardian and Rift layers |
| Sound effects | Audacity project + source WAV | OGG Vorbis | UI, movement, impacts, enemy tells, pickups and environmental cues |
| Runtime | Godot 4.8 | Android APK | Rendering, gameplay, save, audio playback and touch input |

## Build order
1. Lock district scale and palette in the Art Direction bible.
2. Generate starter Pathfinder art and refine it in Pixelorama.
3. Author Cloudreach topology in LDtk; keep entity identifiers stable.
4. Build modular Cloudreach architecture in Blender and export GLB.
5. Compose music in LMMS and edit/master stems and SFX in Audacity.
6. Import source outputs into Godot, attach collision proxies and create reusable scenes.
7. Validate script parsing and gameplay smoke tests in CI.
8. Export an Android APK and verify rendering, input, audio and lifecycle on the target device.

## Repository conventions
- Editable sources belong in `assets/source/` or beside their tool-specific project folder.
- Runtime-ready outputs belong under `assets/` with stable, lowercase names.
- Do not commit generated caches, temporary renders or unlicensed samples.
- Use original assets or explicitly compatible CC0/CC-BY material and retain attribution.
- Never enable runtime networking, telemetry, ads or paid content dependencies.

## Current honest status
The Blender generator, Pixelorama starter-sheet generator, LDtk JSON converter and original MIDI/WAV authoring generator are source-controlled. The Blender GLB and five OGG runtime cues are committed and used by the 3D field test. The Pixelorama starter sheet and editable MIDI/WAV sources are generated as CI artifacts for refinement in Pixelorama, LMMS and Audacity. No complete LDtk-authored district or final LMMS/Audacity project is claimed yet. The 3D field test remains separate from the legacy campaign until progression/save parity and device QA pass.
