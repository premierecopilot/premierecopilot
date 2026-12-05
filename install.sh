#!/bin/sh
# PremiereCopilot installer for macOS: the panel for Premiere Pro or DaVinci Resolve, without an installer window.
#
#   curl -fsSL https://www.premierecopilot.com/install.sh | sh                     # Premiere Pro
#   curl -fsSL https://www.premierecopilot.com/install.sh | sh -s -- --davinci     # DaVinci Resolve
#   curl -fsSL https://www.premierecopilot.com/install.sh | sh -s -- --check       # report only, change nothing
#
# Options: --premiere (default) | --davinci, --check, --reinstall, --mcp <claude|codex|gemini|cursor|vscode>
# Safe to re-run: if the panel is already installed anywhere, nothing is installed a second time.
set -eu

HOST="${PREMIERECOPILOT_HOST:-premiere}"
CHECK=0; REINSTALL=0; MCP=""
MCP_URL="https://mcp.premierecopilot.com/mcp"
RELEASES="https://github.com/premierecopilot/premierecopilot/releases/download"
LEGACY="https://github.com/Trial-17/arctan-22/releases/download"

while [ $# -gt 0 ]; do
  case "$1" in
    --premiere) HOST=premiere ;;
    --davinci) HOST=davinci ;;
    --check) CHECK=1 ;;
    --reinstall) REINSTALL=1 ;;
    --mcp) MCP="${2:-}"; shift ;;
    --mcp=*) MCP="${1#--mcp=}" ;;
    -h|--help) sed -n '2,10p' "$0" 2>/dev/null || true; exit 0 ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done

say() { printf '%s\n' "$*"; }
step() { printf '\n==> %s\n' "$*"; }
fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

[ "$(uname -s)" = "Darwin" ] || fail "This script is for macOS. On Windows run: irm https://www.premierecopilot.com/install.ps1 | iex"
command -v curl >/dev/null || fail "curl is required."

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# Download the first URL that answers (new home first, legacy release host as fallback).
fetch() { # fetch <output> <file name> <tag>
  for base in "$RELEASES" "$LEGACY"; do
    if curl -fsSL -o "$1" "$base/$3/$2" 2>/dev/null; then return 0; fi
  done
  return 1
}

# ---------- Premiere Pro (CEP panel) ----------
CEP_SYS="${PC_CEP_SYS:-/Library/Application Support/Adobe/CEP/extensions}"   # PC_CEP_SYS: tests only
CEP_USER="$HOME/Library/Application Support/Adobe/CEP/extensions"
DOCS_PREMIERE="$HOME/Documents/Adobe/Premiere Pro/Premiere Copilot"

