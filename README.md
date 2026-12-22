# EMBERWILD: Riftbound

**An Android-first, offline pixel-art action roguelite: a stage-based descent through an original world between a radiant floating city and the abyss beneath it.**

Explore a connected chain of districts, fight through escalating encounters, build a temporary combat loadout, defeat district guardians and push through newly opened Rift Gates. The world is beautiful at first glance; its hidden machinery, propaganda and dimensional wounds reveal the horror beneath.

## Current direction (revised pre-1.0 design)

The authoritative design brief is [`docs/GAME_DESIGN_V2.md`](docs/GAME_DESIGN_V2.md). The game is moving to a Dead Cells-inspired stage-based roguelite structure with connected combat rooms, checkpoint save/upgrade hubs, randomized in-stage merchants, run currency, weapon/power pickups and permanent checkpoint progression. Hades is a camera/composition/HUD readability reference; Halls of Torment informs combat readability, build variety and performance discipline. The game remains an original BioShock-trilogy-inspired pixel-art world with a real 3D orthographic 3/4 camera. These are references only; no protected game assets or content are copied.

## Previous prototype (not the final design)
- Godot 4.8 Stable, GL Compatibility renderer, landscape Android.
- Original hybrid art direction: floating-city grandeur above, submerged industrial dread below.
- Target presentation: real 3D orthographic 3/4 camera with pixel-art-inspired silhouettes, textures and UI. The production scene remains legacy 2D while the new 3D slice is validated separately.
- **Semi-open-world structure:** handcrafted connected districts, with Rift Gates linking the route.
- **Action roguelite combat:** melee, directional firearms, Volt burst and temporary mutations.
- **Boss-gated route progression:** defeating a district guardian opens the next region in the same expedition.
- **Run escalation:** enemies and guardians become tougher as the expedition descends.
- **Exploration foundation:** fixed world landmarks and district identity, with procedural encounter variation planned for the next content pass.
- Local saves, camp upgrades, weapon progression and resource extraction.
- District route: Cloudreach → Gilded Ward → The Undertow → The Rift Scar.
- Offline-first: no accounts, backend, analytics, ads, paid APIs or runtime internet requirement.

## Android test build
Download the latest version from [GitHub Releases](https://github.com/zGUENKz/EMBERWILD-Riftbound/releases). The APK is debug-signed for device testing, not Google Play distribution.

## Controls
- Move: on-screen directional pad / WASD / arrow keys.
- Melee: MELEE button / Space.
- Firearm: FIRE button (fires in the direction you are facing).
- Special ability: VOLT button (area shock burst).
- Potion: POTION button.
- Extract: RETURN button.

## Authoring tools
The production pipeline includes Pixelorama (pixel-art sprites and animation), LDtk (district topology and encounter sockets), Blender (3D modular environment), LMMS (original music) and Audacity (SFX editing and mastering). Reproducible starter generators and the LDtk-to-Godot layout bridge live under `tools/`; the authoring-assets workflow builds test outputs as a CI artifact.

## Audio
Audio playback remains temporarily disabled on Android after a native AudioTrack callback crash. Music and sound effects remain required. The next audio pass will use imported OGG assets and device testing before playback is re-enabled.

## Development principles
- Offline-first and local saves only.
- Original characters, environments, weapons and sound design.
- Broad atmospheric inspiration only; no copied characters, locations, logos or game assets.
- Free tools and no mandatory network services.
