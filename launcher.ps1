$base = Split-Path -Parent $MyInvocation.MyCommand.Path

$forge = if ($env:FORGE_DIR) { $env:FORGE_DIR } else { "$base\Forge" }
$forge = $forge.TrimEnd('\')
$versionFile = "$base\version.txt"
$exe = "$forge\forge.exe"

$versionUrl = "https://github.com/Card-Forge/forge/releases/download/daily-snapshots/version.txt"

$ProgressPreference = 'SilentlyContinue'

# Codigo de salida: 0 si todo fue bien, 1 si hubo algun error
# (ForgeLauncher.bat solo hace pausa en ese caso).
$exitCode = 0

# -------------------------
# ULTIMA VERSION PUBLICADA
# -------------------------
function Get-LatestVersion {
    $tmp = [System.IO.Path]::GetTempFileName()
    try {
        Invoke-WebRequest $versionUrl -OutFile $tmp -UseBasicParsing -TimeoutSec 15
        $v = (Get-Content $tmp -Raw)
        if ($v) { return $v.Trim() }
        return $null
    } catch {
        return $null
    } finally {
        Remove-Item $tmp -Force -ErrorAction SilentlyContinue
    }
}

function Invoke-Updater([string]$version) {
    # Out-Host: la salida del updater (progreso de 7-Zip, etc.) va a la
    # consola y no se mezcla con el valor que devuelve esta funcion.
    & "$base\updater.ps1" -Version $version | Out-Host
    return ($LASTEXITCODE -eq 0)
}

# -------------------------
# DETECTAR INSTALACION
# -------------------------
if (-not (Test-Path $exe)) {

    Write-Host "Forge no esta instalado. Instalando por primera vez..."

    $latest = Get-LatestVersion
    if (-not $latest) {
        Write-Host "ERROR: no se pudo consultar la ultima version. Comprueba tu conexion a internet."
        exit 1
    }

    if (-not (Invoke-Updater $latest)) {
        $exitCode = 1
    }
}
else {

    $current = if (Test-Path $versionFile) {
        (Get-Content $versionFile -Raw).Trim()
    } else {
        ""
    }

    $latest = Get-LatestVersion

    if (-not $latest) {

        Write-Host "No se pudo comprobar si hay actualizaciones (sin conexion?)."
        Write-Host "Abriendo la version instalada: $current"

    } else {

        Write-Host "Actual: $current"
        Write-Host "Ultima: $latest"

        $prompt = if ($current -ne $latest) {
            "Hay update. Actualizar? (Y/N)"
        } else {
            "Tienes la ultima version. Quieres instalar Forge igualmente? (Y/N)"
        }

        $choice = Read-Host $prompt

        if ($choice -match "^[Yy]") {
            if (-not (Invoke-Updater $latest)) {
                $exitCode = 1
                if (Test-Path $exe) {
                    Write-Host ""
                    Write-Host "La actualizacion ha fallado. Abriendo la version instalada."
                }
            }
        }
    }
}

# -------------------------
# ARRANCAR FORGE
# -------------------------
if (Test-Path $exe) {
    Start-Process $exe -WorkingDirectory $forge
} else {
    Write-Host "ERROR: forge.exe no existe"
    Write-Host "Instalacion incompleta o update fallido"
    $exitCode = 1
}

exit $exitCode
