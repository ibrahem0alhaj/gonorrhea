# Fallback for a coding chat without the GitHub connector. No scheduling or auto-merge.
# Invoke from the clone root AFTER tests and a scoped local commit.
[CmdletBinding()]
param(
    [ValidateSet('ibrahem0alhaj/gonorrhea')][string]$Repo = 'ibrahem0alhaj/gonorrhea',
    [Parameter(Mandatory)][ValidatePattern('^[A-Da-d][0-7]$')][string]$Task,
    [Parameter(Mandatory)][ValidateLength(6,100)][string]$Title,
    [Parameter(Mandatory)][string]$BodyFile,
    [Parameter(Mandatory)][ValidateSet('Passed','Blocked')][string]$Checks
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$reviewer = 'ibrahem0alhaj'

function Invoke-ProjectCommand {
    param([string]$Executable,[string[]]$Arguments)
    $result = & $Executable @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Executable $($Arguments[0]) failed ($LASTEXITCODE). Check state before retrying." }
    return ($result -join [Environment]::NewLine).Trim()
}
function Read-ProjectApi {
    param([string]$Endpoint)
    return (Invoke-ProjectCommand 'gh' @('api','--hostname','github.com',$Endpoint) | ConvertFrom-Json)
}
function Find-ProjectPull {
    $escaped = [Uri]::EscapeDataString($owner + ':' + $branch)
    $found = @(Read-ProjectApi "repos/$Repo/pulls?state=all&head=$escaped&per_page=100" | Where-Object {
        $_.head.ref -ceq $branch -and $_.head.repo -and $_.head.repo.full_name -eq $Repo
    })
    if ($found.Count -gt 1) { throw 'Ambiguous branch history. Use a new task branch.' }
    if ($found.Count -eq 1) {
        $p = $found[0]
        if ($p.state -ne 'open' -or $p.base.ref -cne 'main' -or $p.base.repo.full_name -ne $Repo -or $p.user.login -ne $login) {
            throw 'Closed, merged, wrong-base or differently authored PR. Do not reuse this branch.'
        }
        return $p
    }
}
if ($Title -match '[\r\n]') { throw 'Use a one-line title.' }
$root = Invoke-ProjectCommand 'git' @('rev-parse','--show-toplevel')
if ((Resolve-Path -LiteralPath $root).Path -ne (Get-Location).Path -or
    (Resolve-Path -LiteralPath $PSScriptRoot).Path -ne (Join-Path (Get-Location).Path 'tools')) {
    throw 'Run the helper from its own repository root.'
}
$branch = Invoke-ProjectCommand 'git' @('branch','--show-current')
$key = $Task.ToLowerInvariant()
if ($branch -cnotmatch "^codex/$key-[a-z0-9][a-z0-9-]*$") { throw "Expected codex/$key-short-description." }
if (Invoke-ProjectCommand 'git' @('status','--porcelain')) { throw 'Review and commit only your own changes first. Preserve unrelated work.' }
foreach ($mode in @('fetch','push')) {
    $options = @('remote','get-url','--all','origin')
    if ($mode -eq 'push') { $options = @('remote','get-url','--push','--all','origin') }
    $url = Invoke-ProjectCommand 'git' $options
    if ($url -notmatch ('^(?:https://github\.com/|git@github\.com:|ssh://git@github\.com/)' + [regex]::Escape($Repo) + '(?:\.git)?$')) {
        throw "Unexpected $mode destination. Verify the selected private game repo and origin."
    }
}
$owner = $Repo.Split('/')[0]
$project = Read-ProjectApi "repos/$Repo"
if ([string]$project.id -ne '1509415485' -or !$project.private -or $project.archived -or $project.full_name -ne $Repo -or $project.default_branch -cne 'main' -or !$project.permissions.push) {
    throw 'Select the intended writable private game repository on github.com with main as default.'
}
$login = (Read-ProjectApi 'user').login
$body = [IO.File]::ReadAllText((Resolve-Path -LiteralPath $BodyFile).Path,[Text.Encoding]::UTF8)
if ($body.Length -lt 40 -or $body.Length -gt 50000 -or $body -notmatch '(?im)^## What I did' -or $body -notmatch '(?im)^## Checks' -or $body -notmatch '(?im)^## Risks' -or $body -notmatch '(?im)^## Review') {
    throw 'Complete all four headings of the PR template in a UTF-8 report.'
}
$null = Invoke-ProjectCommand 'git' @('fetch','--no-tags','origin','refs/heads/main:refs/remotes/origin/main')
$sha = Invoke-ProjectCommand 'git' @('rev-parse','HEAD')
$null = Invoke-ProjectCommand 'git' @('diff','--check','origin/main...HEAD')
$paths = Invoke-ProjectCommand 'git' @('diff','--name-only','origin/main...HEAD')
if (!$paths) { throw 'No changes relative to main. No PR needed.' }
if ($paths -match '(?im)(^|/)(\.env(?:\..*)?|\.godot|export_credentials\.cfg|build|local)(/|$)|\.(pem|pfx|key|exe|tpz|pck|zip)$') {
    throw 'Potential secret, cache or build artifact in the diff. Review locally.'
}
$existing = Find-ProjectPull
if ($existing -and $Checks -eq 'Blocked' -and !$existing.draft) {
    throw 'Existing PR is ready for review. Clearly flag the blocker there before updating it.'
}
if ($existing -and (!([string]$existing.body).StartsWith('<!-- ten-unread:managed -->') -or
    !([string]$existing.body).TrimEnd().EndsWith('<!-- ten-unread:end -->'))) {
    throw 'Preserve the existing human-written description. Use the GitHub connector to append your evidence.'
}
$headRef = 'refs/heads/' + $branch
$remote = Invoke-ProjectCommand 'git' @('ls-remote','--heads','origin',$headRef)
if ($remote -and !$existing -and ($remote -split '\s+')[0] -ne $sha) {
    throw 'A different remote tip has no matching open PR. Check ownership before publishing.'
}
$null = Invoke-ProjectCommand 'git' @('push','--set-upstream','origin',($branch + ':' + $headRef))
$verified = Invoke-ProjectCommand 'git' @('ls-remote','--heads','origin',$headRef)
if (($verified -split '\s+')[0] -ne $sha) { throw 'Remote tip differs. Stop and check the branch.' }

$target = 'github.com/' + $Repo
$roleName = @{ A='Online'; B='Combat'; C='Cast'; D='Arena' }[$Task.Substring(0,1).ToUpperInvariant()]
$badge = $Task.ToUpperInvariant() + ' ' + [char]0x00b7 + ' ' + $roleName
$heading = '[' + $badge + '] ' + $Title
if ($Checks -eq 'Blocked') { $heading = '[BLOCKED] ' + $heading }
$report = "<!-- ten-unread:managed -->" + [Environment]::NewLine + "**Chat $badge** | $branch" + [Environment]::NewLine + [Environment]::NewLine + $body.Trim() + [Environment]::NewLine + [Environment]::NewLine + 'Submitted revision: ' + $sha + [Environment]::NewLine + '<!-- ten-unread:end -->'
$tmp = [IO.Path]::GetTempFileName()
try {
    [IO.File]::WriteAllText($tmp,$report,[Text.UTF8Encoding]::new($false))
    if (!$existing) {
        $create = @('pr','create','--repo',$target,'--base','main','--head',$branch,'--title',$heading,'--body-file',$tmp)
        if ($Checks -eq 'Blocked') { $create += '--draft' }
        $null = Invoke-ProjectCommand 'gh' $create
    } else {
        $id = [string]$existing.number
        $null = Invoke-ProjectCommand 'gh' @('pr','edit',$id,'--repo',$target,'--title',$heading,'--body-file',$tmp)
        if ($existing.draft -and $Checks -eq 'Passed' -and ([string]$existing.title).StartsWith('[BLOCKED]')) {
            $null = Invoke-ProjectCommand 'gh' @('pr','ready',$id,'--repo',$target)
        }
    }
} finally {
    [IO.File]::Delete($tmp)
}
$pr = Find-ProjectPull
if (!$pr -or $pr.head.sha -ne $sha) { throw 'Verify PR creation and SHA in GitHub before retrying. Do not duplicate.' }
Write-Output ("Verified " + $pr.html_url + " -> main @ " + $sha)
if ($pr.draft) { Write-Output 'Draft. No review request sent.' }
elseif ($login -ne $reviewer -and $reviewer -notin @($pr.requested_reviewers | ForEach-Object { $_.login })) {
    try {
        $null = Invoke-ProjectCommand 'gh' @('pr','edit',[string]$pr.number,'--repo',$target,'--add-reviewer',$reviewer)
        Write-Output "Requested review from @$reviewer."
    } catch { Write-Warning "PR exists. Reviewer request failed. Give the verified URL to Ibrahim." }
} elseif ($login -eq $reviewer) { Write-Output 'Ibrahim authored this PR. Another human handles any required formal approval.' }
