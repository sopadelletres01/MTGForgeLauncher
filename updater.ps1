param(
    # Version a instalar. Si no se indica, se consulta la ultima publicada.
    [string]$Version
)

$base = Split-Path -Parent $MyInvocation.MyCommand.Path

$forge = if ($env:FORGE_DIR) { $env:FORGE_DIR } else { "$base\Forge" }
$forge = $forge.TrimEnd('\')

# staging y backup van junto a la carpeta de Forge para que los
# Move-Item sean renombrados dentro del mismo disco.
$forgeParent = Split-Path $forge -Parent
$staging = Join-Path $forgeParent "staging"
$backup = Join-Path $forgeParent "backup"
$temp = "$base\temp"

$versionUrl = "https://github.com/Card-Forge/forge/releases/download/daily-snapshots/version.txt"

# La barra de progreso de Invoke-WebRequest ralentiza mucho las descargas en PowerShell 5.1
$ProgressPreference = 'SilentlyContinue'

function Remove-WorkDirs {
    Remove-Item $temp -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item $staging -Recurse -Force -ErrorAction SilentlyContinue
}

function Fail([string]$message) {
    Write-Host "ERROR: $message"
    Remove-WorkDirs
    exit 1
}

# -------------------------
# 7-ZIP
# -------------------------
$sevenZip = @(
    "$env:ProgramFiles\7-Zip\7z.exe",
    "${env:ProgramFiles(x86)}\7-Zip\7z.exe",
    (Get-Command 7z.exe -ErrorAction SilentlyContinue).Source
) | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1

if (-not $sevenZip) {
    Write-Host "ERROR: no se encuentra 7-Zip."
    Write-Host "Instalalo desde https://www.7-zip.org/ y vuelve a intentarlo."
    exit 1
}

Remove-WorkDirs
New-Item -ItemType Directory -Force -Path $temp | Out-Null
New-Item -ItemType Directory -Force -Path $staging | Out-Null

# Restos de versiones anteriores del updater
Remove-Item "$base\temp_version.txt" -Force -ErrorAction SilentlyContinue

# -------------------------
# VERSION (sin API de GitHub)
# -------------------------
# Evita el rate limit de api.github.com: construimos la URL directa del
# asset. La version se pide siempre en el momento (nunca de un archivo
# guardado), porque daily-snapshots solo conserva el ultimo build.
if (-not $Version) {
    Write-Host "Consultando ultima version..."
    try {
        $tmpVersion = "$temp\version.txt"
        Invoke-WebRequest $versionUrl -OutFile $tmpVersion -UseBasicParsing
        $Version = (Get-Content $tmpVersion -Raw).Trim()
    } catch {
        Fail "no se pudo obtener la ultima version ($($_.Exception.Message))"
    }
}

$Version = $Version.Trim()
if (-not $Version) {
    Fail "version vacia"
}

$assetName = "forge-installer-$Version.tar.bz2"
$downloadUrl = "https://github.com/Card-Forge/forge/releases/download/daily-snapshots/$assetName"
$file = "$temp\$assetName"

# -------------------------
# DESCARGA
# -------------------------
Write-Host "Descargando: $assetName"

& curl.exe -L --fail --retry 3 --progress-bar $downloadUrl -o $file
$curlExit = $LASTEXITCODE

if ($curlExit -ne 0 -or -not (Test-Path $file) -or (Get-Item $file).Length -lt 1MB) {
    Write-Host "URL: $downloadUrl"
    Fail "fallo al descargar $assetName (puede que se este publicando un snapshot nuevo; prueba en unos minutos)"
}

# -------------------------
# EXTRACCION 1 (bz2 -> tar)
# -------------------------
Write-Host "Extrayendo bz2..."

& $sevenZip x $file "-o$temp" -y -bso0 -bsp1
if ($LASTEXITCODE -ne 0) {
    Fail "fallo al extraer bz2 (codigo $LASTEXITCODE)"
}

$tar = Get-ChildItem $temp -Filter "*.tar" | Select-Object -First 1
if (-not $tar) {
    Fail "no se genero tar"
}

# -------------------------
# EXTRACCION 2 (tar -> staging)
# -------------------------
Write-Host "Extrayendo tar..."

& $sevenZip x $tar.FullName "-o$staging" -y -bso0 -bsp1
if ($LASTEXITCODE -ne 0) {
    Fail "fallo al extraer tar (codigo $LASTEXITCODE)"
}

# -------------------------
# VALIDACION
# -------------------------
# Lo normal es que forge.exe quede en la raiz de staging. Si el tar
# trae una carpeta contenedora, usamos esa carpeta como nueva instalacion.
$exe = Get-ChildItem $staging -Recurse -Filter "forge.exe" | Select-Object -First 1
if (-not $exe) {
    Fail "forge.exe no encontrado en el paquete descargado"
}
$newForge = $exe.DirectoryName

# -------------------------
# SUSTITUCION CON BACKUP
# -------------------------
Write-Host "Aplicando actualizacion..."

if (Test-Path $backup) {
    try {
        Remove-Item $backup -Recurse -Force -ErrorAction Stop
    } catch {
        Fail "no se pudo borrar el backup anterior en $backup ($($_.Exception.Message))"
    }
}

$versionFile = "$base\version.txt"
$backupVersionFile = "$base\backup_version.txt"

# El backup anterior ya no existe: su version deja de tener sentido
Remove-Item $backupVersionFile -Force -ErrorAction SilentlyContinue

$hadForge = Test-Path $forge
$oldVersion = if (Test-Path $versionFile) { (Get-Content $versionFile -Raw).Trim() } else { "" }

if ($hadForge) {
    try {
        Move-Item $forge $backup -ErrorAction Stop
    } catch {
        Fail "no se pudo mover la instalacion actual. Cierra Forge si esta abierto y vuelve a intentarlo. ($($_.Exception.Message))"
    }
}

try {
    Move-Item $newForge $forge -ErrorAction Stop
} catch {
    $moveError = $_.Exception.Message
    if ($hadForge) {
        Write-Host "Restaurando la version anterior..."
        Move-Item $backup $forge -ErrorAction SilentlyContinue
    }
    Fail "no se pudo colocar la nueva version en $forge ($moveError)"
}

# -------------------------
# VERSION INSTALADA
# -------------------------
# Se guarda la version que realmente se ha instalado, no la que haya
# publicada ahora mismo (podria haber salido otra durante la descarga).
Set-Content -Path $versionFile -Value $Version -NoNewline -Encoding ASCII

# Version que queda en backup/, para poder restaurarla con
# RestaurarVersionAnterior.bat
if ($hadForge -and $oldVersion) {
    Set-Content -Path $backupVersionFile -Value $oldVersion -NoNewline -Encoding ASCII
}

# -------------------------
# CLEANUP
# -------------------------
Remove-WorkDirs

Write-Host "Update completado correctamente ($Version)"
exit 0
