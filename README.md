# Inkling 2 Mini Uncensored

This folder runs [AtomicChat's AD-IQ2_M build](https://huggingface.co/AtomicChat/Inkling-2-Mini-Uncensored-GGUF/tree/2e6b4ff97f7db71b30bf472fb76d7bf66b60f9c8) of Inkling 2 Mini on Windows. It accepts text and images and replies with text. This community model is tuned to refuse fewer requests and can still decline a prompt. The compact 2-bit model trades some accuracy for lower GPU memory use.

## Start or stop

Run these commands in PowerShell.

```powershell
Set-Location "$HOME\apps\maple-inkling-uncensored"
.\setup.ps1   # First install or repair
.\run.ps1     # Start the local server or show its address
```

Open [local chat](http://127.0.0.1:9931/) in your browser. The paths `/v1` and `/chat` return 404 when opened directly. You can close the terminal after startup. After 10 idle minutes the model sleeps to release GPU memory. The first request after that can take a few seconds. To stop the server entirely, run `.\run.ps1 -Stop`.

## Local API

Use `http://127.0.0.1:9931/v1` as the base URL in API clients. The model ID is `inkling-2-mini-uncensored`. The server listens on loopback only. It requires no API key. Local programs can access it while it runs.

```powershell
$body = @{
    model = 'inkling-2-mini-uncensored'
    messages = @(@{ role = 'user'; content = 'What is 12 times 7?' })
    max_tokens = 256
} | ConvertTo-Json -Depth 5
$reply = Invoke-RestMethod -Method Post -Uri 'http://127.0.0.1:9931/v1/chat/completions' -Body $body -ContentType 'application/json'
$reply.choices[0].message.content
```

## Files

- `.venv` holds the Python downloader. The scripts call its interpreter directly. For an interactive Python session, run `. .\.venv\Scripts\Activate.ps1` and then `python`.
- `models\Inkling-2-Mini-Uncensored` holds the weights and the vision projector. `download.py` pins the revision and verifies SHA-256 checksums.
- `runtime` holds [llama.cpp b13417](https://github.com/ggml-org/llama.cpp/releases/tag/b13417) and its CUDA libraries. Setup requires Windows x64, Python 3.11 or newer, curl and an NVIDIA driver compatible with CUDA 13.
- `logs\server.log` contains local diagnostics. To check startup, use `Get-Content .\logs\server.log -Tail 30`.

The default context is 8,192 tokens with one request at a time. No network downloads are needed for normal startup after setup.
