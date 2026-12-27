param([string]$Godot = "$PSScriptRoot\..\..\.godot-tools\Godot_v4.8-stable_win64_console.exe", [switch]$SquadOnly, [switch]$MatrixOnly, [switch]$CrewOnly, [switch]$KitOnly, [switch]$GalaOnly, [switch]$RescueOnly, [switch]$PlansOnly, [switch]$FeelOnly)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot\..").Path
$engine = (Get-Command $Godot).Source
$logs = New-Item "$root\build\checks" -ItemType Directory -Force
$testArgs = '--path "' + $root + '" --headless --script res://test/check.gd -- '

function Start-RunnerCheck([string]$Role, [int]$Port = 0) {
    $argsForTest = $testArgs + $Role
    if ($Role -eq 'matrix') { $argsForTest = $argsForTest.Replace('res://test/check.gd', 'res://test/matrix.gd') }
    if ($Role -like 'crew*') { $argsForTest = $argsForTest.Replace('res://test/check.gd', 'res://test/crew.gd') }
    if ($Role -like 'kit*') { $argsForTest = $argsForTest.Replace('res://test/check.gd', 'res://test/kit.gd') }
    if ($Role -like 'gala*') { $argsForTest = $argsForTest.Replace('res://test/check.gd', 'res://test/gala.gd') }
    if ($Role -like 'rescue*') { $argsForTest = $argsForTest.Replace('res://test/check.gd', 'res://test/rescue.gd') }
    if ($Role -like 'feel*') { $argsForTest = $argsForTest.Replace('res://test/check.gd', 'res://test/feel.gd') }
    if ($Role -match '^(social|outage|assault)') { $argsForTest = $argsForTest.Replace('res://test/check.gd', 'res://test/plans.gd') }
    if ($Port) { $argsForTest += " port=$Port" }
    if ($Role -in 'crew','kit','gala','rescue','feel') { $argsForTest = '--fixed-fps 60 ' + $argsForTest }
    if ($Role -in 'solo','cargo','upper','guest','rig','plant','ops','wing','annex','special') { $argsForTest = '--fixed-fps 60 ' + $argsForTest }
    $process = Start-Process -FilePath $engine -ArgumentList $argsForTest -PassThru -WindowStyle Hidden -RedirectStandardOutput "$logs\$Role.log" -RedirectStandardError "$logs\$Role.err.log"
    # Windows PowerShell 5.1 only keeps the exit code once the handle was read.
    $null = $process.Handle
    $process
}

