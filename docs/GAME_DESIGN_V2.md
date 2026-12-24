# EMBERWILD: Riftbound — Revised Game Design & Production Brief

**Status:** Active pre-1.0 direction, approved 2026-12-23.

## Creative identity

An original pixel-art action roguelite in a real 3D orthographic 3/4 world. The visual identity combines the full BioShock trilogy's broad contrasts—Rapture's underwater Art Deco decay, BioShock 2's industrial scale and machinery, and Infinite's floating-city grandeur—with an original setting, characters, districts, props, factions and story. Beautiful at first glance; unsettling on closer inspection. No copied game assets, logos, characters, locations or signature designs.

Other Godot games are approved as references for production methods and game feel. Halls of Torment is a reference for readable combat, build variety and performance discipline; Hades for isometric readability, room composition and polished HUD; Dead Cells for stage progression, checkpoints, weapon/skill pickups, shops and roguelite run structure. These are references, not visual or content templates.

## Core game structure

The primary campaign is a sequence of authored districts with a semi-open overworld and diegetic portal doors into dedicated interior/encounter zones. Each district has connected streets, plazas, bridges and side paths to explore freely. When the player chooses a marked doorway, the game transitions to a separate scene/zone with its own layout, lighting, NPCs, enemies, merchant, event or reward. A portal at the district's end loads the next district scene. Do not represent every interior as an adjacent arena on one giant map; zones are independently authored and loaded. Encounters inside a zone may have local combat boundaries, but traversal between the overworld and zones is explicit and player-controlled.

**Run loop:** Stage entrance → freely traverse a continuous district → choose routes and discover side areas → fight roaming enemies / elites or move past them → smash urns, crates and supply containers for possible HP, currency and loot → collect randomly placed weapons and powers → discover a randomly placed merchant → reach a checkpoint → bank/save progression and spend permanent upgrade resources → continue to the next district → face its guardian / final boss.

### Stage and checkpoint rules

- Each stage is handcrafted from modular open districts and traversal links; landmarks, side paths, encounter composition, destructible placement, rewards, events and merchant location vary between runs. Combat regions are soft zones, not locked arenas.
- A checkpoint follows the bonfire/rest logic of Souls-like games: the player must explicitly interact to rest. Resting banks run currency, saves the checkpoint, restores HP, respawns all ordinary enemies, rerolls destructible positions/types/drop assignments, relocates the travelling merchant to another valid socket, and clears temporary ground drops. The new world seed is saved so quitting and continuing preserves that rerolled layout. Revisiting a region after resting repopulates its ordinary encounter.
- Resting does **not** respawn a defeated stage boss. Boss defeat is a world-state flag preserved through SAFE rests and Continue snapshots, but it is erased by death. The district miniboss is a roaming encounter: after each SAFE rest it relocates to a different randomly selected valid room in the same district, never returning to its immediately previous spawn room. The post-boss Sanctum Hub also rests the world before saving.
- **Death is a full campaign reset.** It deletes the continue snapshot and wipes the current run, run currency, banked currency, all permanent upgrades, boss flags, special mastery and stage progress. Death always restarts at Cloudreach / Stage 1 entrance—even if the player had rested at a checkpoint, defeated a boss, saved in the Sanctum or reached a later district.
- **Quitting is not death.** Continue resumes from the most recent deliberate save point with the saved stage, zone, stats, upgrades, banked currency and world seed/randomization. If no valid save point has been reached, Continue starts a fresh campaign.
- The only save points are (1) an explicitly activated in-stage SAFE checkpoint and (2) the dedicated post-boss Rift Sanctum after entering/interacting with it. Killing a boss alone does not save; the player must reach the Sanctum. Ordinary rooms, shops, doors and stage transitions never autosave.
- In-stage SAFEZONE offers exactly three permanent stats: HP capacity (+20 max HP), Salt capacity (+20 max Salts) and regenerating Shield capacity (+20 per rank). A new campaign starts with zero Shield capacity and zero Shield pool; the player has no Shield until purchasing the first Shield rank at SAFEZONE. The first purchase grants 20 Shield capacity, followed by +20 per rank. Shield absorbs incoming damage as a pool; after any hit, it waits three seconds without another hit before regenerating at 20 Shield per second. Shield has five capacity ranks and costs 200, 400, 800, 1,600 and 3,200 banked currency. Merchants never sell Shield or Shield upgrades; only SAFEZONE can unlock and upgrade Shield. HP and Salt each have ten ranks, starting at 100 banked currency and scaling by ×1.6 per rank (100, 160, 256, 410, 656...).
- The Sanctum Hub separates the Armory (loadout management only) from the Skill Sanctum (all firearm upgrades, Vigor augments and one-time Special Skills). Upgrade access is based on the full collection, not only the currently equipped loadout. Firearm ranks use banked currency; Vigor augments and Special Skills use Boss Skill Points. Each boss yields one non-duplicable Sigil; each mastery rank costs one Sigil and has a maximum rank of three. SAFEZONE stats cannot be purchased in the Hub.
- After defeating the first stage boss, a visible Portal awakens in the boss arena and leads to **Rift Sanctum**, which is also the game's one central Hub. Do not create a second Hub scene or a walkable Sanctum room in the overworld. The Hub is unavailable at campaign start and cannot be used to bypass the boss. It provides the post-boss safe point, rest, save/continue, banked-currency services and one-time skill/ability purchases.
- Save schema is v9. Only SAFE and post-boss Sanctum snapshots are valid Continue points. The save stores the full campaign collection, two equipped firearm slots, two equipped Vigor slots, per-firearm upgrade ranks, one-time Special Skills and unlocked Vigor abilities, and the miniboss spawn room. Older pre-1.0 development saves are intentionally reset.
- Do not autosave every room. Save only after explicit SAFE activation or explicit entry/interaction in the post-boss Sanctum. Preserve the saved world seed so a Continue restores the same shop and loot arrangement.

