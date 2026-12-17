[CmdletBinding()]
param([switch]$Stop)

$ErrorActionPreference = 'Stop'
$server = Join-Path $PSScriptRoot 'runtime\llama-server.exe'
$modelDir = 'models\Inkling-2-Mini-Uncensored'
$model = "$modelDir\Inkling-2-Mini-Uncensored-AD-IQ2_M.gguf"
$vision = "$modelDir\mmproj-Inkling-2-Mini-Uncensored-F16.gguf"
$port = 9931
$url = "http://127.0.0.1:$port"
$logs = Join-Path $PSScriptRoot 'logs'
$stderr = Join-Path $logs 'server.log'
$pidFile = Join-Path $logs 'server.pid'
$running = $null
if (Test-Path -LiteralPath $pidFile) {
    $serverId = [int](Get-Content -LiteralPath $pidFile -Raw)
    $running = Get-Process -Id $serverId -ErrorAction SilentlyContinue |
        Where-Object { $_.Path -eq $server }
}

if ($Stop) {
    if ($running) {
        $running | Stop-Process
        $running.WaitForExit()
        Write-Host 'Inkling stopped.'
    } else { Write-Host 'Inkling is already stopped.' }
    return
}

if (!$running) {
    foreach ($file in @($server, (Join-Path $PSScriptRoot $model), (Join-Path $PSScriptRoot $vision))) {
        if (!(Test-Path -LiteralPath $file -PathType Leaf)) { throw 'Run .\setup.ps1 first.' }
    }
    $listeners = [System.Net.NetworkInformation.IPGlobalProperties]::GetIPGlobalProperties().GetActiveTcpListeners()
    if ($port -in $listeners.Port) { throw "Another process is using port $port." }

    New-Item -ItemType Directory -Path $logs -Force | Out-Null
    $options = @(
        '--model', $model, '--mmproj', $vision,
        '--alias', 'inkling-2-mini-uncensored', '--host', '127.0.0.1', '--port', $port,
        '--cors-origins', 'localhost', '--offline', '--jinja', '--ctx-size', 8192, '--parallel', 1,
        '--flash-attn', 'on', '--batch-size', 512, '--ubatch-size', 128,
        '--sleep-idle-seconds', 600
    )
    Write-Host 'Loading Inkling 2 Mini Uncensored...'
    $launch = @{
        FilePath = $server
        ArgumentList = $options
        WorkingDirectory = $PSScriptRoot
        WindowStyle = 'Hidden'
        PassThru = $true
        RedirectStandardOutput = Join-Path $logs 'stdout.log'
        RedirectStandardError = $stderr
    }
    $running = Start-Process @launch
    Set-Content -LiteralPath $pidFile -Value $running.Id
}

for ($try = 0; $try -lt 180; $try++) {
    if ($running.HasExited) {
        Get-Content -LiteralPath $stderr -Tail 12
        throw "Inkling failed to start. See $stderr"
    }
    try {
        $health = Invoke-RestMethod -Uri "$url/health" -TimeoutSec 2
        if ($health.status -eq 'ok') {
            Write-Host "Open Inkling in your browser at $url/"
            Write-Host "For API access, see README.md."
            Write-Host 'Use .\run.ps1 -Stop to unload the model.'
            return
        }
    } catch {
        # The server returns HTTP 503 while it loads the weights.
    }
    Start-Sleep -Seconds 1
}
throw "Inkling is still unavailable. See $stderr"
