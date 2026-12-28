# HUDTEST Android — Isolated HUD / UX Sandbox

HUDTEST is a dedicated UI design and touch-interaction sandbox. It is not a gameplay test scene and must not load production stages, world models, player controllers, enemy AI, save/progression, loot or gameplay scripts.

## Scope

- A neutral, low-contrast preview backdrop used only to judge HUD readability.
- Mock player vitals: HP, Shield and level.
- Location / objective text, ammunition / reserve ammunition, reload visibility and a compact minimap tile.
- Dedicated movement joystick preview.
- Two firearm slots and two Vigor slots, each with tap-to-select and tap-to-cycle / hold-to-replace controls.
- Separate FIRE, CAST, DODGE and MELEE controls.
- Contextual INTERACT button that is hidden unless a mock target is enabled.
- Pickup hints, toast feedback, pause / inventory / map / settings preview, and a TEST drawer for deterministic mock scenarios.

## Layout rules

- Top-left: player vitals.
- Top-centre: location and objective; debug TEST control is below the objective, not over it.
- Top-right: ammunition and minimap. Pause has its own compact control.
- Bottom-left: movement joystick with a separate touch region.
- Bottom-centre: firearm and Vigor loadouts, with the Collection count visible in each header.
- Bottom-right: FIRE is primary; CAST, DODGE and MELEE are secondary. Button hit areas must remain separate.
- Centre: keep the combat / aiming area as open as possible. Contextual INTERACT and pickup hints use separate vertical bands.

## Equipment behaviour represented by mock state

- Empty equipment slots auto-collect a mock drop.
- When both slots are occupied, a pending drop is shown as a pickup hint; holding the corresponding GUN or VIGOR cycle control replaces the selected slot.
- The replaced item remains in the Collection; the incoming item is added to the Collection.
- Vigor selection is independent of Vigor CAST.
- FIRE consumes magazine ammo; RELOAD transfers reserve ammo into the magazine; CAST consumes Salts and starts a mock cooldown.
- Equipment pickups do not use INTERACT. INTERACT is only a contextual target action.

## Validation boundary

The workflow imports/parses Godot 4.8, runs HUDTEST-specific assertions, launches the isolated UI scene headlessly, exports a separately identified debug-signed Android APK, checks archive integrity and verifies the APK signature. CI does not prove visual quality or thumb ergonomics on a physical device.

The production project configuration, main scene, Android package identity and gameplay scripts are not modified by this HUDTEST branch. The workflow changes project/export settings only in its ephemeral runner workspace.
