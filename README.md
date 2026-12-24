# EMBERWILD: Riftbound

**An Android-first, offline pixel-art action roguelite: a stage-based descent through an original world between a radiant floating city and the abyss beneath it.**

Explore a connected chain of districts, fight through escalating encounters, build a temporary combat loadout, defeat district guardians and push through newly opened Rift Gates. The world is beautiful at first glance; its hidden machinery, propaganda and dimensional wounds reveal the horror beneath.

## Current direction (revised pre-1.0 design)

The authoritative design brief is [`docs/GAME_DESIGN_V2.md`](docs/GAME_DESIGN_V2.md); current implementation boundaries and code ownership are tracked in [`docs/PROJECT_STATUS.md`](docs/PROJECT_STATUS.md). Save profile schema v8 separates the full campaign collection from two equipped firearm slots and two equipped Vigor slots. The game is a Dead Cells-inspired stage roguelite with a semi-open district overworld and portal-loaded interior/encounter scenes. SAFE checkpoints and the post-boss Rift Sanctum are the only Continue save points. Quitting resumes the exact saved zone and progression; death wipes the entire campaign, including banked currency, upgrades, bosses and later-stage progress, and restarts at Cloudreach. Hades is a camera/composition/HUD reference; Halls of Torment informs combat readability, build variety and performance discipline. The original BioShock-trilogy-inspired pixel-art world retains its real 3D orthographic 3/4 camera.

## Current implementation status
- Godot 4.8 Stable, GL Compatibility renderer, landscape Android.
- The title screen's **NEW GAME** action starts a fresh 3D Cloudreach roguelite; **CONTINUE** appears only when a valid SAFE or post-boss Sanctum save exists. The legacy 2D camp/extraction campaign has been retired from the application startup and is no longer an available gameplay mode.
- Cloudreach's current prototype has eight traversal/encounter room nodes. The post-boss Rift Sanctum is a single dedicated portal-loaded scene that also serves as the central Hub; no Hub portal or Sanctum room exists at campaign start. Each new run and each SAFE rest randomizes destructible positions/types/drops, moves the travelling merchant and relocates the roaming miniboss to a different valid room in the same district. SAFE rest restores ordinary enemies and containers; defeated bosses remain defeated until death.
- The current layout is still an early prototype. The first post-boss Portal now opens the central Rift Sanctum Hub; it is not a walkable overworld room. The Hub is unavailable until the first boss is defeated and is the post-boss save point.
- Bird's Eye Sniper Rifle provides a weapon-specific tactical view: the orthographic camera smoothly expands from 17 to 22 units (about 29% more visible battlefield) while it is active, then returns to normal framing when another firearm is selected. Its projectile lifetime is extended to support the longer sightline; this behavior has been physically confirmed on Android.
- Common combat drops (currency, health, ammunition, Salts and Boss Sigils) gently magnetize toward the player within a short radius, accelerating as they approach. Firearm and Vigor drops deliberately remain stationary so the player's two-slot swap interaction is preserved.
- Enemy hits display brief, camera-facing floating damage values with faction-tier color treatment; the existing hit flash remains active, and the labels fade/move out quickly to avoid obscuring mobile combat. Damage typography is scaled down for phone viewing.
- Mobile HUD v0.9.1 uses a compact 124×124 logical joystick, smaller combat touch buttons, edge-anchored reload/loadout controls, and a condensed status readout. The central playfield is deliberately kept clear for simultaneous movement and attacks.
- Automated Godot 4.8 validation covers the stage graph, shared room/corridor data, economy, explicit save-point validation, full-campaign death reset, contextual interactions, destructible props, loot placement, equipment hold-to-replace behavior and combat smoke tests. Android export is built through GitHub Actions; the user has physically tested v0.9.3 and reported no issues.
- District route: Cloudreach → Gilded Ward → The Undertow → The Rift Scar.
- Offline-first: no accounts, backend, analytics, ads, paid APIs or runtime internet requirement.

