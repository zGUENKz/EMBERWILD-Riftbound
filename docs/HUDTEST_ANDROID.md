# HUDTEST Android — Isolated HUD / UX / 3D Model Preview

HUDTEST is a dedicated UI design and touch-interaction sandbox with a lightweight procedural 3D preview world. It is not the production game and does not load production stages, player controllers, enemy AI, save/progression, loot or gameplay scripts.

## 3D preview scene

- Walkable Art Deco courtyard with floor inlays, facade, columns and brass balustrades.
- Original placeholder player model and a camera that follows movement.
- Archive Terminal model used to validate contextual INTERACT visibility by distance.
- Firearm and Vigor display pedestals.
- Joystick movement and desktop WASD/arrow-key movement are local preview-only controls.

These are procedural placeholder models for composition, scale and HUD readability. They are not production-ready assets.

## HUD layout

- Top-left: compact HP and Shield status.
- Top-centre: area name and short objective.
- Top-right: compact route minimap with a drawn path; Pause is a separate small control.
- Bottom-left: enlarged movement joystick with safe inset.
- Bottom-centre: exactly two firearm slots and two Vigor slots, each with its own drawn icon and selected-state treatment. Ammunition is integrated into the firearm group.
- Bottom-right: exactly four separated circular combat actions — FIRE, CAST, DODGE and MELEE. FIRE is the larger primary action; the other three have distinct drawn icons and category colours.
- Contextual INTERACT appears only when the preview player is within range of the Archive Terminal or a test scenario enables it.
- Pickup hints appear only while a mock pickup is pending.

The composition uses restrained Art Deco materials and colours: deep teal, dark metal, brass, ivory, HP red, Shield blue and Vigor violet. The minimap and action/equipment glyphs are drawn as simple original vector forms; controls use compact dark-metal faces, thin metallic edges and restrained glow. The layout is an original Mobile Isometric Action RPG interface; it does not copy a first-person shooter or MOBA HUD.

## Mock-only behaviour

- Tap either Firearm slot or Vigor slot to select it.
- When a mock pickup is pending, tap the intended slot to replace that item. The replaced item remains in the corresponding Collection.
- Empty slots collect mock pickups automatically.
- FIRE changes mock ammunition. CAST consumes mock Salts and starts a mock cooldown.
- DODGE, MELEE and INTERACT display explicit preview feedback only; none are connected to production combat or interaction systems.
- F9 opens the hidden developer scenario drawer for deterministic pickup, empty-slot, contextual interaction and reset tests; no developer button is displayed over gameplay.
- Pause, Inventory, Map/Quest and Settings are local UI previews.

No SWITCH, HOLD TO REPLACE, GUN/VIGOR cycle, or extra reload action is added to the HUD.

## Validation boundary

CI imports/parses Godot 4.8, runs HUDTEST-specific assertions, launches the isolated scene headlessly, exports a separately identified debug-signed Android APK, checks archive integrity and verifies the APK signature. CI cannot prove visual quality, safe-area behaviour across every Android cutout, or thumb ergonomics on a physical device; those require an on-device review.

The production main scene, gameplay scripts and project configuration remain outside the HUDTEST implementation scope. The workflow overrides startup scene and Android package identity only inside its ephemeral CI workspace.
