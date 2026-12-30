# HUDTEST

Isolated HUD test environment. Nothing here is referenced by the production game.

## Run
`godot --path . res://scenes/ui_sandbox/hud_test.tscn`

Open **pause** (top, or the Android back button) to load any of the 12 test scenarios.

## Files
| File | Role |
|---|---|
| `hud_test.gd` | Boot and on-screen diagnostics |
| `hud/hud_state.gd` | Equipment, pickup, context-action and resource rules |
| `hud/hud_layout.gd` | Responsive rectangles and safe-area insets |
| `hud/hud_layer.gd` | HUD drawing and multitouch routing |
| `hud/hud_pause.gd` | Pause overlay and scenario list |
| `hud/hud_art.gd` | Palette, pixel icons, Art Deco frames |
| `hud/hud_world.gd`, `hud/hud_app.gd` | Test courtyard and wiring |

## Interaction rules
- One switch per category sits inside the right thumb arc: held item large, spare small.
- A drop goes into an empty slot of its own category automatically.
- With both slots full: tap **GUN/VIGOR** to pick the target, hold **GUN/VIGOR** 0.75 s to swap.
  Release between 0.28 s and 0.75 s, slide off, or walk away to cancel. The replaced item stays on the ground.
- **INTERACT** takes the FIRE position only when an interactable is in range and no enemy is within range.

## Tests
`godot --path . -s res://ui_sandbox/tests/hudtest_runtime_test.gd` (needs a display, or `xvfb-run`).
`tests/android_device_test.sh <apk>` runs against a booted emulator.

Fonts: Limelight and Josefin Sans, SIL Open Font License (see `hud/fonts`).
