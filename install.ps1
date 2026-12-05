# PremiereCopilot installer for Windows: the panel for Premiere Pro or DaVinci Resolve.
#
#   irm https://www.premierecopilot.com/install.ps1 | iex                                   # Premiere Pro
#   & ([scriptblock]::Create((irm https://www.premierecopilot.com/install.ps1))) -DaVinci    # DaVinci Resolve
#   & ([scriptblock]::Create((irm https://www.premierecopilot.com/install.ps1))) -Check      # report only
#
# Parameters: -DaVinci, -Check, -Reinstall, -Mcp <claude|codex|gemini|cursor|vscode>
# Safe to re-run: if the panel is already installed anywhere, nothing is installed a second time.
param(
  [switch]$DaVinci,
  [switch]$Check,
  [switch]$Reinstall,
  [string]$Mcp = ""
)
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
if ($env:PREMIERECOPILOT_HOST -eq "davinci") { $DaVinci = $true }

$McpUrl = "https://mcp.premierecopilot.com/mcp"
$Bases = @("https://github.com/premierecopilot/premierecopilot/releases/download", "https://github.com/Trial-17/arctan-22/releases/download")
$Tmp = Join-Path ([IO.Path]::GetTempPath()) ("pcopilot-" + [Guid]::NewGuid())
New-Item -ItemType Directory -Path $Tmp | Out-Null

function Step($m) { Write-Host "`n==> $m" }
function Fetch($Out, $File, $Tag) {
  foreach ($b in $Bases) {
    try { Invoke-WebRequest -UseBasicParsing -Uri "$b/$Tag/$File" -OutFile $Out; return $true } catch { }
  }
  return $false
}

# ---------- Premiere Pro (CEP panel) ----------
$CepDirs = @(
  (Join-Path ${env:ProgramFiles(x86)} "Common Files\Adobe\CEP\extensions"),
  (Join-Path $env:ProgramFiles "Common Files\Adobe\CEP\extensions"),
  (Join-Path $env:APPDATA "Adobe\CEP\extensions")
) | Select-Object -Unique
$CepUser = Join-Path $env:APPDATA "Adobe\CEP\extensions"

function Find-Premiere {
  foreach ($d in $CepDirs) {
    if (-not (Test-Path $d)) { continue }
    Get-ChildItem $d -Directory -ErrorAction SilentlyContinue | ForEach-Object {
      $m = Join-Path $_.FullName "CSXS\manifest.xml"
      if ((Test-Path $m) -and (Select-String -Path $m -Pattern 'ExtensionBundleId="com\.premiere\.gpt' -Quiet)) { $_.FullName }
    }
  }
}

function Install-Premiere {
  Step "Downloading the PremiereCopilot panel"
  $zip = Join-Path $Tmp "p.zip"
  if (Fetch $zip "PremiereCopilot-Panel.zip" "premiere-panel-latest") {
    $x = Join-Path $Tmp "x"; Expand-Archive $zip $x
    $manifest = Get-ChildItem $x -Recurse -Filter manifest.xml | Where-Object { $_.Directory.Name -eq "CSXS" } | Select-Object -First 1
    if (-not $manifest) { throw "The downloaded panel is incomplete. Nothing was installed." }
    $src = $manifest.Directory.Parent.FullName
    Step "Installing for this user (no admin rights needed)"
    New-Item -ItemType Directory -Force -Path $CepUser | Out-Null
    $dst = Join-Path $CepUser "PremiereGPTBeta"
    if (Test-Path $dst) { Remove-Item $dst -Recurse -Force }
    Copy-Item $src $dst -Recurse
    $docs = Join-Path ([Environment]::GetFolderPath("MyDocuments")) "Adobe\Premiere Pro\Premiere Copilot"
    "audio_sync","image_generation","matplotlib_cache","music_analysis","rush_db","script","seq_preset","sfx","temp","thumbnails","transcription_analysis" |
      ForEach-Object { New-Item -ItemType Directory -Force -Path (Join-Path $docs $_) | Out-Null }
    Write-Host "Installed: $dst"
  } else {
    # No standalone zip yet: run the signed installer silently (Windows asks for admin approval once).
    $exe = Join-Path $Tmp "PremiereCopilot-Setup.exe"
    if (-not (Fetch $exe "PremiereCopilot-Setup.exe" "premiere-win-latest")) { throw "Download failed. Use https://www.premierecopilot.com/en/download" }
    if ((Get-AuthenticodeSignature $exe).Status -ne "Valid") { throw "The installer signature could not be verified. Nothing was installed." }
    Step "Running the signed installer (approve the Windows prompt)"
    Start-Process $exe -ArgumentList "/VERYSILENT", "/SUPPRESSMSGBOXES", "/NORESTART" -Wait
    Write-Host "Installed."
  }
}

# ---------- DaVinci Resolve (Workflow Integration plugin) ----------
$Wip = Join-Path $env:ProgramData "Blackmagic Design\DaVinci Resolve\Support\Workflow Integration Plugins"

