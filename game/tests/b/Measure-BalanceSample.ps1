# Input is an eligible baseline sample using docs/07_PLAYTEST.md's pipe header.
# Append pilot and night columns for cross-pilot and cross-night coverage.
# Slot alone is not a stable pilot identifier. Utility and notes remain verbatim.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Path,
    [Parameter(Mandatory)][ValidateSet('Human', 'Synthetic')][string]$EvidenceKind
)

$lines = @(Get-Content -LiteralPath $Path | Where-Object { $_.Trim() })
$header = 'build|mode|round|slot|kit|side|ping|KO/D|utility|zone s|fun|note'
if ($lines.Count -lt 2) {
    throw 'Expected a header and at least one playtest row.'
}
$columns = @($lines[0].Split('|').Trim())
$headerText = $columns -join '|'
if ($headerText -notin @($header, "$header|pilot|night")) {
    throw "Expected $header with optional trailing pilot|night columns."
}
$hasPilot = $columns.Count -eq 14
$rows = @(
    for ($index = 1; $index -lt $lines.Count; $index++) {
        $cells = $lines[$index].Split('|').Trim()
        if ($cells.Count -ne $columns.Count -or
            ($cells[0..5] -contains '') -or $cells[7] -notmatch '^(\d+)\s*/\s*(\d+)$' -or
            $cells[10] -notmatch '^[1-5]$' -or
            ($hasPilot -and ($cells[12..13] -contains ''))) {
            throw "Invalid playtest row $($index + 1). Check the column count, identifiers, KO/D and fun score."
        }
        [pscustomobject]@{
            Build = $cells[0]
            Mode = $cells[1]
            Round = $cells[2]
            Slot = $cells[3]
            Kit = $cells[4]
            Side = $cells[5]
            Ping = $cells[6]
            KOs = [int]($cells[7].Split('/')[0])
            Deaths = [int]($cells[7].Split('/')[1])
            Utility = $cells[8]
            Fun = [int]$cells[10]
            Note = $cells[11]
            Pilot = if ($hasPilot) { $cells[12] }
            Night = if ($hasPilot) { $cells[13] }
        }
    }
)

$duplicates = $rows | Group-Object Build, Mode, Night, Round, Slot | Where-Object Count -gt 1
if ($duplicates) {
    throw 'Duplicate build/mode/night/round/slot. Use unique round IDs within each night.'
}

$groups = @(
    foreach ($group in ($rows | Group-Object Build, Mode, Kit, Pilot)) {
        $first = $group.Group[0]
        [pscustomobject]@{
            Build = $first.Build
            Mode = $first.Mode
            Kit = $first.Kit
            Pilot = $first.Pilot
            Appearances = $group.Count
            KOs = ($group.Group | Measure-Object KOs -Sum).Sum
            Deaths = ($group.Group | Measure-Object Deaths -Sum).Sum
            MeanFun = [math]::Round(($group.Group | Measure-Object Fun -Average).Average, 2)
            Rounds = @($group.Group | Select-Object Night, Round, Slot, Side, Ping, KOs, Deaths, Utility, Fun, Note)
        }
    }
)
$coverage = @(
    foreach ($group in ($rows | Group-Object Build, Mode, Kit)) {
        $first = $group.Group[0]
        $pilots = @($group.Group.Pilot | Where-Object { $_ } | Sort-Object -Unique)
        $nights = @($group.Group.Night | Where-Object { $_ } | Sort-Object -Unique)
        [pscustomobject]@{
            Build = $first.Build
            Mode = $first.Mode
            Kit = $first.Kit
            Pilots = $pilots.Count
            Nights = $nights.Count
            MeetsRotationMinimum = $pilots.Count -ge 3 -and $nights.Count -ge 2
        }
    }
)
[pscustomobject]@{
    EvidenceKind = $EvidenceKind
    HasPilotAndNight = $hasPilot
    CoverageByBuildModeKit = $coverage
    ResultsByBuildModeKitPilot = $groups
}
