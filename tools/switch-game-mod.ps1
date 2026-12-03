<#
.SYNOPSIS
Swaps the installed copy of the mod and a junction to this checkout in the game's ue4ss\Mods folder.

.DESCRIPTION
"checkout" sets an installed Mods\BetterEffectIcons folder aside as ue4ss\BetterEffectIcons.installed, where UE4SS
doesn't load it, and links this checkout in its place, together with the development probe in tools\resist-probe as
Mods\BetterEffectIconsResistProbe. "installed" removes both junctions and moves the set-aside folder back. A swap takes
effect at the game's next start.

.PARAMETER GameFolder
The game's install folder, the one holding FFRS. Defaults to the environment variable FFR_GAME_FOLDER.
#>
param(
  [Parameter(Mandatory, Position = 0)]
  [ValidateSet("checkout", "installed")]
  [string] $Mode,

  [string] $GameFolder = $env:FFR_GAME_FOLDER
)

$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest

$modName = "BetterEffectIcons"
# The probe finds the mod's modules in the mod's folder next to its own in Mods.
$probeName = "BetterEffectIconsResistProbe"

function Remove-Junction([IO.FileSystemInfo] $Junction) {
  # Delete() on the junction's own item removes the link only, never its target's contents.
  $oldTarget = $Junction.Target
  $Junction.Delete()
  Write-Host "Removed the junction $($Junction.FullName) -> $oldTarget"
}

function Test-Junction([IO.FileSystemInfo] $Item) {
  return $Item.Attributes.HasFlag([IO.FileAttributes]::ReparsePoint)
}

if (-not $GameFolder) {
  throw "Give the game's install folder as -GameFolder or in the environment variable FFR_GAME_FOLDER."
}
$ue4ssFolder = Join-Path $GameFolder "FFRS\Binaries\Win64\ue4ss"
$modsFolder = Join-Path $ue4ssFolder "Mods"
if (-not (Test-Path -LiteralPath $modsFolder -PathType Container)) {
  throw "No UE4SS Mods folder at '$modsFolder'."
}
$modPath = Join-Path $modsFolder $modName
$setAsidePath = Join-Path $ue4ssFolder "$modName.installed"
$checkoutModFolder = Join-Path (Split-Path $PSScriptRoot -Parent) $modName
$probePath = Join-Path $modsFolder $probeName
$checkoutProbeFolder = Join-Path $PSScriptRoot "resist-probe"
if ($Mode -eq "checkout") {
  foreach ($folder in $checkoutModFolder, $checkoutProbeFolder) {
    if (-not (Test-Path -LiteralPath $folder -PathType Container)) {
      throw "No folder at '$folder' to link."
    }
  }
}

$modItem = Get-Item -LiteralPath $modPath -Force -ErrorAction Ignore
$hasJunction = $modItem -and (Test-Junction $modItem)
$hasInstalledFolder = $modItem -and -not $hasJunction
$hasSetAside = Test-Path -LiteralPath $setAsidePath
$probeItem = Get-Item -LiteralPath $probePath -Force -ErrorAction Ignore

if ($hasInstalledFolder -and $hasSetAside) {
  throw "Both '$modPath' and '$setAsidePath' are real folders; move one of them away by hand."
}
if ($probeItem -and -not (Test-Junction $probeItem)) {
  throw "'$probePath' is a real folder, but the probe is only ever linked; move it away by hand."
}

if ($hasJunction) {
  Remove-Junction $modItem
}
if ($probeItem) {
  Remove-Junction $probeItem
}

if ($Mode -eq "checkout") {
  if ($hasInstalledFolder) {
    Move-Item -LiteralPath $modPath -Destination $setAsidePath
    Write-Host "Moved the installed copy to $setAsidePath"
  }
  New-Item -ItemType Junction -Path $modPath -Target $checkoutModFolder | Out-Null
  Write-Host "Linked $modPath -> $checkoutModFolder"
  New-Item -ItemType Junction -Path $probePath -Target $checkoutProbeFolder | Out-Null
  Write-Host "Linked $probePath -> $checkoutProbeFolder"
} elseif ($hasSetAside) {
  Move-Item -LiteralPath $setAsidePath -Destination $modPath
  Write-Host "Moved the installed copy back to $modPath"
} else {
  Write-Host "Nothing set aside at $setAsidePath to move back."
}
