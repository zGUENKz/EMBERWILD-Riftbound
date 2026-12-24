# HUDTEST Android — HUD / UX Design Sandbox

HUDTEST is an isolated design and touch-interaction preview. It does not load the production stage or production gameplay systems.

## Visual direction

The HUD uses an original EMBERWILD treatment: dark navy/teal surfaces, restrained aged-brass borders, ivory typography, red health/fire accents, blue shield indicators and violet Vigor accents. The layout borrows high-level mobile HUD principles from MOBA and action-survival games: clear edge anchoring, thumb-zone action grouping, compact status information and an uncluttered centre. It does not copy another game's interface.

## Layout

- **Top-left:** compact player identity, health and shield bars.
- **Top-centre:** location and short objective line.
- **Top-right:** current magazine / reserve ammunition and minimap tile; pause control is separated from combat buttons.
- **Bottom-left:** touch joystick with its own input region.
- **Bottom-centre:** two firearm slots and two Vigor slots, grouped as separate loadouts. Slot taps select; the corresponding cycle control taps to cycle and holds to replace the selected slot when a mock drop is pending.
- **Bottom-right:** primary FIRE action is largest; CAST, DODGE and MELEE are secondary thumb-reach actions. RELOAD is placed with ammunition and appears only when useful.
- **Context area:** INTERACT appears only when a mock interaction target is enabled. Pickup hints appear only when a mock drop is nearby.

## Interaction coverage

- Health, shield, ammunition, reserve ammunition, Salts and Vigor cooldown.
- FIRE consumes mock magazine ammo; RELOAD transfers reserve ammo into the magazine.
- Two firearm slots and two Vigor slots; selection, cycle and hold-to-replace are distinct.
- Empty equipment slots auto-collect mock drops; full loadouts require holding the matching cycle control to replace the selected slot.
- Vigor selection is separate from Vigor CAST.
- MELEE, DODGE, contextual INTERACT, pause preview and test scenario drawer are local UI previews only.

## Test drawer

Tap TEST to toggle mock scenarios: firearm drop, Vigor drop, interaction target, one empty slot in each loadout, and reset preview. The pause control opens a separate menu preview. No scenario invokes production game logic.

## Architecture boundary

The root scene is a Control scene using ui_sandbox/hud_test.gd. It does not extend or preload visual_slice_3d.gd, roguelite_stage_3d.gd, or any production gameplay script. hud_test_joystick.gd is a self-contained touch visual/input widget. The production main scene and Android package identity remain unchanged; the workflow overrides the main scene and package name only inside the CI runner workspace.

## Validation

The Android workflow imports the project, scans Godot output for script/resource errors, launches the HUDTEST scene headlessly, checks APK archive integrity and verifies the APK signature before uploading. CI validation cannot assess real-device thumb reach, readability or multi-touch ergonomics; those still require on-device review.