### Economy and merchants

Use two clearly differentiated currencies:
1. **Run currency**: dropped by enemies, elites, destructibles and stage rewards. Spent at merchants during the current run on ammunition, Salt vials, healing tonics and consumables. It resets according to run/death rules.
2. **Banked upgrade currency**: secured at checkpoints and boss rewards. It buys HP, Salt capacity and Shield at SAFEZONE, and firearm upgrades at the post-boss Hub armory.
3. **Boss Skill Points / Sigils**: each boss awards exactly one point, protected against duplicate reward processing. Sigils are the only currency accepted by the Sanctum for special skill mastery; they are not interchangeable with banked currency.

Merchant/shop rooms spawn at randomized eligible sockets, never blocking critical path progression. Each stage should have multiple possible shop sockets and a guaranteed placement rule or fallback so a run cannot become shopless due to random selection. Shop stock is weighted by stage, player build and rarity; rerolls have an explicit escalating or fixed cost. The player sees a clear map marker after discovering a shop, not through walls before discovery.

### Combat and builds

- Preserve direct player control and active melee / ranged / elemental abilities. Do not turn the game into an auto-attacking survivor-like.
- The Pathfinder has a directional dodge with a short burst of movement, brief invulnerability and a cooldown. Direction follows current movement input, falling back to facing direction when stationary. Dodge must respect world collision and remain a deliberate spacing/telegraph response, not an unlimited traversal ability.
- Common combat drops (run currency, health fragments, ammunition, Salts and Boss Sigils) use a short-range, accelerating pickup magnet to reduce missed loot on touch controls. The magnet must never move firearm or Vigor drops: those remain stationary so equipment collection and the two-slot equipment-button hold-to-replace behavior stays deliberate. Keep the attraction radius small enough that rewards are not pulled through an entire room.
- Every successful enemy hit adds a short-lived floating damage value above the target. Use camera-facing, depth-independent labels with dark outlines and restrained tier colors (ivory/gold for patrols, violet for minibosses, warm amber for bosses); keep the animation short and non-blocking so mobile readability improves without flooding the screen. Preserve the existing enemy hit-flash behavior.
- New runs begin with melee only (bare hands / starter melee). Firearms are unlocked only through ranged-enemy drops; Vigors are unlocked only by defeating minibosses. Do not expose locked abilities in the starting HUD.
- Enemies and destructible containers (urns, crates, supply boxes) can drop run currency, healing/HP fragments, typed ammunition and Salts. Containers never drop firearms or Vigors. Firearms drop only from ranged enemies; a previously uncollected firearm can always be picked up, even when both equipped slots are full. A new firearm auto-equips when a slot is empty. If both slots are full, the existing GUN button is dual-purpose: a short press cycles the equipped firearm; holding it for about 0.48 seconds collects the new firearm and replaces the currently selected slot. There is no separate Pickup or Swap button. The replaced firearm remains in the campaign collection and can be re-equipped at SAFEZONE or the Hub. Duplicate firearm drops yield ammunition for that weapon. The player equips a maximum of two firearms at a time.
- Weapons have distinct reach, cadence, hit shape, recovery and upgrade paths. Every firearm has a finite magazine and a limited reserve. Reloading transfers ammunition from reserve into the magazine; firing with an empty magazine triggers a reload attempt, and a weapon with no reserve cannot fire.
- Ammunition is split into families (pistol, light, shells, rifle, heavy and explosive), with intentionally limited reserves: 40 pistol, 120 light, 30 shells, 48 rifle, 24 heavy and 8 explosive rounds. Each weapon has its own magazine size, starting reserve, reload duration and ammo pickup amount. The HUD displays magazine and reserve counts. Merchants sell ammunition for the currently equipped firearm and Salt vials; ammunition prices rise with scarcity (pistol 6, light/shells 7, rifle 8, heavy 10, explosive 14 run currency per pack). A second, larger ammo bundle costs 1.7× the single pack. Salt vials add 30 Salts for 8 run currency. Reloading takes real time and is affected by firearm upgrades.
- Ranged enemies keep distance and fire projectiles. When killed, they drop their own firearm if the player has not collected it before, regardless of whether both equipped slots are full; otherwise they drop ammunition matching the firearm they were using. Their weapon assignment determines the ammo family and amount.
- Every district includes one roaming miniboss that can spawn in a selected valid encounter room. Minibosses are tougher than patrol enemies and attack using the Vigor they wield. The first miniboss defeat in each district per campaign stage drops the exact Vigor it used. A new Vigor auto-equips when a slot is empty. If both slots are full, the existing VIGOR button is dual-purpose: a short press cycles the equipped power; holding it for about 0.48 seconds collects the new Vigor and replaces the currently selected slot. There is no separate Pickup or Swap button. The player can cast it immediately without visiting SAFEZONE/Hub. After SAFE rest, the miniboss moves to a different random valid room in the same district. Its Vigor reward is one-time for that district in the current campaign stage; after the reward has been claimed, every respawned miniboss drops run currency and a Salt pickup instead of another Vigor. This claim flag survives SAFE rest and Continue, and resets only when starting a new campaign or entering a new district. Ordinary enemies, crates and urns never drop Vigors.
- Each district boss awards one Boss Skill Point. Spend these points in the Sanctum on one-time Special Skills or a unique augment for an owned Vigor. Purchases are permanent for the campaign, cannot be repeated, and have no ranks. Special Skills include Weapon Specialist (15% bonus damage for one selected, named firearm), Burning Halo (Sky-Hook melee ignites), Electric Touch (Sky-Hook melee stuns), Reaper's Due (+25% run currency from kills), Ammo Scavenger (20% chance to recover one reserve round on a kill) and Salt Harvest (20% chance to recover Salts on a kill). No Boss Skill Points are spent on conventional stat ranks.
- Vigors are active abilities with their own signature effects, cooldowns and Salts costs. The player equips at most two at a time; only equipped Vigors can be cast in combat. Newly collected Vigors join the campaign collection and can be rearranged only at the Armory. Vigors have no rank or conventional stat-upgrade track. Each owned Vigor may unlock one distinct Special Ability exactly once using one Boss Skill Point: Possession — Human Possession (unlocks temporary hostile mind control; base Possession only stuns or disarms); Devil's Kiss — Afterburn (stronger, wider fire effect); Murder of Crows — Crow Snare (extended crowd control); Bucking Bronco — Chain Lift; Shock Jockey — Chain Lightning; Undertow — Undertow Slam. Devil's Kiss remains a fire/damage Vigor.
- Firearm upgrades are purchased only at the central Hub Skill Sanctum using banked currency, not from travelling merchants or the Armory. Every firearm ever collected in the current campaign can be upgraded, even when it is not equipped. Each firearm has three ranks; rank costs are 120, 198 and 327 banked currency. Banked currency comes from ordinary patrols (6 each), elite patrols (8), minibosses (12), currency containers (10) and a boss reward (20), before any SAFEZONE purchases. Each rank applies one bundled, weapon-specific profile to damage, magazine capacity, fire rate and reload time. The pistol is balanced; Machine Gun / Repeater prioritize magazine and cadence; shotguns prioritize shell capacity and damage; Hand Cannon / Heater prioritize damage; sniper / RPG upgrades are conservative because of high per-shot damage and scarce ammunition. Upgrades persist at explicit save points.
- SAFEZONE stat costs are intentionally independent per stat: HP and Salt start at 100 and scale by ×1.6 each rank; Shield starts at 200 and doubles each rank. New campaigns begin with no Shield; the first SAFEZONE purchase unlocks a 20-point pool, then each rank adds 20 capacity and Shield regenerates at 20 per second after three seconds without taking another hit. Shield upgrades are SAFEZONE-only and cannot be purchased from travelling merchants. This keeps the first Shield investment meaningful but more expensive than either basic stat.
- Temporary run upgrades create meaningful synergies and trade-offs; checkpoint upgrades provide long-term progression.
- Elite and guardian encounters test positioning, timing and build choices. The guardian must have a distinctive silhouette, layered armor/weapon/core details, readable telegraphs and scale; never represent a boss as a single oversized primitive.

