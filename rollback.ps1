# Intercambia la instalacion actual de Forge con la de backup/ y abre Forge.
# Se ejecuta con doble clic en RestaurarVersionAnterior.bat. Como es un
# intercambio, volver a ejecutarlo deshace la restauracion.

$base = Split-Path -Parent $MyInvocation.MyCommand.Path

$forge = if ($env:FORGE_DIR) { $env:FORGE_DIR } else { "$base\Forge" }
$forge = $forge.TrimEnd('\')
$forgeParent = Split-Path $forge -Parent
$backup = Join-Path $forgeParent "backup"
$swap = Join-Path $forgeParent "rollback_tmp"

$versionFile = "$base\version.txt"
$backupVersionFile = "$base\backup_version.txt"

function Read-Version([string]$path) {
    if (Test-Path $path) {
        $v = (Get-Content $path -Raw)
        if ($v) { return $v.Trim() }
    }
    return ""
}

function Write-Version([string]$path, [string]$value) {
    if ($value) {
        Set-Content -Path $path -Value $value -NoNewline -Encoding ASCII
    } else {
        Remove-Item $path -Force -ErrorAction SilentlyContinue
    }
}

if (-not (Test-Path "$backup\forge.exe")) {
    Write-Host "No hay ninguna version anterior guardada en:"
    Write-Host "  $backup"
    Write-Host "Se guarda una automaticamente cada vez que actualizas Forge."
    exit 1
}

if (Test-Path $swap) {
    Write-Host "ERROR: existe la carpeta $swap de una restauracion que no termino."
    Write-Host "Revisala (puede contener una instalacion de Forge) y borrala antes de continuar."
    exit 1
}

$current = Read-Version $versionFile
$previous = Read-Version $backupVersionFile
$currentLabel = if ($current) { $current } else { "desconocida" }
$previousLabel = if ($previous) { $previous } else { "desconocida" }

Write-Host "Version instalada: $currentLabel"
Write-Host "Version anterior:  $previousLabel"
Write-Host ""

$choice = Read-Host "Restaurar la version anterior? (S/N)"
if ($choice -notmatch "^[SsYy]") {
    Write-Host "No se ha cambiado nada."
    exit 0
}

# -------------------------
# INTERCAMBIO Forge <-> backup
# -------------------------
$hadForge = Test-Path $forge

if ($hadForge) {
    try {
        Move-Item $forge $swap -ErrorAction Stop
    } catch {
        Write-Host "ERROR: no se pudo mover la instalacion actual. Cierra Forge si esta abierto y vuelve a intentarlo."
        Write-Host $_.Exception.Message
        exit 1
    }
}

try {
    Move-Item $backup $forge -ErrorAction Stop
} catch {
    Write-Host "ERROR: no se pudo restaurar la version anterior."
    Write-Host $_.Exception.Message
    if ($hadForge) {
        Move-Item $swap $forge -ErrorAction SilentlyContinue
    }
    exit 1
}

if ($hadForge) {
    try {
        Move-Item $swap $backup -ErrorAction Stop
    } catch {
        # Forge ya esta restaurado; solo falla guardar la otra version
        Write-Host "AVISO: la version que tenias instalada se ha quedado en:"
        Write-Host "  $swap"
    }
}

# Las versiones tambien se intercambian
Write-Version $versionFile $previous
if ($hadForge) {
    Write-Version $backupVersionFile $current
} else {
    Write-Version $backupVersionFile ""
}

Write-Host "Restaurada la version $previousLabel."
Write-Host "Para volver a la otra, ejecuta otra vez RestaurarVersionAnterior.bat."

# -------------------------
# ARRANCAR FORGE
# -------------------------
Start-Process "$forge\forge.exe" -WorkingDirectory $forge
exit 0
