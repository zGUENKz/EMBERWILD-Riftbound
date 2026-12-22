#!/usr/bin/env python3
"""Convert LDtk exported level JSON into a compact Godot-friendly layout manifest.

Usage:
  python3 tools/ldtk/convert_export.py path/to/level.json assets/levels/cloudreach.json

Supports a single exported LDtk level JSON containing layerInstances. Tile source
coordinates are retained so Godot can resolve the original LDtk tileset atlas.
"""
import json
import sys
from pathlib import Path

def convert(source: dict) -> dict:
    layers = []
    for layer in source.get("layerInstances") or []:
        if layer is None:
            continue
        tiles = []
        for tile in layer.get("gridTiles", []) + layer.get("autoLayerTiles", []):
            px = tile.get("px", [0, 0])
            tiles.append({
                "x": int(px[0]), "y": int(px[1]),
                "source": tile.get("src", [0, 0]),
                "tile_id": tile.get("t", -1),
                "flip": tile.get("f", 0),
                "alpha": tile.get("a", 1.0)
            })
        entities = []
        for entity in layer.get("entityInstances", []):
            px = entity.get("px", [0, 0])
            entities.append({
                "id": entity.get("__identifier", "Unknown"),
                "x": int(px[0]), "y": int(px[1]),
                "width": int(entity.get("width", 0)),
                "height": int(entity.get("height", 0)),
                "fields": {field.get("__identifier", ""): field.get("__value")
                           for field in entity.get("fieldInstances", [])}
            })
        layers.append({
            "name": layer.get("__identifier", "Layer"),
            "type": layer.get("__type", "Unknown"),
            "grid_size": int(layer.get("__gridSize", 16)),
            "tiles": tiles,
            "entities": entities
        })
    return {
        "format": "emberwild.ldtk-layout.v1",
        "identifier": source.get("identifier", source.get("__identifier", "UnnamedLevel")),
        "iid": source.get("iid", ""),
        "pixel_width": int(source.get("pxWid", 0)),
        "pixel_height": int(source.get("pxHei", 0)),
        "world_depth": source.get("worldDepth", 0),
        "layers": layers
    }

def main():
    if len(sys.argv) != 3:
        raise SystemExit("Usage: convert_export.py INPUT_LEVEL_JSON OUTPUT_LAYOUT_JSON")
    source = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
    result = convert(source)
    target = Path(sys.argv[2])
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(json.dumps(result, indent=2), encoding="utf-8")
    print(f"Converted {result['identifier']}: {len(result['layers'])} layers -> {target}")

if __name__ == "__main__":
    main()
