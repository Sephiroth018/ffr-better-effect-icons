<#
.SYNOPSIS
Makes UE4SS load this checkout and the development tools in place of the installed mod, or the regular mods again.

.DESCRIPTION
"checkout" backs up ue4ss\UE4SS-settings.ini as UE4SS-settings.ini.installed, builds ue4ss\DevMods with junctions to
this checkout's mod and to the development tools in tools\dev-tools, and points the ini's ModsFolderPath at DevMods,
with hot reload on, ControllingModsTxt empty, so that UE4SS reads DevMods' mods.txt, and every +ModsFolderPaths line
commented out. A backup that exists already is kept: it holds the settings from before the first "checkout". The ini is
read and written as UTF-8, as UE4SS ships it, keeping its byte order mark or lack of one and its line endings.

Without -Isolated, DevMods also gets a junction to every folder of the regular mods folder except the installed
BetterEffectIcons and BetterEffectIconsDevTools, and a copy of its mods.txt without their lines, so that the other mods
load as installed. With -Isolated, it gets only the regular Keybinds and shared, and a mods.txt that enables Keybinds.

"installed" moves the backup back over the ini and deletes DevMods, its junctions as links only.

A mod copied into DevMods by hand lasts until the next swap in either direction. A setting changed in the ini while the
checkout is active is lost at "installed". The regular mods folder is never changed. A swap takes effect at the game's
next start.

.PARAMETER GameFolder
The game's install folder, the one holding FFRS. Defaults to the environment variable FFR_GAME_FOLDER.

.PARAMETER Isolated
With "checkout": load only this checkout, the development tools and UE4SS's Keybinds, not the other installed mods.
#>
param(
  [Parameter(Mandatory, Position = 0)]
  [ValidateSet("checkout", "installed")]
  [string] $Mode,

  [string] $GameFolder = $env:FFR_GAME_FOLDER,

  [switch] $Isolated
)

$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest

if ($Isolated -and $Mode -eq "installed") {
  throw "-Isolated applies to ""checkout"" only."
}

$modName = "BetterEffectIcons"
# The development tools find the mod's modules in the mod's folder next to their own.
$devToolsName = "BetterEffectIconsDevTools"
# UE4SS's own mod with its dump keys, and the folder of the Lua modules UE4SS's mods share.
$keybindsName = "Keybinds"
$sharedName = "shared"

$modsFolderPathPattern = "(?m)^([ \t]*ModsFolderPath[ \t]*=)([^\r\n]*)"
$hotReloadPattern = "(?m)^([ \t]*EnableHotReloadSystem[ \t]*=)[^\r\n]*"
$extraModsFolderPattern = "(?m)^[ \t]*\+ModsFolderPaths"
# Optional: an older UE4SS build's ini may lack it.
$controllingModsTxtPattern = "(?m)^([ \t]*ControllingModsTxt[ \t]*=)[^\r\n]*"

function Remove-DevMods([string] $Folder) {
  if (-not (Test-Path -LiteralPath $Folder)) {
    return
  }
  # Delete() on a junction's own item removes the link only; Remove-Item -Recurse would delete its target's contents.
  foreach ($item in Get-ChildItem -LiteralPath $Folder -Force) {
    if ($item.Attributes.HasFlag([IO.FileAttributes]::ReparsePoint)) {
      $item.Delete()
    }
  }
  Remove-Item -LiteralPath $Folder -Recurse -Force
  Write-Host "Deleted $Folder"
}

function Test-Utf8Bom([string] $Path) {
  $bytes = [IO.File]::ReadAllBytes($Path)
  return $bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF
}

function New-Junction([string] $Path, [string] $Target) {
  New-Item -ItemType Junction -Path $Path -Target $Target | Out-Null
  Write-Host "Linked $Path -> $Target"
}

if (-not $GameFolder) {
  throw "Give the game's install folder as -GameFolder or in the environment variable FFR_GAME_FOLDER."
}
# Absolute, since .NET resolves a relative path against the process's folder, and the ini gets DevMods' path.
$ue4ssFolder = Join-Path (Resolve-Path -LiteralPath $GameFolder).ProviderPath "FFRS\Binaries\Win64\ue4ss"
if (-not (Test-Path -LiteralPath $ue4ssFolder -PathType Container)) {
  throw "No UE4SS folder at '$ue4ssFolder'."
}
$iniPath = Join-Path $ue4ssFolder "UE4SS-settings.ini"
if (-not (Test-Path -LiteralPath $iniPath -PathType Leaf)) {
  throw "No UE4SS settings at '$iniPath'."
}
$backupPath = "$iniPath.installed"
$devModsFolder = Join-Path $ue4ssFolder "DevMods"

if ($Mode -eq "installed") {
  if (Test-Path -LiteralPath $backupPath) {
    Move-Item -LiteralPath $backupPath -Destination $iniPath -Force
    Write-Host "Restored $iniPath from its backup"
  } else {
    Write-Host "No backup at $backupPath; left $iniPath as it is."
  }
  Remove-DevMods $devModsFolder
  return
}

