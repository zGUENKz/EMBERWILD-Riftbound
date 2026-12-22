# Pixelorama sprite authoring

Pixelorama is the editable source-art tool for the game's pixel-art characters, enemy silhouettes, item icons, UI glyphs and low-resolution VFX.

## Pathfinder starter sheet
Run `python3 tools/pixel_art/build_pathfinder_sheet.py` (requires Pillow) to generate `assets/pixel_art/pathfinder_walk_sheet.png`.

- Cell size: 32 x 48 px.
- Four columns: walk cycle frames.
- Four rows: south, west, east, north.
- Transparent background; palette follows Cloudreach's muted rose coat, aged brass and warm skin tones.

Open the PNG in Pixelorama, refine pixel clusters and outlines, then save the editable Pixelorama project beside the exported PNG. Export sprite sheets with nearest-neighbour sampling and no padding changes. Keep animation frame order and cell dimensions stable for Godot SpriteFrames import.

The generated sheet is a starter blockout, not a final character design or a claim that Pixelorama has already been run.
