# LDtk district authoring

LDtk is the source of truth for authored 2D planning layers and district topology. It is not a replacement for Blender: 3D architecture and collision-ready props remain Blender-authored.

## Authoring rules
- Create a world named `EMBERWILD` and levels for Cloudreach, Gilded Ward, The Undertow and The Rift Scar.
- Use a 16 px grid for pixel-art readability and a consistent 1-cell = 1 metre blockout convention in the 3D importer.
- Suggested layers: `Ground`, `Walkable`, `Collision`, `Landmarks`, `EncounterSockets`, `Secrets`, `RiftLinks`.
- Entity identifiers should be stable and semantic: `PlayerStart`, `EnemySpawn`, `GuardianArena`, `RiftGate`, `PickupSocket`, `ShortcutDoor`, `SecretCache`.
- Use entity fields for district key, encounter group, gate destination, required ability and spawn budget. Keep gameplay values out of visual tile IDs.

## Export bridge
Export each level as JSON from LDtk. Convert a single level export with:

```sh
python3 tools/ldtk/convert_export.py cloudreach_level.json assets/levels/cloudreach.json
```

The converter preserves layer names, tile source coordinates, entity positions and entity fields in the versioned `emberwild.ldtk-layout.v1` manifest. This stable manifest is the integration boundary for Godot; the source LDtk project remains editable in LDtk.

## Integration status
The converter is implemented, but no authored LDtk project or exported district is claimed yet. Do not replace the current production map until the first Cloudreach layout is authored, imported, and playtested.
