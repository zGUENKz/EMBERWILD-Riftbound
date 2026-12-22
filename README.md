# EMBERWILD: Riftbound

**An Android-first, offline pixel-art roguelike action game set between a floating metropolis and the abyss beneath it.**

Ascend through a radiant sky-city built above a buried world. Its gilded avenues, cloud bridges and civic monuments hide a broken society and a reality splitting at the seams. Fight enforcers, clockwork sentinels and Rift-born horrors with firearms, close-quarters weapons and unstable powers.

## Current direction (v0.5.0)
- Godot 4.8 Stable, GL Compatibility renderer, landscape Android.
- Original hybrid art direction: bright floating-city grandeur above, submerged industrial dread below.
- Palette: limestone, ivory, sky blue, oxidized brass, muted rose, deep teal and Rift violet.
- Isometric-inspired 2.5D top-down presentation with readable pixel silhouettes and modern lighting effects.
- Top-down action foundation with mobile touch controls.
- Melee attacks, directional firearm projectiles, and an area Volt burst ability.
- Run mutations granted during an expedition to build a temporary roguelike power profile.
- Enemy pressure, elite Rift Warden encounter, resource drops and extraction loop.
- Local save data, camp upgrades and weapon progression.
- Biome progression: Cloudreach, Gilded Ward, The Undertow and The Rift Scar.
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

## Audio
Audio playback remains temporarily disabled on Android after a native AudioTrack callback crash. Music and sound effects are still required; the next audio pass will use imported OGG assets and device testing before playback is re-enabled.

## Development principles
- Offline-first and local saves only.
- Original characters, environments, weapons and sound design.
- High-level inspiration from floating-city adventure, underwater dystopia and retro-futurist horror; no copied characters, locations, logos or game assets.
- Free tools and no mandatory network services.
