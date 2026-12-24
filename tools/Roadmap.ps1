# Reads four bounded task lists only. No network, file changes, builds or tests.
[CmdletBinding()]
param(
    [ValidateRange(0.5,80.0)][double]$HoursPerWeek = 8,
    [ValidateRange(0,100)][int]$BufferPercent = 25,
    [ValidateSet('origin/main','main','HEAD','WorkingTree')][string]$Source = 'origin/main'
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$names = @('Foundation','Two-home duel','Party rules','Hotspot','Full cast','Friend night','Windows build','One-click update')
$work = @{}
$counts = @{}
$team = @(0,0)
$done = 0
if ($Source -ne 'WorkingTree') {
    $commit = git -C $root rev-parse --verify "$Source^{commit}"
    if ($LASTEXITCODE -ne 0) { throw 'Fetch origin main first or use -Source WorkingTree for an offline copy.' }
    Write-Output ("10 Unread | {0} @ {1} | local snapshot" -f $Source,$commit.Substring(0,8))
} else { Write-Output '10 Unread | local files (can include unmerged changes)' }
foreach ($letter in @('A','B','C','D')) {
    if ($Source -eq 'WorkingTree') {
        $rows = Get-Content -Encoding UTF8 -LiteralPath (Join-Path $root "tasks/$letter.md")
    } else {
        $rows = git -C $root show ($commit + ':tasks/' + $letter + '.md')
        if ($LASTEXITCODE -ne 0) {throw "Missing tasks/$letter.md at $Source"}
    }
    $counts[$letter] = @(0,0,0)
    foreach ($row in $rows) {
        if ($row -notmatch '^- \[([ xX])\] \*\*([A-D][0-7])\*\* \(([0-9]+)-([0-9]+) h\)') {continue}
        $id = $Matches[2]
        $lo = [int]$Matches[3]
        $hi = [int]$Matches[4]
        if ($id[0] -ne $letter -or $work.ContainsKey($id) -or $lo -gt $hi) {throw "Check task $id"}
        if ($Matches[1] -ne ' ') {
            $lo = 0
            $hi = 0
            $done++
            $counts[$letter][0]++
        }
        $work[$id] = @($lo,$hi)
        $counts[$letter][1]+=$lo
        $counts[$letter][2]+=$hi
        $team[0]+=$lo
        $team[1]+=$hi
    }
}
if ($work.Count -ne 32) {throw 'Expected 32 unique rows with the original checkbox and estimate format.'}
Write-Output ("{0}/32 tasks merged or checked, {1} left | {2}-{3} person-hours remaining" -f $done,(32-$done),$team[0],$team[1])
$elapsed = @(0,0)
$factor = (1+$BufferPercent/100.0)/$HoursPerWeek
foreach ($i in 0..7) {
    $pending = @()
    foreach ($letter in @('A','B','C','D')) {
        if ($work["$letter$i"][1] -gt 0) { $pending += "$letter$i" }
    }
    foreach ($n in @(0,1)) {
        $a=$work["A$i"][$n]
        $b=$work["B$i"][$n]
        $c=$work["C$i"][$n]
        $d=$work["D$i"][$n]
        $span = [Math]::Max([Math]::Max($a,$b),[Math]::Max($c,$d))
        if ($i -eq 0) {$span=$a+[Math]::Max([Math]::Max($b,$c),$d)}
        if ($i -eq 6) {$span=[Math]::Max(($a+$d),[Math]::Max($b,$c))}
        $elapsed[$n]+=$span
    }
    $left = $pending -join ','
    if (!$left) {$left='done'}
    Write-Output ("{0} {1,-16} {2,-12} | from now {3:0.0}-{4:0.0} weeks" -f $i,$names[$i],$left,($elapsed[0]*$factor),($elapsed[1]*$factor))
}
foreach ($letter in @('A','B','C','D')) {
    $v=$counts[$letter]
    Write-Output ("{0}  {1}/8 done | {2}-{3} person-hours left" -f $letter,$v[0],$v[1],$v[2])
}
Write-Output ("Assumes {0} hours per person per week and {1}% contingency. Open PRs and ideas do not count." -f $HoursPerWeek,$BufferPercent)
