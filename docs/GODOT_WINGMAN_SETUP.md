# Godot Wingman setup

This project vendors **Godot Wingman 0.6.3** (Godot editor add-on) from the upstream project:
https://github.com/Godot-Wingman/godot-wingman

- Upstream add-on source commit: `3649d429e0ca42a3e736f33a541089b9c2d8eca4`
- License: AGPL-3.0; the upstream license is preserved at `addons/godot_wingman/LICENSE`.
- Supported engine: Godot 4.5+, including Godot 4.8.
- Editor-only: the add-on is excluded from exported games by its `.gdignore` and export filter. It does not add gameplay features or runtime dependencies.

## What it does

Wingman provides a local MCP server and a Godot Editor add-on. Once both sides are installed and connected, an MCP-compatible AI client can inspect the open project, read and edit scenes/scripts, run the game, send input, inspect errors and capture screenshots. Scene/editor changes are tracked by the add-on and can be undone.

## 1. Install the local companion program (Windows)

The repository contains the Godot add-on, but the companion MCP server must be installed separately on the Windows PC that runs Godot.

Open PowerShell and run the official upstream installer:

```powershell
irm https://raw.githubusercontent.com/Godot-Wingman/godot-wingman/main/install/install.ps1 | iex
```

The installer checks the downloaded release with SHA-256, installs the program and configures supported AI clients it detects. Read the upstream installer first if you want to inspect it before running it:
https://github.com/Godot-Wingman/godot-wingman/blob/main/install/install.ps1

After installation, verify the program:

```powershell
godot-wingman doctor
godot-wingman setup --status
```

Restart the AI client after setup so it reloads its MCP server configuration.

## 2. Open the project in Godot

1. Pull the latest `main` branch.
2. Open the project in Godot 4.8.
3. The project enables `res://addons/godot_wingman/plugin.cfg` in `project.godot`.
4. Confirm **Godot Wingman** appears in the right-side dock, next to the Inspector.
5. Open the panel and choose **Connect AI apps**. Connect the AI client installed in step 1.

## 3. Permission and safety settings

**Use Ask first / `--mode confirm` for initial sessions.** The upstream server's default mode is `full`, which allows all enabled tools to make changes without a per-change approval dialog.

For clients where you edit the MCP configuration manually, pass:

```json
{
  "mcpServers": {
    "godot-wingman": {
      "command": "godot-wingman",
      "args": ["--mode", "confirm"]
    }
  }
}
```

If the client was configured automatically, open the Godot Wingman panel's AI apps settings and set that client to **Ask first** before allowing it to edit the project. The stricter of the client and editor permission modes applies.

Wingman can read project files, scenes, scripts, screenshots and runtime logs through its tools. That information is sent to the AI provider used by the connected client, under that provider's data policies. Keep credentials and private project material out of prompts and attachments unless intended.

## 4. Important connection limitation

Godot Wingman is a **local stdio MCP server**. It works with MCP clients that can launch local programs (the upstream project lists Codex, Claude, Cursor, Windsurf, Antigravity, Kimi Code, Qwen Code, Grok Build, Hermes and VS Code/GitHub Copilot). Installing this add-on does **not** connect the current ChatGPT mobile app or automatically connect ChatGPT Web.

The separately installed **ChatGPT Web Tunnel for Godot AI** is a different integration and is not the local stdio transport used by Wingman. Do not assume that configuring one makes the other connected.

## 5. Export and APK impact

Wingman is an editor tool. Its add-on is excluded from exported games and is not intended to run on Android. It should not change gameplay or the Android APK. The existing Godot import/script and gameplay smoke-test workflow must still pass before merging.

## Upstream references

- Project and feature overview: https://github.com/Godot-Wingman/godot-wingman
- Installation guide: https://github.com/Godot-Wingman/godot-wingman/blob/main/docs/INSTALL.md
- Add-on source: https://github.com/Godot-Wingman/godot-wingman-addon/tree/main/addons/godot_wingman
