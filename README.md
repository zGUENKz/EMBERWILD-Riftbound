# EMBERWILD: Riftbound

**An Android-first, offline pixel-art hybrid roguelite / survival / camp-building game.**

Venture into a corrupted wilderness, fight creatures, gather essence and wood, then return to camp to strengthen your next expedition.

## Current prototype (v0.2)
- Godot 4.8 stable with mobile-friendly GL Compatibility renderer.
- Top-down movement with a follow camera.
- Touch controls for movement, attack, and return to camp.
- Real-time melee combat and chasing enemies.
- Essence and wood resource drops.
- Expedition → return/rescue → camp loop.
- Camp upgrades increase maximum health.
- Blade crafting upgrades melee damage.
- Craft and use healing potions during expeditions.
- Local save/load through Godot user:// storage.
- Procedurally generated ambient music and sound effects; no downloaded audio assets or network calls.
- Different synthesized music themes for camp and expeditions.
- Separate music and SFX toggles in the game UI.
- Auto-save when returning to camp, closing the game, or when Android pauses the app.
- No backend, accounts, analytics, advertisements, paid APIs, or external runtime dependencies.

## Requirements
- Godot Engine 4.8 stable (the project is validated against this exact version).
- For Android export: Godot Android export templates plus Android SDK/JDK configured in the editor.

## Run on desktop
1. Clone or download this repository.
2. Open project.godot in Godot 4.8 stable.
3. Press Play (F6/F5).
4. Move with WASD / arrow keys, attack with Space, and return with E.

## Android
The project is configured for landscape orientation and touch controls. Install Godot export templates, configure Android SDK and JDK, add an Android preset under Project → Export, then export an APK. No paid service is required to build and play locally. Publishing to Google Play may have separate developer-account requirements.

## Audio
Music and sound effects are synthesized locally at runtime using Godot audio streams. This keeps the prototype self-contained and royalty-free; no online audio download is required. The current ambient loop and effects are placeholders for a later original soundtrack and polished sound design.

## Automated validation\n- GitHub Actions runs the project import, GDScript parsing, headless scene startup, and gameplay smoke tests on Godot 4.8 stable for every push and pull request.\n- Downloadable Android APK builds are a separate export step and are not yet part of this validation workflow.\n\n## Roadmap
- [x] v0.1: movement, combat, enemies, drops, expedition/camp loop
- [x] v0.2: local save/load, camp and blade upgrades, healing potions, procedural music and SFX
- [x] v0.3 foundation: biome unlocks, scaling enemies, Rift Warden boss, healing potion consumable
- [ ] v0.3 follow-up: richer item inventory, additional recipes, more elite enemies and boss patterns
- [ ] v0.4: camp structures, permanent skill tree, unlockable regions
- [ ] v1.0: original pixel-art asset pass, composed soundtrack, Android UX polish, balancing and offline QA

## Project principles
- Offline-first.
- Local save data only.
- Free and open development tools.
- No mandatory network connection.
