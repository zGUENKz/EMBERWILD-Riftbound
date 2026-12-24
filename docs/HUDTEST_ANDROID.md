# HUDTEST Android — Production Gameplay HUD

HUDTEST is a separate Android export entry point, but it now runs the production Cloudreach roguelite stage and its real combat, equipment, pickup and contextual interaction code. The workflow changes the main-scene/package metadata only in the GitHub Actions workspace; the production project entry point is not replaced.

## Systems exercised

- Left analog joystick uses the same movement input as the production stage.
- MELEE and DODGE use the production InputMap actions.
- FIRE calls the production firearm action, including magazine, reserve ammo, cooldown, reload lock and weapon damage.
- VIGOR calls the currently equipped production Vigor, including Salts cost, cooldown, target validation and the Vigor-specific effect.
- WEAPON tap cycles the two equipped firearm slots. When a new firearm drop is nearby and both slots are occupied, holding WEAPON confirms replacement of the currently selected firearm.
- VIGOR tap cycles the two equipped Vigor slots. When a new Vigor drop is nearby and both slots are occupied, holding VIGOR confirms replacement of the currently selected Vigor.
- Firearm/Vigor drops are collected automatically when a slot is available. Replaced equipment remains in the run collection according to the production loadout model.
- RELOAD is visible only when the active firearm can reload or a reload is already in progress.
- INTERACT is visible only while a supported world interaction target is in range. It is hidden otherwise; equipment pickup does not use INTERACT.

## Mobile input notes

The combat pad uses TouchScreenButton so movement and action buttons can be held simultaneously on Android. Equipment-cycle controls use button-down, button-up and a short hold timer to distinguish a tap from a replacement hold. The pickup/interaction rules remain owned by roguelite_stage_3d.gd; HUDTEST does not create a second pickup or combat implementation.

## Build

Run .github/workflows/hudtest-apk.yml on branch ui/hudtest-android. The artifact is named HUDTEST-Android. The export workflow temporarily overrides the main scene and Android package metadata only in the runner.
