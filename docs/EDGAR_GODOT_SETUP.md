# Edgar.Godot Integration

## Purpose and compatibility

Edgar.Godot is a seed-driven room-layout generator that combines a room graph with room templates, then solves alternate spatial arrangements while preserving the graph's required connections.

- Engine: Godot 4.8.
- Edition: GDScript kernel; no .NET project conversion or native extension.
- Upstream: https://github.com/RickyYCheng/Edgar.Godot
- Pinned version: 0.7.0.
- Pinned upstream commit: `beb000a71a36d2503ad9f950b445c03e97e7c073`.
- License: MIT; see [the bundled license](third_party/edgar-godot/LICENSE).

## Install

On Windows, run from the repository root in PowerShell:

```powershell
.\scripts\install-edgar-godot.ps1
```

On Linux or macOS:

```bash
bash scripts/install-edgar-godot.sh
```

Both installers verify the pinned upstream commit, install only `addons/edgar.godot`, and refuse to overwrite an existing add-on directory. The add-on directory is intentionally ignored by Git. Both GitHub validation and Android APK workflows install the same pinned version before importing the project.

After local installation, reopen the project in Godot 4.8 and confirm **Edgar.Godot** is enabled under **Project → Project Settings → Plugins**.

## Current game integration

The first runtime integration is deliberately bounded:

- `EmberRogueliteRun` remains authoritative for run seeds, room identities, graph topology, stage progression, SAFE/Guardian rules, merchant and miniboss assignment, loot, encounters and save data.
- `EmberRogueliteEdgarLayout` builds a deterministic spanning tree from the authoritative room graph, inserts two-door passage nodes, and supplies three four-door chamber templates plus one passage template to Edgar.Godot.
- The existing map seed (combined with the stage index and normalized to Edgar's 32-bit seed input) drives deterministic spatial placement.
- Edgar's room and passage bounds are mapped to the game's XZ plane. Gameplay shortcut edges not included in the spanning tree remain active and are rendered as secondary connectors. The existing 3D stage builder continues to render floors, landmarks, encounter regions and loot.
- If the add-on is unavailable or returns an invalid/overlapping layout, the previous deterministic placement algorithm remains as a safe fallback.

This is the first layout-generation slice, not the final environment generator. Handcrafted 3D room scenes, distinct room geometry, door-specific corridor meshes, room streaming and richer biome dressing remain separate follow-up work. The upstream built-in renderer is 2D; EMBERWILD uses its own 3D placement/rendering adapter.

## Validation requirements

CI imports the pinned add-on, parses all scripts and runs smoke tests that check:
- Edgar is the active layout backend when installed.
- Every required campaign room is present.
- The same seed reconstructs the same room positions.
- Different seeds can produce different spatial layouts.
- The existing gameplay smoke tests continue to pass.

Android export additionally validates the APK archive and signature. Device performance and visual clearance still require the normal real-device test.

## Deferred candidates

LimboAI remains deferred until matching Godot 4.8 Windows editor and Android runtime GDExtension binaries can be packaged and validated together. GUT remains deferred until its upstream release explicitly supports Godot 4.8. Phantom Camera remains deferred because the project already has a camera implementation and no concrete requirement justifies adding another camera framework.
