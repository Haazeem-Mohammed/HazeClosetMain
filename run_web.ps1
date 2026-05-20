# ╔══════════════════════════════════════════════════════════════════╗
# ║            HazeCloset – Flutter Web Dev Launcher                ║
# ║                                                                  ║
# ║  WHY this script exists:                                         ║
# ║  'flutter run -d chrome' uses --remote-debugging-port which is  ║
# ║  blocked by Windows security policy on this machine.            ║
# ║  This script uses '-d web-server' (no debug port needed) and    ║
# ║  opens Chrome/Edge manually once the server is ready.           ║
# ║                                                                  ║
# ║  Usage:  .\run_web.ps1               (port 5500, opens Chrome)  ║
# ║          .\run_web.ps1 -Port 3000    (custom port)              ║
# ╚══════════════════════════════════════════════════════════════════╝

param(
    [int]$Port = 5500,
    [string]$Browser = "chrome"   # "chrome" or "edge"
)

$AppUrl   = "http://localhost:$Port"
$Timeout  = 180   # seconds to wait for server startup

Write-Host ""
Write-Host "══════════════════════════════════════════" -ForegroundColor Cyan
Write-Host "  HazeCloset Flutter Web Dev Launcher" -ForegroundColor Cyan
Write-Host "══════════════════════════════════════════" -ForegroundColor Cyan
Write-Host ""
Write-Host "  App URL  : $AppUrl" -ForegroundColor Yellow
Write-Host "  Browser  : $Browser" -ForegroundColor Yellow
Write-Host "  Hot reload: press r   |   Hot restart: R   |   Quit: q" -ForegroundColor Green
Write-Host ""

# ── 1. Locate browser executable ────────────────────────────────────────────
$ChromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
$EdgePath   = "C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"

$BrowserExe = if ($Browser -eq "edge") { $EdgePath } else { $ChromePath }
if (-not (Test-Path $BrowserExe)) {
    # Fallback: try the other browser
    $BrowserExe = if (Test-Path $ChromePath) { $ChromePath } elseif (Test-Path $EdgePath) { $EdgePath } else { $null }
}

# ── 2. Start the Flutter web-server in background ───────────────────────────
Write-Host "Starting Flutter web server (web-server mode)..." -ForegroundColor Gray
Write-Host "(This avoids the --remote-debugging-port Windows block)" -ForegroundColor DarkGray
Write-Host ""

$ProjectDir = $PSScriptRoot

# Start flutter in a background job so we can poll its output
$FlutterJob = Start-Job -ScriptBlock {
    param($dir, $port)
    Set-Location $dir
    # Pipe stderr→stdout so we capture everything
    flutter run -d web-server `
        --web-hostname localhost `
        --web-port $port `
        2>&1
} -ArgumentList $ProjectDir, $Port

# ── 3. Poll until server is ready (HTTP 200 on /) ───────────────────────────
$Elapsed = 0
$Ready   = $false

Write-Host "Waiting for Flutter server to start..." -ForegroundColor Gray

while (-not $Ready -and $Elapsed -lt $Timeout) {
    Start-Sleep -Seconds 2
    $Elapsed += 2

    # Show Flutter output live
    $Out = Receive-Job $FlutterJob
    if ($Out) { $Out | ForEach-Object { Write-Host $_ -ForegroundColor DarkGray } }

    # Check if job died early (compile error etc.)
    if ($FlutterJob.State -eq 'Failed' -or $FlutterJob.State -eq 'Completed') {
        Write-Host ""
        Write-Host "Flutter process exited unexpectedly. Check errors above." -ForegroundColor Red
        Remove-Job $FlutterJob -Force
        exit 1
    }

    # Probe the server
    try {
        $Resp = Invoke-WebRequest -Uri $AppUrl -UseBasicParsing -TimeoutSec 2 -ErrorAction Stop
        if ($Resp.StatusCode -eq 200) { $Ready = $true }
    } catch { <# not ready yet #> }

    if ($Elapsed % 10 -eq 0 -and -not $Ready) {
        Write-Host "  Still compiling… ($Elapsed / $Timeout s)" -ForegroundColor DarkGray
    }
}

# ── 4. Open browser ──────────────────────────────────────────────────────────
if ($Ready) {
    Write-Host ""
    Write-Host "✓ Server ready at $AppUrl" -ForegroundColor Green

    if ($BrowserExe -and (Test-Path $BrowserExe)) {
        Write-Host "  Opening $Browser..." -ForegroundColor Green
        # Launch in app-mode window (no browser chrome, looks native)
        Start-Process $BrowserExe -ArgumentList "--new-window", "--app=$AppUrl"
    } else {
        Write-Host "  Browser not found — open $AppUrl manually in Chrome/Edge." -ForegroundColor Yellow
        Start-Process $AppUrl   # let Windows open the default browser
    }
} else {
    Write-Host ""
    Write-Host "✗ Server did not start within $Timeout seconds." -ForegroundColor Red
    Write-Host "  Check the Flutter output above for compile errors." -ForegroundColor Red
    Stop-Job  $FlutterJob
    Remove-Job $FlutterJob -Force
    exit 1
}

# ── 5. Stream Flutter output (hot-reload commands) until user stops ──────────
Write-Host ""
Write-Host "══════════════════════════════════════════" -ForegroundColor Cyan
Write-Host "  Flutter dev server running.              " -ForegroundColor Cyan
Write-Host "  Press r=hot-reload  R=restart  q=quit   " -ForegroundColor Cyan
Write-Host "  Ctrl+C to stop this script.             " -ForegroundColor Cyan
Write-Host "══════════════════════════════════════════" -ForegroundColor Cyan
Write-Host ""

# Keep streaming output until the job ends
while ($FlutterJob.State -eq 'Running') {
    $Out = Receive-Job $FlutterJob
    if ($Out) { $Out | ForEach-Object { Write-Host $_ } }
    Start-Sleep -Milliseconds 500
}

# Drain any remaining output
Receive-Job $FlutterJob | ForEach-Object { Write-Host $_ }
Remove-Job $FlutterJob -Force
