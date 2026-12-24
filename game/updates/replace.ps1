# Runs once, inside Windows PowerShell, after the game verifies the download.
param([int]$GameId, [string]$Token, [string]$Digest, [int]$Build)

$ErrorActionPreference = 'Stop'
$game = [Diagnostics.Process]::GetProcessById($GameId)
$exe = $game.MainModule.FileName
$prefix = $exe + '.' + $Token
$stage = $prefix + '.tmp'
$backup = $prefix + '.bak'
$receipt = $prefix + '.ready'
$waiting = $stage + '.waiting'

function Start-UnreadGame([string]$Argument) {
    $info = [Diagnostics.ProcessStartInfo]::new($exe, '-- ' + $Argument)
    $info.UseShellExecute = $false
    $info.WorkingDirectory = [IO.Path]::GetDirectoryName($exe)
    return [Diagnostics.Process]::Start($info)
}

function Test-MenuReady([Diagnostics.Process]$Process) {
    $timer = [Diagnostics.Stopwatch]::StartNew()
    while ($timer.Elapsed.TotalSeconds -lt 45) {
        if ($Process.WaitForExit(150)) { return $false }
        if ([IO.File]::Exists($receipt)) {
            $reported = [IO.File]::ReadAllText($receipt)
            if ($reported) { return ($reported -eq [string]$Build) }
        }
    }
    return $false
}

# Serialize replacements from multiple instances running the same EXE.
$lock = [IO.FileStream]::new($exe + '.updating', [IO.FileMode]::CreateNew,
    [IO.FileAccess]::Write, [IO.FileShare]::None, 1, [IO.FileOptions]::DeleteOnClose)
try {
    [IO.File]::WriteAllText($waiting, '')
    if (-not $game.WaitForExit(30000)) { return }
    $installed = $false
    try {
        [IO.File]::Replace($stage, $exe, $backup)
        # Hold a read lock between the final hash check and process creation.
        $stream = [IO.File]::OpenRead($exe)
        $sha256 = [Security.Cryptography.SHA256]::Create()
        try {
            $actual = [BitConverter]::ToString($sha256.ComputeHash($stream)).Replace('-', '')
            if ($actual -ne $Digest) {
                throw 'Installed file changed'
            }
            $candidate = Start-UnreadGame ('--updated=' + $Token)
        } finally {
            $sha256.Dispose()
            $stream.Dispose()
        }
        $installed = Test-MenuReady $candidate
    } finally {
        if ($installed) {
            [IO.File]::Delete($backup)
        } else {
            if ($candidate -and -not $candidate.HasExited) {
                $candidate.Kill()
                $candidate.WaitForExit()
            }
            if ([IO.File]::Exists($backup)) {
                if ([IO.File]::Exists($exe)) {
                    [IO.File]::Replace($backup, $exe, $stage)
                } else {
                    [IO.File]::Move($backup, $exe)
                }
            }
            Start-UnreadGame '--update-failed' | Out-Null
        }
    }
} finally {
    $lock.Dispose()
    [IO.File]::Delete($waiting)
    [IO.File]::Delete($receipt)
    [IO.File]::Delete($stage)
}
