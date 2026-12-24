# HUDTEST Android — Isolated HUD / UX Design Sandbox

HUDTEST is a **design and interaction preview only**. It is not a playable game stage and does not instantiate the production main scene, roguelite stage, player controller, combat, enemy AI, save/progression, loot, quest logic, or production inventory.

## What this sandbox tests

- Landscape HUD hierarchy, edge anchoring, safe spacing, compact Art-Deco framing, contrast and legibility.
- Health, shield, ammo, reserve ammo, Salts, Vigor cooldown, two firearm slots and two Vigor slots.
- Separate firearm selection / cycle and FIRE actions.
- Separate Vigor selection / cycle and Vigor CAST actions.
- Tap versus hold behavior on firearm and Vigor cycle controls. A tap cycles the selected slot; holding for 0.48 seconds replaces the selected slot only when a matching mock drop is pending.
- Mock pickup rules: an available loadout slot auto-collects a nearby drop; a full two-slot loadout requires holding the corresponding cycle control to replace the selected slot.
- Contextual INTERACT visibility: hidden without a target, visible when the test scenario enables an interaction target.
- MELEE, DODGE, FIRE, menu/test drawer and touch-sized hit targets as UI previews only.

## Test drawer

Tap TEST to open the scenario drawer. It can spawn a mock firearm drop, a mock Vigor drop, toggle an interaction target, create one empty slot in each loadout, or reset the preview. The pause-mark icon opens a separate pause-menu preview with Resume, Inventory, Map / Quest and Settings placeholders. These controls only mutate local HUD preview state.

## Architecture boundary

The root is a Control scene with one HUD script. It does not extend or preload visual_slice_3d.gd, roguelite_stage_3d.gd, or any production gameplay script. The production main scene and Android package identity remain unchanged in the repository; the workflow overrides the main scene and package name only inside the CI runner workspace.

## Build and validation

The HUDTEST Android APK workflow imports the project, scans Godot output for parse/load errors, launches the HUDTEST scene headlessly, verifies the exported APK archive and Android signature, then uploads HUDTEST-Android. A successful CI export confirms import, scene smoke-check, APK packaging and signing; final touch ergonomics and visual review still require on-device testing.
