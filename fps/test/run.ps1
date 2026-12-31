param([string]$Godot = "$PSScriptRoot\..\..\.godot-tools\Godot_v4.8-stable_win64_console.exe", [switch]$Quick, [switch]$SquadOnly, [switch]$MatrixOnly, [switch]$CrewOnly, [switch]$KitOnly, [switch]$GalaOnly, [switch]$RescueOnly, [switch]$PlansOnly, [switch]$FeelOnly, [switch]$RidesOnly, [switch]$LookOnly, [switch]$ShoulderOnly, [switch]$BodyOnly, [switch]$StealthOnly, [switch]$HudOnly, [switch]$DronesOnly, [switch]$CastOnly, [switch]$ArtOnly, [switch]$WreckOnly, [switch]$MarkerOnly, [switch]$MoodOnly, [switch]$VeyrathOnly, [switch]$HopOnly, [switch]$GardenOnly, [switch]$ChiefOnly, [switch]$BalanceOnly, [switch]$SteamOnly, [switch]$LastingOnly, [switch]$ClimateOnly, [switch]$VinsaltOnly, [switch]$LocksOnly, [switch]$MenuOnly, [switch]$PatrolOnly, [switch]$MissionOnly)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot\..").Path
$engine = (Get-Command $Godot).Source
$logs = New-Item "$root\build\checks" -ItemType Directory -Force

