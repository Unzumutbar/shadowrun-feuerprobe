param([string]$Godot = "$PSScriptRoot\..\..\.godot-tools\Godot_v4.8-stable_win64_console.exe")
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot\..").Path
$engine = (Get-Command $Godot).Source
$logs = New-Item "$root\build\checks" -ItemType Directory -Force
$testArgs = '--path "' + $root + '" --headless --script res://test/check.gd -- '

function Start-RunnerCheck([string]$Role) {
    $argsForTest = $testArgs + $Role
    if ($Role -eq 'solo') { $argsForTest = '--fixed-fps 60 ' + $argsForTest }
    Start-Process -FilePath $engine -ArgumentList $argsForTest -PassThru -WindowStyle Hidden -RedirectStandardOutput "$logs\$Role.log" -RedirectStandardError "$logs\$Role.err.log"
}

function Confirm-RunnerCheck($Process, [string]$Role) {
    if (!$Process.WaitForExit(60000)) {
        $Process.Kill()
        throw "$Role timeout"
    }
    $Process.WaitForExit()
    $output = Get-Content "$logs\$Role.log" -Raw
    $errors = Get-Content "$logs\$Role.err.log" -Raw
    Write-Output $output
    if ($Process.ExitCode -ne 0 -or $errors -match 'ERROR:' -or $output -notmatch "RESULT $Role failures=0") {
        throw "$Role failed $errors"
    }
}

node "$root\tools\level.cjs" --check
if ($LASTEXITCODE -ne 0) { throw 'Layout mismatch' }
Confirm-RunnerCheck (Start-RunnerCheck solo) solo
$server = Start-RunnerCheck host
Start-Sleep -Milliseconds 900
$client = Start-RunnerCheck join
Confirm-RunnerCheck $server host
Confirm-RunnerCheck $client join
$server = Start-RunnerCheck skyhost
Start-Sleep -Milliseconds 900
$client = Start-RunnerCheck skyjoin
Confirm-RunnerCheck $server skyhost
Confirm-RunnerCheck $client skyjoin
