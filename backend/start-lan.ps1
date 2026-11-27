$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
if (!(Test-Path .venv\Scripts\python.exe)) { python -m venv .venv; if ($LASTEXITCODE) { exit $LASTEXITCODE } }
& .\.venv\Scripts\python.exe -m pip install -r requirements.txt
if ($LASTEXITCODE) { exit $LASTEXITCODE }
if (!$env:BETAVAN_INVITE) { $env:BETAVAN_INVITE = Read-Host 'Enter a private test invitation code' }
if ($env:BETAVAN_INVITE.Length -lt 8) { throw 'Use a test invitation code with at least 8 characters.' }
$env:BETAVAN_DB = Join-Path $PSScriptRoot 'betavan.sqlite'
Write-Host 'Use this computer IPv4 address with port 8000 on both phones (same trusted Wi-Fi).'
ipconfig
& .\.venv\Scripts\python.exe -m uvicorn main:app --host 0.0.0.0 --port 8000