find_premiere() { # prints every installed copy of the panel, any variant, any location
  for dir in "$CEP_SYS" "$CEP_USER"; do
    [ -d "$dir" ] || continue
    for ext in "$dir"/*; do
      m="$ext/CSXS/manifest.xml"
      [ -f "$m" ] || continue
      if grep -qi 'ExtensionBundleId="com\.premiere\.gpt' "$m"; then say "$ext"; fi
    done
  done
}

install_premiere() {
  step "Downloading the PremiereCopilot panel"
  fetch "$TMP/p.zip" "PremiereCopilot-Panel.zip" "premiere-panel-latest" && {
    mkdir -p "$TMP/x"; ditto -x -k "$TMP/p.zip" "$TMP/x"
    SRC="$(dirname "$(dirname "$(find "$TMP/x" -path '*CSXS/manifest.xml' | head -1)")")"
  } || {
    # No standalone zip yet: take the panel out of the signed, notarized installer without running it.
    fetch "$TMP/p.pkg" "PremiereCopilot-Installer-Mac-ARM.pkg" "premiere-mac-latest" || fail "Download failed. Check your connection, or use https://www.premierecopilot.com/en/download"
    pkgutil --check-signature "$TMP/p.pkg" >/dev/null 2>&1 || fail "The installer signature could not be verified. Nothing was installed."
    pkgutil --expand-full "$TMP/p.pkg" "$TMP/x" >/dev/null
    SRC="$(find "$TMP/x" -type d -name PremiereGPTBeta -path '*Payload*' | head -1)"
  }
  [ -n "$SRC" ] && [ -f "$SRC/CSXS/manifest.xml" ] || fail "The downloaded panel is incomplete. Nothing was installed."
  step "Installing for this user (no admin password needed)"
  mkdir -p "$CEP_USER"
  rm -rf "$CEP_USER/PremiereGPTBeta.new"
  cp -R "$SRC" "$CEP_USER/PremiereGPTBeta.new"
  rm -rf "$CEP_USER/PremiereGPTBeta"
  mv "$CEP_USER/PremiereGPTBeta.new" "$CEP_USER/PremiereGPTBeta"
  for f in audio_sync image_generation matplotlib_cache music_analysis rush_db script seq_preset sfx temp thumbnails transcription_analysis; do
    mkdir -p "$DOCS_PREMIERE/$f"
  done
  say "Installed: $CEP_USER/PremiereGPTBeta"
}

# ---------- DaVinci Resolve (Workflow Integration plugin) ----------
WIP="/Library/Application Support/Blackmagic Design/DaVinci Resolve/Workflow Integration Plugins"

find_davinci() {
  [ -d "$WIP" ] || return 0
  for p in "$WIP"/*; do
    m="$p/manifest.xml"
    [ -f "$m" ] || continue
    if grep -qiE '<Id>[^<]*(davinciclaude|davinci-gpt)' "$m"; then say "$p"; fi
  done
}

install_davinci() {
  arch="ARM"; [ "$(uname -m)" = "x86_64" ] && arch="Intel"
  step "Downloading the DaVinciClaude installer ($arch)"
  fetch "$TMP/d.pkg" "davinciClaude-Installer-Mac-$arch.pkg" "davinciclaude-mac-latest" || fail "Download failed. Use https://www.davinciclaude.com/en/download"
  pkgutil --check-signature "$TMP/d.pkg" >/dev/null 2>&1 || fail "The installer signature could not be verified. Nothing was installed."
  # Resolve only loads plugins from a system folder, so this one needs the admin password.
  if [ "$(id -u)" = "0" ] || sudo -n true 2>/dev/null; then
    step "Installing (system folder)"
    sudo installer -pkg "$TMP/d.pkg" -target / >/dev/null
    say "Installed: $WIP/davinciClaude"
  else
    cp "$TMP/d.pkg" "$HOME/Downloads/davinciClaude-Installer.pkg"
    open "$HOME/Downloads/davinciClaude-Installer.pkg"
    say "The installer is open: click through it and enter your Mac password (DaVinci plugins live in a system folder)."
  fi
}

# ---------- MCP server ----------
add_mcp() {
  case "$1" in
    "") return 0 ;;
    claude)
      command -v claude >/dev/null || { say "Claude Code CLI not found: skipped."; return 0; }
      if claude mcp list 2>/dev/null | grep -qi premierecopilot; then say "MCP server already registered in Claude Code."; else claude mcp add --transport http premierecopilot "$MCP_URL"; fi
      say "Then type /mcp in Claude Code, select premierecopilot and sign in." ;;
    codex)
      command -v codex >/dev/null || { say "Codex CLI not found: skipped."; return 0; }
      if codex mcp list 2>/dev/null | grep -qi premierecopilot; then say "MCP server already registered in Codex."; else codex mcp add premierecopilot --url "$MCP_URL"; fi ;;
    gemini)
      command -v gemini >/dev/null || { say "Gemini CLI not found: skipped."; return 0; }
      if gemini mcp list 2>/dev/null | grep -qi premierecopilot; then say "MCP server already registered in Gemini CLI."; else gemini mcp add --transport http premierecopilot "$MCP_URL"; fi
      say "Then type /mcp auth premierecopilot in Gemini CLI." ;;
    vscode)
      command -v code >/dev/null || { say "VS Code CLI not found: skipped."; return 0; }
      code --add-mcp "{\"name\":\"premierecopilot\",\"type\":\"http\",\"url\":\"$MCP_URL\"}" ;;
    cursor)
      say "Cursor: add { \"mcpServers\": { \"premierecopilot\": { \"url\": \"$MCP_URL\" } } } to ~/.cursor/mcp.json, then Connect in Cursor Settings > MCP." ;;
    *) say "Unknown assistant for --mcp: $1 (claude, codex, gemini, cursor, vscode)." ;;
  esac
}

# ---------- Run ----------
if [ "$HOST" = "davinci" ]; then NAME="DaVinciClaude panel"; FOUND="$(find_davinci)"; else NAME="PremiereCopilot panel"; FOUND="$(find_premiere)"; fi

if [ -n "$FOUND" ]; then
  say "$NAME already installed:"
  printf '%s\n' "$FOUND" | sed 's/^/  /'
  if [ "$(printf '%s\n' "$FOUND" | wc -l | tr -d ' ')" -gt 1 ]; then
    say "WARNING: more than one copy is installed. Keep one (delete the others yourself) to avoid two panels in the editor."
  fi
  COUNT="$(printf '%s\n' "$FOUND" | wc -l | tr -d ' ')"
  if [ "$REINSTALL" = 1 ] && [ "$CHECK" = 0 ] && [ "$COUNT" -gt 1 ]; then
    say "Not reinstalling while several copies exist. Nothing was changed."
  elif [ "$REINSTALL" = 1 ] && [ "$CHECK" = 0 ]; then
    case "$FOUND" in
      "$CEP_USER"/*) [ "$HOST" = premiere ] && { rm -rf "$FOUND"; install_premiere; } ;;
      *) say "It lives in a system folder: run the official installer to replace it in place (https://www.premierecopilot.com/en/download). Nothing was changed." ;;
    esac
  else
    say "Nothing to install: the panel updates itself. Use --reinstall to replace a user-folder copy."
  fi
elif [ "$CHECK" = 1 ]; then
  say "$NAME not installed. Run again without --check to install it."
else
  if [ "$HOST" = "davinci" ]; then install_davinci; else install_premiere; fi
fi

[ "$CHECK" = 1 ] || add_mcp "$MCP"

if [ "$CHECK" = 0 ]; then
  step "Next steps for the user"
  if [ "$HOST" = "davinci" ]; then
    say "1. DaVinci Resolve > Preferences > System > General: set External scripting using to Local, then restart Resolve."
    say "2. Workspace > Workflow Integrations > davinciClaude, then sign in or create a free account."
  else
    say "1. If Premiere Pro is open, save and restart it."
    say "2. Window > Extensions > PremiereGPT (or Premiere GPT), then sign in or create a free account."
  fi
  say "3. Connect your AI assistant to $MCP_URL (sign in with the same account): https://www.premierecopilot.com/install.md"
fi