# Roles of one line share a session, the host comes first. The lines do not
# depend on each other and run side by side, each on a port of its own. The
# longest ones start first, so nobody waits for them at the end.
$long = @(
    'assaulthost assaultjoin', 'socialhost socialjoin', 'solo', 'squadhost squad1 squad2 squad3', 'cargo',
    'ways', 'waysbroken', 'roam1', 'roam2', 'roam3', 'roam4', 'flockhost flock1 flock2 flock3', 'casthost cast1 cast2 cast3',
    'descent', 'ropehost rope1 rope2 rope3', 'ridehost ridejoin', 'cargohost cargojoin', 'wreckhost wreckjoin wrecklatejoin', 'moodhost moodjoin moodlatejoin', 'climatehost climatejoin climatelatejoin', 'chiefhost chiefjoin chieflatejoin', 'feasthost feastajoin feastbjoin feastcjoin', 'tailorhost tailorajoin tailorbjoin tailorlatejoin', 'outagehost outagejoin', 'righost rigjoin', 'skyhost skyjoin', 'upper', 'plant',
    'flug_lift', 'flug_rig', 'flug_cab', 'flug_jump', 'flug_van',
    'host join', 'rig', 'tour', 'special', 'crew', 'ride', 'guest', 'camera', 'rescuehost rescuejoin', 'specialhost specialjoin'
)
# A few seconds each. Together they touch every area once.
$short = @(
    'rope', 'ropeout', 'storeys', 'drones', 'climb', 'hunt', 'hop', 'hophost hopjoin', 'waystraining', 'shoulder', 'shoulderhost shoulderjoin', 'stealthhost stealthjoin', 'upperhost upperjoin', 'body',
    'flughost flugjoin',
    'annex', 'ops', 'wing', 'crate', 'feel', 'galahost galajoin', 'stealth', 'rescue', 'feelhost feeljoin', 'matrix',
    'planthost plantjoin', 'crewhost crewjoin', 'kithost kitjoin', 'kit', 'hud', 'talk', 'gala', 'look', 'cast', 'art', 'wreck', 'marker',
    'mood', 'sound', 'chief', 'garden', 'house', 'balance', 'balancehost balancejoin', 'steam', 'steamhost steamjoin', 'lasting', 'climate', 'vinsalt', 'costumes', 'relics', 'feast', 'spirits', 'hush',
    'troll', 'trollhost trolljoin', 'locks', 'lockshost locksjoin', 'clothes', 'skycabs', 'foyer', 'menu', 'menuhost menuajoin menubjoin menucjoin',
    'zones', 'rounds', 'patrol', 'answers', 'cameras', 'rollbot', 'vigil', 'vigilalarm', 'patrolhost patroljoin',
    'cards', 'permits', 'screens', 'entries', 'leap', 'talents', 'tools', 'venn', 'ceiling', 'duct', 'duty', 'trip', 'stowaway', 'pieces', 'waves', 'exodus', 'closing', 'deals', 'favours', 'service'
)
$groups = if ($Quick) { $short } else { $long + $short }
# These roles are not part of check.gd.
$scripts = [ordered]@{
    '^matrix' = 'matrix'; '^crew' = 'crew'; '^kit' = 'kit'; '^gala' = 'gala'; '^rescue' = 'rescue'; '^feel' = 'feel'; '^look' = 'look'
    '^(ride|climb|crate)' = 'ride'; '^(rope|storeys|descent)' = 'hoist'; '^(social|outage|assault)' = 'plans'; '^(shoulder|camera|tour)' = 'shoulder'; '^body' = 'body'
    '^stealth' = 'stealth'; '^hud' = 'hud'; '^talk' = 'talk'; '^(drones|hunt|roam|flock)' = 'drones'; '^cast' = 'cast'; '^art' = 'art'
    '^wreck' = 'wreck'; '^marker' = 'marker'; '^hop' = 'hop'; '^ways' = 'ways'; '^(mood|sound)' = 'mood'; '^flug' = 'veyrath'; '^(garden|house)' = 'garden'; '^chief' = 'chief'; '^balance' = 'balance'; '^steam' = 'steam'; '^lasting' = 'lasting'; '^climate' = 'climate'; '^(vinsalt|costumes|relics|feast|spirits|hush|tailor)' = 'vinsalt'
    '^troll' = 'troll'; '^(locks|clothes|skycabs|foyer)' = 'locks'; '^menu' = 'menu'; '^(zones|rounds|patrol|answers|cameras|rollbot|vigil)' = 'patrol'
    '^(cards|permits|screens)' = 'papers'; '^(entries|leap)' = 'entries'; '^(talents|tools|venn|ceiling)' = 'talents'; '^(duct|duty)' = 'channel'; '^(trip|stowaway|pieces)' = 'convoy'; '^(waves|exodus|closing)' = 'lockdown'; '^(deals|favours)' = 'deals'; '^service' = 'service'
}
$only = @(
    if ($SquadOnly) { 'squad' }
    if ($MatrixOnly) { 'matrix' }
    if ($CrewOnly) { 'crew' }
    if ($KitOnly) { 'kit' }
    if ($GalaOnly) { 'gala' }
    if ($RescueOnly) { 'rescue' }
    if ($FeelOnly) { 'feel' }
    if ($RidesOnly) { 'ride'; 'climb'; 'crate'; 'rope'; 'storeys'; 'descent' }
    if ($LookOnly) { 'look' }
    if ($ShoulderOnly) { 'shoulder'; 'camera'; 'tour' }
    if ($BodyOnly) { 'body'; 'troll' }
    if ($StealthOnly) { 'stealth' }
    if ($HudOnly) { 'hud'; 'talk' }
    if ($DronesOnly) { 'drones'; 'hunt'; 'roam'; 'flock' }
    if ($CastOnly) { 'cast' }
    if ($ArtOnly) { 'art' }
    if ($WreckOnly) { 'wreck' }
    if ($MarkerOnly) { 'marker' }
    if ($MoodOnly) { 'mood'; 'sound' }
    if ($VeyrathOnly) { 'flug' }
    if ($HopOnly) { 'hop'; 'ways' }
    if ($GardenOnly) { 'garden'; 'house' }
    if ($ChiefOnly) { 'chief' }
    if ($BalanceOnly) { 'balance' }
    if ($SteamOnly) { 'steam' }
    if ($LastingOnly) { 'lasting' }
    if ($ClimateOnly) { 'climate' }
    if ($VinsaltOnly) { 'vinsalt'; 'costumes'; 'relics'; 'feast'; 'spirits'; 'hush'; 'tailor' }
    if ($LocksOnly) { 'locks'; 'clothes'; 'skycabs'; 'foyer' }
    if ($MenuOnly) { 'menu' }
    if ($PatrolOnly) { 'zones'; 'rounds'; 'patrol'; 'answers'; 'cameras'; 'rollbot'; 'vigil' }
    if ($MissionOnly) { 'cards'; 'permits'; 'screens'; 'entries'; 'leap'; 'talents'; 'tools'; 'venn'; 'ceiling'; 'duct'; 'duty'; 'trip'; 'stowaway'; 'pieces'; 'waves'; 'exodus'; 'closing'; 'deals'; 'favours'; 'service' }
    if ($PlansOnly) { 'social'; 'outage'; 'assault' }
)
if ($only) {
    $groups = @($groups | Where-Object { $_ -match "^($($only -join '|'))" })
}

