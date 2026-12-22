# EMBERWILD: Riftbound — Code & Game Readiness Audit

Audit target: v0.6.1, Godot 4.8 Stable, Android export.
Scope: repository structure, project settings, scenes, all GDScripts, save/load, combat flow, touch input, lifecycle notifications, CI and Android export configuration.

## Audit outcome

The project is a **playable prototype**, not a content-complete game. CI validates parsing and a focused smoke-test path; it does not certify every gameplay feature or real-device behavior.

### Fixed in this audit
- Expedition defeat no longer banks unbanked Essence.
- Defeating the final guardian now ends the expedition instead of endlessly respawning the final boss.
- Final guardian rewards are secured before the expedition cleanup.
- Projectiles are removed when the expedition ends and cannot leak into camp or the next run.
- Enemy and pickup nodes now guard against invalid game references and inactive phases.
- Four-direction touch controls now preserve simultaneous presses for diagonal movement.
- Android application pause saves progress and leaves gameplay paused behind the Resume menu after returning.
- Local saves now write through a temporary file, preserve a backup, validate the save version and clamp progression values.
- Regression tests cover these fixes and the core progression path.

### Implemented prototype foundations
- Android landscape project, Godot 4.8, GL Compatibility renderer and offline/no-internet export permission.
- Title menu, settings toggles, camp and expedition phases.
- Keyboard and on-screen directional controls.
- Melee, directional projectile fire, Volt area attack, enemy chase/contact attacks and temporary mutation bonuses.
- Essence/Wood pickups, camp upgrade, blade crafting and healing potion.
- Four district identities and boss-gated expedition route.
- Local JSON persistence and GitHub Actions validation / APK packaging.

### Incomplete or absent — do not treat as finished
- **World topology:** current playfield is a code-drawn arena, not a connected semi-open-world map. No authored district rooms, transitions, doors, shortcuts, collision-based boundaries or traversal abilities yet.
- **Environment:** no production tilesets, sprite sheets, character animation, enemy animation, destructible props, interactable objects or parallax layers.
- **Combat depth:** no dodge/roll, stamina, enemy telegraphs, ranged enemy archetypes, status-effect framework, weapon variety, equipment slots or balanced boss phases. Current enemy archetypes are primarily visual variants sharing chase/contact behavior.
- **Roguelite progression:** mutation selection is automatic/random rather than a player choice; no relic inventory, blueprint collection UI, meta-unlocks or run seed/replay system.
- **Exploration:** no minimap/world map, NPCs, quests, dialogue, secrets, checkpoints, fast travel or Metroidvania traversal gates.
- **Audio:** playback is intentionally disabled after the reported Android AudioTrack native crash. Music/SFX toggles currently store preferences but do not produce audio.
- **Presentation:** no production HUD, pause flow polish, tutorial/onboarding, settings for control layout, screen shake/intensity, text scaling or color accessibility options.
- **QA:** no automated performance budget, soak test, device matrix, combat balance suite, save corruption recovery test on device, or touch multi-finger test on physical hardware.
- **Save policy:** save format versioning is present, but a formal migration framework and backup recovery UX are still needed.

## Verification status for v0.6.1
- Godot 4.8 editor import and GDScript parsing: run in CI.
- Automated smoke tests: run in CI; see `.github/workflows/godot-check.yml`.
- Android export/signature verification: run in CI; see `.github/workflows/android-apk-release.yml`.
- Physical Android runtime: must still be tested on the target Redmi device.
- Audio: intentionally disabled pending a safe OGG playback implementation and device verification.

## Release gate before calling this a test-ready vertical slice
1. No parse/runtime errors during a full expedition and final guardian fight.
2. Save/load survives app close, force-stop, pause/resume and malformed save input.
3. All touch controls work with simultaneous fingers and different aspect ratios.
4. Combat is readable and responsive at the target device's sustained frame rate.
5. At least one real connected district route exists with transitions and boundaries.
6. Audio can be safely enabled and verified on physical Android hardware.
7. UI communicates costs, cooldowns, current build, route and failure consequences clearly.


## Visual foundation pass (in progress)
- Added a 45-degree elevated camera with compressed vertical framing and screen-relative touch/keyboard movement conversion.
- Replaced the flat square arena rendering with a district-aware architectural pass: paving, layered facades, Art Deco arches, elevated transit, lamps, banners, pressure pipes and Rift seams.
- Reworked the Pathfinder and three enemy silhouettes with layered polygons, volume cues, ground shadows and distinct visual identities.
- This is custom procedural geometry, not final production art. It must be validated in Godot 4.8 headless CI and then visually checked on the target Android device for camera framing, clipping, readability and sustained performance.
- The project remains an offline Android semi-open-world action roguelite prototype. This pass does not claim that connected handcrafted districts, traversal abilities, player-selected mutations, final sprite animation or functional audio are complete.
