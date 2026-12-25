# Copyright (c) 2026 ready-4-it
# Host weiche for Agents sidebar scrape. Cursor and VS Code never share adapters.

. (Join-Path $PSScriptRoot 'vscode.ps1')
. (Join-Path $PSScriptRoot 'cursor.ps1')
. (Join-Path $PSScriptRoot 'antigravity.ps1')

function Ensure-HudUiaAssemblies {
  if ($script:uiaReady) { return }
  try {
    Add-Type -AssemblyName UIAutomationClient
    Add-Type -AssemblyName UIAutomationTypes
    $script:uiaReady = $true
  } catch {
    $script:uiaReady = $false
  }
}

function Invoke-HudSidebarWeiche($root, [string]$hostId) {
  if ($hostId -eq 'vscode') { return Get-VsCodeSidebarLabel $root }
  return Get-CursorSidebarLabel $root
}

function Invoke-HudSidebarHostUpdate([IntPtr]$agentsHwnd, [string]$hostId) {
  if ($hostId -eq 'antigravity') {
    $script:vsCodeInDone = $false
    $script:vsCodeSelectedChat = ''
    Ensure-HudUiaAssemblies
    if (-not $script:uiaReady) { return }
    try {
      $root = [System.Windows.Automation.AutomationElement]::FromHandle($agentsHwnd)
      if ($null -eq $root) { return }
      if (Get-Command Get-AntigravityNavPoint -ErrorAction SilentlyContinue) {
        $got = Get-AntigravityNavPoint $root
        if (-not [string]::IsNullOrWhiteSpace($got)) {
          $script:sidebarLabel = [string]$got
          $script:sidebarByHost['antigravity'] = $script:sidebarLabel
        }
      }
    } catch { }
    return
  }
  if ($hostId -eq 'cursor') {
    $script:vsCodeInDone = $false
    $script:vsCodeSelectedChat = ''
    Update-CursorSidebarSelection $agentsHwnd
    return
  }
  if ($hostId -eq 'vscode') {
    if (Get-Command Update-AgentsSidebarLabelVscode -ErrorAction SilentlyContinue) {
      Update-AgentsSidebarLabelVscode $agentsHwnd $hostId
    }
    return
  }
  $script:vsCodeInDone = $false
  $script:vsCodeSelectedChat = ''
}

function Get-HudFocusHostExtras([string]$hostId) {
  $side = ''
  if (($hostId -eq 'vscode' -or $hostId -eq 'cursor' -or $hostId -eq 'antigravity') -and $script:sidebarHost -eq $hostId) {
    $side = [string]$script:sidebarLabel
  }
  $chat = if ($hostId -eq 'vscode' -and $script:sidebarHost -eq 'vscode') { [string]$script:vsCodeSelectedChat } elseif ($hostId -eq 'cursor' -and $script:sidebarHost -eq 'cursor') { [string]$script:cursorSelectedTabName } else { '' }
  $sess = if ($hostId -eq 'cursor') { [string]$script:cursorSelectedSessionId } else { '' }
  return @{
    sidebarLabel = $side
    chatTitle = $chat
    selectedSessionId = $sess
  }
}
