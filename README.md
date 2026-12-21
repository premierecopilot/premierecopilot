<p align="center">
  <a href="https://www.premierecopilot.com/en?utm_source=github&utm_medium=installer">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="media/wordmark-dark.png">
      <img src="media/wordmark-light.png" alt="PremiereCopilot" width="460">
    </picture>
  </a>
</p>

<h3 align="center">Install PremiereCopilot in one line. Built for AI agents.</h3>

<p align="center">The panel for Premiere Pro and DaVinci Resolve that lets Claude, ChatGPT, Codex, Cursor or Gemini edit your timeline.</p>

<p align="center">
  <a href="https://www.premierecopilot.com/en/download?utm_source=github&utm_medium=installer">Download page</a> ·
  <a href="https://github.com/premierecopilot/premiere-pro-mcp">MCP server</a> ·
  <a href="https://github.com/premierecopilot/video-editing-skill">Video editing skill</a> ·
  <a href="https://docs.premierecopilot.com?utm_source=github&utm_medium=installer">Docs</a> ·
  <a href="https://discord.gg/WyBNCbZhBD">Discord</a>
</p>

<p align="center">
  <a href="https://www.premierecopilot.com/en/download?utm_source=github&utm_medium=installer"><img src="media/hero.jpg" alt="PremiereCopilot: AI editing inside Premiere Pro and DaVinci Resolve" width="100%"></a>
</p>

## Install

| | Premiere Pro | DaVinci Resolve |
|---|---|---|
| **macOS** | `curl -fsSL https://www.premierecopilot.com/install.sh \| sh` | `curl -fsSL https://www.davinciclaude.com/install.sh \| sh` |
| **Windows** (PowerShell) | `irm https://www.premierecopilot.com/install.ps1 \| iex` | `irm https://www.davinciclaude.com/install.ps1 \| iex` |
| **Any OS with Node 18+** | `npx -y github:premierecopilot/premierecopilot install` | `npx -y github:premierecopilot/premierecopilot install --davinci` |

Options: `--check` (report only), `--reinstall`, `--mcp claude|codex|gemini|cursor|vscode` (also registers the MCP server). On Windows: `-Check`, `-Reinstall`, `-Mcp claude`, `-DaVinci`.

## Never two panels

Every install starts by looking for the panel everywhere it can live (system and user extension folders, every edition of the panel). If one is found, **nothing is installed**: the panel updates itself, so the script only reports where it is and moves on to the MCP step. If more than one copy is found, it warns and changes nothing.

## What it installs

| | Where | Admin password |
|---|---|---|
| Premiere Pro, macOS | `~/Library/Application Support/Adobe/CEP/extensions/PremiereGPTBeta` | no |
| Premiere Pro, Windows | `%APPDATA%\Adobe\CEP\extensions\PremiereGPTBeta` | no |
| DaVinci Resolve, macOS | `/Library/Application Support/Blackmagic Design/DaVinci Resolve/Workflow Integration Plugins/davinciClaude` | yes (Resolve only reads that system folder) |
| DaVinci Resolve, Windows | `%PROGRAMDATA%\Blackmagic Design\DaVinci Resolve\Support\Workflow Integration Plugins\davinciClaude` | yes |

Plus a working folder in your Documents. Nothing else.

## For AI agents

Follow these steps in order. Never ask for a password; sign-in happens in the user's browser or in the panel.

1. **Check**: run the install command with `--check` (`-Check` on Windows). If the panel is already installed, skip to step 3.
2. **Install**: run the command for the user's system and editor. Tell the user if a password or a Windows prompt is coming.
3. **Connect the MCP server** `https://mcp.premierecopilot.com/mcp` (OAuth, no API key). If it is already in your MCP list, for example added by the [video editing skill](https://github.com/premierecopilot/video-editing-skill) plugin, do not add it again. Otherwise add it with `--mcp <assistant>` or the line for your assistant in [https://www.premierecopilot.com/install.md](https://www.premierecopilot.com/install.md).
4. **Hand over to the user**: restart the editor if it was open, open the panel (Premiere: Window > Extensions > PremiereGPT; Resolve: Workspace > Workflow Integrations > davinciClaude, after setting Preferences > System > General > External scripting using to Local), sign in, then complete the MCP sign-in in the browser.
5. **Verify**: call `premierecopilot_connection_status`.

## Manual download

The signed installers are attached to each [release](https://github.com/premierecopilot/premierecopilot/releases), and on the [download page](https://www.premierecopilot.com/en/download?utm_source=github&utm_medium=installer).

## Uninstall

Delete the folder listed in *What it installs*, then restart the editor.

## Links

| | |
|---|---|
| Website | [premierecopilot.com](https://www.premierecopilot.com/en?utm_source=github&utm_medium=installer) · [davinciclaude.com](https://www.davinciclaude.com/en?utm_source=github&utm_medium=installer) |
| MCP server | [premierecopilot/premiere-pro-mcp](https://github.com/premierecopilot/premiere-pro-mcp) |
| Video editing skill | [premierecopilot/video-editing-skill](https://github.com/premierecopilot/video-editing-skill) |
| Sound effects library | [premierecopilot/sound-effects-library](https://github.com/premierecopilot/sound-effects-library) |
| YouTube | [@PremiereGPT](https://www.youtube.com/@PremiereGPT) |
| Instagram | [@premierecopilot](https://www.instagram.com/premierecopilot) |
| X | [@premierecopilot](https://x.com/premierecopilot) |
| Discord | [Join the community](https://discord.gg/WyBNCbZhBD) |
| Support | admin@premierecopilot.com |

The install scripts are MIT licensed. The PremiereCopilot panel itself is proprietary software, free to start, governed by its [terms](https://www.premierecopilot.com/en/terms?utm_source=github&utm_medium=installer).
