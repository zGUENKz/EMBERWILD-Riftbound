# EMBERWILD: Riftbound

**An Android-first, offline pixel-art action roguelite** set between a radiant floating city and the abyss beneath it.

Explore unstable districts connected by Rifts, fight escalating encounters, assemble a temporary combat loadout, defeat Guardians and uncover the places and histories distorted by the Rift. The world is beautiful at first glance; its hidden machinery, propaganda and dimensional wounds reveal the horror beneath.

## Current build

- **Version:** v0.24.0
- **Engine:** Godot 4.8 Stable
- **Renderer:** GL Compatibility
- **Primary platform:** Android, landscape
- **Entry scene:** `scenes/main.tscn`
- **Save schema:** v9
- **Runtime:** Offline-first; local save only

The implementation status and code ownership map are maintained in [`docs/PROJECT_STATUS.md`](docs/PROJECT_STATUS.md). The broader intended design is described in [`docs/GAME_DESIGN_V2.md`](docs/GAME_DESIGN_V2.md); design targets are not automatically implemented features.

## Current implementation

- The active game is the 3D Cloudreach roguelite. Cloudreach is the current playable district prototype; the campaign data catalog also defines Gilded Ward, The Undertow and The Rift Scar.
- The current room catalog contains eight district traversal/encounter spaces plus the post-boss Rift Sanctum.
- Room graph, spatial layout, corridor placement, encounter composition, merchant location and roaming miniboss location are seed-driven. Edgar.Godot is the preferred layout backend with a deterministic fallback.
- SAFE is an optional checkpoint side-room. A direct Elite-to-Guardian route exists, so SAFE is not a mandatory gate before the boss.
- Resting at SAFE refreshes ordinary enemies and destructibles, rerolls supplies and relocates the roaming miniboss. The one-time Vigor reward claim is retained.
- Defeating the Guardian opens the central Rift Sanctum. The Sanctum contains the Armory, Skill Sanctum, its own Keeper and a physical Chronicle manual-save desk.
- Combat includes melee, firearms, six Vigors, dodge, enemy telegraphs, minibosses and the Guardian encounter.
- The production HUD is part of the active game. There is no separate HUDTEST sandbox or HUDTEST APK workflow in the current main branch.
- The project remains offline-first: no accounts, backend, telemetry, advertising or runtime internet service.

## Story hub (v0.23.0)

- New Game opens the detective's office; the case is accepted there, then the city door leads to Vanta City and into the Lost Place.
- The post-boss Sanctum has two walk-in doors: GO DEEPER (next district) and HOME (ends the expedition; upgrades and bank stay, weapons and Vigors do not).
- Deaths are stored in `user://emberwild_story.json`, outside the run save. They wear down the office and the cat, decide the ending, and the tenth one breaks the world.
- One optional memory per district and the missing man in the Undertow SAFE room feed the endings.

## Campaign and persistence

- The full campaign collection is separate from the two equipped firearm slots and two equipped Vigor slots.
- Valid Continue saves are created at explicit SAFE rest and post-boss Rift Sanctum save points.
- The local profile uses schema v9 and a dedicated save store with temporary writes, backup rotation and corrupt-primary recovery.
- Continue validates checkpoint semantics as well as the save schema.
- Death resets the campaign. Continue returns to the latest committed valid save point; progress since that save can be lost when returning to Title or exiting.

## Menus and pause

- Title: NEW GAME, CONTINUE (when a valid save exists), SETTINGS, CONTROLS and EXIT GAME.
- Pause: RESUME, SETTINGS, CONTROLS, RETURN TO TITLE and EXIT GAME.
- Pause can be opened with the in-game button, Escape or Android Back. Backgrounding the Android app pauses the live run.
- Returning to Title or exiting warns that progress after the last SAFE/Sanctum save may be lost.
- Audio playback is intentionally disabled pending user review. Display settings are not yet implemented.

## Controls

**Movement**
- Android: on-screen analog joystick.
- Desktop: WASD / arrow keys.
- Movement pressure and sustained input transition smoothly between walking and sprinting; no separate sprint button is required.

**Combat**
- Melee: MELEE / Space.
- Dodge: DODGE / Shift.
- Firearm: FIRE / F.
- Vigor: VOLT / Q.
- Interact: contextual Interact button / E.
- Reload: RELOAD / R.

The player can equip two firearms and two Vigors. Empty slots accept matching pickups automatically. When both slots are full, the existing GUN or VIGOR control handles cycling and hold-to-replace; a separate generic Pickup button is not used. Firearms and Vigors remain in the campaign collection after being replaced.

## Progression and services

- SAFE handles HP, Salt capacity and Shield upgrades, plus explicit rest/save.
- The Armory changes equipped firearm and Vigor loadouts.
- The Skill Sanctum handles Boss Skill Point masteries, Vigor augments and banked-currency firearm upgrades.
- Vigors do not have conventional upgrade ranks; each owned Vigor has its own one-time augment.
- Base Possession briefly stuns a regular hostile. Human Possession unlocks temporary mind control. Devil's Kiss is a fire/damage ability.
- Each district has a roaming miniboss. Its first defeat reward is the Vigor it wields; after that reward is claimed, subsequent defeats provide other run rewards.

## Validation and Android builds

GitHub Actions on `main` run:
1. Godot 4.8 project import and script parsing.
2. The gameplay regression/smoke suite.
3. Android debug APK export, ZIP integrity check and APK signature verification.

The latest inspected v0.18.2 push validation and Android APK build both completed successfully. The smoke-test log contains 541 PASS entries. CI success does not replace visual QA or device playtesting. See [GitHub Actions](https://github.com/zGUENKz/EMBERWILD-Riftbound/actions) and [GitHub Releases](https://github.com/zGUENKz/EMBERWILD-Riftbound/releases) for build artifacts and tagged releases.

Known validation findings are tracked in [`docs/PROJECT_STATUS.md`](docs/PROJECT_STATUS.md), including shutdown resource-leak warnings.

## Authoring tools

The production authoring pipeline includes Pixelorama, LDtk, Blender, LMMS and Audacity. Reproducible starter generators and the LDtk-to-Godot layout bridge live under `tools/`. Audio playback remains disabled until the user reviews and approves an audio direction.

## Development principles

- Offline-first and local saves only.
- Original characters, environments, weapons and sound design.
- Broad atmospheric inspiration only; no copied characters, locations, logos or proprietary game assets.
- Prefer reusable scenes/resources, consistent asset folders and centralized data definitions.
- Keep gameplay rules independent of replaceable visual assets.

### Graphics pass (v0.23.1)
- Story characters redrawn at the detective sprite's proportions; the office uses the real detective sprite.
- Office objects and city characters use small markers with invisible touch areas.
- Sanctum exits are Art Deco arches: an animated Rift tear and a lit home door.
- Each district crossing shows its own picture (sky-tram, pressure lift, repeating corridor).

### Breakables (v0.23.2)
- New crate and urn art for all four districts (`assets/props/break/`).
- Breaking plays crack, flash and shatter with pieces cut from the artwork (`scripts/break_fx.gd`). Hit rules and drops are unchanged.
