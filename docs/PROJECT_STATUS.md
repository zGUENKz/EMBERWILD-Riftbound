# EMBERWILD: Riftbound — Project Status & Code Ownership

**Current source baseline:** v0.11.0  
**Engine:** Godot 4.8 Stable · GL Compatibility · Android landscape  
**Active entry path:** main menu → Cloudreach 3D roguelite  
**Save schema:** v9  
**Runtime model:** offline-first, local save only

## Current playable scope

- Cloudreach is the active playable district prototype.
- The stage currently has eight traversal/encounter regions plus the post-boss Rift Sanctum.
- The player uses a real 3D orthographic 3/4 camera.
- Combat includes melee, firearm projectiles, six Vigors, dodge, enemy telegraphs, minibosses and the first guardian loop.
- SAFE checkpoint and post-boss Rift Sanctum are the only valid save points.
- Death resets the complete campaign.
- The user has tested APK v0.9.3 on Android and reported no issues. The v0.9.4 source refactor adds shared stage data, active save recovery and stricter checkpoint validation; it still requires its own APK/device pass before being treated as physically verified.

## Code ownership map

| File | Responsibility |
| --- | --- |
| scripts/roguelite_stage_data.gd | Single source of truth for stage names, room IDs, room graph, shop/miniboss sockets, room positions, room tints and physical corridor links |
| scripts/roguelite_run.gd | Campaign/run state, room traversal, currency, collection/loadout rules, upgrades, boss progression, checkpoint eligibility and save snapshot model |
| scripts/roguelite_stage_3d.gd | Active 3D scene orchestration: world construction, player/combat integration, HUD, interactions, equipment pickups and checkpoint lifecycle |
| scripts/roguelite_save_store.gd | Active roguelite profile file I/O, schema validation, temporary write, backup rotation and corrupt-primary recovery |
| scripts/infinite_arsenal.gd | Authoritative firearm, ammo and Vigor definitions, costs and combat data |
| scripts/roguelite_item_pickup_3d.gd | Common drop magnet eligibility and pickup behavior |
| scripts/roguelite_pickup_3d.gd | Ground firearm/Vigor pickup actor |
| scripts/visual_slice_3d.gd | Shared 3D player, camera, combat touch controls, pause overlay and foundational combat behavior |
| scripts/pause_input.gd | Always-processing pause input bridge for Escape, Android Back and app-background pause notifications |
| scripts/enemy_3d.gd | 3D enemy behavior, attacks, telegraphs and miniboss behavior |
| scripts/projectile_3d.gd | 3D projectile movement and collision/damage delivery |
| scripts/audio_manager.gd | Audio routing shell; all playback is deliberately disabled pending user approval |
| tests/smoke_test.gd | Headless Godot parse, model, gameplay and regression smoke suite |

## Data boundaries

- Stage topology and visual blockout data must be authored in roguelite_stage_data.gd, not duplicated in the run model or scene controller.
- Weapon/Vigor definitions belong in infinite_arsenal.gd, not in HUD or scene-specific code.
- Campaign state, banked currency, firearm ranks, one-time Special Skills and Vigor augments belong in roguelite_run.gd. The scene controller may mirror runtime-facing values but must not become a second authority for progression rules.
- Profile serialization and filesystem operations belong in roguelite_save_store.gd. The run model defines the allowed snapshot; the store handles safe persistence and schema gating.
- UI labels and interaction prompts are presentation only. They must not independently mutate campaign rules.
- The legacy 2D scripts and scripts/save_system.gd are retained for reference/compatibility but are not the active campaign state or save path.

## Equipment pickup contract

- Empty equipped slot: auto-collect and equip.
- Full two-slot loadout: short press GUN/VIGOR cycles the selected item; hold the same button for about 0.48 seconds to collect the nearby new item and replace the selected slot.
- No separate equipment Pickup or Swap button.
- Replaced items remain in the full campaign Collection.
- Interact is reserved for contextual world actions; narrative/lore/mission pickups are deferred.

## Menu and pause contract
- Title screen exposes NEW GAME, validated CONTINUE, SETTINGS, CONTROLS and EXIT GAME.
- In-run Pause exposes RESUME, SETTINGS, CONTROLS, RETURN TO TITLE and EXIT GAME.
- Escape and Android Back open the Pause Menu; Android application-background notifications pause the live run and leave it paused until Resume.
- The pause overlay and input bridge use PROCESS_MODE_ALWAYS; gameplay remains pausable so enemies, projectiles, timers, cooldowns and player motion freeze together.
- Return to Title and Exit Game require confirmation and warn that progress after the last SAFE / Sanctum save can be lost. They do not create an unsafe mid-run save.
- Audio remains disabled; Settings reports this rather than exposing non-functional audio toggles. Display settings are not yet implemented.

## Verified checks and known limits

- Last successful Godot 4.8 validation for the structural/save-store pass: see GitHub Actions; smoke suite checks the shared room catalog and corridor edges, plus save-store versioning and corrupt-primary recovery.
- The current room layout remains a prototype blockout, not the final authored semi-open district.
- The active stage controller is still large. Extract systems incrementally, only where ownership boundaries are stable and regression tests exist.
- Semantic save validation (all fields and cross-field invariants), app lifecycle interruption, soak/performance testing and fresh-APK device QA remain follow-up gates.
- Audio is intentionally disabled; do not modify or re-enable it without a separate user review.
- Do not add narrative/mission pickup systems until the gameplay foundation is stable.

## Progression model update — v0.11.0

- HP, Salt capacity and Shield are the only conventional player-stat upgrades; they use banked currency at SAFE checkpoint.
- Firearms retain conventional, weapon-specific upgrade ranks purchased with banked currency at the Skill Sanctum; the Armory is loadout-only.
- Vigors have no ranks. Each collected Vigor has one unique optional augment purchased once with a Boss Skill Point.
- Special Skills are one-time campaign purchases: Weapon Specialist (per named firearm), Burning Halo, Electric Touch, Reaper's Due, Ammo Scavenger and Salt Harvest.
- Base Possession only stuns (or can disarm) a regular hostile; the one-time Human Possession augment unlocks temporary hostile mind control. Devil's Kiss remains fire/damage.
- Save schema v9 stores unlocked Special Skills and Vigor augments. Earlier pre-1.0 saves are intentionally rejected.

## Progression model update — v0.11.0

- Only HP, Salt capacity and Shield use conventional player-stat upgrades purchased with banked currency at SAFE checkpoint.
- Firearms retain three weapon-specific upgrade ranks purchased with banked currency in the Sanctum armory.
- Vigors have no ranks. Each collected Vigor can unlock one distinct augment once using a Boss Skill Point.
- Special Skills are one-time campaign purchases: Weapon Specialist (per named firearm), Burning Halo, Electric Touch, Reaper's Due, Ammo Scavenger and Salt Harvest.
- Base Possession only stuns (or can disarm) a regular hostile; its one-time Human Possession augment unlocks temporary hostile mind control. Devil's Kiss remains fire/damage.
- Save schema v9 stores unlocked Special Skills and Vigor augments; older pre-1.0 profiles are rejected.

## Next engineering sequence

1. Complete lifecycle-safe checkpoint behavior: process interruption and interrupted-write recovery on Android; app background pause/resume now has a dedicated input/UI path.
2. Formalize stage/zone transition contracts and progression data.
3. Replace the prototype room blockout with authored Cloudreach district topology and portal-loaded interiors.
4. Continue combat-system separation and balance only behind automated regression coverage.
5. Expand mobile performance and lifecycle QA after substantial changes.
