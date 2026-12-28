# HUDTEST Android — Isolated HUD / UX / Model Preview

HUDTEST is a separate Android preview app for reviewing the EMBERWILD HUD, mobile ergonomics and simple 3D character/environment models. It is not the production game and does not load the production main scene, stage controller or gameplay systems.

## Scope and hard boundaries

- A small, walkable 3D Art Deco courtyard with a simple player model and two display pedestals.
- A camera-follow movement preview controlled by the on-screen joystick or WASD/arrow keys.
- Mock-only HUD values and UI interactions: HP, Shield, Salts, ammo, Vigor cooldown, minimap, objective, two firearm slots, two Vigor slots, pickup hints, contextual interaction, pause, inventory, map/quest and settings preview.
- No real combat, enemy AI, save/progression, real loot/inventory, stage/quest progression, or production gameplay scripts.
- The test app uses its own Android package ID and its own startup scene. The workflow changes project/export settings only inside its ephemeral CI workspace.

## HUD layout

- Top-left: player identity, HP and Shield.
- Top-centre: district / location and short objective.
- Top-right: ammunition / reload and compact minimap; pause is separate.
- Bottom-left: movement joystick.
- Bottom-centre: two firearm slots and two Vigor slots, clearly separated.
- Bottom-right: FIRE is the primary action; CAST, DODGE and MELEE are secondary actions.
- Contextual INTERACT appears only when the preview player approaches the Archive Terminal, or when the test drawer forces the scenario.
- Pickup hints are driven by mock weapon/Vigor drop scenarios.

## Test interactions

- Walk around the courtyard using the joystick; WASD/arrow keys are available for desktop smoke testing.
- FIRE and RELOAD alter mock ammunition only. CAST consumes mock Salts and starts a visual cooldown only.
- Tap a slot to select it. Tap the GUN/VIGOR cycle control to cycle; hold it for about 0.48 seconds to replace the selected slot when a mock drop is pending.
- Approach the Archive Terminal to reveal INTERACT.
- Pause opens a menu preview. INVENTORY, MAP / QUEST and SETTINGS open local mock pages with a BACK action.
- TEST opens the scenario drawer for mock firearm/Vigor drops, interaction target, empty slots and reset.

## Visual direction

The UI keeps the EMBERWILD Art Deco identity: deep teal/navy enamel, aged brass framing, ivory typography, health red, shield blue and Vigor violet. The composition follows mobile action/MOBA conventions for edge anchoring, thumb reach and a clear centre. This is an original interface; it does not copy another game's HUD.

## Validation

CI imports/parses the project, runs HUDTEST-specific movement and interaction assertions, launches the isolated scene headlessly, exports a separate debug-signed Android APK, checks the APK archive and verifies its signature. CI cannot validate real-device thumb reach, text readability or subjective visual similarity; those require an on-device review.
