# EMBERWILD: Riftbound

**An Android-first, offline pixel-art action roguelite: a stage-based descent through an original world between a radiant floating city and the abyss beneath it.**

Explore a connected chain of districts, fight through escalating encounters, build a temporary combat loadout, defeat district guardians and push through newly opened Rift Gates. The world is beautiful at first glance; its hidden machinery, propaganda and dimensional wounds reveal the horror beneath.

## Current direction (revised pre-1.0 design)

The authoritative design brief is [`docs/GAME_DESIGN_V2.md`](docs/GAME_DESIGN_V2.md). The game is moving to a Dead Cells-inspired stage-based roguelite structure with connected combat rooms, checkpoint save/upgrade hubs, randomized in-stage merchants, run currency, weapon/power pickups and permanent checkpoint progression. Hades is a camera/composition/HUD readability reference; Halls of Torment informs combat readability, build variety and performance discipline. The game remains an original BioShock-trilogy-inspired pixel-art world with a real 3D orthographic 3/4 camera. These are references only; no protected game assets or content are copied.

## Current implementation status
- Godot 4.8 Stable, GL Compatibility renderer, landscape Android.
- The main menu's **CLOUDREACH RUN** launches the new 3D Cloudreach roguelite vertical slice. The legacy camp/extraction campaign remains available as a fallback while the new campaign replaces it.
- Cloudreach currently has eight traversal/encounter regions plus a post-boss Rift Sanctum. Each run randomizes destructible container positions, urn/crate types and assigned drops; weapon and power drops are guaranteed within the container pool but no fixed first crate/cache grants them. The checkpoint uses Souls-like rest rules: bank/save, heal, respawn ordinary enemies and restore containers/drops; a defeated boss stays dead.
- The current layout is an early connected-district prototype, not yet the final continuous semi-open world. Encounter regions are soft triggers: they do not seal the player into arenas or require room-clear locks.
- Automated Godot 4.8 validation covers the stage graph, economy, checkpoint persistence, interaction flow, destructible props, loot placement and combat smoke tests. Android export is built through GitHub Actions; physical-device testing is still required for each new APK.
- District route: Cloudreach → Gilded Ward → The Undertow → The Rift Scar.
- Offline-first: no accounts, backend, analytics, ads, paid APIs or runtime internet requirement.

## Android test build
Download the latest version from [GitHub Releases](https://github.com/zGUENKz/EMBERWILD-Riftbound/releases). The APK is debug-signed for device testing, not Google Play distribution.

## Controls
**Cloudreach Run**
- Move: on-screen analog joystick / WASD / arrow keys.
- Melee: MELEE button / Space (available from the start).
- Interact: contextual SHOP / SAFE / SKILLS button / E (merchant, checkpoint and post-boss sanctum).
- Firearm: unlocked by finding a Rift Pistol pickup; FIRE / F.
- Special ability: unlocked by finding a Volt pickup; VOLT / Q. Permanent ability mastery is only available in the Rift Sanctum after the stage boss.

**Legacy fallback campaign**
- Potion: POTION button.
- Extract: RETURN button.

## Authoring tools
The production pipeline includes Pixelorama (pixel-art sprites and animation), LDtk (district topology and encounter sockets), Blender (3D modular environment), LMMS (original music) and Audacity (SFX editing and mastering). Reproducible starter generators and the LDtk-to-Godot layout bridge live under `tools/`; the authoring-assets workflow builds test outputs as a CI artifact.

## Audio
All music and SFX playback is intentionally disabled at the user's request. Do not create, add, regenerate, remix, rebalance or re-enable audio until the user reviews and approves a proposed audio direction. Existing source assets may remain in the repository but are not active in gameplay.

## Development principles
- Offline-first and local saves only.
- Original characters, environments, weapons and sound design.
- Broad atmospheric inspiration only; no copied characters, locations, logos or game assets.
- Free tools and no mandatory network services.
