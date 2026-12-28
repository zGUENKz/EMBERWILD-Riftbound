# HUDTEST Android — Isolated HUD / UX / 3D Model Preview

HUDTEST is a dedicated UI design and touch-interaction sandbox with a lightweight procedural 3D preview world. It is not the production game and does not load production stages, player controllers, enemy AI, save/progression, loot or gameplay scripts.

## 3D preview scene

- A small, walkable Art Deco courtyard with floor inlays, facade, columns and brass balustrades.
- A simple original player preview model with capsule body, head and Art Deco shoulder/back mantle.
- A camera that follows the preview player.
- An Archive Terminal model used to validate contextual INTERACT visibility by distance.
- Two display pedestals: one for a firearm silhouette/orb and one for a Vigor energy orb.
- Joystick movement and desktop WASD/arrow-key movement are local preview-only controls.

These are lightweight procedural placeholder models for composition, scale and HUD readability tests. They are not production-ready character, weapon or environment assets.

## HUD scope

- Mock player vitals: HP, Shield and level.
- Location / objective text, ammunition / reserve ammunition, reload visibility and a compact minimap tile.
- Two firearm slots and two Vigor slots, each with tap-to-select and tap-to-cycle / hold-to-replace controls.
- Separate FIRE, CAST, DODGE and MELEE controls.
- Contextual INTERACT button that is hidden unless the player is near the Archive Terminal or a mock scenario enables it.
- Pickup hints, toast feedback, pause / inventory / map / settings preview and deterministic TEST scenarios.

## Layout rules

- Top-left: player vitals.
- Top-centre: location and objective; debug TEST control is below the objective.
- Top-right: ammunition and minimap. Pause has its own compact control.
- Bottom-left: movement joystick.
- Bottom-centre: firearm and Vigor loadouts, with Collection count visible in each header.
- Bottom-right: FIRE is primary; CAST, DODGE and MELEE are secondary.
- Centre: keep the aiming space as open as possible. Contextual INTERACT and pickup hints use separate vertical bands.

## Equipment behaviour represented by mock state

- Empty equipment slots auto-collect a mock drop.
- When both slots are occupied, a pending drop is shown as a pickup hint; holding the corresponding GUN or VIGOR cycle control replaces the selected slot.
- The replaced item remains in the Collection; the incoming item is added to the Collection.
- Vigor selection is independent of Vigor CAST.
- FIRE consumes magazine ammo; RELOAD transfers reserve ammo into the magazine; CAST consumes Salts and starts a mock cooldown.
- Equipment pickups do not use INTERACT. INTERACT is only a contextual target action.

## Validation boundary

CI imports/parses Godot 4.8, runs HUDTEST-specific assertions for 3D scene presence, movement, UI controls and mock equipment actions, launches the isolated scene headlessly, exports a separately identified debug-signed Android APK, checks archive integrity and verifies the APK signature. CI does not prove visual quality or thumb ergonomics on a physical device.

The production project configuration, main scene, Android package identity and gameplay scripts are not modified by this HUDTEST branch. The workflow changes project/export settings only in its ephemeral runner workspace.
