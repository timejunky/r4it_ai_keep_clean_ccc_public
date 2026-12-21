# Copyright (c) 2026 ready-4-it
# Cursor sidebar weiche: never scrape sidebar text for a label.
# Cursor Agents exposes the active chat session UUID on the selected TabItem
# AutomationId (`tab-chat-title-pane-<n>-<sessionId>`).

$script:cursorSelectedSessionId = ''
$script:cursorSelectedSessionHwnd = [IntPtr]::Zero

function Get-CursorSidebarLabel($root) {
  return ''
}

function Get-CursorSessionIdFromTabAutomationId([string]$aid) {
  if ([string]::IsNullOrWhiteSpace($aid)) { return '' }
  if ($aid -match '^tab-chat-title-pane-\d+-([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}|bc-[0-9a-f-]{8,})$') {
    return $matches[1]
  }
  return ''
}

function Get-CursorSelectedSessionId($root) {
  if ($null -eq $root) { return '' }
  try {
    $ctCond = New-Object System.Windows.Automation.PropertyCondition(
      [System.Windows.Automation.AutomationElement]::ControlTypeProperty,
      [System.Windows.Automation.ControlType]::TabItem
    )
    $tabs = $root.FindAll([System.Windows.Automation.TreeScope]::Descendants, $ctCond)
    if ($null -eq $tabs -or $tabs.Count -eq 0) { return '' }
    $fallback = ''
    $selectedHit = ''
    foreach ($t in $tabs) {
      $aid = ''
      try { $aid = [string]$t.Current.AutomationId } catch { continue }
      $sid = Get-CursorSessionIdFromTabAutomationId $aid
      if (-not $sid) { continue }
      if (-not $fallback) { $fallback = $sid }
      $isSel = $false
      try {
        $isSel = [bool]$t.GetCurrentPropertyValue([System.Windows.Automation.SelectionItemPattern]::IsSelectedProperty)
      } catch { }
      if ($isSel) {
        $hasFocus = $false
        try { $hasFocus = [bool]$t.Current.HasKeyboardFocus } catch { }
        if ($hasFocus) { return $sid }
        if (-not $selectedHit) { $selectedHit = $sid }
      }
    }
    if ($selectedHit) { return $selectedHit }
    return $fallback
  } catch {
    return ''
  }
}

function Update-CursorSidebarSelection([IntPtr]$agentsHwnd) {
  if ($script:cursorSelectedSessionHwnd -ne $agentsHwnd) {
    $script:cursorSelectedSessionHwnd = $agentsHwnd
    $script:cursorSelectedSessionId = ''
  }
  if (Get-Command Ensure-HudUiaAssemblies -ErrorAction SilentlyContinue) { Ensure-HudUiaAssemblies }
  if (-not $script:uiaReady) { return }
  try {
    $root = [System.Windows.Automation.AutomationElement]::FromHandle($agentsHwnd)
    if ($null -eq $root) { return }
    $got = [string](Get-CursorSelectedSessionId $root)
    if (-not [string]::IsNullOrWhiteSpace($got)) {
      $script:cursorSelectedSessionId = $got
    }
  } catch { }
}
