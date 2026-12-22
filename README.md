# EMBERWILD: Riftbound

**An Android-first, offline pixel-art hybrid roguelite / survival / camp-building game.**

Venture into a corrupted wilderness, fight creatures, gather essence and wood, then return to camp to strengthen your next expedition.

## Current prototype (v0.3.0)
- Godot 4.8 Stable with the mobile-friendly GL Compatibility renderer.
- Landscape orientation and touch controls.
- Top-down movement with a follow camera.
- Real-time melee combat and chasing enemies.
- Essence and wood resource drops.
- Expedition → return/rescue → camp gameplay loop.
- Camp upgrades increase maximum health.
- Blade crafting upgrades melee damage.
- Craft and use healing potions during expeditions.
- Biome progression: Mosswood, Ashen Fen, and Frost Hollow.
- Rift Warden boss encounter.
- Local save/load through Godot user:// storage.
- Procedurally generated ambient music and sound effects.
- No backend, accounts, analytics, advertisements, paid APIs, or external runtime dependencies.

## Download Android test build
Open the [GitHub Releases page](https://github.com/zGUENKz/EMBERWILD-Riftbound/releases) and download:

`EMBERWILD-Riftbound-v0.3.0.apk`

The APK is built automatically with Godot 4.8 Stable and published as a prerelease for direct Android testing. It is debug-signed for testing, not for Google Play distribution. The signing key is kept stable between CI builds so newer APKs can be installed over earlier test builds.

If Android blocks the installation, allow your browser or file manager to install unknown apps, then open the APK. The game is offline after installation and does not request internet permission.

## Automated validation and APK publishing
- Every push to `main` runs Godot 4.8 headless import and gameplay smoke tests.
- Every push to `main` also builds an Android APK using the matching Godot 4.8 export templates.
- CI verifies the APK archive and Android signature before publishing it to GitHub Releases.
- The APK filename includes the game version. Update the root `VERSION` file when preparing the next version.
- Tag pushes matching `v*` can also publish a version-specific release.

## Run on desktop
1. Clone or download this repository.
2. Open `project.godot` in Godot 4.8 Stable.
3. Press Play (F6/F5).
4. Move with WASD / arrow keys, attack with Space, and return with E.

## Audio
Music and sound effects are synthesized locally at runtime using Godot audio streams. The current ambient loops and effects are prototypes for a later original soundtrack and polished sound design.

## Roadmap
- [x] v0.1: movement, combat, enemies, drops, expedition/camp loop
- [x] v0.2: local save/load, camp and blade upgrades, healing potions, procedural music and SFX
- [x] v0.3.0 foundation: biome unlocks, scaling enemies, Rift Warden boss, Android test APK pipeline
- [ ] v0.3 follow-up: richer item inventory, additional recipes, more elite enemies and boss patterns
- [ ] v0.4: camp structures, permanent skill tree, unlockable regions
- [ ] v1.0: original pixel-art asset pass, composed soundtrack, Android UX polish, balancing and offline QA

## Project principles
- Offline-first.
- Local save data only.
- Free and open development tools.
- No mandatory network connection.
