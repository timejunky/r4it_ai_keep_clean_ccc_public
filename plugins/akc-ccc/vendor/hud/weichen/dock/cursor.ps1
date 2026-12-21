# Copyright (c) 2026 ready-4-it
# Cursor dock weiche — window-title and process predicates for the Cursor Agents host.
# Job: identify Cursor Agents windows and map Cursor process names to the 'cursor' host ID.
# Caller: weichen/dock/index.ps1

function Test-IsCursorAgentsTitle([string]$t) {
  if ([string]::IsNullOrWhiteSpace($t)) { return $false }
  $trim = $t.Trim()
  # VS Code / VSCodium / Antigravity must never match as Cursor
  if ($trim -like '*Visual Studio Code*' -and $trim -notmatch '^Cursor') { return $false }
  if ($trim -like '*VSCodium*') { return $false }
  if ($trim -like '*Antigravity*') { return $false }
  # A workspace IDE title must not dock.
  # Agents chrome is the product window, with or without a version,
  # or the older "Cursor Agents" title.
  if ($trim -eq 'Cursor Agents' -or $trim -eq 'Grok Build Agents' -or $trim -eq 'Grok Build') { return $true }
  if ($trim -match '^(?:Cursor Agents|Grok Build Agents)(\s*[—\-:].*)?$') { return $true }
  if ($trim -match '^Grok Build \d+\.\d+\.\d+(?:[-+][\w.-]+)?$') { return $true }
  # Bare "Agents" or "Agents — …" is ambiguous; resolved via process name in the caller.
  return $false
}

function Get-CursorHostFromProcess([string]$name) {
  if ($name -eq 'Cursor') { return 'cursor' }
  return $null
}

function Get-CursorHostFromTitle([string]$t) {
  if ([string]::IsNullOrWhiteSpace($t)) { return $null }
  if (Test-IsCursorAgentsTitle $t) { return 'cursor' }
  return $null
}
