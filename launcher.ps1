$base = Split-Path -Parent $MyInvocation.MyCommand.Path

$forge = if ($env:FORGE_DIR) { $env:FORGE_DIR } else { "$base\Forge" }
$versionFile = "$base\version.txt"

# -------------------------
# DETECTAR INSTALACIÓN
# -------------------------
$forgeExists = Test-Path "$forge\forge.exe"

if (-not $forgeExists) {
    Write-Host "Forge no está instalado. Instalando por primera vez..."
    & "$base\updater.ps1"
}
else {

    $current = if (Test-Path $versionFile) {
        Get-Content $versionFile
    } else {
        ""
    }

    $api = "https://github.com/Card-Forge/forge/releases/download/daily-snapshots/version.txt"
    $tempVersion = "$base\temp_version.txt"

    Invoke-WebRequest $api -OutFile $tempVersion
    $latest = Get-Content $tempVersion

    Write-Host "Actual: $current"
    Write-Host "Última: $latest"

    if ($current -ne $latest) {

        $choice = Read-Host "Hay update. ¿Actualizar? (Y/N)"
        
        if ($choice -match "^[Yy]") {
            & "$base\updater.ps1"
        }

    } else {

        $choice = Read-Host "Tienes la última versión. ¿Quieres instalar Forge igualmente? (Y/N)"

        if ($choice -match "^[Yy]") {
            & "$base\updater.ps1"
        }
    }
}

$exe = "$forge\forge.exe"

if (Test-Path $exe) {
    Start-Process $exe
} else {
    Write-Host "ERROR: forge.exe no existe"
    Write-Host "Instalación incompleta o update fallido"
    Read-Host "Enter para cerrar"
}