## Camera, art and stage environments

- Keep the real 3D orthographic 3/4 camera (Hades-like readability), with camera-relative controls and stable world-space geometry. The Bird's Eye Sniper Rifle expands the camera's visible battlefield by about 29% while equipped as the active firearm, smoothly returning to standard framing when switched away; its rounds also remain in flight longer to support long sightlines. This is a weapon-specific tactical visibility benefit, not a global camera or movement change.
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
- SAFEZONE: a sanctuary/service point with explicit Interact activation. Interact banks run currency and saves the checkpoint, restores HP / Salt / Shield charges, then opens only the HP, Salt capacity and Shield upgrade service; proximity alone never banks currency or opens the upgrade menu. In the central Hub, the Armory only changes equipped slots; all firearm and Vigor upgrades are handled at the Skill Sanctum. Use the same interaction contract for future NPCs, chests, doors and terminals.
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

## Portal and scene architecture

- Each district overworld is its own Godot scene. It contains a semi-open route, environmental storytelling, destructibles, roaming enemies and visible portal doors.
- Each interior/encounter room is a separate PackedScene loaded through a portal transition. Rift Sanctum is the sole central Hub and is not duplicated as a separate hub scene. Give each zone its own environment art, spawn/return markers, NPC slots, encounter profile, merchant/checkpoint services and exit portal.
- Use a reusable portal definition/resource with destination scene, destination spawn marker and transition metadata. Loading a portal must unload the previous zone rather than merely moving the player to a distant coordinate.
- District exit portals load the next stage scene. The player loops through districts and their dedicated sub-zones; death resets the whole campaign to Stage 1.
- Only SAFE and post-boss Sanctum are saveable scenes. A Continue restores the exact saved zone and spawn marker.