function Confirm-RunnerCheck($Process, [string]$Role) {
    if (!$Process.WaitForExit(240000)) {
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

function Test-RunnerSquad {
    $server = Start-RunnerCheck squadhost
    Start-Sleep -Milliseconds 1200
    $crew = foreach ($role in 'squad1','squad2','squad3') {
        $process = Start-RunnerCheck $role
        [pscustomobject]@{ Process = $process; Role = $role }
        Start-Sleep -Milliseconds 450
    }
    Confirm-RunnerCheck $server squadhost
    foreach ($member in $crew) {
        Confirm-RunnerCheck $member.Process $member.Role
    }
}

function Test-RunnerCrew {
    Confirm-RunnerCheck (Start-RunnerCheck crew) crew
    $server = Start-RunnerCheck crewhost
    Start-Sleep -Milliseconds 900
    $client = Start-RunnerCheck crewjoin
    Confirm-RunnerCheck $server crewhost
    Confirm-RunnerCheck $client crewjoin
}

function Test-RunnerKit {
    Confirm-RunnerCheck (Start-RunnerCheck kit) kit
    $server = Start-RunnerCheck kithost
    Start-Sleep -Milliseconds 900
    $client = Start-RunnerCheck kitjoin
    Confirm-RunnerCheck $server kithost
    Confirm-RunnerCheck $client kitjoin
}

function Test-Gala {
    Confirm-RunnerCheck (Start-RunnerCheck gala) gala
    $server = Start-RunnerCheck galahost
    Start-Sleep -Milliseconds 900
    $client = Start-RunnerCheck galajoin
    Confirm-RunnerCheck $server galahost
    Confirm-RunnerCheck $client galajoin
}

function Test-Rescue {
    Confirm-RunnerCheck (Start-RunnerCheck rescue) rescue
    $server = Start-RunnerCheck rescuehost
    Start-Sleep -Milliseconds 900
    $client = Start-RunnerCheck rescuejoin
    Confirm-RunnerCheck $server rescuehost
    Confirm-RunnerCheck $client rescuejoin
}

function Test-Feel {
    Confirm-RunnerCheck (Start-RunnerCheck feel) feel
    $server = Start-RunnerCheck feelhost
    Start-Sleep -Milliseconds 900
    $client = Start-RunnerCheck feeljoin
    Confirm-RunnerCheck $server feelhost
    Confirm-RunnerCheck $client feeljoin
}

# The three runs are independent. Separate ports let them run side by side.
function Test-Plans {
    $port = 20810
    $crew = foreach ($plan in 'social','outage','assault') {
        $port++
        [pscustomobject]@{ Process = (Start-RunnerCheck "${plan}host" $port); Role = "${plan}host" }
        Start-Sleep -Milliseconds 900
        [pscustomobject]@{ Process = (Start-RunnerCheck "${plan}join" $port); Role = "${plan}join" }
    }
    foreach ($member in $crew) {
        Confirm-RunnerCheck $member.Process $member.Role
    }
}

node "$root\tools\level.cjs" --check
if ($LASTEXITCODE -ne 0) { throw 'Layout mismatch' }
if ($PlansOnly) {
    Test-Plans
    return
}
if ($FeelOnly) {
    Test-Feel
    return
}
if ($RescueOnly) {
    Test-Rescue
    return
}
if ($GalaOnly) {
    Test-Gala
    return
}
if ($KitOnly) {
    Test-RunnerKit
    return
}
if ($CrewOnly) {
    Test-RunnerCrew
    return
}
if ($SquadOnly) {
    Test-RunnerSquad
    return
}
Confirm-RunnerCheck (Start-RunnerCheck matrix) matrix
if ($MatrixOnly) { return }
Confirm-RunnerCheck (Start-RunnerCheck solo) solo
Confirm-RunnerCheck (Start-RunnerCheck cargo) cargo
Confirm-RunnerCheck (Start-RunnerCheck upper) upper
Confirm-RunnerCheck (Start-RunnerCheck guest) guest
Confirm-RunnerCheck (Start-RunnerCheck rig) rig
Confirm-RunnerCheck (Start-RunnerCheck plant) plant
Confirm-RunnerCheck (Start-RunnerCheck ops) ops
Confirm-RunnerCheck (Start-RunnerCheck wing) wing
Confirm-RunnerCheck (Start-RunnerCheck annex) annex
Confirm-RunnerCheck (Start-RunnerCheck special) special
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
$server = Start-RunnerCheck cargohost
Start-Sleep -Milliseconds 900
$client = Start-RunnerCheck cargojoin
Confirm-RunnerCheck $server cargohost
Confirm-RunnerCheck $client cargojoin
$server = Start-RunnerCheck upperhost
Start-Sleep -Milliseconds 900
$client = Start-RunnerCheck upperjoin
Confirm-RunnerCheck $server upperhost
Confirm-RunnerCheck $client upperjoin
$server = Start-RunnerCheck righost
Start-Sleep -Milliseconds 900
$client = Start-RunnerCheck rigjoin
Confirm-RunnerCheck $server righost
Confirm-RunnerCheck $client rigjoin
$server = Start-RunnerCheck planthost
Start-Sleep -Milliseconds 900
$client = Start-RunnerCheck plantjoin
Confirm-RunnerCheck $server planthost
Confirm-RunnerCheck $client plantjoin
$server = Start-RunnerCheck specialhost
Start-Sleep -Milliseconds 900
$client = Start-RunnerCheck specialjoin
Confirm-RunnerCheck $server specialhost
Confirm-RunnerCheck $client specialjoin
Test-Rescue
Test-Feel
Test-Gala
Test-RunnerKit
Test-RunnerCrew
Test-RunnerSquad
Test-Plans
