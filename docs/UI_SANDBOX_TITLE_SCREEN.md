# UI Sandbox — Title Screen Prototype

**Status:** isolated visual prototype, not production UI.  
**Engine target:** Godot 4.8, GL Compatibility.  
**Baseline canvas:** uses the existing 480×270 canvas-items stretch configuration for first-pass review.

## Safety boundary

This sandbox is deliberately additive and disconnected from the live game:

- Does not change `project.godot`, the configured main scene, or export presets.
- Does not edit or preload gameplay, combat, Vigor, player, enemy, run-state, pause, or save scripts.
- Does not call the live New Game, Continue, Settings, Controls, Return-to-Title, or Exit handlers.
- Menu buttons only update a preview status label.
- Open this scene manually in the Godot editor to review it. It is not selected as the project startup scene.

## Files

- `scenes/ui_sandbox/title_screen_sandbox.tscn`
- `ui_sandbox/title_screen_sandbox.gd`

## Visual intent

A restrained Art Deco / industrial title treatment: ivory and oxidized-brass hierarchy, deep teal surfaces, distant Cloudreach skyline, and a subtle Rift accent. Decorative geometry is procedural placeholder art, not final production background artwork.

## Review checklist

1. Open the scene in Godot 4.8 without changing the project main scene.
2. Review at the configured 480×270 logical canvas and Android landscape viewport.
3. Check menu text legibility, spacing, focus states, touch targets, and clipping.
4. Confirm each button reports preview-only feedback and does not enter gameplay.
5. Profile on the target Android device before considering any animation, shader, or integration work.

## Not decided here

No texture resolution, pixel density, UI scale standard, production font, final screen safe-area rules, animation budget, or rendering budget is approved by this prototype.
