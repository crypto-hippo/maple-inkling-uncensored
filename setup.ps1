[CmdletBinding()]
param([switch]$SkipModel)
$ErrorActionPreference = 'Stop'
$python = Join-Path $PSScriptRoot '.venv\Scripts\python.exe'
if (!(Test-Path -LiteralPath $python)) {
    python -m venv (Join-Path $PSScriptRoot '.venv')
    if ($LASTEXITCODE) { throw 'Unable to create the Python environment. Use Python 3.11 or newer.' }
}

$build = 'b13417'
$runtime = Join-Path $PSScriptRoot 'runtime'
$packages = [ordered]@{
    'llama-b13417-bin-win-cuda-13.5-x64.zip' = '342e00a58e3b68ca72f94432edf897f89e44abf1560ab59ef79b34d3bea9a12d'
    'cudart-llama-bin-win-cuda-13.5-x64.zip' = 'c2bf4cc202bfbaaa7a0b75f5082457c3811326947bb216059b72839d844e9cba'
}
$marker = Join-Path $runtime "$build.ready"
$server = Join-Path $runtime 'llama-server.exe'
$required = @('llama-server.exe', 'llama-server-impl.dll', 'ggml-cuda.dll', 'cudart64_13.dll', 'cublas64_13.dll', 'cublasLt64_13.dll')
$missing = $required | Where-Object { !(Test-Path -LiteralPath (Join-Path $runtime $_)) }
if ($missing -or !(Test-Path -LiteralPath $marker)) {
    New-Item -ItemType Directory -Path $runtime -Force | Out-Null
    foreach ($name in $packages.Keys) {
        Write-Host "Installing $name"
        $zip = Join-Path $runtime $name
        $url = "https://github.com/ggml-org/llama.cpp/releases/download/$build/$name"
        curl.exe --fail --silent --show-error --location --retry 3 --output $zip $url
        if ($LASTEXITCODE) { throw "Could not download $name" }
        if ((Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ne $packages[$name]) {
            throw "Checksum mismatch for $name"
        }
        Expand-Archive -LiteralPath $zip -DestinationPath $runtime -Force
        Remove-Item -LiteralPath $zip
    }
    & $server --version
    if ($LASTEXITCODE) { throw 'llama-server did not start.' }
    Set-Content -LiteralPath $marker -Value $build
}

if (!$SkipModel) {
    & $python -m pip install --disable-pip-version-check -q 'huggingface_hub==1.33.0'
    if ($LASTEXITCODE) { throw 'Could not install the Hugging Face downloader.' }
    & $python (Join-Path $PSScriptRoot 'download.py')
    if ($LASTEXITCODE) { throw 'Model download failed. Run setup.ps1 again to retry.' }
    Write-Host 'Ready. Run .\run.ps1 to launch Inkling 2 Mini Uncensored.'
}
