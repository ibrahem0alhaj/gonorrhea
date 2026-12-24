#requires -Version 7.2
using namespace System.Security.Cryptography
using namespace System.Net
using namespace System.Net.Sockets

param([Parameter(Mandatory)][string]$GodotConsole)

$ErrorActionPreference = 'Stop'
$engine = (Resolve-Path -LiteralPath $GodotConsole).Path
$root = Split-Path -Parent $PSScriptRoot
$id = 'UnreadUpdate-' + [Guid]::NewGuid().ToString('N')
$run = Join-Path $root "local/$id"
$game = Join-Path $run 'game'
$asset = Join-Path $run 'build/10-Unread-Windows-x64'
$target = Join-Path $run '10 Unread.exe'
$key = $null
$rsa = $null
$server = [TcpListener]::new([IPAddress]::Loopback, 0)
$server.Start()
$origin = 'http://127.0.0.1:' + $server.LocalEndpoint.Port

function Export-Fixture([int]$Build) {
    $code = $source -replace '(?m)^const BUILD := [0-9]+', "const BUILD := $Build"
    Set-Content -LiteralPath "$game/updates/windows_update.gd" -Value $code -NoNewline
    & $engine --headless --path $game --export-release 'Windows x64' "$asset.exe" *> "$run/export.log"
    if ($LASTEXITCODE -ne 0 -or (Select-String "$run/export.log" -Pattern 'ERROR:')) {
        throw "Export failed. See $run/export.log"
    }
    & "$run/tools/Sign-WindowsUpdate.ps1" -KeyName $id
}

function Send-Response([TcpClient]$Client, [string]$Case) {
    $stream = $Client.GetStream()
    $stream.ReadTimeout = 5000
    $stream.WriteTimeout = 5000
    $reader = [IO.StreamReader]::new($stream)
    $path = $reader.ReadLine().Split(' ')[1]
    while ($reader.ReadLine()) {}
    $status = '200 OK'
    $headers = ''
    $body = [byte[]]::new(0)
    if ($Case -eq 'private') {
        $status = '404 Not Found'
    } elseif ($path.StartsWith('/latest/download/')) {
        $status = '302 Found'
        $headers = "Location: $origin/stable/$([IO.Path]::GetFileName($path))`r`n"
    } elseif ($path -eq '/stable/10-Unread-Windows-x64.txt') {
        $body = [Text.Encoding]::ASCII.GetBytes($descriptor)
    } elseif ($path -eq '/stable/10-Unread-Windows-x64.exe') {
        $body = $payload
    } else {
        throw "Unexpected request $path"
    }
    $header = "HTTP/1.1 $status`r`n${headers}Content-Length: $($body.Length)`r`nConnection: close`r`n`r`n"
    $stream.Write([Text.Encoding]::ASCII.GetBytes($header))
    if ($body.Length -gt 1MB) {
        $stream.Write($body, 0, 1MB)
        if ($Case -eq 'interrupted') { return }
        Start-Sleep -Milliseconds 180
        $stream.Write($body, 1MB, $body.Length - 1MB)
    } else {
        $stream.Write($body)
    }
}

function Test-UpdateCase([string]$Case, [string]$Expected) {
    foreach ($name in 'result.txt','progress') { [IO.File]::Delete("$run/$name") }
    $process = Start-Process -FilePath $target -ArgumentList '--headless','--max-fps','60' -WindowStyle Hidden -PassThru
    $timer = [Diagnostics.Stopwatch]::StartNew()
    while (-not [IO.File]::Exists("$run/result.txt")) {
        if ($timer.Elapsed.TotalSeconds -gt 65) {
            if (-not $process.HasExited) { $process.Kill() }
            throw "Timeout in $Case. Inspect $run"
        }
        if ($server.Pending()) {
            $client = $server.AcceptTcpClient()
            try { Send-Response $client $Case } finally { $client.Dispose() }
        } else {
            Start-Sleep -Milliseconds 30
        }
    }
    if (-not $process.WaitForExit(5000)) { throw "Game still running in $Case" }
    $result = [IO.File]::ReadAllText("$run/result.txt")
    if ($result -cne $Expected) { throw "$Case gave '$result', expected '$Expected'" }
    $expectedHash = if ($Case -in 'success','older') { $newHash } else { $oldHash }
    if ((Get-FileHash -LiteralPath $target).Hash -ne $expectedHash) { throw "Wrong EXE after $Case" }
    if (Get-ChildItem -LiteralPath $run | Where-Object Name -Like '10 Unread.exe.*') {
        throw "Staging files left after $Case"
    }
    if ($Case -eq 'success' -and -not [IO.File]::Exists("$run/progress")) { throw 'Missing progress' }
    Write-Output "PASS $Case - $result"
}

