# ChatGPT Web Tunnel for EMBERWILD: Riftbound

This project vendors **ChatGPT Web Tunnel for Godot AI v0.3.0** (MIT), an unofficial editor add-on by Misza666. It connects the local Godot AI HTTP MCP endpoint to ChatGPT through OpenAI Secure MCP Tunnel.

## Compatibility checked

- Godot: project targets **4.8**; upstream add-on was tested with Godot 4.7 on Windows x64.
- Godot AI: project pins **4.6.7**. The add-on's required API calls were checked against that release:
  - `McpClientConfigurator.http_port()` / `http_url()`
  - `McpTransportCapability.read_for_http_port()`
- ChatGPT Web Tunnel upstream release: **v0.3.0**.
- Automatic `tunnel-client` installation: Windows x64 only.
- This is an editor-only add-on. It does not add gameplay systems or Android runtime dependencies.

The Godot AI 4.6.7 API paths and methods used by this add-on exist in the pinned release. However, the upstream tunnel add-on itself was not runtime-tested against Godot AI 4.6.7 or Godot 4.8 in this repository. Treat first launch as an integration test and review the Godot Output panel.

## Install

1. Pull the latest `main` branch.
2. If `addons/godot_ai/` is not present in your working copy, run the existing installer from the project root:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\install-godot-ai.ps1
   ```

3. Open the project in Godot 4.8.
4. Go to **Project → Project Settings → Plugins**.
5. Enable **Godot AI** first and wait for its local MCP server to start.
6. Enable **ChatGPT Web Tunnel for Godot AI**.
7. Open the **ChatGPT Web** dock on the right.

Do not enable the tunnel add-on before Godot AI is installed. Its scripts intentionally integrate with Godot AI's local API.

## Configure the secure tunnel

1. In the ChatGPT Web dock, click **Install / Update**. The add-on downloads the official OpenAI `tunnel-client` release and verifies its SHA-256 against OpenAI's published `SHA256SUMS.txt` before extracting it.
2. Click **Platform Tunnels** and create a tunnel in the OpenAI Platform. Copy its Tunnel ID.
3. Create a dedicated **Runtime API key** with only the tunnel permissions needed to run/use the tunnel. Do not use an Admin API key as the long-running runtime key.
4. Paste the Tunnel ID and Runtime API key into the dock.
5. Confirm the Godot AI server is running, then click **Start**. Wait until the dock reports **Ready**.
6. In ChatGPT Web, open **Plugins → + → Add custom MCP server**, choose **Tunnel**, select/paste the same Tunnel ID, configure the connection as instructed by ChatGPT, acknowledge the risk notice, and create the app. Start a new chat and select the app with `@`.

The dock's **ChatGPT Setup** shortcut may open a legacy setup route; if it does, navigate to the Plugins page and follow step 6 manually.

## ChatGPT plan availability

OpenAI's current Help Center says custom MCP server connections are available for ChatGPT Business and Enterprise/Edu workspaces on ChatGPT Web. Free accounts are not listed as eligible. If **Add custom MCP server** or the Tunnel connection option is missing, the account/workspace may not have permission; installing the Godot add-on does not grant that ChatGPT-side entitlement.

Custom MCP connections are **web-only**, not available in the ChatGPT mobile app. You can configure the connection in a desktop/mobile browser at ChatGPT Web if the account is eligible.

## Security boundaries

- The add-on is unofficial and is not affiliated with OpenAI or Godot AI.
- The Godot AI HTTP MCP endpoint is forwarded through the Secure MCP Tunnel. Godot AI's internal WebSocket port **9500 is not exposed**.
- The Godot AI HTTP bearer capability rotates when its server restarts. The add-on reads the current capability and passes it to the child process through an environment variable; it is not placed in command-line arguments or project files.
- The Runtime API key is held in memory by the dock and passed to the child process via `CONTROL_PLANE_API_KEY`; it is not persisted by this add-on.
- The Tunnel ID is stored as per-project editor metadata.
- Health/admin endpoints bind to loopback (`127.0.0.1`).
- Review the add-on's permissions and source before enabling it. The MCP tools exposed by Godot AI can inspect and modify project/editor content. Keep the tunnel ID and API key private.
- Never commit local keys, tunnel credentials, capability records, tunnel-client binaries, or logs.

## Diagnostics and troubleshooting

Use **Run diagnostics** in the dock. It reports client installation/version, managed and external process IDs, Godot AI MCP reachability, capability availability (not its value), tunnel health/readiness, and sanitized log lines.

Common checks:

- **Capability not found:** start the Godot AI server in its dock, then retry Start.
- **HTTP 401:** restart Godot AI, then retry; the tunnel should also detect capability rotation and restart.
- **Tunnel not ready:** verify Tunnel ID, Runtime API key permissions, tunnel status in Platform, and the tunnel-client log.
- **ChatGPT cannot add the tunnel:** confirm the account/workspace supports custom MCP servers and that the ChatGPT app is configured with the same Tunnel ID.
- **Install / Update unavailable:** automatic binary installation is Windows x64 only. Use the official OpenAI tunnel-client release page on other platforms.

## Uninstall

1. Stop the tunnel in the ChatGPT Web dock.
2. Disable **ChatGPT Web Tunnel for Godot AI** in Project Settings → Plugins.
3. Close Godot and remove `addons/chatgpt_web_tunnel/`.
4. Keep or remove `addons/godot_ai/` independently; it is used by the Godot AI workflow.

## Upstream

- Source: https://github.com/michaltomczykowski/godot-ai-chatgpt-web-tunnel
- Release: https://github.com/michaltomczykowski/godot-ai-chatgpt-web-tunnel/releases/tag/v0.3.0
- Upstream SHA-256: `316502af25a1cb23e269def2d597fdb9a028487d18bf78fd67de60c4899be2c2`
- License: MIT; see `addons/chatgpt_web_tunnel/LICENSE`.
