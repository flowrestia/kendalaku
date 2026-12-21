param(
    [string]$DbHost = "127.0.0.1",
    [int]$Port = 3307,
    [string]$User = "root",
    [string]$Password = "",
    [string]$Database = "kendalaku",
    [string]$OutputDir = "backups"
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

$mysqldump = Resolve-MySqlTool "mysqldump"

$repoRoot = Split-Path -Parent $PSScriptRoot
$targetDir = if ([System.IO.Path]::IsPathRooted($OutputDir)) { $OutputDir } else { Join-Path $repoRoot $OutputDir }
if (-not (Test-Path $targetDir)) {
    New-Item -ItemType Directory -Path $targetDir | Out-Null
}

$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$outFile = Join-Path $targetDir "${Database}_${timestamp}.sql"

$args = @("-h", $DbHost, "-P", "$Port", "-u", $User, "--single-transaction", "--routines", "--triggers")
if ($Password -ne "") {
    $args += "-p$Password"
}
$args += @("--databases", $Database, "--result-file=$outFile")

Write-Host "Membuat backup database '$Database' dari ${DbHost}:${Port}..." -ForegroundColor Cyan
& $mysqldump @args
if ($LASTEXITCODE -ne 0) {
    throw "mysqldump gagal dengan exit code $LASTEXITCODE"
}

Write-Host "Backup tersimpan di: $outFile" -ForegroundColor Green
