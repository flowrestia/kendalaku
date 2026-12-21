param(
    [string]$DbHost = "127.0.0.1",
    [int]$Port = 3307
)

$ErrorActionPreference = "Stop"
$repoRoot = Split-Path -Parent $PSScriptRoot

function Test-TcpPort {
    param([string]$TargetHost, [int]$TargetPort, [int]$TimeoutMs = 2000)
    $client = New-Object System.Net.Sockets.TcpClient
    try {
        $iar = $client.BeginConnect($TargetHost, $TargetPort, $null, $null)
        $ok = $iar.AsyncWaitHandle.WaitOne($TimeoutMs, $false)
        if (-not $ok) { return $false }
        $client.EndConnect($iar)
        return $true
    } catch {
        return $false
    } finally {
        $client.Close()
    }
}

Write-Host "Memeriksa koneksi MySQL di ${DbHost}:${Port}..." -ForegroundColor Cyan
if (-not (Test-TcpPort -TargetHost $DbHost -TargetPort $Port)) {
    Write-Host "[GAGAL] MySQL tidak terjangkau di ${DbHost}:${Port}. Nyalakan MySQL/XAMPP terlebih dahulu." -ForegroundColor Red
    exit 1
}

$goPass = 0
$goFail = 0
$goSkip = 0

Write-Host "`n=== 1. Menjalankan Backend Go Tests ===" -ForegroundColor Cyan
Push-Location (Join-Path $repoRoot "backend")
try {
    $goOutput = & go test -count=1 -v ./test 2>&1
    $goExit = $LASTEXITCODE
    $goOutput | ForEach-Object { Write-Host $_ }
    $goPass = ($goOutput | Select-String -Pattern '^--- PASS:' ).Count
    $goFail = ($goOutput | Select-String -Pattern '^--- FAIL:' ).Count
    $goSkip = ($goOutput | Select-String -Pattern '^--- SKIP:' ).Count
} finally {
    Pop-Location
}

Write-Host "`n=== 2. Menjalankan Flutter Analyze ===" -ForegroundColor Cyan
Push-Location (Join-Path $repoRoot "mobile")
try {
    & flutter analyze
    $analyzeExit = $LASTEXITCODE

    Write-Host "`n=== 3. Menjalankan Flutter Tests ===" -ForegroundColor Cyan
    $flutterOutput = & flutter test 2>&1
    $flutterExit = $LASTEXITCODE
    $flutterOutput | ForEach-Object { Write-Host $_ }
} finally {
    Pop-Location
}

Write-Host "`n=== RINGKASAN PENGUJIAN ===" -ForegroundColor Cyan
Write-Host "Go Tests        : PASS=$goPass, FAIL=$goFail, SKIP=$goSkip (exit=$goExit)"
Write-Host "Flutter Analyze : exit=$analyzeExit"
Write-Host "Flutter Tests   : exit=$flutterExit"

if ($goExit -ne 0 -or $goFail -gt 0 -or $goSkip -gt 0 -or $analyzeExit -ne 0 -or $flutterExit -ne 0) {
    Write-Host "[GAGAL] Terdapat kegagalan atau test yang di-SKIP." -ForegroundColor Red
    exit 1
}

Write-Host "[LULUS] Semua pengujian backend dan mobile lulus tanpa SKIP." -ForegroundColor Green
exit 0