function Start-RunnerCheck([string]$Role, [int]$Port, [double]$Weight) {
    $script = 'check'
    foreach ($pattern in $scripts.Keys) {
        if ($Role -match $pattern) { $script = $scripts[$pattern] }
    }
    $line = "--path `"$root`" --headless --script res://test/$script.gd -- $Role port=$Port"
    # One runner needs no clock. A session has to run in real time.
    if ($Role -notmatch '(host|join)$|^squad|^matrix|^flock|^cast\d|^rope\d') { $line = "--fixed-fps 60 $line" }
    $process = Start-Process -FilePath $engine -ArgumentList $line -PassThru -WindowStyle Hidden -RedirectStandardOutput "$logs\$Role.log" -RedirectStandardError "$logs\$Role.err.log"
    # Windows PowerShell 5.1 only keeps the exit code once the handle was read.
    $null = $process.Handle
    [pscustomobject]@{ Process = $process; Role = $Role; Weight = $Weight; Begin = Get-Date; Limit = (Get-Date).AddSeconds(400) }
}

# One line for whatever has passed, everything about a failure. The full output
# stays in build/checks. Returns what is still running.
function Receive-RunnerCheck($Runs) {
    foreach ($run in $Runs) {
        if (!$run.Process.HasExited -and (Get-Date) -lt $run.Limit) {
            $run
            continue
        }
        $reason = ''
        if (!$run.Process.HasExited) {
            $run.Process.Kill()
            $reason = 'timeout'
        }
        $run.Process.WaitForExit()
        $output = Get-Content "$logs\$($run.Role).log" -Raw
        $errors = Get-Content "$logs\$($run.Role).err.log" -Raw
        $passed = [regex]::Matches($output, '(?m)^PASS').Count
        if ($output -match 'assertions=(\d+)') { $passed = $Matches[1] }
        if ($reason -or $run.Process.ExitCode -ne 0 -or $errors -match 'ERROR:' -or $output -notmatch "RESULT $($run.Role) failures=0") {
            Write-Host $output
            Write-Host "FAILED $($run.Role) $reason`n$errors" -ForegroundColor Red
            $script:failed += $run.Role
        } else {
            Write-Host ('{0,-14}{1,4} checks{2,5:n0} s' -f $run.Role, $passed, ((Get-Date) - $run.Begin).TotalSeconds)
        }
    }
}

# How much of the processor do other programs need right now, from 0 to 1?
function Measure-Others {
    try {
        $query = { Get-CimInstance Win32_PerfRawData_PerfOS_Processor -Filter "Name='_Total'" -ErrorAction Stop }
        $from = & $query
        Start-Sleep -Seconds 4
        $to = & $query
        # This counter holds the time in which the processor had nothing to do.
        $idle = ($to.PercentProcessorTime - $from.PercentProcessorTime) / ($to.TimeStamp_Sys100NS - $from.TimeStamp_Sys100NS)
        [Math]::Min(1, [Math]::Max(0, 1 - $idle))
    } catch { 0 }
}

# Runs lines of roles side by side, as many as fit into the lanes.
function Invoke-Checks([string[]]$Lines, [double]$Lanes) {
    $running = @()
    $waiting = @()
    $next = 0
    while ($next -lt $Lines.Count -or $waiting.Count -or $running.Count) {
        $running = @(Receive-RunnerCheck $running)
        $load = 0
        foreach ($entry in $running + $waiting) { $load += $entry.Weight }
        while ($next -lt $Lines.Count) {
            $roles = $Lines[$next] -split ' '
            $weight = if ($roles.Count -gt 1) { 0.5 } else { 1 }
            if ($load -and $load + $weight * $roles.Count -gt $Lanes) { break }
            $load += $weight * $roles.Count
            $next++
            $script:port++
            # The host opens the session before anybody else arrives.
            $at = Get-Date
            foreach ($role in $roles) {
                $waiting += [pscustomobject]@{ Role = $role; Port = $script:port; Weight = $weight; At = $at }
                $at = $at.AddMilliseconds($(if ($role -like '*host') { 1000 } else { 450 }))
            }
        }
        $now = Get-Date
        foreach ($entry in $waiting | Where-Object { $_.At -le $now }) {
            $running += Start-RunnerCheck $entry.Role $entry.Port $entry.Weight
        }
        $waiting = @($waiting | Where-Object { $_.At -gt $now })
        Start-Sleep -Milliseconds 100
    }
}

node "$root\tools\level.cjs" --check
if ($LASTEXITCODE -ne 0) { throw 'Layout mismatch' }
$failed = @()
$port = 20810
$begin = Get-Date
# Leave some of the processor to the sessions that depend on the clock. They
# wait for it most of the time, so they only count for half. What other programs
# need is not ours either.
$others = Measure-Others
$lanes = [Math]::Max(4, [int]([Environment]::ProcessorCount * 0.75 * (1 - $others)))
if ($others -gt 0.15) {
    Write-Host ('Other programs use {0:p0} of the processor, so this takes longer.' -f $others)
}
Invoke-Checks $groups $lanes
# A session on a busy computer may run out of time. Whatever has failed runs once
# more, all by itself. A real mistake fails again.
$again = @($groups | Where-Object { @($_ -split ' ' | Where-Object { $failed -contains $_ }).Count })
$note = ''
if ($again.Count -and $again.Count -le 10) {
    Write-Host "`nOnce more, one after the other: $($again -join ', ')"
    $failed = @()
    foreach ($line in $again) { Invoke-Checks @($line) 1 }
    $note = ", second try: $($again -join ', ')"
}
if ($failed) { throw "Failed: $($failed -join ', ')" }
Write-Host "All $(($groups -split ' ').Count) checks passed in $([int]((Get-Date) - $begin).TotalSeconds) s$note"
