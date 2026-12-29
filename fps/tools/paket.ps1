param([string]$Godot = "$PSScriptRoot\..\..\.godot-tools\Godot_v4.8-stable_win64_console.exe")
# Builds the game and packs everything a friend needs into build/Feuerprobe.zip.
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot\..").Path
$engine = (Get-Command $Godot).Source
$build = "$root\build"
$packing = "$build\paket"
$parts = 'Feuerprobe.exe', 'libgodotsteam.windows.template_release.x86_64.dll', 'steam_api64.dll'

if (Get-Process Feuerprobe -ErrorAction SilentlyContinue) { throw 'Feuerprobe is still running. Close the game first.' }
foreach ($part in $parts) { if (Test-Path "$build\$part") { Remove-Item "$build\$part" } }
& $engine --headless --path $root --export-release Windows
foreach ($part in $parts) { if (-not (Test-Path "$build\$part")) { throw "The export did not write $part." } }

if (Test-Path $packing) { Remove-Item $packing -Recurse }
New-Item $packing -ItemType Directory | Out-Null
foreach ($part in $parts) { Copy-Item "$build\$part" $packing }
# Editors on Windows show umlauts and line ends correctly this way.
Get-Content "$root\tools\beilage\LIESMICH.txt" -Encoding UTF8 | Set-Content "$packing\LIESMICH.txt" -Encoding UTF8
& $engine --headless --path $root --script res://tools/lizenzen.gd -- "to=$packing\roh.txt"
Get-Content "$packing\roh.txt" -Encoding UTF8 | Set-Content "$packing\Lizenzen.txt" -Encoding UTF8
Remove-Item "$packing\roh.txt"

Compress-Archive "$packing\*" "$build\Feuerprobe.zip" -Force
Remove-Item $packing -Recurse
'{0:N0} MB in {1}' -f ((Get-Item "$build\Feuerprobe.zip").Length / 1MB), "$build\Feuerprobe.zip"
