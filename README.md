# EMBERWILD: Riftbound

**An Android-first, offline pixel-art roguelike action game set in a drowned Art Deco city.**

Descend through the flooded districts of a lost underwater metropolis. Fight splicers and mutated wardens with firearms, close-quarters weapons, and unstable gene powers. Extract with resources, strengthen your loadout, and return to the depths.

## Current direction (v0.4.0)
- Godot 4.8 Stable, GL Compatibility renderer, landscape Android.
- Underwater Art Deco visual direction: deep navy, oxidized teal, brass, stained glass and neon signage.
- Top-down action foundation with mobile touch controls.
- Melee attacks, directional firearm projectiles, and an area Volt burst ability.
- Run mutations granted during an expedition to build a temporary roguelike power profile.
- Enemy pressure, elite Rift Warden encounter, resource drops and extraction loop.
- Local save data, camp upgrades and weapon progression.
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
Audio playback is currently held off on Android while investigating a native AudioTrack callback crash. Music and sound effects remain part of the project direction; the next audio pass will use imported, device-tested OGG assets rather than the previous procedural stream generator.

## Development principles
- Offline-first and local saves only.
- Original characters, environments, weapons and sound design.
- Visual inspiration from underwater Art Deco dystopia and retro-futurist horror; no copied game assets.
- Free tools and no mandatory network services.
