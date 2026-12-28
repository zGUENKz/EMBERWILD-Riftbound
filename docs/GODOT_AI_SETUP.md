# Godot AI setup for EMBERWILD: Riftbound

This project can use [Godot AI](https://github.com/hi-godot/godot-ai), an editor add-on that exposes the live Godot editor through MCP. It can inspect scenes and nodes, read editor/game logs, run project tests, and perform supported editor operations from a connected AI client.

## Pinned version

- Add-on: Godot AI **4.6.7**
- Source release: https://github.com/hi-godot/godot-ai/releases/tag/v4.6.7
- Compatibility: Godot **4.7+ in the 4.x line**; this project uses Godot 4.8.
- The installer verifies the release ZIP SHA-256 before copying any files.

The add-on is an editor tool, not a gameplay dependency. Do not include it as a runtime feature or add it to the Android game's gameplay scenes.

## Install on Windows

From the repository root, run:

    powershell -ExecutionPolicy Bypass -File .\scripts\install-godot-ai.ps1

Then:

1. Open the project in Godot 4.8.
2. Go to **Project → Project Settings → Plugins**.
3. Enable **Godot AI**.
4. Install uv if needed: https://docs.astral.sh/uv/getting-started/installation/
5. Open the **Godot AI** dock, go to **Clients & Tools**, select **Codex**, and click **Configure**.
6. If Codex was already running, refresh its MCP connections or restart it.

## Requirements and security

- Godot 4.7+ (Godot 4.8 for this project).
- uv, used by the add-on to provision its Python MCP server.
- A supported MCP client. The intended client for this workflow is Codex.
- The add-on can make editor/project changes through MCP. Review proposed file and scene changes as you would any other code change. Keep the editor's local capability endpoint private; do not expose it publicly.

## Android/export note

Godot AI is an editor plugin. Its export plugin is designed to remove its game-helper autoload from exported packs. Still, verify the Android export after enabling the add-on and keep the plugin out of gameplay code. The plugin must be enabled in the Godot Editor on the development machine; adding its source to GitHub alone does not start the local MCP server.

## Uninstall

1. Disable **Godot AI** in **Project → Project Settings → Plugins**.
2. Close Godot.
3. Remove addons/godot_ai/ from the working copy.

The installer intentionally stops if addons/godot_ai/ already exists, so it will not overwrite an existing installation.
