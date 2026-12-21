param(
    [string]$DbHost = "127.0.0.1",
    [int]$Port = 3307,
    [string]$User = "root",
    [string]$Password = "",
    [string]$Database = "kendalaku"
)

$ErrorActionPreference = "Stop"

function Resolve-MySqlTool {
    param([string]$ToolName)
    $cmd = Get-Command $ToolName -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $xamppPath = "C:\xampp\mysql\bin\$ToolName.exe"
    if (Test-Path $xamppPath) { return $xamppPath }
    throw "$ToolName tidak ditemukan di PATH maupun $xamppPath."
}

Write-Host "PERINGATAN: Operasi ini akan menghapus (DROP) dan membuat ulang database '$Database' di ${DbHost}:${Port}." -ForegroundColor Yellow
$confirm = Read-Host "Lanjutkan reset database? [y/N]"
if ($confirm -notin @("y", "Y", "yes", "YES")) {
    Write-Host "Reset database dibatalkan." -ForegroundColor Gray
    exit 0
}

$wantBackup = Read-Host "Buat backup mysqldump ke folder backups/ terlebih dahulu? [y/N]"
if ($wantBackup -in @("y", "Y", "yes", "YES")) {
    $backupScript = Join-Path $PSScriptRoot "backup-db.ps1"
    & $backupScript -DbHost $DbHost -Port $Port -User $User -Password $Password -Database $Database
}

$mysql = Resolve-MySqlTool "mysql"
$sql = "DROP DATABASE IF EXISTS ``$Database``; CREATE DATABASE ``$Database`` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"

$args = @("-h", $DbHost, "-P", "$Port", "-u", $User, "-e", $sql)
if ($Password -ne "") {
    $args += "-p$Password"
}

Write-Host "Mereset database '$Database'..." -ForegroundColor Cyan
& $mysql @args
if ($LASTEXITCODE -ne 0) {
    throw "Perintah mysql gagal dengan exit code $LASTEXITCODE"
}

Write-Host "Database '$Database' berhasil dibuat ulang (utf8mb4_unicode_ci)." -ForegroundColor Green
Write-Host ""
Write-Host "Langkah berikutnya (migrasi + seed otomatis):" -ForegroundColor Cyan
Write-Host "  1. Jalankan server API: cd backend; go run ./cmd/api"
Write-Host "  2. Atau jalankan seeder saja: cd backend; go run ./cmd/seed"
