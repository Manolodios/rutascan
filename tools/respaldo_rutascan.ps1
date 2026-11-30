#requires -Version 5.1
<#
  RutaScan - Respaldo semanal de la base de datos
  ------------------------------------------------------------------
  Crea un pg_dump comprimido, lo cifra con 7z y guarda el SHA-256.
  Los archivos viven en Documentos\RutaScan-Backups, NUNCA en el repo.
  Requiere PostgreSQL 17 (pg_dump/pg_restore) y 7zr.exe, instalados por
  el procedimiento de docs/DESPLIEGUE-NUBE.md.

  La contraseña del respaldo se lee de CLAVES.txt (RESPALDO_BD_PASSWORD).
  Sin ese archivo no se puede crear ni restaurar el respaldo.
#>

$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $PSScriptRoot
$claves = Join-Path $root "CLAVES.txt"
$backupDir = Join-Path ([Environment]::GetFolderPath("MyDocuments")) "RutaScan-Backups"
$logFile = Join-Path $backupDir "respaldo.log"

New-Item -ItemType Directory -Force -Path $backupDir | Out-Null

function Write-Log([string]$Message) {
    $line = "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') $Message"
    Add-Content -Path $logFile -Value $line -Encoding UTF8
    Write-Host $line
}

function Get-SecretFromClaves([string]$Name) {
    if (-not (Test-Path $claves)) { return $null }
    $match = Select-String -Path $claves -Pattern "^$Name=(.+)$" | Select-Object -First 1
    if (-not $match) { return $null }
    return $match.Matches[0].Groups[1].Value.Trim()
}

$pgBin = Join-Path $env:LOCALAPPDATA "RutaScan\pgsql17\pgsql\bin"
$pgDump = Join-Path $pgBin "pg_dump.exe"
$pgRestore = Join-Path $pgBin "pg_restore.exe"
$seven = Join-Path $env:LOCALAPPDATA "RutaScan\7zr.exe"

if (-not (Test-Path $pgDump)) {
    $cmd = Get-Command pg_dump -ErrorAction SilentlyContinue
    if ($cmd) { $pgDump = $cmd.Source; $pgRestore = (Join-Path (Split-Path $pgDump) "pg_restore.exe") }
}
if (-not (Test-Path $pgDump)) { throw "No encontre pg_dump 17. Ver docs/DESPLIEGUE-NUBE.md." }
if (-not (Test-Path $seven)) { throw "No encontre 7zr.exe. Ver docs/DESPLIEGUE-NUBE.md." }

$dbPassword = Get-SecretFromClaves "RESPALDO_BD_PASSWORD"
if (-not $dbPassword) { throw "Falta RESPALDO_BD_PASSWORD en CLAVES.txt." }

$stamp = Get-Date -Format "yyyyMMdd-HHmm"
$plain = Join-Path $backupDir "rutascan-$stamp.dump"
$encrypted = Join-Path $backupDir "rutascan-$stamp.7z"
$env:PGPASSWORD = $null

try {
    $url = (Select-String -Path $claves -Pattern 'postgresql://rutascan_app[^\s"]+' | Select-Object -First 1).Matches[0].Value
    if (-not $url) { throw "No encontre la cadena de Supabase en CLAVES.txt." }

    $uri = [uri]$url
    $user = $uri.UserInfo.Split(":", 2)[0]
    $env:PGPASSWORD = [uri]::UnescapeDataString($uri.UserInfo.Split(":", 2)[1])
    $database = $uri.AbsolutePath.TrimStart("/")
    if (-not $database) { $database = "postgres" }

    Write-Log "Iniciando respaldo de $($uri.Host):$($uri.Port)/$database"
    & $pgDump -h $uri.Host -p $uri.Port -U $user -d $database `
        --schema=public --no-owner --no-privileges -Fc -f $plain 2>&1 |
        ForEach-Object { Write-Log "pg_dump: $_" }
    if ($LASTEXITCODE -ne 0) { throw "pg_dump fallo con codigo $LASTEXITCODE." }

    & $pgRestore -l $plain 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "El dump no se puede listar con pg_restore." }

    & $seven a -t7z -mhe=on -mx=9 "-p$dbPassword" $encrypted $plain 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "7zr fallo al cifrar." }

    & $seven t "-p$dbPassword" $encrypted 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "La verificacion del archivo cifrado fallo." }

    Remove-Item $plain -Force
    $hash = (Get-FileHash $encrypted -Algorithm SHA256).Hash
    Set-Content -Path "$encrypted.sha256" -Value "$hash  $((Get-Item $encrypted).Name)" -Encoding ascii

    # Copia fuera del equipo (OneDrive), si esta configurado.
    if ($env:OneDrive) {
        $offsite = Join-Path $env:OneDrive "RutaScan-Backups"
        New-Item -ItemType Directory -Force -Path $offsite | Out-Null
        Copy-Item $encrypted $offsite -Force
        Copy-Item "$encrypted.sha256" $offsite -Force
        Get-ChildItem $offsite -Filter "rutascan-*.7z" |
            Sort-Object LastWriteTime -Descending |
            Select-Object -Skip 8 |
            ForEach-Object {
                Remove-Item $_.FullName -Force
                Remove-Item "$($_.FullName).sha256" -Force -ErrorAction SilentlyContinue
            }
        Write-Log "Copia en OneDrive: $offsite"
    }

    # Retencion: los ultimos 8 respaldos semanales.
    Get-ChildItem $backupDir -Filter "rutascan-*.7z" |
        Sort-Object LastWriteTime -Descending |
        Select-Object -Skip 8 |
        ForEach-Object {
            Remove-Item $_.FullName -Force
            Remove-Item "$($_.FullName).sha256" -Force -ErrorAction SilentlyContinue
        }

    $size = [math]::Round((Get-Item $encrypted).Length / 1KB, 1)
    Write-Log "OK $($encrypted) ($size KB) sha256=$hash"
    exit 0
}
catch {
    Write-Log "ERROR: $($_.Exception.Message)"
    exit 1
}
finally {
    Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
    if (Test-Path $plain) { Remove-Item $plain -Force -ErrorAction SilentlyContinue }
}