## Explicit non-goals

- No giant map that pretends every interior is simply another adjacent arena.
- No automatic room teleporting without a visible, deliberate portal interaction.
- No side-scroller camera.
- No automatic survivor-like combat.
- No audio playback until user approval.
- No shipping copied assets or proprietary content from BioShock, Dead Cells, Hades or other games.


## BioShock Infinite Arsenal & Vigors (gameplay-first)

The combat identity uses BioShock Infinite's named arsenal as the direct reference. Weapon models, character models, and detailed animations remain deferred for a later art review.

- Starting melee weapon: **Sky-Hook**.
- Firearms catalog: **Broadsider Pistol, Machine Gun, China Broom Shotgun, Huntsman Carbine, Hand Cannon, Repeater, Volley Gun, The Heater, Bird's Eye Sniper Rifle, RPG**. Each has separate damage, cadence, projectile speed, pellet count, and spread data.
- Vigors catalog: **Possession, Devil's Kiss, Murder of Crows, Bucking Bronco, Shock Jockey, Undertow**.
- Vigor casting consumes **Salts**, the BioShock Infinite resource equivalent to a mana pool. Base maximum is 100, base starting pool is 60; each SAFEZONE Salt upgrade adds 20 max capacity, and Salt vials are sold by travelling merchants.
- Firearm pickups select a weapon from the arsenal and initialize a finite magazine plus a small reserve. Vigor drops are generated only by miniboss defeats; the miniboss reward is selected from the still-locked Vigor pool where possible.
- Audio remains disabled pending user review. Weapon/Vigor models and detailed animations are intentionally not locked yet.


## Environmental enemy entrances
Hostiles must not pop into view without context. Cloudreach encounters use room-specific emergence points around architecture, machinery, monuments and other cover. Enemies begin concealed/low-profile, rise and move into their combat position over a short telegraphed reveal, and only then enable collision and combat AI. Boss entrances remain authored and deliberate. Spawn points must remain traversable and clear of solid geometry.
