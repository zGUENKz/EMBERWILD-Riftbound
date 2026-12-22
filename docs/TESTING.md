# Manual QA checklist

## Automated Godot 4.8 checks
GitHub Actions runs on every push and pull request. It verifies the exact Godot 4.8 stable version, imports the project, explicitly reloads every GDScript to catch parse errors, runs progression/combat-state/save smoke tests, and launches the main scene headlessly. A green workflow confirms these automated checks only; real-device Android performance and touch behavior still require device testing.

This checklist is for the first Godot editor and Android device pass. It is not a claim that these tests have already passed.

## Project startup
- [ ] Open project.godot in Godot 4.8 stable without parse errors.
- [ ] Run the main scene and confirm the player, terrain, HUD, and camp are visible.
- [ ] Confirm the camera follows the player and the HUD stays fixed.

## Controls
- [ ] WASD and arrow keys move the player on desktop.
- [ ] Android directional touch buttons move the player.
- [ ] Attack button and Space trigger one melee swing per cooldown.
- [ ] Return button and E return to camp during an expedition.

## Gameplay loop
- [ ] Start an expedition and confirm enemies spawn around the player.
- [ ] Confirm enemies chase and damage the player.
- [ ] Defeat enemies and collect essence / wood drops.
- [ ] Defeat five enemies and confirm the Rift Warden boss appears.
- [ ] Defeat the boss and confirm its bonus resource drops.
- [ ] Return to camp and confirm expedition essence is banked.
- [ ] Upgrade the camp and verify maximum HP increases.
- [ ] Craft a blade and verify melee damage increases.
- [ ] Craft a healing potion at camp and confirm its count persists after relaunch.
- [ ] Use a potion during an expedition and verify it restores up to 30 HP.

## Inventory and crafting
- [ ] Open the BAG panel and verify biome, resource, potion, and upgrade values.
- [ ] Close the panel and confirm gameplay controls remain responsive.
- [ ] Craft a potion and verify the recipe consumes the correct resources.
- [ ] Use a potion below maximum HP and verify the 30 HP recovery cap.

## Biomes and boss
- [ ] Camp level 1-2 uses Mosswood visuals.
- [ ] Camp level 3 unlocks Ashen Fen visuals.
- [ ] Camp level 5 unlocks Frost Hollow visuals.
- [ ] Enemy health and speed scale with camp level.

## Audio
- [ ] Camp theme starts on launch.
- [ ] Expedition theme changes when entering the wild.
- [ ] Camp theme resumes after returning.
- [ ] Attack, hit, enemy defeat, pickup, craft, and return effects play.
- [ ] Music and SFX toggles work independently.
- [ ] Music and SFX preferences remain selected after closing and reopening the game.
- [ ] Rift Warden arrival cue plays when the boss spawns.

## Offline save
- [ ] Collect resources and return to camp.
- [ ] Close and relaunch the game; confirm essence, wood, camp level, and blade level persist.
- [ ] Background / resume the Android app and confirm the save remains readable.
- [ ] Verify the game remains playable with network disabled.

## Android export
- [ ] Export and install a debug APK.
- [ ] Confirm landscape orientation and touch layout on a real device.
- [ ] Check UI safe areas and ensure controls are not obscured by system bars.
- [ ] Check audio playback after app pause / resume.