$checkoutModFolder = Join-Path (Split-Path $PSScriptRoot -Parent) $modName
$checkoutDevToolsFolder = Join-Path $PSScriptRoot "dev-tools"
foreach ($folder in $checkoutModFolder, $checkoutDevToolsFolder) {
  if (-not (Test-Path -LiteralPath $folder -PathType Container)) {
    throw "No folder at '$folder' to link."
  }
}
$iniHasBom = Test-Utf8Bom $iniPath
$iniText = [IO.File]::ReadAllText($iniPath)
if ($iniText -notmatch $modsFolderPathPattern) {
  throw "No ModsFolderPath key in '$iniPath'."
}
if ($iniText -notmatch $hotReloadPattern) {
  throw "No EnableHotReloadSystem key in '$iniPath'."
}

if (Test-Path -LiteralPath $backupPath) {
  Write-Host "Kept the existing backup $backupPath"
} else {
  Copy-Item -LiteralPath $iniPath -Destination $backupPath
  Write-Host "Backed up $iniPath to $backupPath"
}

# The backup holds the original settings; the ini itself may already point at DevMods.
$originalModsFolderPath = [regex]::Match([IO.File]::ReadAllText($backupPath), $modsFolderPathPattern).Groups[2].Value.Trim()
$regularModsFolder = if ($originalModsFolderPath) {
  # A relative value is relative to UE4SS's folder, as the ini's default <dll_directory>/Mods says.
  # Combine, unlike Join-Path, takes an absolute value as it is.
  [IO.Path]::GetFullPath([IO.Path]::Combine($ue4ssFolder, $originalModsFolderPath))
} else {
  Join-Path $ue4ssFolder "Mods"
}
if (-not $Isolated -and -not (Test-Path -LiteralPath $regularModsFolder -PathType Container)) {
  throw "No regular mods folder at '$regularModsFolder'; use -Isolated."
}

Remove-DevMods $devModsFolder
New-Item -ItemType Directory -Path $devModsFolder | Out-Null
New-Junction (Join-Path $devModsFolder $modName) $checkoutModFolder
New-Junction (Join-Path $devModsFolder $devToolsName) $checkoutDevToolsFolder
$devModsTxtPath = Join-Path $devModsFolder "mods.txt"
if ($Isolated) {
  foreach ($name in $keybindsName, $sharedName) {
    $folder = Join-Path $regularModsFolder $name
    if (Test-Path -LiteralPath $folder -PathType Container) {
      New-Junction (Join-Path $devModsFolder $name) $folder
    } else {
      Write-Warning "No $name folder at '$folder'; UE4SS's dump keys won't work."
    }
  }
  if (Test-Path -LiteralPath (Join-Path $devModsFolder $keybindsName)) {
    [IO.File]::WriteAllText($devModsTxtPath, "$keybindsName : 1`n")
  }
} else {
  # The installed copies of the checkout's folders; DevMods already links the checkout's.
  $checkoutNames = $modName, $devToolsName
  foreach ($folder in Get-ChildItem -LiteralPath $regularModsFolder -Directory -Force) {
    if ($folder.Name -notin $checkoutNames) {
      New-Junction (Join-Path $devModsFolder $folder.Name) $folder.FullName
    }
  }
  $modsTxtPath = Join-Path $regularModsFolder "mods.txt"
  if (Test-Path -LiteralPath $modsTxtPath -PathType Leaf) {
    # A line "<mod> : <0 or 1>" enables or disables a mod; the checkout's mods are enabled by their enabled.txt.
    $checkoutNamesPattern = ($checkoutNames | ForEach-Object { [regex]::Escape($_) }) -join "|"
    $checkoutModLinePattern = "(?im)^[ \t]*(?:$checkoutNamesPattern)[ \t]*:[^\r\n]*(?:\r?\n|$)"
    $modsTxtText = [regex]::Replace([IO.File]::ReadAllText($modsTxtPath), $checkoutModLinePattern, "")
    $modsTxtEncoding = [Text.UTF8Encoding]::new((Test-Utf8Bom $modsTxtPath))
    [IO.File]::WriteAllText($devModsTxtPath, $modsTxtText, $modsTxtEncoding)
    Write-Host "Copied $modsTxtPath to $devModsTxtPath without lines for $($checkoutNames -join ' and ')"
  }
}

# A script block, since a "$" in the path would be read as a group reference in a replacement string.
$text = [regex]::Replace($iniText, $modsFolderPathPattern, { param($match) "$($match.Groups[1].Value) $devModsFolder" })
$text = $text -replace $hotReloadPattern, '${1} 1' -replace $controllingModsTxtPattern, '$1'
$text = $text -replace $extraModsFolderPattern, ';$0'
[IO.File]::WriteAllText($iniPath, $text, [Text.UTF8Encoding]::new($iniHasBom))
Write-Host "Pointed $iniPath at $devModsFolder, with hot reload on and no controlling mods.txt"
