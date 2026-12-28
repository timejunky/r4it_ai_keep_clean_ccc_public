# Copyright (c) 2026 ready-4-it
# Antigravity navigation point: the project name in
# "Chat - Project - Antigravity". Same role as a Cursor project name.
# A truncated window title is not that name.

$script:agNavAt = [int64]0
$script:agNavHwnd = [int64]0
$script:agNavName = ''

function Get-AntigravityProjectFromTitle([string]$title) {
  $t = [string]$title
  if ([string]::IsNullOrWhiteSpace($t)) { return '' }
  $t = $t.Trim()
  if ($t -match '^(Antigravity|Antigravity IDE)$') { return '' }
  $t = [regex]::Replace($t, '\s+-\s+Antigravity(\s+IDE)?\s*$', '')
  if ([string]::IsNullOrWhiteSpace($t)) { return '' }
  $nav = ''
  if ($t.Contains('/')) {
    $nav = ($t -split '\s*/\s*', 2)[0].Trim()
  } else {
    $parts = [regex]::Split($t, '\s+-\s+') | Where-Object { -not [string]::IsNullOrWhiteSpace($_) }
    if ($parts.Count -ge 2) { $nav = [string]$parts[$parts.Count - 1] }
  }
  if ([string]::IsNullOrWhiteSpace($nav)) { return '' }
  if ($nav -match '[…]|\.\.\.\s*$') { return '' }
  return $nav.Trim()
}

function Get-AntigravityNavPoint($root) {
  $now = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
  if ($null -eq $root) { return [string]$script:agNavName }
  $hwnd = [int64]0
  try { $hwnd = [int64]$root.Current.NativeWindowHandle } catch { }
  if ($hwnd -ne $script:agNavHwnd) {
    $script:agNavHwnd = $hwnd
    $script:agNavAt = [int64]0
    $script:agNavName = ''
  }
  if ($script:agNavAt -gt 0 -and ($now - $script:agNavAt) -ge 0 -and ($now - $script:agNavAt) -lt 3000) {
    return [string]$script:agNavName
  }
  $script:agNavAt = $now
  # Step 1: zero tree walk — inspect the root window title directly.
  try {
    $rootName = [string]$root.Current.Name
    if ($rootName -match '\s-\sAntigravity(\sIDE)?$') {
      $nav = Get-AntigravityProjectFromTitle $rootName
      if ($nav) {
        $script:agNavName = $nav
        return $nav
      }
    }
  } catch { }
  # Step 2: bounded shallow check on immediate TitleBar children only (never scan descendants).
  try {
    $tbCond = New-Object System.Windows.Automation.PropertyCondition(
      [System.Windows.Automation.AutomationElement]::ControlTypeProperty,
      [System.Windows.Automation.ControlType]::TitleBar
    )
    $bars = $root.FindAll([System.Windows.Automation.TreeScope]::Children, $tbCond)
    if ($null -ne $bars) {
      foreach ($bar in $bars) {
        $name = ''
        try { $name = [string]$bar.Current.Name } catch { continue }
        if ($name -notmatch '\s-\sAntigravity(\sIDE)?$') { continue }
        $nav = Get-AntigravityProjectFromTitle $name
        if ($nav) {
          $script:agNavName = $nav
          return $nav
        }
      }
    }
  } catch { }
  return [string]$script:agNavName
}
