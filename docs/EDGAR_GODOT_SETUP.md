# Edgar.Godot Setup

## Purpose

Edgar.Godot is an editor-assisted, seed-driven room-layout generator. It combines a designed room graph with handcrafted room templates, then produces alternate layouts while preserving required connections. It is a candidate tool for EMBERWILD's future district/room generation. It does not replace our run seed, loot tables, encounter rules, Safezone placement rules, or progression logic.

## Compatibility and pin

- Engine: Godot 4.8 (upstream documents opening its examples in Godot 4.8).
- Edition: GDScript kernel; no .NET project conversion is required.
- Upstream: https://github.com/RickyYCheng/Edgar.Godot
- Pinned commit: \`beb000a71a36d2503ad9f950b445c03e97e7c073\`
- Plugin version: 0.7.0.
- License: MIT (upstream add-on LICENSE).

## Install

From the repository root in PowerShell:

\`\`\`powershell
.\\scripts\\install-edgar-godot.ps1
\`\`\`

The installer requires Git for Windows, checks out the pinned upstream commit, copies only \`addons/edgar.godot\`, verifies the checkout SHA and enables the editor plugin in \`project.godot\`. It refuses to overwrite an existing add-on directory. To update, back up and remove the existing directory first, then update the pinned commit in the installer deliberately.

Restart/reopen Godot 4.8 if the plugin does not appear immediately. Check **Project → Project Settings → Plugins** and confirm **Edgar.Godot** is enabled.

## Project integration boundary

- Keep current combat, enemy AI, loot, save, and run-progression systems authoritative.
- Use Edgar only after a separate prototype proves it can produce the required room graph and room placements for our 2.5D/isometric-inspired game.
- Author room templates with explicit door/connector metadata and gameplay tags (entry, combat, elite, boss, Safezone, reward).
- Feed the existing run seed into Edgar; do not let the add-on generate an independent untracked seed.
- Validate connectivity, reachable objectives, spawn clearance, mobile performance, and fallback behavior before any production scene uses generated layouts.
- The upstream built-in renderer is 2D. Our 3D/2.5D presentation requires a project-owned renderer/placement adapter; Edgar does not automatically render our current 3D scenes.

## Deferred candidates

LimboAI 1.9.0 has a Godot 4.8 build, but its GDExtension distribution requires matching editor and Android runtime binaries. Do not add it to the production project until the Windows editor binary and Android export libraries are packaged and verified together.

GUT's documented 9.7.1 line targets Godot 4.7.x and 9.6.1 targets 4.6.x. It is not enabled against this Godot 4.8 project until upstream explicitly validates a compatible release.

Phantom Camera is deferred: the project already has a camera implementation, and adding a second camera framework is not justified until a concrete camera requirement is identified.

## Validation

After installation, open Godot 4.8 and confirm the Edgar editor dock loads. Do not add Edgar renderers to gameplay scenes yet. Run the repository's normal import/parse/smoke-test workflow after the add-on has been installed.
