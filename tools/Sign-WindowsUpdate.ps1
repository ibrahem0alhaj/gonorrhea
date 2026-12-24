#requires -Version 7.2
using namespace System.Security.Cryptography

[CmdletBinding()]
param([string]$KeyName = '10 Unread Stable Windows x64')

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$updates = Join-Path $root 'game/updates'
$asset = Join-Path $root 'build/10-Unread-Windows-x64'
$game = Get-Item -LiteralPath ($asset + '.exe')
if ($game.Length -lt 1 -or $game.Length -gt 512MB) { throw 'Invalid Windows build size' }

$source = Get-Content -LiteralPath "$updates/windows_update.gd" -Raw
if ($source -notmatch '(?m)^const BUILD := ([1-9][0-9]*)\r?$') { throw 'Missing BUILD' }
$build = [int]$Matches[1]
$key = [CngKey]::Open($KeyName)
$rsa = [RSACng]::new($key)
try {
    $pinned = [IO.File]::ReadAllText("$updates/public.txt").Replace("`r", '').Trim()
    if ($rsa.ExportSubjectPublicKeyInfoPem().Replace("`r", '').Trim() -cne $pinned) {
        throw 'Signing key does not match the public key pinned in this checkout'
    }
    $hash = (Get-FileHash -LiteralPath $game.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    $payload = '10-unread/windows-x64/stable', $build, $game.Length, $hash -join "`n"
    $signature = $rsa.SignData([Text.Encoding]::ASCII.GetBytes($payload),
        [HashAlgorithmName]::SHA256, [RSASignaturePadding]::Pkcs1)
    $descriptor = $payload + "`n" + [Convert]::ToBase64String($signature)
    [IO.File]::WriteAllText($asset + '.txt', $descriptor, [Text.Encoding]::ASCII)
    Write-Output "Signed Windows build $build ($hash) in $root/build"
} finally {
    $rsa.Dispose()
    $key.Dispose()
}
