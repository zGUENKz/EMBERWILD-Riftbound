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

## Godot 2.5D toolchain (required evaluation and use)

The project must evaluate and use these three Godot resources in the 2.5D production workflow, but they have different jobs and must not be forced into one runtime architecture:

| Tool | Intended use in EMBERWILD | Integration gate |
|---|---|---|
| Godot official **2.5D Game Demo** | Reference and selectively port its Node25D, YSort25D, and ShadowMath25D concepts for pixel-art actors, occlusion and shadows. It is a Godot 4.2 demo, not a drop-in Godot 4.8 plugin; port and test the relevant GDScript in an isolated scene. | MIT demo; retain its attribution/license. The demo uses the Compatibility renderer, matching the current project renderer. |
| **TileMapLayer3D** | Primary editor workflow for modular 3D district floors, walls, ramps, stairs, platforms, collision and tile-based environment blockouts. Export/bake editor-authored levels to ordinary Godot scenes/meshes where possible. | Current v2 is a C++ GDExtension, minimum Godot 4.6.2. Verify the editor host binary and exported Android runtime dependency separately. Avoid v2 animated tiles on Compatibility renderer; that feature is documented as unavailable there. Treat the current Asset Store listing's unstable warning and breaking migration as a real risk; pin the tested version. |
| **Daicon** | Evaluate as an alternative 2.5D actor/sprite depth-and-physics layer, not as a mandatory replacement for the existing 3D world. Use only if it demonstrably improves actor occlusion, movement or shadow handling in a prototype. | Current repository README requires Forward+ and its repository LICENSE says GPL-3.0, while the documentation site says MIT. This license discrepancy must be resolved against the exact pinned release before shipping. Forward+ also conflicts with the current GL Compatibility/mobile renderer configuration, so do not enable it in the production project without a separate renderer/performance test. |

### Renderer and Android constraints

The production project currently targets Godot 4.8 with GL Compatibility for desktop and mobile. Preserve that baseline while prototyping. A plugin being installable in the editor does not prove it is safe for Android export: editor-only tools should bake to ordinary scenes/resources, and any runtime GDExtension must have an Android ABI build and pass APK import, export and device tests. Do not migrate the whole game renderer or replace the current 3D slice merely to satisfy an addon.

### Acceptance sequence

1. Create isolated Godot 4.8 test scenes for the official 2.5D demo concepts and TileMapLayer3D; record exact addon versions and license files.
2. Verify TileMapLayer3D static tiles, collision and scene/mesh baking under GL Compatibility. Keep its editor plugin out of the Android runtime if baked output is sufficient.
3. Prototype Daicon separately with its required renderer; compare it against the official demo approach and assess license implications before deciding whether any code ships.
4. Integrate only the best-performing compatible path into a small playable district; run Godot smoke tests, Android export, APK size checks and physical-device QA.
5. Keep Blender for unique Art Deco hero architecture and props; use TileMapLayer3D for repeatable modular environment surfaces, and Pixelorama-authored sprites with the selected 2.5D actor pipeline.