try {
    New-Item -ItemType Directory -Path $game,"$run/tools","$run/build" | Out-Null
    Get-ChildItem -LiteralPath "$root/game" -Exclude '.godot','tests' | Copy-Item -Destination $game -Recurse
    Copy-Item "$PSScriptRoot/Sign-WindowsUpdate.ps1" "$run/tools"
    Copy-Item "$root/game/tests/a/update_probe.gd" $game
    # Use a separate user:// profile and a loopback-only feed in these copies.
    $project = [IO.File]::ReadAllText("$game/project.godot").Replace('config/name="10 Unread"', "config/name=`"$id`"")
    Set-Content -LiteralPath "$game/project.godot" -Value $project -NoNewline
    $main = [IO.File]::ReadAllText("$game/core/main.gd").Replace('func _ready() -> void:',
        "func _ready() -> void:`n`tadd_child(preload(`"res://update_probe.gd`").new())")
    Set-Content -LiteralPath "$game/core/main.gd" -Value $main -NoNewline
    $source = [IO.File]::ReadAllText("$game/updates/windows_update.gd").Replace(
        'https://github.com/ibrahem0alhaj/gonorrhea/releases', $origin)
    if (-not $source.Contains($origin) -or -not $project.Contains($id)) {
        throw 'Could not isolate the test feed and settings'
    }
    $parameters = [CngKeyCreationParameters]::new()
    $parameters.Parameters.Add([CngProperty]::new('Length', [BitConverter]::GetBytes(3072), [CngPropertyOptions]::None))
    $key = [CngKey]::Create([CngAlgorithm]::Rsa, $id, $parameters)
    $rsa = [RSACng]::new($key)
    Set-Content -LiteralPath "$game/updates/public.txt" -Value $rsa.ExportSubjectPublicKeyInfoPem()

    Export-Fixture 1
    Copy-Item "$asset.exe" $target
    $oldHash = (Get-FileHash -LiteralPath $target).Hash
    $first = [IO.File]::ReadAllText("$asset.txt")
    $descriptor = $first
    Test-UpdateCase private '1 Updates unavailable. Try again later.'
    Test-UpdateCase current '1 Already up to date.'

    Export-Fixture 2
    $newHash = (Get-FileHash -LiteralPath "$asset.exe").Hash
    $valid = [IO.File]::ReadAllBytes("$asset.exe")
    $payload = $valid
    $signed = [IO.File]::ReadAllText("$asset.txt")
    $wrong = [RSA]::Create(3072)
    $message = $signed.Substring(0, $signed.LastIndexOf("`n"))
    $signature = $wrong.SignData([Text.Encoding]::ASCII.GetBytes($message),
        [HashAlgorithmName]::SHA256, [RSASignaturePadding]::Pkcs1)
    $wrong.Dispose()
    $descriptor = $message + "`n" + [Convert]::ToBase64String($signature)
    Test-UpdateCase wrong-signer "1 Couldn’t verify update."
    $descriptor = $signed
    Test-UpdateCase interrupted '1 Update failed. Try again.'
    $payload[1024] = $payload[1024] -bxor 1
    Test-UpdateCase tampered "1 Couldn’t verify update."
    $payload[1024] = $payload[1024] -bxor 1

    # A mislabeled release starts but reports the wrong build at the menu.
    Copy-Item -LiteralPath $target -Destination "$asset.exe" -Force
    & "$run/tools/Sign-WindowsUpdate.ps1" -KeyName $id
    $descriptor = [IO.File]::ReadAllText("$asset.txt")
    $payload = [IO.File]::ReadAllBytes("$asset.exe")
    Test-UpdateCase wrong-build 'restarted 1 Update failed. Try again.'

    # Correctly signed, deliberately unlaunchable file exercises automatic recovery.
    [IO.File]::WriteAllText("$asset.exe", 'not a Windows executable')
    & "$run/tools/Sign-WindowsUpdate.ps1" -KeyName $id
    $descriptor = [IO.File]::ReadAllText("$asset.txt")
    $payload = [IO.File]::ReadAllBytes("$asset.exe")
    Test-UpdateCase bad-launch 'restarted 1 Update failed. Try again.'

    $descriptor = $signed
    $payload = $valid
    Test-UpdateCase success 'restarted 2 Updated.'
    $descriptor = $first
    Test-UpdateCase older '2 Already up to date.'
    # Drop the large binaries after a successful run.
    foreach ($file in $target,"$asset.exe") { [IO.File]::Delete($file) }
} finally {
    $server.Stop()
    if ($rsa) { $rsa.Dispose() }
    if ($key) { $key.Delete() }
}
