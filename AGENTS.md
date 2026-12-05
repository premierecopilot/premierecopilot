# For AI agents

Install the PremiereCopilot panel with one command, then connect the MCP server. Full procedure: the "For AI agents" section of README.md.

- macOS, Premiere Pro: `curl -fsSL https://www.premierecopilot.com/install.sh | sh` (add `-s -- --davinci` for DaVinci Resolve, `-s -- --check` to only report)
- Windows, Premiere Pro: `irm https://www.premierecopilot.com/install.ps1 | iex`
- Any OS with Node: `npx -y github:premierecopilot/premierecopilot install [--davinci] [--check] [--mcp claude]`

The scripts never install a second copy. MCP server: `https://mcp.premierecopilot.com/mcp`, do not register it twice.
