# HUDTEST Android Sandbox

Standalone mobile build target for visual review. This is not the production game entry point.

## Included
- Existing isometric Cloudreach 3D walking foundation and analog touch joystick.
- Isolated HUD readouts for health, shield, weapon, Vigor, salts and cooldown.
- Preview-only interaction, fire, Vigor, weapon swap and field-menu controls.
- Simple character-scale, weapon-prop and architectural silhouette display plinths.
- No enemies, combat loop, save data, progression or production menu wiring.

## Build
The dedicated `.github/workflows/hudtest-apk.yml` workflow temporarily overrides the main scene and Android package metadata only inside the GitHub Actions runner. It exports `HUDTEST.apk` as a downloadable workflow artifact. The committed `project.godot`, `export_presets.cfg`, production main scene and gameplay code remain unchanged by the build step.

## Controls
Use the left analog stick to walk. The right-side controls are UI previews. MENU opens the test overlay.
