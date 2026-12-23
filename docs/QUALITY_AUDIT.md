# EMBERWILD: Riftbound — Code & Game Readiness Audit

**Audit target:** v0.9.3, Godot 4.8 Stable, Android GL Compatibility.
**Audit refresh:** 2026-12-23.
**Scope:** active 3D Cloudreach entry path, campaign state model, room graph/layout data, equipment collection, combat scripts, save/checkpoint logic, automated tests, Android export pipeline and project documentation.

## Current audit outcome

The active game is an Android-first, offline 3D orthographic action roguelite prototype. The legacy 2D campaign remains in the repository for historical/reference purposes but is no longer the application startup path. The user has installed and tested APK v0.9.3 on an Android device and reported no gameplay issues.

### Verified baseline

- Godot 4.8 import and GDScript parsing passed.
- Latest completed validation before this audit: 321 PASS, 0 FAIL, 0 script/parse errors.
- APK v0.9.3 exported and signature-verified (APK Signature Scheme v2 and v3).
- User-reported physical Android smoke test: no issues found.
- Music and SFX playback remain disabled by explicit user direction. Do not add, regenerate, remix or enable audio without a separate review and approval.

### Recent implementation verified

- Cloudreach is the sole active gameplay mode.
- Stage graph, merchant socket selection, miniboss relocation, checkpoint banking and full-campaign death reset are covered by automated tests.
- Campaign Collection is distinct from two equipped firearm slots and two equipped Vigor slots.
- Empty equipment slots auto-collect a new firearm/Vigor. When both slots are occupied, the existing GUN/VIGOR button is dual-purpose: short press cycles; hold for about 0.48 seconds collects and replaces the selected slot. No separate equipment Pickup or Swap button is used.
- Replaced equipment remains in the campaign Collection.
- Interact remains contextual for merchants, SAFE checkpoints, armory/Hub services and portals. Narrative/lore/mission pickup interactions are deferred.
- Save points are explicit SAFE checkpoint and post-boss Rift Sanctum only. Death resets the entire campaign.

### Structural findings and cleanup actions

- Room identifiers, room graph, stage names, shop/miniboss sockets, room centers, room tints and physical corridor links were duplicated across the run model and stage scene. These are consolidated into scripts/roguelite_stage_data.gd, with automated consistency checks.
- scripts/roguelite_stage_3d.gd remains a large orchestration script. Avoid a risky wholesale rewrite; extract cohesive systems incrementally behind tests.
- scripts/save_system.gd belongs to the retired legacy 2D save path; the active roguelite currently stores its checkpoint profile directly in roguelite_stage_3d.gd. Do not assume the legacy save helper protects the active profile. A dedicated active save-store with atomic writes, backup recovery and corruption tests is the next persistence hardening task.
- README.md and the design brief previously described the obsolete Interact-to-swap equipment behavior; those descriptions are corrected to the current shared GUN/VIGOR hold behavior.
- Keep aspirational design requirements clearly separate from implemented functionality. The current room blockout is not yet a finished handcrafted semi-open district.

## Remaining engineering risks / next gates

1. **Active save reliability:** profile writes currently occur in the stage controller. Move I/O to a dedicated active roguelite save-store; use temp-write/flush/atomic replacement, retain a backup, validate the schema and recover from a corrupt primary when a valid backup exists.
2. **Save invariants:** validate allowed save points, stage/room consistency, seed, collection identifiers, equipped-slot membership/limits, upgrade caps, currency bounds, ammo types and current equipment before applying a profile.
3. **Lifecycle coverage:** test save/continue across app close, background/resume and interrupted writes; preserve the rule that only SAFE and post-boss Sanctum are valid save points.
4. **Stage architecture:** replace the current prototype's fixed room blockout with authored district data and portal-loaded zones only after the shared topology and transition contracts are stable.
5. **Combat architecture:** gradually separate combat state, damage resolution, enemy behavior and presentation where boundaries are clear; avoid extracting code solely to reduce line count.
6. **Mobile QA:** the user has tested v0.9.3 without issues. Re-test device input, sustained performance and lifecycle after significant changes to touch, rendering, scene transitions or persistence.

## Audit policy

- Every change must preserve the user's current gameplay rules and offline-first requirement.
- Run Godot 4.8 import/parse and the complete smoke suite after structural changes.
- Inspect CI logs for actual PASS/FAIL and parse/runtime errors; do not rely on workflow status alone.
- For Android changes, export APK, verify archive and v2/v3 signature, then provide the artifact for physical-device testing.
- Do not call an APK physically tested unless the user reports testing it.