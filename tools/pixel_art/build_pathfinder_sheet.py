#!/usr/bin/env python3
"""Generate a clean 4-direction, 4-frame pixel-art sheet for Pixelorama polish.

Run: python3 tools/pixel_art/build_pathfinder_sheet.py
Requires Pillow. Output: assets/pixel_art/pathfinder_walk_sheet.png
Each cell is 32x48 pixels. Rows: south, west, east, north.
"""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "pixel_art" / "pathfinder_walk_sheet.png"
CELL_W, CELL_H, FRAMES, DIRECTIONS = 32, 48, 4, 4
image = Image.new("RGBA", (CELL_W * FRAMES, CELL_H * DIRECTIONS), (0, 0, 0, 0))
draw = ImageDraw.Draw(image)

INK = (20, 27, 31, 255)
COAT = (105, 55, 54, 255)
COAT_LIGHT = (151, 83, 68, 255)
BRASS = (190, 145, 75, 255)
SKIN = (194, 145, 112, 255)
HAIR = (45, 37, 34, 255)
BOOT = (45, 39, 36, 255)
PACK = (116, 91, 58, 255)

for row in range(DIRECTIONS):
    for frame in range(FRAMES):
        ox, oy = frame * CELL_W, row * CELL_H
        stride = [0, 1, 0, -1][frame]
        bob = [0, -1, 0, -1][frame]
        # Small ground shadow and boots animate opposite each other.
        draw.ellipse((ox+7, oy+42, ox+25, oy+46), fill=(5, 10, 13, 100))
        leg_a = 12 + stride
        leg_b = 19 - stride
        draw.rectangle((ox+leg_a, oy+34+bob, ox+leg_a+4, oy+42), fill=BOOT)
        draw.rectangle((ox+leg_b, oy+34-bob, ox+leg_b+4, oy+42), fill=BOOT)
        # Coat silhouette with a readable shoulder line.
        draw.rectangle((ox+10, oy+19+bob, ox+22, oy+35+bob), fill=INK)
        draw.rectangle((ox+11, oy+20+bob, ox+21, oy+34+bob), fill=COAT)
        draw.rectangle((ox+11, oy+21+bob, ox+13, oy+31+bob), fill=COAT_LIGHT)
        draw.rectangle((ox+9, oy+22+bob, ox+11, oy+31+bob), fill=INK)
        draw.rectangle((ox+21, oy+22+bob, ox+23, oy+31+bob), fill=INK)
        # Direction-dependent backpack visibility.
        if row in (1, 2):
            px = 8 if row == 1 else 21
            draw.rectangle((ox+px, oy+22+bob, ox+px+3, oy+31+bob), fill=PACK)
            draw.point((ox+px+1, oy+24+bob), fill=BRASS)
        elif row == 0:
            draw.rectangle((ox+18, oy+23+bob, ox+22, oy+31+bob), fill=PACK)
            draw.point((ox+20, oy+25+bob), fill=BRASS)
        # Head and hair; front-facing row gets two small eyes.
        draw.rectangle((ox+12, oy+9+bob, ox+20, oy+19+bob), fill=INK)
        draw.rectangle((ox+13, oy+10+bob, ox+19, oy+18+bob), fill=SKIN)
        draw.rectangle((ox+12, oy+9+bob, ox+20, oy+12+bob), fill=HAIR)
        if row == 0:
            draw.point((ox+14, oy+14+bob), fill=INK)
            draw.point((ox+18, oy+14+bob), fill=INK)
        elif row == 3:
            draw.rectangle((ox+13, oy+10+bob, ox+19, oy+17+bob), fill=HAIR)
        else:
            eye_x = ox + (14 if row == 1 else 18)
            draw.point((eye_x, oy+14+bob), fill=INK)
        # Brass shoulder clasp and belt.
        draw.point((ox+16, oy+22+bob), fill=BRASS)
        draw.line((ox+12, oy+31+bob, ox+20, oy+31+bob), fill=BRASS)

OUT.parent.mkdir(parents=True, exist_ok=True)
image.save(OUT)
print(f"Generated {OUT} ({FRAMES} frames x {DIRECTIONS} directions, {CELL_W}x{CELL_H} cells)")
