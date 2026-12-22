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


## Add-on Lab status (pre-1.0)

The title menu now exposes **ADD-ON LAB**, which opens `scenes/addon_lab.tscn` without changing the campaign scene. The lab is deliberately isolated and contains:
- a Daicon compatibility-proxy actor bay with runtime plugin-presence detection;
- a 5×5 static 3D tile/collision grid to validate the baked-scene fallback path while the actual TileMapLayer3D extension is evaluated;
- an official-demo-inspired 2.5D concept bay using a billboard Sprite3D, world-space depth and a ground shadow;
- the same drag joystick used by the 3D field slice, so touch direction can change continuously without lifting.

**Important:** the proxy and baked-tile grid are test fixtures, not proof that the external Daicon or TileMapLayer3D add-ons are installed. Their status is shown in the lab. The official 2.5D bay is an original Godot 4.8 compatibility prototype of the relevant concepts, not a claim that the Godot 4.2 demo has been imported wholesale. Only a pinned, license-checked, Android-compatible addon build may be considered for production.

### Save-data policy before v1.0

Pre-1.0 builds are development builds. Save schema and progression may be reset or changed without migration guarantees. This test baseline advances the save schema to version 2, so existing version-1 pre-1.0 saves are rejected and a fresh profile starts on next launch. Uninstalling the app also clears its local app data. Do not spend time maintaining backward compatibility between pre-1.0 builds. After v1.0, preserve saves by default and introduce explicit migrations only when a necessary gameplay/system change requires them.


## Halls of Torment reference (Godot production, gameplay and performance)

**Halls of Torment** by Chasing Carrots is now an explicit production reference for EMBERWILD: Riftbound. It is a proven commercial Godot project, but its architecture and presentation must be studied selectively rather than copied wholesale.

| Halls of Torment lesson | Application to EMBERWILD |
|---|---|
| Strong, readable combat against dense enemy groups | Improve enemy silhouettes, attack telegraphs, hit feedback, damage readability and crowd spacing while preserving deliberate action combat (not converting the game into an auto-attacking survivor-like). |
| Run-based build variety through traits, abilities and item synergies | Deepen the existing mutation choices, weapon elements, relics and run-specific synergies. Keep the Camp, Guardian, extraction and permanent progression loop unique to EMBERWILD. |
| Distinctive visual identity built around a consistent art target | Use its visual cohesion as a quality benchmark, not its 1990s pre-rendered Diablo look. EMBERWILD keeps its original BioShock-inspired Art Deco / floating-city / submerged-industrial world and real 3D orthographic spaces. |
| Blender-authored 3D assets rendered to 2D sprites | Study the asset-authoring and render-to-sprite pipeline as an optional route for selected 2D characters, props or effects. Do not replace the current real-3D district geometry with a 2D-only world. |
| Profiling-driven optimization for large numbers of entities | Establish repeatable stress scenes and profile before optimizing. Prioritize object pooling for transient projectiles/effects/drops, reduce per-frame allocations, cache expensive transforms/lookups, and time-slice non-critical status calculations when measurements justify it. |
| Heavy work moved to C++ and/or worker threads after profiling | Keep gameplay iteration in GDScript initially. Move only proven hot paths to C++/GDExtension or worker threads if profiling on the target Android device shows a real bottleneck; protect scene-tree access and deterministic gameplay state. |

### Implementation and validation gates

1. Add a horde/combat stress-test scene with configurable enemy, projectile, pickup and VFX counts. Record frame-time percentiles, memory and worst-case frame spikes on desktop and Android.
2. Audit spawning and despawning. Introduce reusable pools for short-lived projectiles, hit effects, damage numbers and drops where profiling shows allocation churn.
3. Keep combat simulation separate from presentation: enemy state/attacks, hit resolution, drops and mutation effects should communicate through explicit signals/events or typed interfaces rather than fragile scene-path coupling.
4. Expand mutation design around meaningful trade-offs and synergies; every choice must be readable on a small phone screen and tested against melee/fire/volt builds.
5. Treat Halls of Torment's pre-rendered 2D presentation as a separate art technique. Our main world remains 3D with an orthographic camera; selectively rendered sprite assets are allowed only where they improve visual quality, animation cost or mobile performance.
6. Never assume the optimization techniques are automatically needed. Profile first, implement the smallest measured improvement, then compare before/after on the Redmi-class Android target.

### Reference sources

- Chasing Carrots / W4 Games developer interview (Godot adoption, design intent and art direction): https://www.w4games.com/blog/w4-games-news-2/interview-with-chasing-carrots-developer-of-halls-of-torment-47
- Godot Engine showcase (official feature and progression overview): https://godotengine.org/showcase/halls-of-torment/
- Chasing Carrots developer explanation of the 100% 2D runtime presentation and Blender render-to-sprite workflow: https://steamcommunity.com/app/2218750/discussions/0/3803901984159893279/
- GodotFest 2025 technical talk on project structure, inter-object communication, profiling and performance: https://media.ccc.de/v/godotfest2025-a-peek-under-the-hood-technical-learnings-from-halls-of-torment
- Developer performance case study (profiling, object pooling, threaded spawning, time-sliced status effects): https://www.fabiomangiameli.com/all-projects
