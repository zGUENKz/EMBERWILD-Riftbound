# EMBERWILD: Riftbound — Revised Game Design & Production Brief

**Status:** Active pre-1.0 direction, approved 2026-12-23.

## Creative identity

An original pixel-art action roguelite in a real 3D orthographic 3/4 world. The visual identity combines the full BioShock trilogy's broad contrasts—Rapture's underwater Art Deco decay, BioShock 2's industrial scale and machinery, and Infinite's floating-city grandeur—with an original setting, characters, districts, props, factions and story. Beautiful at first glance; unsettling on closer inspection. No copied game assets, logos, characters, locations or signature designs.

Other Godot games are approved as references for production methods and game feel. Halls of Torment is a reference for readable combat, build variety and performance discipline; Hades for isometric readability, room composition and polished HUD; Dead Cells for stage progression, checkpoints, weapon/skill pickups, shops and roguelite run structure. These are references, not visual or content templates.

## Core game structure

The primary campaign is a sequence of authored, semi-open stages with branching routes and roguelite variation. Each stage is a continuous explorable district: broad plazas, streets, galleries, bridges, side paths and landmarks blend into one navigable space. Use soft encounter regions and patrols rather than sealed rooms, teleport gates or mandatory room-clear locks. The player may reposition, retreat, explore side paths or bypass a fight when the terrain allows it.

**Run loop:** Stage entrance → freely traverse a continuous district → choose routes and discover side areas → fight roaming enemies / elites or move past them → smash urns, crates and supply containers for possible HP, currency and loot → collect randomly placed weapons and powers → discover a randomly placed merchant → reach a checkpoint → bank/save progression and spend permanent upgrade resources → continue to the next district → face its guardian / final boss.

### Stage and checkpoint rules

- Each stage is handcrafted from modular open districts and traversal links; landmarks, side paths, encounter composition, destructible placement, rewards, events and merchant location vary between runs. Combat regions are soft zones, not locked arenas.
- A checkpoint follows the bonfire/rest logic of Souls-like games: the player must explicitly interact to rest. Resting banks run currency, saves the checkpoint, restores HP, respawns all ordinary enemies, restores every destroyed urn/crate and clears temporary ground drops. Revisiting a region after resting repopulates its ordinary encounter.
- Resting does **not** respawn a defeated stage boss. Boss defeat is a persistent world-state flag, saved locally and preserved through checkpoint rests and app restarts.
- Death returns to the last checkpoint that was explicitly activated. Before the first checkpoint, death returns to the stage entrance. Merely entering or walking near a checkpoint never activates it.
- In-stage checkpoints offer baseline character stats only: Vitality (maximum HP), Edge (melee/weapon damage) and Ward (incoming damage reduction). They do not offer active-skill mastery.
- After defeating the stage boss, a connected **Rift Sanctum** opens beyond the boss arena. This is a separate post-boss safe room for permanent special-ability upgrades (Voltage and Rift Mastery). It is not available during ordinary exploration and cannot be used to bypass the boss.
- Save schema is v2. Pre-v2 development saves are intentionally reset during this pre-1.0 iteration so stale checkpoint flags cannot spawn a new run at a checkpoint the player has not activated in the current save schema.
- Do not autosave every room. Save on explicit checkpoint rest, boss defeat and other deliberate safe-state transitions.

### Economy and merchants

Use two clearly differentiated currencies:
1. **Run currency**: dropped by enemies, elites, destructibles and stage rewards. Spent at merchants during the current run on healing, weapons, powers, temporary upgrades and consumables. It resets according to run/death rules.
2. **Banked upgrade currency**: secured at checkpoints or awarded for milestone objectives. Spent at checkpoint services on permanent skill, weapon and character progression.

Merchant/shop rooms spawn at randomized eligible sockets, never blocking critical path progression. Each stage should have multiple possible shop sockets and a guaranteed placement rule or fallback so a run cannot become shopless due to random selection. Shop stock is weighted by stage, player build and rarity; rerolls have an explicit escalating or fixed cost. The player sees a clear map marker after discovering a shop, not through walls before discovery.

### Combat and builds

- Preserve direct player control and active melee / ranged / elemental abilities. Do not turn the game into an auto-attacking survivor-like.
- New runs begin with melee only (bare hands / starter melee). Firearms and active powers are unlocked by finding pickups in the world or buying them from merchants; do not expose locked abilities in the starting HUD.
- Enemies and destructible containers (urns, crates, supply boxes) can drop run currency, healing/HP fragments, weapons, powers, relics or mutation choices. Loot should be visible on the ground and easy to identify at the current camera scale.
- Weapons have distinct reach, cadence, hit shape, recovery and upgrade paths.
- Powers (including Fire and Volt) are active abilities with cooldown/resource costs and clear telegraphs.
- Temporary run upgrades create meaningful synergies and trade-offs; checkpoint upgrades provide long-term progression.
- Elite and guardian encounters test positioning, timing and build choices. The guardian must have a distinctive silhouette, layered armor/weapon/core details, readable telegraphs and scale; never represent a boss as a single oversized primitive.