## Android test build
Download the latest version from [GitHub Releases](https://github.com/zGUENKz/EMBERWILD-Riftbound/releases). The APK is debug-signed for device testing, not Google Play distribution.

## Menus & pause
- Title screen: NEW GAME, CONTINUE (only for a validated SAFE / post-boss Sanctum save), SETTINGS, CONTROLS and EXIT GAME. Starting a new campaign confirms before deleting an existing Continue save.
- In-game Pause: PAUSE touch button, Escape on desktop or Android Back. The pause overlay remains interactive while the SceneTree is paused, freezing player/enemy/projectile/timer gameplay. Resume returns to the exact live state.
- Pause actions: RESUME, SETTINGS, CONTROLS, RETURN TO TITLE and EXIT GAME. Returning to Title or exiting requires confirmation and warns that progress since the last SAFE / Sanctum save may be lost. The last committed safe-point save remains available to Continue.
- Settings currently reports that audio playback is intentionally disabled pending review; additional display settings are not exposed yet.

## Controls
**Cloudreach**
- Pause: PAUSE touch button / Escape / Android Back.
- Move: on-screen analog joystick / WASD / arrow keys. On mobile, partial stick pressure gives a variable walking pace and pushing close to the rim automatically ramps into a sprint. On PC, sustained directional input automatically changes from walking to sprinting after about 1.2 seconds; releasing movement resets the timer. Acceleration and deceleration are smoothed, and neither mode needs a separate sprint button.
- Melee: MELEE button / Space (available from the start).
- Dodge: DODGE touch button / Shift. A short directional dash grants brief invulnerability and has a cooldown; move the joystick while pressing Dodge to choose its direction, or dodge in the current facing direction while stationary.
- Interact: contextual SHOP / SAFE / SANCTUM / ARMORY / ENTER SANCTUM / LEAVE SANCTUM button / E (merchant, checkpoint, post-boss Hub and portal).
- Firearm: unlocked by finding a ranged-enemy firearm pickup; FIRE / F. Carry two equipped firearms at a time. A new firearm auto-collects when a slot is empty. If both slots are full, tap the existing GUN button to cycle, or hold it for about 0.48 seconds to collect the new firearm and replace the currently selected slot. No separate Pickup button is used. Previously collected firearms remain in the campaign collection and can be re-equipped at SAFEZONE or the Hub. Each has a finite magazine and typed reserve; reload with RELOAD / R. Ammo drops from containers and ranged enemies using that ammo type. Travelling merchants sell ammo and Salt vials, never Shield upgrades.
- Firearm upgrades: only at the post-boss Skill Sanctum; use banked currency to improve every firearm collected during the campaign up to three ranks, whether currently equipped or not. The Armory is reserved for changing equipped loadout slots.
- Miniboss: each district has one roaming miniboss. It attacks with the Vigor it wields; the first defeat per district drops that exact Vigor. Its drop auto-equips if a slot is empty; with both slots full, Interact swaps it with the currently selected Vigor, so it can be used straight away. After a SAFE rest, the miniboss relocates to a different random valid room in the same district; subsequent defeats in that district drop run currency and Salts instead of another Vigor. The one-time reward flag persists through SAFE rest and Continue.
- Vigor: obtained only from miniboss drops; carry/equip at most two Vigors, just like firearms. A new Vigor auto-collects when a slot is empty. If both slots are full, tap the existing VIGOR button to cycle, or hold it for about 0.48 seconds to collect the new Vigor and replace the currently selected slot. No separate Pickup button is used. It then enters the campaign collection and can be cast straight away. Only equipped Vigors can be cast with VOLT / Q using Salts. Manual loadout changes are available only at the Hub Armory. Vigor augments are purchased at the Skill Sanctum with Boss Skill Points. Base Possession only stuns a regular hostile; its Human Possession augment unlocks temporary mind control.
- SAFEZONE: banked currency upgrades only HP (+20), Salt capacity (+20) and Shield. A new campaign starts with no Shield (0 capacity); the first SAFEZONE Shield purchase unlocks a 20-point regenerating pool, with +20 capacity per later rank. Shield begins regenerating after three seconds without taking another hit; merchants cannot sell Shield upgrades.
- Sanctum Hub: the Armory is loadout-only. The Skill Sanctum sells Boss Skill Point masteries and Vigor augments, plus banked-currency upgrades for every firearm collected during the campaign. Each weapon has a distinct upgrade profile for magazine, damage, fire rate and reload speed.

## Authoring tools
The production pipeline includes Pixelorama (pixel-art sprites and animation), LDtk (district topology and encounter sockets), Blender (3D modular environment), LMMS (original music) and Audacity (SFX editing and mastering). Reproducible starter generators and the LDtk-to-Godot layout bridge live under `tools/`; the authoring-assets workflow builds test outputs as a CI artifact.

## Audio
All music and SFX playback is intentionally disabled at the user's request. Do not create, add, regenerate, remix, rebalance or re-enable audio until the user reviews and approves a proposed audio direction. Existing source assets may remain in the repository but are not active in gameplay.

## Development principles
- Offline-first and local saves only.
- Original characters, environments, weapons and sound design.
- Broad atmospheric inspiration only; no copied characters, locations, logos or game assets.
- Free tools and no mandatory network services.


### v0.9.4 foundation and persistence hardening
- Centralized campaign stage names, room IDs, graph edges, merchant/miniboss sockets, room positions, tints and corridor definitions in one stage data catalog.
- Routed active roguelite checkpoint persistence through a dedicated save store with temporary writes, last-known-good backup rotation and corrupt-primary recovery.
- Hardened Continue validation for stage bounds, SAFE/Sanctum save-point rules, collection IDs, two-slot equipment and per-item upgrade ownership.
- Corrected Sanctum continuation so it remains a valid save point even if the player never rested at the earlier SAFE checkpoint.
- Kept locked firearm/Vigor touch controls hidden until unlocked and expanded the smoke suite to 353 passing checks.

### v0.9.0 encounter spawning
- Fixed the v0.8.9 enemy-script parse error that prevented the 3D enemy script from loading.
- Combat-room enemies now stage around room-specific environmental cover and emerge through a short reveal animation before activating combat AI.
- Added smoke coverage for encounter population and environmental spawn state.

### v0.9.1 responsive mobile HUD
- Reduced joystick and combat-button footprint for landscape phone screens; anchored controls to screen edges rather than placing them across the combat area.
- Condensed HUD typography and spacing, with a compact contextual notice area.
- Reduced floating damage-number typography and outline weight.
- Added automated regression checks for mobile control and damage-label sizing.

### Combat mobility update
- Added a directional dodge to the Cloudreach combat loop. Desktop uses Shift; Android uses a dedicated compact DODGE touch target alongside MELEE.
- Dodge follows the current movement direction, or the Pathfinder's facing direction when no direction is held. It uses CharacterBody3D collision movement, a short invulnerability window and a cooldown rather than teleporting through level geometry.
- Automated smoke coverage checks action registration, touch-button presence, dash state, cooldown gating and damage immunity.

### v0.9.2 Cloudreach combat mobility
- Added a directional dodge action with collision-respecting CharacterBody3D movement, brief invulnerability and a cooldown.
- Added a compact DODGE touch button for Android and Shift for desktop; dodge direction follows the movement stick or current facing when stationary.
- Added automated coverage for touch availability, cooldown gating, invulnerability and camera-relative direction.

### Cloudreach movement refinement
- Added pressure-sensitive analog movement: light joystick deflection walks at a proportional pace, while near-full deflection blends into sprint without a separate button.
- Desktop directional movement begins at walk speed and automatically sprints after 1.2 seconds of continuous movement; releasing movement resets the timer.
- Acceleration/deceleration are smoothed and the HUD indicates WALK or RUN. This is a minor movement refinement and remains within v0.9.2.

### Cloudreach combat readability
- Regular melee enemies and the Rift Warden now use a visible ground danger ring during a short pre-strike windup; damage is applied only when the windup completes and the player remains in reach.
- Ranged enemies show an amber firing lane during their windup and release their projectile only after the warning period. The cue tracks the target and is cancelled when the player leaves the enemy's preferred firing band.
- Telegraphs use unshaded, high-contrast amber materials for visibility against Cloudreach's bright architecture. Added regression tests for windup timing, delayed damage, and delayed projectile release.

### Melee threat direction indicators
- Replaced ground-based melee attack circles with Spider-Sense-style directional arrows attached above the player. Each active melee windup points from the player toward its attacker, including multiple simultaneous threats; indicators pulse and clear immediately when the attack is cancelled or resolved.
- Ranged enemies retain their amber ground firing lane, since it communicates projectile direction more precisely.
- Regression tests cover player attachment, attacker direction, removal of the old melee ground marker, and indicator cleanup after the strike. This is a combat-telegraph usability refinement within v0.9.3; no version bump.

### Cloudreach becomes the sole gameplay mode
- Retired the legacy 2D camp/extraction startup path. The launcher no longer constructs its player, world, HUD or old expedition controls.
- Replaced the duplicate BEGIN JOURNEY / CLOUDREACH RUN choices with one **ENTER CLOUDREACH** action that opens the 3D roguelite scene directly.