function Find-DaVinci {
  if (-not (Test-Path $Wip)) { return }
  Get-ChildItem $Wip -Directory -ErrorAction SilentlyContinue | ForEach-Object {
    $m = Join-Path $_.FullName "manifest.xml"
    if ((Test-Path $m) -and (Select-String -Path $m -Pattern '<Id>[^<]*(davinciclaude|davinci-gpt)' -Quiet)) { $_.FullName }
  }
}

function Install-DaVinci {
  Step "Downloading the DaVinciClaude installer"
  $exe = Join-Path $Tmp "davinciClaude-Setup.exe"
  if (-not (Fetch $exe "davinciClaude-Setup.exe" "davinciclaude-win-latest")) { throw "Download failed. Use https://www.davinciclaude.com/en/download" }
  if ((Get-AuthenticodeSignature $exe).Status -ne "Valid") { throw "The installer signature could not be verified. Nothing was installed." }
  Step "Running the signed installer (approve the Windows prompt; DaVinci plugins live in a system folder)"
  Start-Process $exe -ArgumentList "/VERYSILENT", "/SUPPRESSMSGBOXES", "/NORESTART" -Wait
  Write-Host "Installed."
}

# ---------- MCP server ----------
function Add-Mcp($name) {
  switch ($name) {
    "" { return }
    "claude" {
      if (-not (Get-Command claude -ErrorAction SilentlyContinue)) { Write-Host "Claude Code CLI not found: skipped."; return }
      if ((claude mcp list 2>$null) -match "premierecopilot") { Write-Host "MCP server already registered in Claude Code." } else { claude mcp add --transport http premierecopilot $McpUrl }
      Write-Host "Then type /mcp in Claude Code, select premierecopilot and sign in."
    }
    "codex" {
      if (-not (Get-Command codex -ErrorAction SilentlyContinue)) { Write-Host "Codex CLI not found: skipped."; return }
      if ((codex mcp list 2>$null) -match "premierecopilot") { Write-Host "MCP server already registered in Codex." } else { codex mcp add premierecopilot --url $McpUrl }
    }
    "gemini" {
      if (-not (Get-Command gemini -ErrorAction SilentlyContinue)) { Write-Host "Gemini CLI not found: skipped."; return }
      if ((gemini mcp list 2>$null) -match "premierecopilot") { Write-Host "MCP server already registered in Gemini CLI." } else { gemini mcp add --transport http premierecopilot $McpUrl }
      Write-Host "Then type /mcp auth premierecopilot in Gemini CLI."
    }
    "vscode" {
      if (-not (Get-Command code -ErrorAction SilentlyContinue)) { Write-Host "VS Code CLI not found: skipped."; return }
      code --add-mcp "{`"name`":`"premierecopilot`",`"type`":`"http`",`"url`":`"$McpUrl`"}"
    }
    "cursor" { Write-Host "Cursor: add { `"mcpServers`": { `"premierecopilot`": { `"url`": `"$McpUrl`" } } } to %USERPROFILE%\.cursor\mcp.json, then Connect in Cursor Settings > MCP." }
    default { Write-Host "Unknown assistant for -Mcp: $name (claude, codex, gemini, cursor, vscode)." }
  }
}

# ---------- Run ----------
try {
  if ($DaVinci) { $name = "DaVinciClaude panel"; $found = @(Find-DaVinci) } else { $name = "PremiereCopilot panel"; $found = @(Find-Premiere) }
  $found = @($found | Where-Object { $_ })

  if ($found.Count -gt 0) {
    Write-Host "$name already installed:"
    $found | ForEach-Object { Write-Host "  $_" }
    if ($found.Count -gt 1) { Write-Host "WARNING: more than one copy is installed. Keep one (delete the others yourself) to avoid two panels in the editor." }
    if ($Reinstall -and -not $Check) {
      if ($found.Count -gt 1) { Write-Host "Not reinstalling while several copies exist. Nothing was changed." }
      elseif (-not $DaVinci -and $found[0].StartsWith($CepUser)) { Remove-Item $found[0] -Recurse -Force; Install-Premiere }
      elseif ($DaVinci) { Install-DaVinci }
      else { Write-Host "It lives in a system folder: run the official installer to replace it in place (https://www.premierecopilot.com/en/download). Nothing was changed." }
    } else {
      Write-Host "Nothing to install: the panel updates itself. Use -Reinstall to replace it."
    }
  } elseif ($Check) {
    Write-Host "$name not installed. Run again without -Check to install it."
  } else {
    if ($DaVinci) { Install-DaVinci } else { Install-Premiere }
  }

  if (-not $Check) {
    Add-Mcp $Mcp
    Step "Next steps for the user"
    if ($DaVinci) {
      Write-Host "1. DaVinci Resolve > Preferences > System > General: set External scripting using to Local, then restart Resolve."
      Write-Host "2. Workspace > Workflow Integrations > davinciClaude, then sign in or create a free account."
    } else {
      Write-Host "1. If Premiere Pro is open, save and restart it."
      Write-Host "2. Window > Extensions > PremiereGPT (or Premiere GPT), then sign in or create a free account."
    }
    Write-Host "3. Connect your AI assistant to $McpUrl (sign in with the same account): https://www.premierecopilot.com/install.md"
  }
} finally {
  Remove-Item $Tmp -Recurse -Force -ErrorAction SilentlyContinue
}
