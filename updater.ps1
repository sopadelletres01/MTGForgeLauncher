$base = Split-Path -Parent $MyInvocation.MyCommand.Path

$forge = if ($env:FORGE_DIR) { $env:FORGE_DIR } else { "$base\Forge" }

$temp = "$base\temp"
$staging = "$base\staging"
$backup = "$base\backup"

$sevenZip = "C:\Program Files\7-Zip\7z.exe"

Remove-Item $temp -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item $staging -Recurse -Force -ErrorAction SilentlyContinue

New-Item -ItemType Directory -Force -Path $temp | Out-Null
New-Item -ItemType Directory -Force -Path $staging | Out-Null

Write-Host "Obteniendo snapshot..."

# -------------------------
# VERSION (sin API de GitHub)
# -------------------------
# Evita el rate limit de api.github.com: construimos la URL
# directa con la version ya descargada por launcher.ps1.
$versionFile = "$base\temp_version.txt"
if (-not (Test-Path $versionFile)) {
    $versionFile = "$base\version.txt"
}

if (-not (Test-Path $versionFile)) {
    try {
        Invoke-WebRequest `
            "https://github.com/Card-Forge/forge/releases/download/daily-snapshots/version.txt" `
            -OutFile "$base\temp_version.txt" `
            -UseBasicParsing
        $versionFile = "$base\temp_version.txt"
    } catch {
        Write-Host "ERROR: no se pudo obtener version.txt"
        Write-Host $_.Exception.Message
        exit 1
    }
}

$version = (Get-Content $versionFile -Raw).Trim()
if (-not $version) {
    Write-Host "ERROR: version vacia"
    exit 1
}

$assetName = "forge-installer-$version.tar.bz2"
$downloadUrl = "https://github.com/Card-Forge/forge/releases/download/daily-snapshots/$assetName"
$file = "$temp\$assetName"

Write-Host "Descargando: $assetName"

$curlExit = 0
& curl.exe -L --fail --progress-bar $downloadUrl -o $file
$curlExit = $LASTEXITCODE

if ($curlExit -ne 0 -or -not (Test-Path $file) -or (Get-Item $file).Length -lt 1MB) {
    Write-Host "ERROR: fallo al descargar $assetName"
    Write-Host "URL: $downloadUrl"
    exit 1
}

# -------------------------
# EXTRACCIÓN 1
# -------------------------
Write-Host "Extrayendo bz2..."

$process = Start-Process -FilePath $sevenZip `
    -ArgumentList "x `"$file`" -o`"$temp`" -y" `
    -Wait -PassThru

if ($process.ExitCode -ne 0) {
    Write-Host "ERROR: fallo al extraer bz2"
    exit 1
}

$tar = Get-ChildItem $temp -Filter "*.tar" | Select-Object -First 1

if (-not $tar) {
    Write-Host "ERROR: no se genero tar"
    exit 1
}

# -------------------------
# EXTRACCIÓN 2
# -------------------------
Write-Host "Extrayendo tar con 7zip..."

$process2 = Start-Process -FilePath $sevenZip `
    -ArgumentList "x `"$($tar.FullName)`" -o`"$staging`" -y" `
    -Wait -PassThru

if ($process2.ExitCode -ne 0) {
    Write-Host "ERROR: fallo al extraer tar"
    exit 1
}

# -------------------------
# VALIDACIÓN
# -------------------------
$exe = Get-ChildItem $staging -Recurse -Filter "forge.exe" | Select-Object -First 1

if (-not $exe) {
    Write-Host "ERROR: forge.exe no encontrado en staging"
    Get-ChildItem $staging -Recurse
    Remove-Item $staging -Recurse -Force
    exit 1
}

# -------------------------
# BACKUP SEGURO
# -------------------------
Write-Host "Aplicando actualizacion..."

if (Test-Path $forge) {

    Remove-Item $backup -Recurse -Force -ErrorAction SilentlyContinue
    Rename-Item $forge "backup"
}

# mover staging a forge (nombre dinamico)
$target = Split-Path $forge -Leaf
Rename-Item $staging $target

# -------------------------
# VERSION FILE
# -------------------------
Invoke-WebRequest `
 "https://github.com/Card-Forge/forge/releases/download/daily-snapshots/version.txt" `
 -OutFile "$base\version.txt" `
 -UseBasicParsing

Remove-Item "$base\temp_version.txt" -Force -ErrorAction SilentlyContinue

# -------------------------
# CLEANUP
# -------------------------
Remove-Item $temp -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item $staging -Recurse -Force -ErrorAction SilentlyContinue

Write-Host "Temp files eliminados"
Write-Host "Update completado correctamente"
