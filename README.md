# EMBERWILD: Riftbound

**An Android-first, offline pixel-art action roguelite: a stage-based descent through an original world between a radiant floating city and the abyss beneath it.**

Explore a connected chain of districts, fight through escalating encounters, build a temporary combat loadout, defeat district guardians and push through newly opened Rift Gates. The world is beautiful at first glance; its hidden machinery, propaganda and dimensional wounds reveal the horror beneath.

## Current direction (revised pre-1.0 design)

The authoritative design brief is [`docs/GAME_DESIGN_V2.md`](docs/GAME_DESIGN_V2.md). The game is moving to a Dead Cells-inspired stage-based roguelite structure with connected combat rooms, checkpoint save/upgrade hubs, randomized in-stage merchants, run currency, weapon/power pickups and permanent checkpoint progression. Hades is a camera/composition/HUD readability reference; Halls of Torment informs combat readability, build variety and performance discipline. The game remains an original BioShock-trilogy-inspired pixel-art world with a real 3D orthographic 3/4 camera. These are references only; no protected game assets or content are copied.

## Current implementation status
- Godot 4.8 Stable, GL Compatibility renderer, landscape Android.
- The legacy camp/extraction campaign is still the current launch scene and is being replaced incrementally; it is not represented as the finished new roguelite.
- A deterministic stage-graph/economy model now defines eight connected Cloudreach room nodes, seeded merchant placement, run currency, checkpoint banking, permanent upgrades and death reset rules. This model is under automated validation before it is wired into the live campaign.
- The separate 3D visual slice and Add-on Lab remain technical prototypes, not the main playable campaign.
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
