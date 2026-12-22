# EMBERWILD: Riftbound

**An Android-first, offline pixel-art hybrid roguelite / survival / camp-building game.**

You venture into a corrupted wilderness, fight creatures, gather essence and wood, then return to camp to strengthen your expedition.

## Current prototype (v0.1)
- Godot 4 project using the mobile-friendly GL Compatibility renderer.
- Top-down player movement (WASD / arrow keys).
- Touch UI buttons for attack and return-to-camp.
- Real-time melee combat.
- Enemies chase and attack the player.
- Enemies drop essence and wood.
- Expedition → return/rescue → camp loop.
- Camp upgrade spends banked essence and wood to increase maximum HP.
- No backend, accounts, analytics, advertisements, paid APIs, or external runtime dependencies.

## Requirements
- Godot Engine 4.3 or newer.
- For Android export: Godot Android export templates plus Android SDK/JDK configured in the editor.

## Run on desktop
1. Clone or download this repository.
2. Open `project.godot` in Godot 4.
3. Press Play (F6/F5).
4. Move with WASD / arrow keys, attack with Space, and return with E.

## Android
The project is configured for portrait orientation and touch-friendly UI. To export:
1. Install Godot export templates.
2. Configure Android SDK and JDK in Editor Settings.
3. Add an Android preset under Project → Export.
4. Export an APK and install it locally.

No paid service is required to build and play locally. Publishing to Google Play may have separate developer-account requirements.

## Roadmap
- [x] v0.1: playable movement, combat, enemies, drops, expedition/camp loop
- [ ] v0.2: inventory, crafting, weapon upgrades, local save/load
- [ ] v0.3: procedural biomes, elite enemies, boss encounters
- [ ] v0.4: camp structures, permanent skill tree, unlockable regions
- [ ] v1.0: Android UX polish, accessibility, balancing, offline QA

## Project principles
- Offline-first.
- Local save data only.
- Free and open development tools.
- No mandatory network connection.