## Camera, art and stage environments

- Keep the real 3D orthographic 3/4 camera (Hades-like readability), with camera-relative controls and stable world-space geometry.
- Render the game in a cohesive pixel-art language: readable pixel clusters, controlled palette, deliberate outline/value hierarchy, animated sprites, tileable surfaces and pixel-consistent VFX. Avoid mixing smooth placeholder primitives with finished pixel-art assets in the same presentation.
- 3D geometry may be used for world depth, collision, lighting and camera composition; character/environment presentation should use a consistent pixel-art pipeline (including Blender render-to-sprite where it improves consistency).
- Stage themes:
  - **Cloudreach:** radiant floating civic district, ivory stone, brass, sky bridges, banners and airship infrastructure.
  - **Gilded Ward:** lavish Art Deco civic/wealth district, stained glass, marble, gold trim, propaganda and monumental interiors.
  - **The Undertow:** submerged industrial district, pressure doors, pipes, rust, deep teal, flooded machinery and heavy silhouettes.
  - **The Rift Scar:** fractured architecture, impossible geometry, violet rifts, floating debris and unstable light.
- Every stage needs a distinctive landmark silhouette, enemy faction language, environmental hazards, street/plaza dressing and palette variation while remaining part of one world.

## UX / UI / HUD redesign

Replace the current prototype labels and generic rectangular buttons with a unified diegetic-but-readable interface:
- Title screen: strong original logo lockup, animated pixel-art scene vignette, clear Continue / New Run / Settings / Credits hierarchy.
- In-run HUD: health, current weapon, active powers/cooldowns, run currency, banked currency (only where relevant), stage name/progress and checkpoint indicator.
- Shop: item cards with icon, rarity, concise effect, cost and affordability state; clear buy/sell/reroll feedback. The merchant menu opens only when the player is in range and explicitly presses Interact (E / mobile Interact button); proximity alone never opens a menu.
- Checkpoint: a sanctuary/service point with explicit Interact activation. Interact banks run currency and saves the checkpoint, then opens the upgrade service; proximity alone never banks currency or opens the upgrade menu. Use the same interaction contract for future NPCs, chests, doors and terminals.
- Contextual interaction: one reusable prompt/button appears only when a valid target is in range; opening one interaction closes any previous panel, leaving range closes the panel, and Close returns control to movement/combat.
- Mutation/pickup choices: pause combat, show a small number of legible options, communicate synergies and trade-offs.
- Mobile-first touch targets, safe areas, left movement zone and right combat/ability cluster; simultaneous move + attack must work.
- Use a restrained pixel-art frame language based on brass, enamel, dark teal and ivory, not generic flat sci-fi UI. Preserve text contrast and minimum touch size.

## Audio policy — paused by user

All music and SFX playback is disabled for now. Do not add, regenerate, remix, normalize, rebalance or re-enable audio as part of current builds. Existing source/runtime files may remain in the repository but are not part of active gameplay presentation. Revisit audio only after the user reviews a proposed direction and approves a test set. When resumed, all cues must be loudness-matched, non-fatiguing, checked on phone speaker and headphones, and independently adjustable.

## Technical and production priorities

1. Replace prototype campaign flow with a stage/room/checkpoint data model; keep save schema pre-1.0 freely resettable.
2. Build one polished vertical-slice stage before scaling content: entrance, 4–6 connected rooms, at least one branch, one elite, randomized merchant socket, checkpoint, boss/exit.
3. Create deterministic seeded stage generation so bugs and balance issues can be reproduced.
4. Separate permanent checkpoint progression from temporary run state in typed data/resources.
5. Build pixel-art UI kit, player/enemy sprite standards, tile/prop palette and VFX language before expanding districts.
6. Add automated tests for stage graph connectivity, shop placement, checkpoint save/load, currency transactions, item pool validity and run reset rules.
7. Profile enemy/projectile/VFX stress on target Android hardware before optimizing; use pooling only where profiling demonstrates a benefit.
8. Keep offline-only: no accounts, backend, telemetry, ads, paid APIs or runtime internet permission.

## Explicit non-goals

- No mandatory room-by-room arena clearing or teleporting between rooms; the intended structure is semi-open continuous stage traversal.
- No side-scroller camera.
- No automatic survivor-like combat.
- No audio playback until user approval.
- No shipping copied assets or proprietary content from BioShock, Dead Cells, Hades or other games.
